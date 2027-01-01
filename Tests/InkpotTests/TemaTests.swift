#if os(macOS)
import CoreGraphics
import Foundation
import SwiftUI
import Testing
import InkpotCore
@testable import Inkpot

@Suite struct TemaDeposuTests {
    /// Her test kendi ayar alanında: gerçek ayarlara dokunulmaz.
    private func alan() throws -> (d: UserDefaults, ad: String) {
        let ad = "inkpot-tema-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: ad)), ad)
    }

    @Test func kayitYokkenAksam() throws {
        let (d, ad) = try alan()
        defer { d.removePersistentDomain(forName: ad) }
        #expect(TemaDeposu(d).secili == .aksam)
        #expect(d.object(forKey: Ayarlar.temaAnahtari) == nil)
    }

    @Test func bilinmeyenKayitAksam() throws {
        let (d, ad) = try alan()
        defer { d.removePersistentDomain(forName: ad) }
        d.set("mermer", forKey: Ayarlar.temaAnahtari)
        #expect(TemaDeposu(d).secili == .aksam)
        d.set(42, forKey: Ayarlar.temaAnahtari)
        #expect(TemaDeposu(d).secili == .aksam)
    }

    @Test @MainActor func secimSaklanir() throws {
        let (d, ad) = try alan()
        defer { d.removePersistentDomain(forName: ad) }
        let depo = TemaDeposu(d)
        for t in TemaKimligi.allCases {
            depo.sec(t)
            #expect(depo.secili == t)
            #expect(d.string(forKey: "tema") == t.rawValue)
            #expect(TemaDeposu(d).secili == t)
        }
    }

    @Test @MainActor func geriYuklemedenSonraYenilenir() throws {
        let (d, ad) = try alan()
        defer { d.removePersistentDomain(forName: ad) }
        let depo = TemaDeposu(d)
        depo.sec(.sahne)
        Ayarlar.uygula(YedekAyarlari(tema: .afis), d)
        #expect(depo.secili == .sahne)
        depo.yenile()
        #expect(depo.secili == .afis)
        #expect(Ayarlar.yedekAyarlari(d).tema == .afis)
        // Yedekte tema yoksa varsayılana döner.
        Ayarlar.uygula(YedekAyarlari(), d)
        depo.yenile()
        #expect(depo.secili == .aksam)
        #expect(Ayarlar.yedekAyarlari(d).tema == nil)
    }

    /// Ekran görüntüsü ve örnek kitaplık: ne `--tema` ne de sonraki seçimler ayara yazılır.
    @Test @MainActor func geciciTemaSaklanmaz() throws {
        let (d, ad) = try alan()
        defer { d.removePersistentDomain(forName: ad) }
        let depo = TemaDeposu(d)
        depo.gecici(.pul)
        #expect(depo.secili == .pul)
        depo.sec(.kitap)
        #expect(depo.secili == .kitap)
        #expect(d.object(forKey: "tema") == nil)
    }

    @Test func okTuslariylaKomsuTema() {
        // Akşam Pul / Açık kitap Afiş / Sahne
        #expect(temaKomsusu(.aksam, yon: .sag, sutun: 2) == .pul)
        #expect(temaKomsusu(.aksam, yon: .asagi, sutun: 2) == .kitap)
        #expect(temaKomsusu(.kitap, yon: .asagi, sutun: 2) == .sahne)
        #expect(temaKomsusu(.afis, yon: .yukari, sutun: 2) == .pul)
        #expect(temaKomsusu(.aksam, yon: .sol, sutun: 2) == nil)
        #expect(temaKomsusu(.sahne, yon: .sag, sutun: 2) == nil)
        #expect(temaKomsusu(.afis, yon: .asagi, sutun: 2) == nil)
    }
}

@Suite struct PencereMantigiTests {
    @Test func genisPenceredeKartYanda() {
        #expect(kartKipi(pencereGenisligi: 1080) == .yanda)
        #expect(kartKipi(pencereGenisligi: 1440) == .yanda)
        #expect(kartKipi(pencereGenisligi: 1079.5) == .kipsel)
        #expect(kartKipi(pencereGenisligi: 900) == .kipsel)
        // Henüz ölçülmedi.
        #expect(kartKipi(pencereGenisligi: 0) == .kipsel)
        #expect(kartKipi(pencereGenisligi: .infinity) == .kipsel)
    }

