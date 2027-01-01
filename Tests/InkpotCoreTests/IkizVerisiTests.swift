import Foundation
import Testing
@testable import InkpotCore

@Suite struct IkizVerisiTests {
    @Test func kimlikLinuxunkiyleAyni() {
        #expect(ikizKimligi("e57a9bb").uuidString == "49EF6DB2-3B4C-8451-A619-467D0A76AC81")
        #expect(ikizKimligi("own-a1-1").uuidString == "C66207B6-996B-8D1B-8287-3D5E64C0B6AD")
        #expect(ikizKimligi("own-a1-03").uuidString == "847CC346-B260-8BA1-B3BD-60A7DD4704A5")
    }

    @Test func listelerSayilariTutar() async throws {
        let (yol, hazir) = (try await ikizOrnek.yolListesi(), try await ikizOrnek.kitaplikListesi())
        let sayi = try await ikizOrnek.sayilar()
        #expect(sayi.ornek)
        #expect(sayi.yol == ["A1": 4, "A2": 4, "B1": 4, "B2": 4, "C1": 4] && seviyeler == sayi.yol.keys.sorted())
        #expect(yol.map(\.no) == Array(1...20))
        #expect(yol.allSatisfy { $0.kendi && !$0.eski && !$0.k.isEmpty })
        #expect(sayi.kut == hazir.count)
        #expect(try await ikizOrnek.ciftler().count == sayi.kel)
        #expect(try await ikizOrnek.baglantilar().count == sayi.link)
        #expect(sayi.yolk == yol.map(\.w).reduce(0, +))
        #expect(sayi.kutk == hazir.map(\.w).reduce(0, +))
        #expect(Set(try await ikizOrnek.bantlar().metinler.keys) == Set(yol.map(\.id) + hazir.map(\.id)))
        let baglantilar = try await ikizOrnek.baglantilar()
        #expect(baglantilar[0].enIyi && !baglantilar[1].enIyi)
        #expect(baglantilar[0].k == ["big/small"] && baglantilar[1].k.isEmpty)
    }

    @Test func acilistaYalnizDortDosyaOkunur() async throws {
        let kaynak = SayanKaynak(), v = kaynak.veri
        _ = try await (v.yolListesi(), v.ciftler(), v.sozluk(), v.bantlar())
        #expect(kaynak.okunan.sorted() == ["bantlar.json", "kelimeler.json", "sozluk.txt", "yol.json"])
    }

    @Test func aynidosyaBirKezOkunur() async throws {
        let kaynak = SayanKaynak(), v = kaynak.veri
        async let a = v.yolListesi(), b = v.yolListesi(), c = v.metin("own-a1-1"), d = v.metniYap("own-a1-1", simdi: Date())
        _ = try await (a, b, c, d)
        #expect(kaynak.okunan.sorted() == ["a1.json", "yol.json"])
    }

    @Test func dusenOkumaYenidenDenenir() async throws {
        let kaynak = SayanKaynak(), v = kaynak.veri
        kaynak.dusur(["yol.json"])
        await #expect(throws: CocoaError.self) { try await v.yolListesi() }
        kaynak.dusur([])
        #expect(try await v.yolListesi().count == 20)
        #expect(kaynak.okunan == ["yol.json", "yol.json"])
    }

    @Test func eksikVeBozukDosya() async throws {
        await #expect(throws: IkizHatasi.dosyaYok("yol.json")) { try await IkizVerisi(klasor: nil).yolListesi() }
        let bos = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        await #expect(throws: IkizHatasi.dosyaYok("sozluk.txt")) { try await IkizVerisi(klasor: bos).sozluk() }
        await #expect(throws: IkizHatasi.bicim("yol.json")) { try await IkizVerisi(oku: { _ in Data("{}".utf8) }).yolListesi() }
    }

    @Test func hazirMetinSiradanBirMetinOlur() async throws {
        let simdi = Date(timeIntervalSince1970: 1_798_000_000)
        let m = try #require(try await ikizOrnek.metniYap("own-a1-1", simdi: simdi))
        #expect(m.id == ikizKimligi("own-a1-1") && m.ikizId == "own-a1-1")
        #expect(m.kaynak == .yol && m.baslik == "Two houses" && m.eklenme == simdi && m.adres == nil && m.sonSayfa == 0)
        #expect(m.sayfalar.count == 1 && m.sayfalar[0].hasPrefix("Two houses\n\nMy name is Nora."))
        #expect(try await ikizOrnek.metniYap("ornek-k-01", simdi: simdi)?.kaynak == .hazir)
        #expect(try await ikizOrnek.metin("yok") == nil)
        #expect(try await ikizOrnek.metniYap("yok", simdi: simdi) == nil)
    }

