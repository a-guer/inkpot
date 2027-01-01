import Foundation
import Testing
@testable import InkpotCore

private let takvim = hikayeTakvimi
/// 30 Aralık 2026'dan `n` gün sonra, akşam.
private func gun(_ n: Int, _ saat: Int = 20) -> Date { takvim.date(byAdding: .day, value: n, to: hikayeAni(2026, 12, 30, saat))! }

@Suite struct CiftDefteriTests {
    private let kok = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    private func defter(_ veri: IkizVerisi = ikizOrnek) throws -> CiftDefteri { CiftDefteri(depo: try Depo(kok: kok), veri: veri, takvim: takvim) }
    private func url(_ ad: String) -> URL { kok.appendingPathComponent(ad) }
    private func dosya(_ ad: String) -> String? { try? String(contentsOf: url(ad), encoding: .utf8) }
    private func yaz(_ metin: String, _ ad: String) throws {
        try FileManager.default.createDirectory(at: kok, withIntermediateDirectories: true)
        try Data(metin.utf8).write(to: url(ad))
    }
    private func adlar() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: kok.path).filter { $0.contains(".json") }.sorted() }
    private func k(_ g: [CiftGrubu]) -> [String] { g.map(\.k) }
    private func sira(_ a: CiftAnligi, _ n: Int, _ saat: Int = 20, sinir: Int = 12) -> [String] {
        k(a.sirasiGelenler(simdi: gun(n, saat), takvim: takvim, sinir: sinir))
    }

    // MARK: Okudum

    @Test func okunanMetinYazilirCiftleriYarinGelir() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        #expect(try await d.yukle().okunanlar.isEmpty)
        let a = try await d.okundu("own-a1-1", sonuc: AlistirmaSonucu(dogru: 2, cevaplanan: 3), simdi: gun(0))
        #expect(a.okunduMu("own-a1-1") && !a.okunduMu("own-a1-2") && a.okunanlar["own-a1-1"] == gun(0))
        #expect(sira(a, 0).isEmpty)
        #expect(Set(sira(a, 1)) == ["big|small", "old|new", "noisy|quiet"])
        #expect(a.tekrarOzeti(simdi: gun(0), takvim: takvim) == TekrarOzeti(tekrarda: 3, yarin: 3))
        #expect(dosya("yol.json") == #"{"okunanlar":[{"cevaplanan":3,"dogru":2,"ikizId":"own-a1-1","tarih":"2026-12-30T19:00:00Z"}],"surum":1}"#)
        let c = try #require(dosya("ciftler.json"))
        #expect(c.contains(#""stabilite":0.212"#) && !c.contains(#""cift":"#) && !c.contains("yandi"))

        let yeniden = try await defter().yukle()
        #expect(yeniden.okunduMu("own-a1-1") && sira(yeniden, 1) == sira(a, 1))
        let buyuk = try #require(yeniden.dizin.bul("big").first?.grup)
        #expect(yeniden.tekrardaMi(buyuk))
    }

    /// Kasaba her kaydırma karesinde sorar: aynı sürüm ve günde bir kez hesaplanır, yazıştan sonra ve ertesi gün yenilenir.
    @Test func kasabaOzetiSaklanir() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        let a = try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0))
        var o = TekrarOzetiOnbellegi()
        #expect(o.ozet(.bos, surum: 1, simdi: gun(0), takvim: takvim) == TekrarOzeti(tekrarda: 0, yarin: 0))
        // Sürüm aynıyken yeniden hesaplanmaz; 04:00'e dek aynı gündür.
        #expect(o.ozet(a, surum: 1, simdi: gun(1, 3), takvim: takvim).tekrarda == 0)
        #expect(o.ozet(a, surum: 2, simdi: gun(0), takvim: takvim) == TekrarOzeti(tekrarda: 3, yarin: 3))
        #expect(o.ozet(.bos, surum: 2, simdi: gun(1, 5), takvim: takvim).tekrarda == 0)
        // Saat geri alınırsa da yenilenir.
        #expect(o.ozet(a, surum: 2, simdi: gun(0), takvim: takvim).tekrarda == 3)
    }

    @Test func yenidenOkumakZamanlamayiBozmaz() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        _ = try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0))
        let a = try await d.cevap("big|small", hatirladi: true, simdi: gun(1))
        #expect(!sira(a, 1).contains("big|small") && !sira(a, 2).contains("big|small"))
        let once = dosya("ciftler.json")
        let b = try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(2))
        #expect(dosya("ciftler.json") == once && b.okunanlar["own-a1-1"] == gun(2))
        #expect(sira(b, 3).contains("big|small"))
        // Bilinmeyen kimlik etkisizdir.
        _ = try await d.cevap("yok|", hatirladi: true, simdi: gun(3))
        #expect(dosya("ciftler.json") == once)
    }

    @Test func hatirlanmayanOAksamKalirBirKezNotOlur() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        _ = try await d.ekle([MetinGrubu(a: ["big"], b: ["small"], ta: "büyük", tb: "küçük")], lvl: nil, simdi: gun(0))
        var a = try await d.cevap("big|small", hatirladi: false, simdi: gun(1))
        let fsrs = a.kayitlar["big|small"]?.fsrs
        #expect(sira(a, 1, 21) == ["big|small"])
        a = try await d.cevap("big|small", hatirladi: true, simdi: gun(1, 21))
        #expect(sira(a, 1, 22).isEmpty)
        #expect(a.kayitlar["big|small"]?.fsrs == fsrs && a.kayitlar["big|small"]?.gecmis.count == 2)
        #expect(a.kayitlar["big|small"]?.yandi == "2026-12-31")
        #expect(sira(a, 2) == ["big|small"])
    }

    @Test func yakilanlarinYerineYenisiGelmez() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        for r in try await ikizOrnek.yolListesi().prefix(6) { _ = try await d.okundu(r.id, sonuc: .bos, simdi: gun(0)) }
        var a = try await d.yukle()
        #expect(sira(a, 1).count == 12)
        let ilk = sira(a, 1, sinir: 5)
        #expect(ilk.count == 5)
        _ = try await d.cevap(ilk[2], hatirladi: true, simdi: gun(1))
        a = try await d.cevap(ilk[3], hatirladi: false, simdi: gun(1))
        #expect(Set(sira(a, 1, sinir: 5)) == [ilk[0], ilk[1], ilk[3], ilk[4]])
        // Sorulup hatırlanmayan öne geçer.
        #expect(sira(a, 1, sinir: 5).first == ilk[3])
        #expect(sira(a, 1, sinir: 0).isEmpty)
    }

    // MARK: Kimlik

    @Test func kendiCiftleriTekraraGirer() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        let gruplar = [MetinGrubu(a: ["small"], b: ["big"], ta: "küçük", tb: "büyük"), MetinGrubu(a: ["old"], b: ["new"], ta: "eski", tb: "yeni"),
                       MetinGrubu(a: ["big"], b: ["small"], ta: "büyük", tb: "küçük"), MetinGrubu(a: ["Zyxish"], b: ["xyzish"], ta: "x / y", tb: "y")]
        #expect(try await d.yukle().tekrardaOlmayanlar(gruplar).count == 3)
        let (a, n) = try await d.ekle(gruplar, lvl: nil, simdi: gun(0))
        #expect(n == 3 && a.tekrardaOlmayanlar(gruplar).isEmpty)
        #expect(try await d.ekle(gruplar, lvl: nil, simdi: gun(1)).eklenen == 0)
        #expect(dosya("yol.json") == nil && a.okunanlar.isEmpty)
        #expect(Set(sira(a, 1)) == ["big|small", "old|new", "zyxish|xyzish"])
        // Ortak listede olmayan grup içeriğiyle saklanır; `/` Linux'taki gibi kaçışsız yazılır.
        #expect(dosya("ciftler.json")?.contains(#""cift":{"a":["Zyxish"],"b":["xyzish"],"k":"zyxish|xyzish","lvl":"","ta":"x / y","tb":"y"}"#) == true)
        let ozel = try await defter().yukle().sirasiGelenler(simdi: gun(1), takvim: takvim).first { $0.k == "zyxish|xyzish" }
        #expect(ozel?.ta == "x / y" && ozel?.m == [])
    }

    private func dizin(_ g: [CiftGrubu], _ sozluk: String? = nil) -> CiftDizini {
        CiftDizini(gruplar: g, sozluk: sozluk.map { IsaretSozlugu($0, dil: IngilizceIsaret()) })
    }

    @Test func yalnizEsGrupOrtakKimligiyleSaklanir() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let liste = #"[{"k":"kapot~stuk","a":["stuk","kapot","defect"],"b":[],"ta":"bozuk","tb":"","lvl":"A2","m":[]},{"k":"kapot|heel","a":["kapot"],"b":["heel"],"ta":"kırık","tb":"sağlam","lvl":"A2","m":[]}]"#
        let veri = IkizVerisi(oku: { Data(($0 == "kelimeler.json" ? liste : "").utf8) })
        let d = try defter(veri), g = MetinGrubu(a: ["kapot", "stuk"], b: [], ta: "bozuk", tb: "")
        let (a, n) = try await d.ekle([g], lvl: "A1", simdi: gun(0))
        #expect(n == 1 && sira(a, 1) == ["kapot~stuk"] && a.dizin.kimlik(g) == "kapot~stuk")
        #expect(a.dizin.ortakGrup(g)?.yan == .a)
        #expect(a.dizin.kimlik(MetinGrubu(a: ["kapot"], b: ["heel"], ta: "", tb: "")) == "kapot|heel")
        // Yanlar ters olsa da aynı gruptur; zıtla eş karışmaz.
        #expect(a.dizin.ortakGrup(MetinGrubu(a: ["heel"], b: ["kapot"], ta: "", tb: ""))?.yan == .b)
        #expect(a.dizin.kimlik(MetinGrubu(a: ["kapot", "heel"], b: [], ta: "", tb: "")) == "kapot|")
        #expect(a.dizin.kimlik(MetinGrubu(a: ["stuk"], b: [], ta: "", tb: "")) == "stuk|")
    }

    @Test func bulSozcukCekimVeSozluk() {
        let d = dizin([CiftGrubu(k: "hot|cold", a: ["hot"], b: ["cold"], ta: "sıcak", tb: "soğuk", lvl: "A1", m: ["x"])], ikizSinamaSozlugu)
        #expect(d.bul(" Hot ").map(\.grup.k) == ["hot|cold"] && d.bul("hot")[0].yan == .a)
        #expect(d.bul("colder").map(\.yan) == [.b])
        // Yalnız sözlükteki grup.
        #expect(d.bul("friends") == [YanliGrup(grup: CiftGrubu(k: "friend|enemy", a: ["friend"], b: ["enemy"], ta: "arkadaş", tb: "düşman", lvl: "A1"), yan: .a)])
        #expect(d.bul("give up").count == 1 && d.bul("xylophone").isEmpty)
    }

    // MARK: Dosyalar

    /// Linux'un yazdığı dosyalar ([LÇ] §6.1) okunup yazılınca bayt bayt aynıdır.
    @Test func linuxDosyalariBaytBaytAyni() throws {
        let yol = #"{"okunanlar":[{"cevaplanan":3,"dogru":2,"ikizId":"e57a9bb","tarih":"2026-12-30T12:00:00Z"}],"surum":1}"#
        #expect(String(decoding: try CiftDefteri.kodla(Depo.cozucu().decode(YolDosyasi.self, from: Data(yol.utf8))), as: UTF8.self) == yol)
        let ciftler = #"{"kayitlar":[{"ardisikBasari":0,"cift":{"a":["a/b"],"b":[],"k":"a/b|","lvl":"","n":"","ta":"ç","tb":""},"fsrs":{"siradaki":"2026-12-31T03:00:00Z","sonTekrar":"2026-12-30T12:00:00Z","stabilite":0.212,"zorluk":6.4133},"gecmis":[{"kaynak":"ilkBakis","not":1,"tarih":"2026-12-30T12:00:00Z"}],"kimlik":"big|little","yandi":"2026-12-31"}],"surum":1}"#
        #expect(String(decoding: try CiftDefteri.kodla(Depo.cozucu().decode(CiftDosyasi.self, from: Data(ciftler.utf8))), as: UTF8.self) == ciftler)
    }

    @Test func bozukGirdiAtlanirKopyasiKalir() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let ham = #"{"surum":1,"kayitlar":[{"kimlik":"big|small","fsrs":{"stabilite":-1,"zorluk":5,"sonTekrar":"2026-12-20T10:00:00Z","siradaki":"2026-12-21T03:00:00Z"}},{"kimlik":3}]}"#
        try yaz(ham, "ciftler.json")
        try yaz(#"{"okunanlar":7}"#, "yol.json")
        let a = try await defter().yukle()
        #expect(a.okunanlar.isEmpty && sira(a, 0) == ["big|small"])
        #expect(dosya("ciftler.json") == ham && dosya("yol.json") == nil)
        let yedekler = try adlar().filter { $0.contains(".bozuk-") }
        #expect(yedekler.count == 2 && yedekler[0].hasPrefix("ciftler.json.bozuk-") && yedekler[1].hasPrefix("yol.json.bozuk-"))
        #expect(dosya(yedekler[0]) == ham)
    }

    @Test func yeniSurumeDokunulmaz() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let yeni = #"{"surum":2,"okunanlar":{}}"#
        try yaz(yeni, "yol.json")
        let d = try defter()
        for _ in 0..<2 { await #expect(throws: OgrenmeDefteriHatasi.yeniSurum(2)) { try await d.yukle() } }
        await #expect(throws: OgrenmeDefteriHatasi.yeniSurum(2)) { try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0)) }
        #expect(dosya("yol.json") == yeni && dosya("ciftler.json") == nil)
        #expect(try adlar().count == 2)
    }

    @Test func okunanVarMiHicbirSeyYazmaz() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        #expect(await !d.okunanVarMi())
        for bozuk in ["{", #"{"okunanlar":7}"#, #"{"surum":1,"okunanlar":[]}"#] {
            try yaz(bozuk, "yol.json")
            #expect(await !d.okunanVarMi())
            #expect(dosya("yol.json") == bozuk)
        }
        try FileManager.default.removeItem(at: url("yol.json"))
        _ = try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0))
        let once = try adlar()
        #expect(try await defter().okunanVarMi() && adlar() == once)
    }

    /// Dosyanın yerine boş olmayan bir klasör konunca atomik yazma başarısız olur.
    private func yazilamazYap(_ ad: String) throws {
        try FileManager.default.createDirectory(at: url(ad).appendingPathComponent("x"), withIntermediateDirectories: true)
    }

    @Test func onceCiftlerYazilirYazilamayanBellegeGirmez() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        _ = try await d.yukle()
        try yazilamazYap("yol.json")
        await #expect(throws: DepoHatasi.self) { try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0)) }
        // Çiftler yazıldı ama metin okunmuş sayılmaz: "Okudum" yinelenebilir.
        var a = try await d.yukle()
        #expect(!a.okunduMu("own-a1-1") && a.tekrarOzeti(simdi: gun(0), takvim: takvim).tekrarda == 3)
        #expect(dosya("ciftler.json") != nil)
        try FileManager.default.removeItem(at: url("yol.json"))
        #expect(try await d.okundu("own-a1-1", sonuc: .bos, simdi: gun(0)).okunduMu("own-a1-1"))

        try FileManager.default.removeItem(at: url("ciftler.json"))
        try yazilamazYap("ciftler.json")
        let once = dosya("yol.json")
        await #expect(throws: DepoHatasi.self) { try await d.okundu("own-a1-2", sonuc: .bos, simdi: gun(0)) }
        a = try await d.yukle()
        #expect(!a.okunduMu("own-a1-2") && a.kayitlar.count == 3 && dosya("yol.json") == once)
    }

    @Test func eszamanliIslerBirbiriniEzmez() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter(), idler = try await ikizOrnek.yolListesi().prefix(6).map(\.id)
        _ = try await d.okundu(idler[0], sonuc: .bos, simdi: gun(0))
        try await withThrowingTaskGroup(of: Void.self) { g in
            for id in idler.dropFirst() { g.addTask { _ = try await d.okundu(id, sonuc: .bos, simdi: gun(1)) } }
            g.addTask { _ = try await d.cevap("big|small", hatirladi: true, simdi: gun(1)) }
            try await g.waitForAll()
        }
        let a = try await defter().yukle()
        #expect(Set(a.okunanlar.keys) == Set(idler) && a.kayitlar["big|small"]?.yandi == "2026-12-31")
        let beklenen = try await idler.asyncFlatMap { try await ikizKaydi($0).g.map { a.dizin.kimlik($0) } }
        #expect(Set(a.kayitlar.keys) == Set(beklenen))
    }

    /// Örnekteki her metin okunabilir, her çiftin kartı doludur.
    @Test func herCiftinKartiDolu() async throws {
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try defter()
        for id in try await ikizOrnek.yolListesi().map(\.id) + ikizOrnek.kitaplikListesi().map(\.id) { _ = try await d.okundu(id, sonuc: .bos, simdi: gun(0)) }
        let hepsi = try await d.yukle().sirasiGelenler(simdi: gun(1), takvim: takvim, sinir: .max)
        #expect(Set(k(hepsi)) == Set(try await ikizOrnek.ciftler().map(\.k)))
        for c in hepsi {
            let kart = kartYap(c, gun: "2026-12-31")
            #expect(!kart.on.isEmpty && !kart.arka.isEmpty && !kart.onTr.isEmpty && !kart.arkaTr.isEmpty, "\(c.k)")
            #expect(!kart.arka.components(separatedBy: ", ").contains(kart.on), "\(c.k)")
        }
    }
}

private extension Sequence {
    func asyncFlatMap<T>(_ f: (Element) async throws -> [T]) async rethrows -> [T] {
        var sonuc: [T] = []
        for x in self { sonuc += try await f(x) }
        return sonuc
    }
}
