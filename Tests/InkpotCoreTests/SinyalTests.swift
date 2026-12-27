import Foundation
import Testing
@testable import InkpotCore

private let depoKoku = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

private final class SahteSaat: @unchecked Sendable {
    private let kilit = NSLock()
    private var t: Date
    init(_ t: Date) { self.t = t }
    var simdi: Date {
        get { kilit.withLock { t } }
        set { kilit.withLock { t = newValue } }
    }
}

@Suite struct SinyalTests {
    private let takvim: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }()

    private func an(_ g: Int, _ sa: Int = 12) -> Date {
        takvim.date(from: DateComponents(year: 2026, month: 12, day: g, hour: sa))!
    }

    private static func k(_ lemma: String) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: 1) }

    private func sozcuk(_ a: KelimeAnahtari, _ tur: SozcukTuru = .isim) -> SinyalSozcugu {
        SinyalSozcugu(anahtar: a, tur: tur)
    }

    private func kur(gun: Int = 11) async throws -> (OgrenmeDefteri, SahteSaat, URL) {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let saat = SahteSaat(an(gun))
        let d = OgrenmeDefteri(depo: try Depo(kok: kok), saat: { saat.simdi }, takvim: takvim)
        try await d.yukle(kelimeler: [:])
        return (d, saat, kok)
    }

    private func liste() throws -> SiklikListesi {
        try SiklikListesi.yukle(depoKoku.appendingPathComponent("veri/siklik/en-siklik.txt"))
    }

    // MARK: Defter

    @Test func ilkBakisKayitAcar() async throws {
        let (d, _, _) = try await kur()
        try await d.kartAcildi(Self.k("fiets"), tur: .isim)
        let kayit = try #require(await d.anlik().kayitlar[Self.k("fiets")])
        #expect(kayit.fsrs?.stabilite == 0.212)
        #expect(kayit.durum == .yeni)
        #expect(kayit.gecmis.map(\.kaynak) == [.ilkBakis])
    }

    @Test func sinyalTuruSuzulur() async throws {
        let (d, _, kok) = try await kur()
        let once = try Data(contentsOf: kok.appendingPathComponent("ogrenme.json"))
        for (ad, tur) in [("ayşe", SozcukTuru.ozelAd), ("2026", .sayi), ("de", .islev)] {
            try await d.kartAcildi(Self.k(ad), tur: tur)
            try await d.bakti(Self.k(ad), tur: tur)
            try await d.sayfaGecildi([sozcuk(Self.k(ad), tur)], siklik: nil)
        }
        #expect(await d.anlik().kayitlar.isEmpty)
        #expect(try Data(contentsOf: kok.appendingPathComponent("ogrenme.json")) == once)
    }

    @Test func taramadaBilinenTiklaninaYeni() async throws {
        let (d, _, _) = try await kur()
        let a = Self.k("fiets")
        try await d.degistir { $0.kayitlar[a] = OgrenmeKaydi(anahtar: a, bilinen: .tarama) }
        try await d.kartAcildi(a, tur: .isim)
        let kayit = try #require(await d.anlik().kayitlar[a])
        #expect(kayit.bilinen == nil)
        #expect(kayit.durum == .yeni)
    }

    @Test func baktiZorVeArdisikDuser() async throws {
        let (d, saat, _) = try await kur(gun: 10)
        let a = Self.k("fiets")
        let fsrs = Zamanlayici.ilk(.iyi, simdi: an(10), takvim: takvim)
        try await d.degistir {
            $0.kayitlar[a] = OgrenmeKaydi(
                anahtar: a, fsrs: fsrs, ardisikBasari: 3,
                gecmis: [Tekrar(tarih: an(10), not: .iyi, kaynak: .yuruyus)])
        }
        saat.simdi = an(11)
        try await d.bakti(a, tur: .isim)
        let kayit = try #require(await d.anlik().kayitlar[a])
        #expect(kayit.gecmis.last?.not == .zor)
        #expect(kayit.gecmis.last?.kaynak == .bakti)
        #expect(kayit.ardisikBasari == 1)
        #expect(kayit.durum == .yeni)
    }

    @Test func gundeBirNot() async throws {
        let (d, _, _) = try await kur()
        let a = Self.k("fiets")
        try await d.kartAcildi(a, tur: .isim)
        try await d.bakti(a, tur: .isim)
        try await d.sayfaGecildi([sozcuk(a)], siklik: nil)
        try await d.kartAcildi(a, tur: .isim)
        #expect(await d.anlik().kayitlar[a]?.gecmis.count == 1)
    }

    @Test func gectiSiradakindeIyi() async throws {
        let (d, saat, _) = try await kur(gun: 1)
        let sirada = Self.k("fiets"), uzak = Self.k("boom")
        let ilk = Zamanlayici.ilk(.unuttu, simdi: an(1), takvim: takvim)
        let uzakDurum = FSRSDurumu(stabilite: 30, zorluk: 5, sonTekrar: an(1),
                                   siradaki: takvim.date(byAdding: .day, value: 30, to: an(1))!)
        try await d.degistir {
            $0.kayitlar[sirada] = OgrenmeKaydi(anahtar: sirada, fsrs: ilk, ardisikBasari: 1)
            $0.kayitlar[uzak] = OgrenmeKaydi(anahtar: uzak, fsrs: uzakDurum, ardisikBasari: 1)
        }
        saat.simdi = an(11)
        let uzakOnce = try #require(await d.anlik().kayitlar[uzak])
        try await d.sayfaGecildi([sozcuk(sirada), sozcuk(uzak)], siklik: nil)
        let k = await d.anlik().kayitlar
        #expect(k[sirada]?.gecmis.last?.not == .iyi)
        #expect(k[sirada]?.gecmis.last?.kaynak == .gecti)
        #expect(k[sirada]?.ardisikBasari == 2)
        #expect(k[uzak] == uzakOnce)
    }

    @Test func bakilmadanUcGunBilinen() async throws {
        let (d, saat, _) = try await kur(gun: 8)
        let a = Self.k("boek")
        for (gun, beklenen) in [(8, OgrenmeDurumu?.none), (9, nil), (10, .bilinen)] {
            saat.simdi = an(gun)
            try await d.sayfaGecildi([sozcuk(a)], siklik: nil)
            #expect(await d.anlik().kayitlar[a]?.durum == beklenen)
        }
        #expect(await d.anlik().kayitlar[a]?.bilinen == .okuma)
    }

    @Test func ayniGunTekGunSayilir() async throws {
        let (d, _, _) = try await kur()
        let a = Self.k("boek")
        for _ in 0..<3 { try await d.sayfaGecildi([sozcuk(a)], siklik: nil) }
        #expect(await d.anlik().kayitlar[a]?.gecisGunleri.count == 1)
        #expect(await d.anlik().kayitlar[a]?.durum == nil)
    }

    @Test func taramaBilineneKayitAcilmaz() async throws {
        let (d, _, _) = try await kur()
        let l = try liste()
        #expect(try #require(l.sira("house")) <= 2000)
        try await d.degistir {
            $0.tarama = TaramaSonucu(tarih: an(11), tahmin: 2000, esik: 2000, bilinenler: [], atlandi: false)
        }
        try await d.sayfaGecildi([sozcuk(Self.k("house"))], siklik: l)
        #expect(await d.anlik().kayitlar[Self.k("house")] == nil)
    }

    // MARK: Ziyaret

    private func parcalar(_ n: Int, tur: SozcukTuru = .isim) -> [OkumaParcasi] {
        (0..<n).map { OkumaParcasi(id: $0, metin: "w\($0)", kelimeMi: true, anahtar: Self.k("w\($0)"), tur: tur) }
    }

    @Test func hizliCevirmeSayilmaz() {
        let p = parcalar(220)
        var z = SayfaZiyareti(baslangic: an(11))
        z.gorundu(1)
        #expect(z.gecilenler(p, bitis: an(11).addingTimeInterval(30)) == [])
        #expect(z.gecilenler(p, bitis: an(11).addingTimeInterval(44)).count == 220)
        #expect(z.gecilenler(parcalar(3), bitis: an(11).addingTimeInterval(3)) == [])
        #expect(z.gecilenler(parcalar(3), bitis: an(11).addingTimeInterval(4)).count == 3)
    }

    @Test func gecilenlerSuzgeci() {
        var p: [OkumaParcasi] = []
        func ekle(_ m: String, anahtar: Bool = true, tur: SozcukTuru? = .isim, ayrik: Bool = false) {
            p.append(OkumaParcasi(id: p.count, metin: m, kelimeMi: true,
                                  anahtar: anahtar ? Self.k(m) : nil, ayrikParcacik: ayrik, tur: tur))
        }
        ekle("ayşe", tur: .ozelAd); ekle("2026", tur: .sayi); ekle("de", tur: .islev)
        ekle("op", ayrik: true); ekle("bakilan"); ekle("cozumsuz", anahtar: false, tur: nil)
        ekle("turyok", tur: nil)
        p.append(OkumaParcasi(id: p.count, metin: ".", kelimeMi: false))
        for _ in 0..<10 { ekle("boek") }
        ekle("fiets")
        var z = SayfaZiyareti(baslangic: an(11))
        z.gorundu(1)
        z.bakildi(Self.k("bakilan"))
        let s = z.gecilenler(p, bitis: an(11).addingTimeInterval(60))
        #expect(s.map(\.anahtar) == [Self.k("boek"), Self.k("fiets")])
    }

    /// Cümle cümle gösteren düzen (Sahne), boyları farklı cümlelerle: yalnız gösterilen cümlelerin sözcükleri geçer.
    @Test func gosterilenCumleler() {
        let sayfa = "It rains. On Monday morning she rides her old bicycle to the big school. The teacher writes long words on the board. Everybody goes home."
        let b = belirtecle(sayfa)
        let p = b.enumerated().map { i, x in
            OkumaParcasi(id: i, metin: x.metin, kelimeMi: x.kelimeMi, anahtar: x.kelimeMi ? Self.k("\(i)") : nil, tur: .isim)
        }
        let c = sahneCumleleri(belirtecler: b)
        #expect(c.count == 4)
        func sozcukler(_ s: [SahneCumlesi]) -> [KelimeAnahtari] {
            s.flatMap { $0.aralik.filter { b[$0].kelimeMi }.map { Self.k("\($0)") } }
        }
        // Yalnız kısa ilk cümle: iki sözcük, sayfanın dörtte biri değil.
        var z = SayfaZiyareti(baslangic: an(11))
        z.gosterildi(c[0].aralik)
        #expect(z.gecilenler(p, bitis: an(11).addingTimeInterval(60)).map(\.anahtar) == sozcukler([c[0]]))
        // Geri gelinen sayfa son cümleden açılır: öncekiler görülmüş sayılmaz.
        var geri = SayfaZiyareti(baslangic: an(11))
        geri.gosterildi(c[3].aralik)
        #expect(geri.gecilenler(p, bitis: an(11).addingTimeInterval(60)).map(\.anahtar) == sozcukler([c[3]]))
        geri.gosterildi(c[1].aralik)
        #expect(geri.gecilenler(p, bitis: an(11).addingTimeInterval(60)).map(\.anahtar) == sozcukler([c[1], c[3]]))
        // "Bütün sayfa" kaydırılınca oranla birleşir.
        geri.gorundu(1)
        #expect(geri.gecilenler(p, bitis: an(11).addingTimeInterval(60)).count == p.filter(\.kelimeMi).count)
    }

    /// "Bütün sayfa" sonraki bir cümleden açılır: üstte kalan sözcükler geçmez, görünenler eksiksiz ve bir kez geçer.
    @Test func ortadanAcilanSayfa() {
        // Satırda 1 sözcük, 100 pt arayla; ilk iki belirteç gizli başlık (yeri yok).
        let p = parcalar(40)
        let yerler = Dictionary(uniqueKeysWithValues: (2..<40).map {
            ($0, CGRect(x: 0, y: CGFloat($0 - 2) * 100, width: 50, height: 40))
        })
        var g = GorunenSozcukler(donus: 0.5)
        var z = SayfaZiyareti(baslangic: an(11))
        func gecen() -> [KelimeAnahtari] { z.gecilenler(p, bitis: an(11).addingTimeInterval(60)).map(\.anahtar) }
        func adim(_ konum: Double, solma: Double = 0) {
            g.kaydirildi(konum: konum, icerik: 3800, kap: 600, solma: solma)
            z.gosterildi(g.belirtecler)
        }
        g.yerler = yerler
        g.hazir = true
        // İlk ölçüm tepeyi bildirir: okurun yerine kaydırılana dek sayılmaz.
        adim(0)
        #expect(gecen().isEmpty)
        adim(1900)
        #expect(gecen() == (21..<27).map { Self.k("w\($0)") })
        // Önce sahnede gösterilen cümleyle birleşir, yinelenmez.
        z.gosterildi(20...22)
        #expect(gecen() == (20..<27).map { Self.k("w\($0)") })
        // Kaydırdıkça eklenir; altta solan satır sayılmaz.
        adim(2000, solma: 100)
        #expect(gecen() == (20..<27).map { Self.k("w\($0)") })
        adim(2000)
        #expect(gecen() == (20..<28).map { Self.k("w\($0)") })
        // Okur kendisi tepeye çıkınca ilk sözcükler ve gizli başlık da görülür; aradakiler hâlâ görülmemiştir.
        adim(0)
        #expect(gecen() == (Array(0..<8) + Array(20..<28)).map { Self.k("w\($0)") })
        // Yazı gizliyken ya da sürüm geçişinde hiçbir şey görülmez.
        g.hazir = false
        adim(1000)
        #expect(gecen().count == 16)
        #expect(z.gorunurOran == 0)
    }

    /// Tepeden açılan ya da kaydırmasız sayfa bütünüyle sayılır; bozuk ölçü bir şey değiştirmez.
    @Test func sigandaHepsiGorunur() {
        for donus in [0, 0.6, .nan] {
            var g = GorunenSozcukler(donus: donus)
            g.yerler = [0: CGRect(x: 0, y: 10, width: 10, height: 20), 1: CGRect(x: 0, y: 200, width: 10, height: 20)]
            #expect(g.belirtecler.isEmpty)
            g.hazir = true
            g.kaydirildi(konum: 0, icerik: 0, kap: 500)
            g.kaydirildi(konum: .nan, icerik: 300, kap: 500)
            #expect(g.belirtecler.isEmpty)
            g.kaydirildi(konum: 0, icerik: 300, kap: 500, solma: 32)
            #expect(g.belirtecler == [0, 1])
        }
    }

    @Test func gorunurOranYariyi() {
        let p = parcalar(10)
        var z = SayfaZiyareti(baslangic: an(11))
        z.gorundu(0.5)
        #expect(z.gecilenler(p, bitis: an(11).addingTimeInterval(60)).map(\.anahtar) == (0..<5).map { Self.k("w\($0)") })
        z.gorundu(0.3)
        #expect(z.gorunurOran == 0.5)
        #expect(z.gecilenler(p, bitis: an(11).addingTimeInterval(60)).count == 5)
    }
}
