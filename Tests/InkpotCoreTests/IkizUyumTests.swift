import Foundation
import Testing
@testable import InkpotCore

/// Hazır metinlerin gelişi eski veriyi bozmaz: eski dosyalar aynen okunur, çift tirede kayan çözüm kullanılmaz.
@Suite struct IkizUyumTests {
    private func gecici() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }

    private let eskiMetin = #"{"baslik":"Eski","eklenme":"2026-12-01T10:00:00Z","id":"00000000-0000-0000-0000-000000000001","kaynak":"dosya","sayfalar":["Hoi."],"sonSayfa":0}"#

    // MARK: Metin

    @Test func eskiMetinAynenOkunurVeYazilir() throws {
        let m = try Depo.cozucu().decode(Metin.self, from: Data(eskiMetin.utf8))
        #expect(m.ikizId == nil && m.kaynak == .dosya)
        #expect(String(decoding: try Depo.kodlayici().encode(m), as: UTF8.self) == eskiMetin)
    }

    @Test func hazirMetinGidipGelir() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok), simdi = Date(timeIntervalSince1970: 1_798_000_000)
        let yol = try #require(try await ikizOrnek.metniYap("own-a1-1", simdi: simdi))
        let hazir = try #require(try await ikizOrnek.metniYap("ornek-k-01", simdi: simdi.addingTimeInterval(-9)))
        try await depo.kaydet(yol)
        try await depo.kaydet(hazir)
        #expect(await depo.metinler() == [yol, hazir])
        #expect(yol.kaynak == .yol && hazir.kaynak == .hazir)
    }

    @Test func bilinmeyenKaynakMetniDusurmez() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        try Data(eskiMetin.utf8).write(to: kok.appendingPathComponent("metinler/00000000-0000-0000-0000-000000000001.json"))
        let yeni = eskiMetin.replacingOccurrences(of: #""dosya""#, with: #""gelecek""#).replacingOccurrences(of: "01\"", with: "02\"")
        try Data(yeni.utf8).write(to: kok.appendingPathComponent("metinler/00000000-0000-0000-0000-000000000002.json"))
        let metinler = await depo.metinler()
        #expect(metinler.count == 2 && Set(metinler.map(\.kaynak)) == [.dosya, .yapistirma])
        #expect(await depo.okunamayanlar().isEmpty)
    }

    // MARK: Çift tire

    private func cozum(_ sozcukler: [String]) -> SayfaCozumu {
        SayfaCozumu(sozcukler: sozcukler.enumerated().map { SozcukCozumu(i: $0, lemma: $1, tur: .isim, sayilabilirlik: nil, anlamNo: 1, bagli: nil) })
    }

    @Test func ciftTireSozcukleriAyirir() {
        let b = belirtecle("The man--met a well-known dog --and ran--")
        #expect(b.filter(\.kelimeMi).map(\.metin) == ["The", "man", "met", "a", "well-known", "dog", "and", "ran"])
        #expect(b.map(\.metin).joined() == "The man--met a well-known dog --and ran--")
        #expect(belirtecle("a---b").map(\.metin) == ["a", "---", "b"])
    }

    @Test func kaymaYalnizCiftTirede() {
        #expect(kaymisCozum(metin: "man--met him", sozcukSayisi: 2))
        #expect(!kaymisCozum(metin: "man--met him", sozcukSayisi: 3))
        #expect(!kaymisCozum(metin: "man-met him", sozcukSayisi: 7))
    }

    @Test func kaymisSayfaCozumuKullanilmazAmaSilinmez() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok), m = Metin(baslik: "x", kaynak: .yapistirma, sayfalar: ["man--met", "hij slaapt"])
        let eski = try JSONEncoder().encode(cozum(["man--met"]))
        try await depo.cozumKaydet(eski, metin: m.id, sayfa: 0)
        try await depo.cozumKaydet(try JSONEncoder().encode(cozum(["hij"])), metin: m.id, sayfa: 1)
        let kapali = KelimeServisi(depo: depo, gonderici: { nil }, kuyruk: CizimKuyrugu(depo: depo, gonderici: { nil }))
        await #expect(throws: YZHatasi.ayarYok) { try await kapali.sayfaCozumu(metin: m, sayfa: 0) }
        #expect(await depo.cozum(metin: m.id, sayfa: 0) == eski)
        // Çift tiresiz sayfada sayı tutmasa da eski çözüm sürer.
        #expect(try await kapali.sayfaCozumu(metin: m, sayfa: 1).sozcukler.count == 1)
        // Metinde bulunmayan sayfa çözümü olsa da hata verir, çökmez.
        try await depo.cozumKaydet(eski, metin: m.id, sayfa: 9)
        #expect(try await kapali.sayfaCozumu(metin: m, sayfa: 9).sozcukler.count == 1)

        let g = SahteGonderici([.success(#"{"s":["0:man|c","1:meet|fd"]}"#)])
        let acik = KelimeServisi(depo: depo, gonderici: { g }, kuyruk: CizimKuyrugu(depo: depo, gonderici: { nil }))
        #expect(try await acik.sayfaCozumu(metin: m, sayfa: 0).sozcukler.map(\.lemma) == ["man", "meet"])
        #expect(try await kapali.sayfaCozumu(metin: m, sayfa: 0).sozcukler.count == 2)
    }

    @Test func kaymisKolaySayfaGecersiz() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok), m = Metin(baslik: "x", kaynak: .yapistirma, sayfalar: ["Asıl sayfa."])
        func koy(_ c: SayfaCozumu) async throws {
            let k = KolaySayfa(asilOzet: ozetMetni(kararliOzet("Asıl sayfa.")), istemSurumu: KolayIstemi.surum, metin: "man--met", cozum: c,
                               ayni: false, tarih: Date(timeIntervalSince1970: 0))
            try await depo.kolayKaydet(try Depo.kodlayici().encode(k), metin: m.id, sayfa: 0)
        }
        try await koy(cozum(["man--met"]))
        #expect(await gecerliKolaySayfa(depo, metin: m, sayfa: 0) == nil)
        #expect(await depo.kolay(metin: m.id, sayfa: 0) != nil)
        try await koy(cozum(["man", "meet"]))
        #expect(await gecerliKolaySayfa(depo, metin: m, sayfa: 0) != nil)
    }

    @Test func kaymisAltyaziCozumsuzCizilir() {
        let kat = KelimeAnahtari(lemma: "kat", anlamNo: 1)
        func anahtarlar(_ c: SayfaCozumu) -> [KelimeAnahtari?] {
            let h = testHikayesi(kareler: ["kat--kat", "kat", "kat", "kat"], cozum: c)
            return altyaziParcalari(h, kelimeler: [:], destek: { _ in .hikaye }).joined().filter(\.kelimeMi).map(\.anahtar)
        }
        #expect(anahtarlar(cozum(Array(repeating: "kat", count: 5))) == Array(repeating: kat, count: 5))
        // Dört sözcüklük eski çözüm her sözcüğü bir öncekine bağlardı: çözümsüz çizilir.
        #expect(anahtarlar(cozum(["kat--kat", "x", "x", "x"])).allSatisfy { $0?.lemma != "x" })
    }

    // MARK: Yedek

    @Test func yedekYoluVeCiftleriTasir() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok), d = CiftDefteri(depo: depo, veri: ikizOrnek)
        _ = try await d.okundu("own-a1-1", sonuc: .bos, simdi: Date())
        let yollar = try await depo.yedekDosyalari().map(\.yol)
        #expect(yollar.contains("yol.json") && yollar.contains("ciftler.json"))
        #expect(YedekBicimi.surum == 2)
        let ayarlar = String(decoding: try JSONEncoder().encode(yedekTestAyarlari), as: UTF8.self)
        #expect(!ayarlar.contains("ciftlerGorunur") && !ayarlar.contains("aksamCiftPayi"))
    }
}