    @Test func katmanYeriVarsaAltaAcilir() {
        // Üstteki çubuk: altta bol yer.
        #expect(katmanAltaAcilir(capaUst: 20, capaAlt: 60, alan: 800, katman: 300, aralik: 10, pay: 12))
        // Alttaki çubuk: altta yer yok, üstte var.
        #expect(!katmanAltaAcilir(capaUst: 740, capaAlt: 780, alan: 800, katman: 300, aralik: 10, pay: 12))
        // Hiçbir yana sığmıyor: geniş yan.
        #expect(katmanAltaAcilir(capaUst: 100, capaAlt: 140, alan: 400, katman: 900, aralik: 10, pay: 12))
        #expect(!katmanAltaAcilir(capaUst: 260, capaAlt: 300, alan: 400, katman: 900, aralik: 10, pay: 12))
    }
}

@Suite struct TemaBayraklariTests {
    @Test func temaVePencereOkunur() {
        let b = Baslatma(argumanlar: ["Inkpot", "--ornek", "--ekran", "oku", "--cikti", "/tmp/a.png",
                                      "--tema", "kitap", "--pencere", "1440x900"])
        #expect(b.tema == .kitap)
        #expect(b.pencere == CGSize(width: 1440, height: 900))
        #expect(b.buyukPencere == CGSize(width: 1440, height: 900))
    }

    @Test func gecersizDegerlerYokSayilir() {
        let b = Baslatma(argumanlar: ["Inkpot", "--tema", "mermer", "--pencere", "genis", "--ornek"])
        #expect(b.tema == nil)
        #expect(b.pencere == nil)
        #expect(b.ornek)
        #expect(Baslatma.boyut("100x900") == nil)
        #expect(Baslatma.boyut("900") == nil)
        #expect(Baslatma.boyut("900X600") == CGSize(width: 900, height: 600))
    }

    @Test func buyukPencereYalnizEkranModunda() {
        #expect(Baslatma(argumanlar: ["Inkpot", "--pencere", "1440x900"]).buyukPencere == nil)
        #expect(Baslatma(argumanlar: ["Inkpot", "--ekran", "ayarlar", "--cikti", "/tmp/a.png",
                                      "--pencere", "1440x900"]).buyukPencere == nil)
        #expect(Baslatma(argumanlar: ["Inkpot", "--ekran", "kart-uzun", "--cikti", "/tmp/a.png"]).buyukPencere
            == CGSize(width: 1280, height: 900))
        #expect(Baslatma(argumanlar: ["Inkpot", "--ekran", "kart", "--cikti", "/tmp/a.png"]).buyukPencere == nil)
    }

    @Test @MainActor func gorunumSekmesi() {
        let b = Baslatma(argumanlar: ["Inkpot", "--ekran", "ayarlar", "--cikti", "/tmp/a.png", "--ayar-bolumu", "gorunum"])
        #expect(b.ayarSekmesi == .gorunum)
        #expect(AyarlarGorunumu.sekmeler == AyarBolumu.allCases)
    }
}

@Suite struct KartKonumuTests {
    /// Uygulama durumu geçici klasörde, ekran modunda (ağ, ayar ve anahtar yok).
    @MainActor private func durum() throws -> (UygulamaDurumu, URL) {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-kart-\(UUID().uuidString)")
        return (try UygulamaDurumu(kok: kok, ekranModu: true), kok)
    }

    /// Yandaki kart okuyucuyu kapatmaz; kipsel kart kapatır.
    @Test @MainActor func yandakiKartKipselDegil() throws {
        let (d, kok) = try durum()
        defer { try? FileManager.default.removeItem(at: kok) }
        #expect(!d.kartKipselAcik)
        d.acikKart = KelimeAnahtari(lemma: "bicycle", anlamNo: 0)
        #expect(d.kartKipselAcik)
        d.kartYanda = true
        #expect(!d.kartKipselAcik)
        d.kartYanda = false
        #expect(d.kartKipselAcik)
    }

    /// Oku kapanınca kart da kapanır; aynı metin yeniden kurulursa (tema değişti) kart kalır.
    @Test @MainActor func okudanCikincaKartKapanir() throws {
        let (d, kok) = try durum()
        defer { try? FileManager.default.removeItem(at: kok) }
        let metin = UUID()
        d.bolum = .oku(metin)
        d.kartYanda = true
        d.acikKart = KelimeAnahtari(lemma: "bicycle", anlamNo: 0)
        d.okudanCikildi(metin)
        #expect(d.acikKart != nil)
        #expect(d.kartYanda)
        d.bolum = .kitaplik
        d.okudanCikildi(metin)
        #expect(d.acikKart == nil)
        #expect(!d.kartYanda)
    }
}

