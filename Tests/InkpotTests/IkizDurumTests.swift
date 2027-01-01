#if os(macOS)
import Foundation
import Testing
import InkpotCore
@testable import Inkpot

/// Hazır metinler, çiftler ve akşamın paylaşılması: durum gerçek depoya (geçici klasör) yazar, veri depodaki örnektir
/// (`veri/ikiz-ornek`). Örnek kitaplık hâlinde kurulur: Anahtar Zinciri'ne ve ayarlara dokunulmaz.
@Suite struct IkizDurumTests {
    @MainActor private func durum(_ kok: URL, ekranModu: Bool = false, ikizKlasoru: URL? = IkizKlasoru.url()) throws -> UygulamaDurumu {
        try UygulamaDurumu(kok: kok, ekranModu: ekranModu, ornek: .kur(svgKlasoru: OrnekKlasoru.svgKlasoru()), ikizKlasoru: ikizKlasoru)
    }

    private func geciciKok() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-ikiz-\(UUID().uuidString)")
    }

    /// Arkadan yapılan yazım diske inene dek (en çok 5 sn) bekler.
    @MainActor private func bekle(_ kosul: @MainActor () async -> Bool) async throws -> Bool {
        for _ in 0..<100 {
            if await kosul() { return true }
            try await Task.sleep(for: .milliseconds(50))
        }
        return await kosul()
    }

    // MARK: Hazır metin

    @Test @MainActor func ikinciBasisYeniMetinAcmaz() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok)
        async let ilk = d.hazirMetinAc("own-a1-1")
        async let ikinci = d.hazirMetinAc("own-a1-1")
        let (a, b) = try await (ilk, ikinci)
        #expect(a && b)
        #expect(d.metinler.count == 1)
        #expect(d.bolum == .oku(ikizKimligi("own-a1-1")))
        try await d.hazirMetinAc("own-a1-2")
        #expect(d.metinler.map(\.ikizId) == ["own-a1-2", "own-a1-1"])
        // Yeniden açılan metin başa gelir, çoğalmaz.
        try await d.hazirMetinAc("own-a1-1")
        #expect(d.metinler.map(\.ikizId) == ["own-a1-1", "own-a1-2"])
        #expect(try await !d.hazirMetinAc("yok-boyle-metin"))
        #expect(d.metinler.count == 2)
    }

    /// Metin okunurken başka bölüme geçildiyse metin eklenir ama okuyucu kendiliğinden açılmaz.
    @Test @MainActor func acilirkenBolumDegisinceOkuyucuAcilmaz() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok)
        d.bolum = .yol
        let acilis = Task { try await d.hazirMetinAc("own-a1-1") }
        // Görev başlar, veriyi beklerken bölüm değişir.
        await Task.yield()
        #expect(d.metinler.isEmpty)
        d.bolum = .kasaba
        #expect(try await acilis.value)
        #expect(d.bolum == .kasaba)
        #expect(d.metinler.map(\.ikizId) == ["own-a1-1"])
    }

    @Test @MainActor func silinipAcilanMetninYeriYazilir() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok)
        let id = ikizKimligi("own-c1-4")
        try await d.hazirMetinAc("own-c1-4")
        try await d.metinSil(id)
        #expect(d.metinler.isEmpty)
        #expect(d.bolum == .kitaplik)
        try await d.hazirMetinAc("own-c1-4")
        try #require((d.metinler.first?.sayfalar.count ?? 0) > 1)
        d.sonSayfaKaydet(id, sayfa: 1)
        let depo = d.depo
        #expect(try await bekle { await depo.metinler().first { $0.id == id }?.sonSayfa == 1 })
    }

    @Test @MainActor func kendiMetinlerHazirMetniIcermez() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok)
        let kendi = try #require(try await d.metinEkle("Rain\n\nIt rains.", kaynak: .yapistirma))
        try await d.hazirMetinAc("own-a1-1")
        #expect(d.kendiMetinler.map(\.id) == [kendi.id])
        #expect(d.sonOkunanHazirlar.map(\.ikizId) == ["own-a1-1"])
    }

    /// Veri klasörü yokken okuma sürer: kendi metni açılır, sayfası işaretsizdir; Yol hata hâlindedir.
    @Test @MainActor func veriYokkenOkumaSurer() async throws {
        for klasor in [nil, FileManager.default.temporaryDirectory.appendingPathComponent("yok-\(UUID().uuidString)")] as [URL?] {
            let kok = geciciKok()
            defer { try? FileManager.default.removeItem(at: kok) }
            let d = try durum(kok, ikizKlasoru: klasor)
            let metin = try #require(try await d.metinEkle("My big house is not small.", kaynak: .yapistirma))
            d.bolum = .oku(metin.id)
            await d.ikizHazir()
            #expect(d.yolDurumu == .hata)
            #expect(d.yolListesi.isEmpty)
            #expect(d.okunanMetin?.id == metin.id)
            #expect(await d.kendiCiftleri(metin).isEmpty)
            await #expect(throws: (any Error).self) { try await d.hazirMetinAc("own-a1-1") }
            #expect(d.bolum == .oku(metin.id))
        }
    }

    // MARK: Çiftler

    /// Öğrenme defteri hiç açılmadı (`baslat` yok): "Okudum" ve çiftler yine yazılır, yeniden açılınca oradadır.
    @Test @MainActor func defterKapaliykenCiftYazilir() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok)
        #expect(!d.ogrenmeAcik)
        await d.ikizHazir()
        try await d.metniOkudum("own-a1-1", sonuc: AlistirmaSonucu(dogru: 3, cevaplanan: 4))
        #expect(d.ciftAnligi.okunduMu("own-a1-1"))
        #expect(d.yoldaKalinan?.id == "own-a1-2")
        let kendi = MetinGrubu(a: ["wet"], b: ["dry"], ta: "ıslak", tb: "kuru")
        #expect(try await d.ciftleriAksamaKat([kendi]) == 1)
        #expect(try await d.ciftleriAksamaKat([kendi]) == 0)
        let yeni = try durum(kok)
        await yeni.ikizHazir()
        #expect(yeni.ciftAnligi.okunduMu("own-a1-1"))
        #expect(yeni.ciftAnligi.tekrardaOlmayanlar([kendi]).isEmpty)
    }

    /// Veri okunana dek akşamda çift yoktur; yükleme bitince kendiliğinden dolar.
    @Test @MainActor func yuklemeBitinceAksamDolar() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let defter = CiftDefteri(depo: try Depo(kok: kok), veri: IkizVerisi(klasor: IkizKlasoru.url()), takvim: .autoupdatingCurrent)
        _ = try await defter.okundu("own-a1-1", sonuc: .bos, simdi: Date().addingTimeInterval(-12 * 86_400))
        let d = try durum(kok)
        await d.anligiYenile()
        #expect(d.aksamCiftleri.isEmpty)
        // Yol ancak okunanlarla birlikte hazır sayılır: arada bütün lambalar sönük görünmesin.
        d.ikiziBaslat()
        while d.yolDurumu != .hazir, d.yolDurumu != .hata { await Task.yield() }
        #expect(d.ciftAnligi.okunduMu("own-a1-1"))
        await d.ikizHazir()
        #expect(!d.aksamCiftleri.isEmpty)
        #expect(d.aksamSayisi == d.anlik.sonukler.count + d.aksamCiftleri.count)
    }

    /// Yürüyüş dönen anlıkla kurulur: o da süzülmüş olmalıdır, değişiklik olmayan yenilemede de.
    @Test @MainActor func donenSonuklerSuzulmus() async throws {
        let kok = geciciKok()
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try durum(kok, ekranModu: true)
        await d.baslat()
        await d.ekranIkizKur()
        #expect(!d.aksamCiftleri.isEmpty)
        let donen = await d.anligiYenile()
        #expect(donen.sonukler == d.anlik.sonukler)
        #expect(d.aksamSayisi <= OgrenmeDefteri.aksamSiniri)
        d.yuruyusuBaslat(donen)
        #expect(d.bolum == .yuruyus)
        #expect(d.yuruyus?.lambalar.count == d.aksamSayisi)
    }

    // MARK: Açılış

    @Test @MainActor func acilisBolumu() throws {
        let kendi = Metin(baslik: "Rain", kaynak: .yapistirma, sayfalar: ["It rains."])
        var hazir = Metin(baslik: "Two houses", kaynak: .yapistirma, sayfalar: ["My name is Nora."])
        hazir.ikizId = "own-a1-1"
        func bolum(_ metinler: [Metin], okunan: Bool = false, okunamayan: Bool = false, _ simdiki: Bolum = .kitaplik) -> Bolum {
            UygulamaDurumu.ilkBolum(simdiki, metinler: metinler, okunanVar: okunan, okunamayanVar: okunamayan)
        }
        #expect(bolum([]) == .kitaplik)
        #expect(bolum([kendi]) == .kitaplik)
        #expect(bolum([kendi, hazir], okunan: true) == .kitaplik)
        #expect(bolum([hazir]) == .yol)
        #expect(bolum([], okunan: true) == .yol)
        #expect(bolum([hazir], okunan: true, okunamayan: true) == .kitaplik)
        #expect(bolum([hazir], .kasaba) == .kasaba)
    }

    @Test @MainActor func kaynaklarBirKezSayilir() {
        let yol = [YolSatiri(id: "a", no: 1, lvl: "A1", t: "A", src: "Kaynak 1"), YolSatiri(id: "b", no: 2, lvl: "A1", t: "B", src: "Bizim", kendi: true)]
        let hazir = [HazirSatir(id: "a", lvl: "A1", t: "A", src: "Kaynak 1"), HazirSatir(id: "b", lvl: "A1", t: "B", src: "Bizim"),
                     HazirSatir(id: "c", lvl: "A1", t: "C", src: "Kaynak 2"), HazirSatir(id: "d", lvl: "A1", t: "D", src: "Kaynak 2"),
                     HazirSatir(id: "e", lvl: "A1", t: "E")]
        #expect(HakkindaSekmesi.kaynakSayilari(yol: yol, hazir: hazir).map(\.ad) == ["Kaynak 2", "Kaynak 1"])
        #expect(HakkindaSekmesi.kaynakSayilari(yol: yol, hazir: hazir).map(\.sayi) == [2, 1])
    }
}
#endif
