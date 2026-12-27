#if os(macOS)
import Foundation
import Observation
import Testing
import InkpotCore
@testable import Inkpot

/// Konuşmaları kaydeden, geri çağrıları testin elle verdiği motor.
@MainActor
private final class KayitMotoru: KonusmaMotoru {
    struct Konusma: Equatable {
        let metin: String
        let oturum: UInt64
        let sesKimligi: String?
        let dil: String
        let hiz: Float
    }

    var sesler: [SesBilgisi]
    var aralikGeldi: ((UInt64, Int, Int) -> Void)?
    var bitti: ((UInt64) -> Void)?
    private(set) var konusmalar: [Konusma] = []
    private(set) var durdurmalar = 0

    init(sesler: [SesBilgisi]) { self.sesler = sesler }

    func konus(_ metin: String, oturum: UInt64, sesKimligi: String?, dil: String, hiz: Float) {
        konusmalar.append(Konusma(metin: metin, oturum: oturum, sesKimligi: sesKimligi, dil: dil, hiz: hiz))
    }

    func durdur() { durdurmalar += 1 }

    /// Son konuşmada `sozcuk`'ün aralığını bildirir.
    func oku(_ sozcuk: String, oturum: UInt64? = nil) {
        guard let k = oturum.flatMap({ o in konusmalar.last { $0.oturum == o } }) ?? konusmalar.last,
              let r = k.metin.range(of: sozcuk) else { return }
        let ns = NSRange(r, in: k.metin)
        aralikGeldi?(k.oturum, ns.location, ns.length)
    }
}

@MainActor
@Suite struct SeslendiriciTests {
    private let basit = SesBilgisi(id: "en.basit", ad: "Daniel", dil: "en-GB", kalite: .varsayilan)
    private let premium = SesBilgisi(id: "en.premium", ad: "Serena", dil: "en-GB", kalite: .premium)
    private let ingilizce = SesBilgisi(id: "nl", ad: "Xander", dil: "nl-NL", kalite: .premium)

    private func gecici() -> UserDefaults {
        let ad = "inkpot-ses-test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: ad)!
        d.removePersistentDomain(forName: ad)
        return d
    }

    private func kur(_ sesler: [SesBilgisi], kalici: Bool = false, ayarlar: UserDefaults? = nil)
        -> (Seslendirici, KayitMotoru) {
        let m = KayitMotoru(sesler: sesler)
        return (Seslendirici(motor: m, kalici: kalici, ayarlar: ayarlar ?? gecici()), m)
    }

    private let sayfa = belirtecle("Een natte maandag\n\nHet regent hard, maar haar gele regenjas houdt haar droog.")

    private func sira(_ sozcuk: String) -> Int { sayfa.firstIndex { $0.metin == sozcuk }! }

    /// İngilizce ses yokken konuşulmaz, rehber döner, düğme "Dinle" kalır.
    @Test func sesYoksaRehber() {
        let (s, m) = kur([ingilizce])
        #expect(s.sayfayiOku(sayfa, baslangic: 0) == .sesYok)
        #expect(s.kelimeyiOku("the bicycle") == .sesYok)
        #expect(m.konusmalar.isEmpty)
        #expect(s.dinleme.durum == .durgun)
        #expect(!s.kelimeOkunuyor)
    }

    /// Basit ses varken okuma başlar; rehber (`dahaIyisiVar`) yalnız Ayarlar'da görünür.
    @Test func basitSesleOkumaBaslar() {
        let (s, m) = kur([basit])
        #expect(s.rehber == .dahaIyisiVar)
        #expect(s.sayfayiOku(sayfa, baslangic: 0) == nil)
        #expect(m.konusmalar.count == 1)
        #expect(s.dinleme.durum == .okunuyor)
    }

    /// Okuma gövde başından, seçili ses ve hızla; vurgu doğru belirteçte.
    @Test func seciliSesVeHizla() {
        let (s, m) = kur([basit, premium, ingilizce])
        let bas = govdeBaslangici(belirtecler: sayfa, baslik: "Een natte maandag")
        s.sayfayiOku(sayfa, baslangic: bas)
        #expect(m.konusmalar.first?.metin.hasPrefix("Het regent") == true)
        #expect(m.konusmalar.first?.sesKimligi == "en.premium")
        #expect(m.konusmalar.first?.hiz == KonusmaHizi.yavas.oran)
        m.oku("regenjas")
        #expect(s.dinleme.okunan == sira("regenjas"))
        s.sesTercihi = "en.basit"
        s.hiz = .normal
        s.durdur()
        s.sayfayiOku(sayfa, baslangic: bas)
        #expect(m.konusmalar.last?.sesKimligi == "en.basit")
        #expect(m.konusmalar.last?.hiz == 0.5)
    }