@Suite struct KabukBolumleriTests {
    /// Beş bölüm, sabit sırada. Yol gecedir ama kasaba değildir: kasabanın toplamı orada söylenmez.
    @Test @MainActor func yolGeceAmaKasabaDegil() throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-kabuk-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try UygulamaDurumu(kok: kok, ekranModu: true)
        func baglam(_ b: Bolum) -> DuzenBaglami {
            d.bolum = b
            return DuzenBaglami(durum: d, pencere: CGSize(width: 1440, height: 900), hareketiAzalt: true)
        }
        #expect(baglam(.kitaplik).satirlar.map(\.ad) == ["Oku", "Yol", "Kasaba", "Hikâye", "Kitaplık"])
        #expect(baglam(.kitaplik).satirlar.map(\.id) == DuzenBaglami.Oge.allCases)
        #expect(!baglam(.kitaplik).gece && !baglam(.hikaye).gece)
        #expect(baglam(.yol).gece && !baglam(.yol).kasabada)
        #expect(baglam(.kasaba).gece && baglam(.kasaba).kasabada)
        #expect(baglam(.yuruyus).gece && baglam(.yuruyus).kasabada)
        #expect(baglam(.yol).satirlar.filter(\.secili).map(\.id) == [.yol])
        // Yürüyüş kasabada geçer.
        #expect(baglam(.yuruyus).satirlar.filter(\.secili).map(\.id) == [.kasaba])
        baglam(.kitaplik).satir(.yol).ac()
        #expect(d.bolum == .yol)
    }

    /// Kabuk, Oku'nun dar penceredeki kartında ve Yol'un katmanında kapanır; yandaki kartta ve ayrıntı başka bölümdeyken açıktır.
    @Test @MainActor func kipselKatmandaKabukKapali() throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-katman-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try UygulamaDurumu(kok: kok, ekranModu: true)
        func baglam(_ b: Bolum, en: CGFloat, cift: Bool = false) -> DuzenBaglami {
            d.bolum = b
            return DuzenBaglami(durum: d, pencere: CGSize(width: en, height: 900), hareketiAzalt: true, ciftAcik: cift)
        }
        #expect(!baglam(.yol, en: 1440).kipselKatman)
        #expect(baglam(.yol, en: 1440, cift: true).kipselKatman && !baglam(.yol, en: 1440, cift: true).kipselKart)
        #expect(!baglam(.kasaba, en: 1440, cift: true).kipselKatman)
        d.acikKart = KelimeAnahtari(lemma: "big", anlamNo: 1)
        #expect(baglam(.yol, en: 1440).kipselKatman)
        #expect(baglam(.oku(UUID()), en: 900).kipselKart && baglam(.oku(UUID()), en: 900).kipselKatman)
        #expect(!baglam(.oku(UUID()), en: 1440).kipselKatman)
    }

    /// Yol'da kaldığın lamba hiçbir temada ve pencerede kartının ya da listenin altında kalmaz.
    @Test(arguments: TemaKimligi.allCases, [CGSize(width: 900, height: 600), CGSize(width: 900, height: 666), CGSize(width: 999, height: 700),
                                            CGSize(width: 1000, height: 700), CGSize(width: 1440, height: 900), CGSize(width: 1920, height: 1080)])
    @MainActor func kalinanLambaGorunur(tema: TemaKimligi, pencere: CGSize) throws {
        let pay = switch tema {
        case .aksam: AksamDuzen<EmptyView>.gecePayi(pencere)
        case .pul: PulDuzen<EmptyView>.gecePayi(pencere)
        case .kitap: KitapDuzen<EmptyView>.gecePayi(pencere)
        case .afis: AfisDuzen<EmptyView>.gecePayi(pencere)
        case .sahne: SahneDuzen<EmptyView>.gecePayi(pencere)
        }
        // Bölüm kabuğun solundan başlar.
        let y = YolYerlesimi(CGSize(width: pencere.width - pay.solu, height: pencere.height), pay, tema)
        let l = try #require(y.cerceve.bakis.lamba(ondekiYol))
        #expect(l.x - 46 * l.k >= Double(pay.solu + y.kartSolu + y.kartEni))
        #expect(l.x + 46 * l.k <= y.cerceve.sahneEni)
        if pencere.width >= 1440 { #expect(y.cerceve.kay == 0) }
    }

    /// Rozet bu akşamın kelimeleriyle çiftlerinin toplamıdır.
    @Test @MainActor func rozetCiftleriDeSayar() throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-rozet-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = try UygulamaDurumu(kok: kok, ekranModu: true)
        #expect(DuzenBaglami(durum: d, pencere: .zero, hareketiAzalt: true).satir(.kasaba).rozet == nil)
        d.aksamCiftleri = [CiftGrubu(k: "big|small", a: ["big"], b: ["small"], ta: "büyük", tb: "küçük", lvl: "A1")]
        let kasaba = DuzenBaglami(durum: d, pencere: .zero, hareketiAzalt: true).satir(.kasaba)
        #expect(kasaba.rozet == 1)
        #expect(kasaba.erisim == "Kasaba, bu akşam 1 lamba sönük")
    }

    /// Hazır kitaplık ve Bağlantılar sekmesi süzgeci değişince kendi listesinin başına döner, öbürününki kalır.
    @Test @MainActor func suzgecKaymayiSifirlar() {
        let k = KitaplikOturumu()
        #expect(k.sekme == .metinlerin)
        (k.hazirKayma, k.baglantiKayma) = (300, 200)
        k.hazir.sorgu = "house"
        #expect(k.hazirKayma == 0 && k.baglantiKayma == 200)
        k.baglantiSeviye = "A1"
        #expect(k.baglantiKayma == 0)
    }
}