    @Test func herMetindeIlkParagrafBasliktirIsaretKalmaz() async throws {
        let idler = try await ikizOrnek.yolListesi().map(\.id) + ikizOrnek.kitaplikListesi().map(\.id)
        #expect(Set(idler.map(ikizKimligi)).count == 32)
        for id in idler {
            let k = try await ikizKaydi(id), m = try #require(try await ikizOrnek.metniYap(id, simdi: Date()))
            #expect(m.sayfalar[0].hasPrefix("\(k.t)\n\n"), "\(id)")
            #expect(!m.sayfalar.contains { $0.contains { "{}|".contains($0) } }, "\(id)")
        }
    }

    private func kayit(_ json: String) throws -> HazirKayit { try JSONDecoder().decode(HazirKayit.self, from: Data(json.utf8)) }

    @Test func eksikAlanlarCozulur() throws {
        let k = try kayit(#"{"id":"x","t":"T","au":"","y":"","w":3,"src":"","url":"","lic":"","lvl":"A1","p":["A {cat|v0}."],"g":[]}"#)
        #expect(k.q.isEmpty && k.v.isEmpty && k.no == nil && k.tt == nil && k.s == nil)
        #expect(!k.kendi && !k.eski && !k.bolum && !k.duzeltildi && !k.yenilendi)
        let satir = try JSONDecoder().decode(HazirSatir.self, from: Data(#"{"id":"x","lvl":"A1","t":"T","au":"","w":3,"src":"S","k":[]}"#.utf8))
        #expect(satir.f == nil)
    }

    @Test func kunye() async throws {
        let bizim = try await ikizKaydi("own-a1-1").kunye
        #expect(bizim.metin == "Bu metin bu uygulama için yazıldı." && bizim.adres == nil && bizim.notlar == ["bu uygulama için yazıldı"])
        #expect(bizim.kaynak == nil && bizim.yil == nil && bizim.lisans == nil)
        let k = try kayit(#"{"id":"x","t":"T","au":"A. Yazar","y":"1900","w":3,"src":"Site","url":"https://example.com/a","lic":"Kamu malı","lvl":"A1","old":1,"yz":1,"ex":1,"dz":1,"p":["A {cat|v0}.","B"],"g":[]}"#)
        #expect(k.kunye.metin == "A. Yazar, 1900 · Site · Kamu malı · eski metin · yazımı bugünküne çevrildi · uzun bir metinden bölüm · kaynaktaki yazım hatası düzeltildi")
        #expect(k.kunye.adres?.absoluteString == "https://example.com/a")
        #expect(k.panoMetni == "T\nA. Yazar · Site · Kamu malı\n\nA cat.\n\nB")
        for adres in ["http://example.com/a", "javascript:1", ""] {
            let k = try kayit(#"{"id":"x","t":"T","au":"","y":"1900","w":3,"src":"S","url":"\#(adres)","lic":"","lvl":"A1","p":[],"g":[]}"#)
            #expect(k.kunye.adres == nil && k.kunye.metin == "1900 · S")
        }
        #expect(try await ikizKaydi("own-a1-1").panoMetni.hasPrefix("Two houses\n\nMy name is Nora. I live in a big house."))
    }

    @Test func uzunBaslikKisalir() async throws {
        let uzun = "The very long and winding road that leads to your old wooden door by the sea"
        let yol = #"[{"id":"x","no":1,"lvl":"A1","t":"\#(uzun)","tt":"","s":"","au":"","y":"","w":1,"src":"","k":[]}]"#
        let a1 = #"[{"id":"x","t":"\#(uzun)","au":"","y":"","w":1,"src":"","url":"","lic":"","lvl":"A1","p":["\#(uzun)","Go."],"g":[]}]"#
        let m = try #require(try await IkizVerisi(oku: { Data(($0 == "yol.json" ? yol : a1).utf8) }).metniYap("x", simdi: Date()))
        #expect(m.baslik == "The very long and winding road that leads to your old…")
        // Gövde başlıkla başlıyorsa başlık yinelenmez.
        #expect(m.sayfalar == ["\(uzun)\n\nGo."])
    }
}