    /// Okunan sözcük değişince yalnız `okunan`ı izleyen uyanır; düğmenin baktığı durum kıpırdamaz.
    @Test func okunanSozcukDurumuUyandirmaz() {
        final class Sayac: @unchecked Sendable { var n = 0 }
        let (s, m) = kur([basit])
        s.sayfayiOku(sayfa, baslangic: 0)
        #expect(s.dinlemeDurumu == .okunuyor)
        let durum = Sayac(), sozcuk = Sayac()
        withObservationTracking { _ = s.dinlemeDurumu } onChange: { durum.n += 1 }
        withObservationTracking { _ = s.okunan } onChange: { sozcuk.n += 1 }
        m.oku("regenjas")
        #expect(s.okunan == sira("regenjas") && s.okunan == s.dinleme.okunan)
        #expect(durum.n == 0 && sozcuk.n == 1)
        s.duraklat()
        #expect(s.dinlemeDurumu == .duraklatildi && durum.n == 1)
        s.durdur()
        #expect(s.okunan == nil && s.dinlemeDurumu == .durgun)
    }

    /// Başlıktan ibaret sayfa (gövde başı = belirteç sayısı): sessizce hiçbir şey olmaz.
    @Test func bosGovdeSakin() {
        let (s, m) = kur([premium])
        let yalniz = belirtecle("Een natte maandag")
        #expect(s.sayfayiOku(yalniz, baslangic: yalniz.count) == nil)
        #expect(s.sayfayiOku(belirtecle("…!?"), baslangic: 0) == nil)
        #expect(m.konusmalar.isEmpty)
        #expect(s.dinleme.durum == .durgun)
    }

    /// Kartın sesi sayfa okumasını duraklatır; kendi geri çağrıları vurguyu oynatmaz; bitince okuma
    /// duraklatılmış kalır ve "Devam et" kalınan sözcükten sürer (R3-30).
    @Test func kartSesiSayfayiDuraklatir() {
        let (s, m) = kur([premium])
        s.sayfayiOku(sayfa, baslangic: sira("Het"))
        m.oku("gele")
        let sayfaOturumu = m.konusmalar[0].oturum
        #expect(s.kelimeyiOku("de regenjas") == nil)
        #expect(s.dinleme.durum == .duraklatildi)
        #expect(s.kelimeOkunuyor)
        #expect(m.durdurmalar == 1)
        let kelimeOturumu = m.konusmalar[1].oturum
        #expect(kelimeOturumu != sayfaOturumu)
        // Kelime oturumunun aralığı ve eski sayfa oturumunun geç gelen aralığı vurguyu değiştirmez.
        m.oku("regenjas", oturum: kelimeOturumu)
        m.aralikGeldi?(sayfaOturumu, 0, 3)
        #expect(s.dinleme.okunan == sira("gele"))
        m.bitti?(kelimeOturumu)
        #expect(!s.kelimeOkunuyor)
        #expect(s.dinleme.durum == .duraklatildi)
        s.devam(sayfa)
        #expect(s.dinleme.durum == .okunuyor)
        #expect(m.konusmalar.last?.metin.hasPrefix("gele regenjas") == true)
    }

    /// Eski oturumun bitişi yeni okumayı bitirmez; güncelin bitişi düğmeyi "Dinle"ye döndürür.
    @Test func eskiOturumBitisiYokSayilir() {
        let (s, m) = kur([premium])
        s.sayfayiOku(sayfa, baslangic: 0)
        let eski = m.konusmalar[0].oturum
        s.duraklat()
        s.devam(sayfa)
        m.bitti?(eski)
        #expect(s.dinleme.durum == .okunuyor)
        m.bitti?(m.konusmalar.last!.oturum)
        #expect(s.dinleme.durum == .durgun)
    }

    /// Durdur hem sayfa okumasını hem kartın sesini bitirir; boştayken motora gitmez.
    @Test func durdurHepsiniBitirir() {
        let (s, m) = kur([premium])
        s.durdur()
        #expect(m.durdurmalar == 0)
        s.sayfayiOku(sayfa, baslangic: 0)
        s.durdur()
        #expect(s.dinleme.durum == .durgun)
        #expect(m.durdurmalar == 1)
        s.kelimeyiOku("the bicycle")
        s.durdur()
        #expect(!s.kelimeOkunuyor)
        #expect(m.durdurmalar == 2)
    }

    /// Yürüyüşün sesi (sesten kelimesi, düzensiz fiilin biçimleri) kart ilerleyince ya da yürüyüşten
    /// çıkınca kesilir: yalnız tek atımlık ses durur, duraklatılmış sayfa okuması yerinde kalır; ses
    /// bitmişse ya da hiç yoksa motora gidilmez.
    @Test func kelimeyiDurdurYalnizKelimeyiKeser() {
        let (s, m) = kur([premium])
        s.kelimeyiDurdur()
        #expect(m.durdurmalar == 0)
        s.sayfayiOku(sayfa, baslangic: sira("Het"))
        m.oku("gele")
        s.kelimeyiOku("go, went, gone")
        #expect(m.durdurmalar == 1)
        s.kelimeyiDurdur()
        #expect(!s.kelimeOkunuyor)
        #expect(m.durdurmalar == 2)
        #expect(s.dinleme.durum == .duraklatildi)
        #expect(s.dinleme.okunan == sira("gele"))
        // İkinci çağrı ve doğal bitişten sonraki çağrı motora gitmez.
        s.kelimeyiDurdur()
        #expect(m.durdurmalar == 2)
        s.kelimeyiOku("bicycle")
        m.bitti?(m.konusmalar.last!.oturum)
        s.kelimeyiDurdur()
        #expect(m.durdurmalar == 2)
    }