/// Okurken tema değişince görünüm yeniden kurulur ama sayfanın modeli, ziyareti ve yeri kabuğun dışında sürer.
@Suite struct BolumOturumuTests {
    @MainActor private func durum() throws -> (UygulamaDurumu, URL) {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent("inkpot-oturum-\(UUID().uuidString)")
        return (try UygulamaDurumu(kok: kok, ekranModu: true), kok)
    }

    private func metin() -> Metin {
        Metin(baslik: "Rain", kaynak: .yapistirma, sayfalar: ["Rain\n\nIt rains.", "It stops."])
    }

    @Test @MainActor func ayniSayfaninModeliKalir() throws {
        let (d, kok) = try durum()
        defer { try? FileManager.default.removeItem(at: kok) }
        let oturum = BolumOturumu()
        let a = metin(), b = metin()
        let ilk = oturum.model(a, sayfa: 0, durum: d)
        ilk.yer = 0.4
        #expect(oturum.model(a, sayfa: 0, durum: d) === ilk)
        // Metinden metne geçerken solan görünüm kendi modelini çizer.
        let oteki = oturum.model(b, sayfa: 0, durum: d)
        #expect(oturum.model(a, sayfa: 0, durum: d) === ilk)
        #expect(oturum.model(b, sayfa: 0, durum: d) === oteki)
        // Sayfa değişince yeni model, tepeden.
        let sonraki = oturum.model(a, sayfa: 1, durum: d)
        #expect(sonraki !== ilk)
        #expect(sonraki.yer == 0)
        #expect(oturum.model(b, sayfa: 0, durum: d) === oteki)
    }

    @Test @MainActor func bitenZiyaretOraniTasimaz() throws {
        let z = ZiyaretKaydi()
        z.goruldu(0.3)
        z.basla()
        z.goruldu(0.8)
        #expect(z.bitir()?.gorunurOran == 0.8)
        #expect(z.bitir() == nil)
        z.basla()
        #expect(z.bitir()?.gorunurOran == 0)
    }

    /// Sahne'nin cümlesi: ziyaretten önce gelen de sayılır, yeni ziyarete (Asıl ↔ Kolay) ve sonrakine taşınmaz.
    @Test @MainActor func gosterilenCumleTasinmaz() throws {
        let z = ZiyaretKaydi()
        z.goruldu(belirtecler: 0...2)
        z.basla()
        z.goruldu(belirtecler: 5...6)
        #expect(z.bitir()?.gosterilenler == [0, 1, 2, 5, 6])
        z.basla()
        z.goruldu(belirtecler: 0...2)
        z.yenidenBasla()
        #expect(z.bitir()?.gosterilenler == [])
    }

    /// Kaydıran temadan Sahne'ye geçince onun ölçüsü yeni ziyarette (Asıl ↔ Kolay) sayfanın başını görülmüş yapmaz.
    @Test @MainActor func birakilanOlcuTasinmaz() async throws {
        let z = ZiyaretKaydi()
        z.basla()
        z.kapDegisti(300)
        z.icerikDegisti(600)
        z.olculeriBirak()
        z.yenidenBasla()
        try await Task.sleep(for: .milliseconds(50))
        #expect(z.bitir()?.gorunurOran == 0)
    }
}

@Suite struct TemaYerlesimTests {
    /// Afiş duvarındaki başlık sözcük yitirmeden bölünür, son satırda tek sözcük kalmaz; sığmayan başlık olduğu gibi
    /// kalır. Sınamada paketteki yazı tipi olmayabilir: tam satırlar gerçek enlerle `baslikSatirlariTaslaktaki`de.
    @Test @MainActor func afisBasligiDengeli() {
        let y = afisKutuIci(boyut: CGSize(width: 394, height: 560))
        let baslik = "New bridge makes the way to school safer"
        let b = AfisYazi.baslik(baslik, punto: y.baslikPuntosu, genislik: y.baslik.width, satir: y.baslikSatiri)
        let satirlar = b.metin.split(separator: "\n")
        #expect(satirlar.count == 3 && satirlar.joined(separator: " ") == baslik)
        #expect(satirlar.last?.contains(" ") == true)
        #expect(b.punto == y.baslikPuntosu)
        let uzun = String(repeating: "Extraordinary circumstances ", count: 8)
        #expect(AfisYazi.baslik(uzun, punto: 33, genislik: 348, satir: 3).metin == uzun)
    }

    @Test func artikelSeseGore() {
        #expect(KartMantigi.artikel(lemma: "bicycle", halka: .sayilabilir, okunus: "/ˈbaɪsɪkl/") == "a")
        #expect(KartMantigi.artikel(lemma: "apple", halka: .sayilabilir, okunus: nil) == "an")
        #expect(KartMantigi.artikel(lemma: "hour", halka: .sayilabilir, okunus: "/ˈaʊə/") == "an")
        #expect(KartMantigi.artikel(lemma: "university", halka: .sayilabilir, okunus: "/ˌjuːnɪˈvɜːsəti/") == "a")
        #expect(KartMantigi.artikel(lemma: "bread", halka: .sayilamaz, okunus: nil) == "some")
        #expect(KartMantigi.artikel(lemma: "coffee", halka: .ikili, okunus: nil) == nil)
        #expect(KartMantigi.artikel(lemma: "go", halka: .duzensiz, okunus: nil) == nil)
    }

    /// Ortalanan metin (Sahne): her satır kendi genişliğine göre kayar; taşan satır sola yaslı kalır.
    @Test func satirlarOrtalanir() {
        let y = akisYerlestir(genislikler: [100, 10, 100, 10, 60], turler: [.sozcuk, .bosluk, .sozcuk, .bosluk, .sozcuk],
                              enGenis: 220, satirYuksekligi: 50, paragrafAraligi: 0)
        #expect(y.satirUstleri.count == 2)
        #expect(y.satirGenislikleri == [210, 60])
        #expect(y.ortaKayma(satir: 0, alan: 220) == 5)
        #expect(y.ortaKayma(satir: 1, alan: 220) == 80)
        #expect(y.ortaKayma(satir: 0, alan: 100) == 0)
        #expect(y.ortaKayma(satir: 7, alan: 220) == 0)
    }

    /// Yüksek kutulu yazılarda ve çerçeveli resimlerde satır, en büyük resim üst satırın harflerine değmeyecek kadar
    /// açılır; satır verilmişse ona uyulur.
    @Test func satirResmeYerAcar() {
        #expect(OkumaOlculeri(yazi: 23).satirYuksekligi == 74)
        let yuksek = OkumaOlculeri(yazi: 23, kutu: 34, cerceve: 3)
        #expect(yuksek.satirYuksekligi == 86)
        #expect(yuksek.ustSatiraPay(resim: 44 + 6) >= 2)
        #expect(OkumaOlculeri(yazi: 25, satir: 44, cerceve: 3).satirYuksekligi == 44)
    }

    /// Beş temanın her birinin kabuğu gece sahnesine yer bırakır.
    @Test @MainActor func gecePayiPencereyiAsmaz() {
        for b in [CGSize(width: 900, height: 600), CGSize(width: 1440, height: 900)] {
            for p in [AksamDuzen<EmptyView>.gecePayi(b), PulDuzen<EmptyView>.gecePayi(b), KitapDuzen<EmptyView>.gecePayi(b),
                      AfisDuzen<EmptyView>.gecePayi(b), SahneDuzen<EmptyView>.gecePayi(b)] {
                #expect(p.solu >= 0 && p.solu <= 320)
                #expect(p.ust >= 0 && p.alt >= 0 && p.ust + p.alt <= 240)
                // Hilal Kasaba'nın çiplerine değmez.
                let cipler = (p.ust + 22 + p.cip)...(p.ust + 62 + p.cip)
                #expect(p.ayOrtasi + 18 < cipler.lowerBound || p.ayOrtasi - 18 > cipler.upperBound)
                #expect(p.ayOrtasi <= 180)
            }
        }
    }
}
#endif