    /// Ses kaldırıldıysa "Devam et" konuşmaz, okuma durur ve rehber döner.
    @Test func sesKalkincaDevamRehberDoner() {
        let (s, m) = kur([premium])
        s.sayfayiOku(sayfa, baslangic: 0)
        s.duraklat()
        m.sesler = []
        s.sesleriYenile()
        #expect(s.devam(sayfa) == .sesYok)
        #expect(s.dinleme.durum == .durgun)
        #expect(m.konusmalar.count == 1)
    }

    /// Ses ve hız kalıcıyken `UserDefaults`'a yazılır ve oradan okunur; örnek/ekran modunda yalnız bellekte.
    @Test func sesVeHizAyari() {
        let d = gecici()
        let (s, _) = kur([basit, premium], kalici: true, ayarlar: d)
        #expect(s.hiz == .yavas)
        #expect(s.seciliSes?.id == "en.premium")
        s.sesTercihi = "en.basit"
        s.hiz = .normal
        #expect(d.string(forKey: Seslendirici.sesAnahtari) == "en.basit")
        #expect(d.string(forKey: Seslendirici.hizAnahtari) == "normal")
        let (yeni, _) = kur([basit, premium], kalici: true, ayarlar: d)
        #expect(yeni.seciliSes?.id == "en.basit")
        #expect(yeni.hiz == .normal)

        let bellek = gecici()
        let (b, _) = kur([basit, premium], kalici: false, ayarlar: d)
        #expect(b.hiz == .yavas)
        #expect(b.sesTercihi == nil)
        let (c, _) = kur([basit], kalici: false, ayarlar: bellek)
        c.hiz = .normal
        c.sesTercihi = "en.basit"
        #expect(bellek.object(forKey: Seslendirici.hizAnahtari) == nil)
        #expect(bellek.object(forKey: Seslendirici.sesAnahtari) == nil)
    }

    /// Ölçün kalıcıdır; konuşma isteği yedek sesin dilini ölçünden alır.
    @Test func olcunKaliciVeDilKodu() {
        let d = gecici()
        let (s, m) = kur([basit], kalici: true, ayarlar: d)
        #expect(s.olcun == .gb)
        s.olcun = .us
        #expect(d.string(forKey: Seslendirici.olcunAnahtari) == "us")
        #expect(kur([basit], kalici: true, ayarlar: d).0.olcun == .us)
        s.dene()
        #expect(m.konusmalar.last?.dil == "en-US")
    }

    /// Kart ve ses tek ölçün kutusunu paylaşır; örnek/ekran modunda kayıtlı ayara bakılmaz.
    @Test func olcunKutusuTekKaynak() {
        let d = gecici()
        d.set("us", forKey: Seslendirici.olcunAnahtari)
        let ornekKutu = OlcunKutusu()
        let ornek = Seslendirici(motor: KayitMotoru(sesler: [basit]), kalici: false, ayarlar: d, olcunKutusu: ornekKutu)
        #expect(ornek.olcun == .gb)
        #expect(ornekKutu.deger == .gb)
        ornek.olcun = .us
        #expect(ornekKutu.deger == .us)
        #expect(d.string(forKey: Seslendirici.olcunAnahtari) == "us")

        let gercekKutu = OlcunKutusu()
        d.set("us", forKey: Seslendirici.olcunAnahtari)
        let gercek = Seslendirici(motor: KayitMotoru(sesler: [basit]), kalici: true, ayarlar: d, olcunKutusu: gercekKutu)
        #expect(gercek.olcun == .us)
        #expect(gercekKutu.deger == .us)
    }

    /// Ekran görüntüsünün sessiz motoru: sesleri bayraktan gelir, ilk sözcüğün aralığını bir kez bildirir.
    @Test func sahteMotor() {
        #expect(SahteKonusmaMotoru.sesler(.yok).isEmpty)
        #expect(SesSecimi.durum(SahteKonusmaMotoru.sesler(.basit), olcun: .gb) == .dahaIyisiVar)
        #expect(SesSecimi.durum(SahteKonusmaMotoru.sesler(.premium), olcun: .gb) == nil)
        let s = Seslendirici(motor: SahteKonusmaMotoru(ornek: .premium), kalici: false, ayarlar: gecici())
        s.sayfayiOku(sayfa, baslangic: sira("regenjas"))
        #expect(s.dinleme.durum == .okunuyor)
        #expect(s.dinleme.okunan == sira("regenjas"))
        #expect(dinleDugmesi(s.dinleme.durum).ad == "Duraklat")
    }
}
#endif
