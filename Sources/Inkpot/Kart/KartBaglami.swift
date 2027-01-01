#if os(macOS)
import InkpotCore
import SwiftUI

/// Bir temanın kelime kartını (`XKart(k:)`) çizmek için gereken her şey: hazır değerler, eylemler ve kartın nerede
/// durduğu. Kart mantığı (kayıt, çizim durumu, notlar, engeller) burada bir kez hesaplanır; tema yalnız yerleştirir.
///
/// Kart her hâlde çizilebilir olmalıdır (`hal`): `dolu` (`kart` geldi), `veri` (kart yok ama `anlam` ya da `ciftler` var;
/// istek sürüyorsa kalanı iskelettir, gelmediyse altta `KartVeriNotu`), `hata` (içerik gelmedi: `KartHataGorunumu`),
/// `iskelet`. Anlam her hâlde `anlam`dan okunur. `resim` bunlardan bağımsızdır (`KartResmiGorunumu` hepsini çizer);
/// `resimAlani` false ise resim hiç gelmeyecektir, alanı çizilmez.
///
/// Hazır parçalar (`KartParcalari.swift`): `KartResmiGorunumu`, `KartSesDugmesi`, `KartOkunusu`, `KartAha`,
/// `KartHataGorunumu`, `KartKurulusPaneli`, `KartIskeletPaneli`, `KartParcaSimgesi`, `KartDahaFazlaDugmesi`,
/// `DahaFazlaBolumu`, `KartKasabaSatiri`, `KartYenidenCizDugmesi`, `KartNotSatiri`, `KartKapatDugmesi`, `HalkaIsareti`,
/// `OlcunCipi`, `KartVeriNotu`, `KartCiftBolumu`; kaydırma için `KartKaydirma`.
@MainActor
struct KartBaglami {
    /// Kartın durduğu yer. `kipsel`: dar pencere; cam zemin, kaydırma, kapatma düğmesi ve Esc konağındır
    /// (`KelimeKarti`), tema yalnız içeriği verir (en çok 900 pt geniş, yükseklik serbest). `yanda`: geniş pencere; tema
    /// kendi zeminini, kaydırmasını (`KartKaydirma`) ve kapatma düğmesini (`KartKapatDugmesi`) koyar.
    enum Yer: Equatable { case kipsel, yanda }

    struct AileOgesi: Identifiable {
        let id: Int
        let kelime: String
        /// Paylaştığı parçanın simgesi.
        let simge: String?
        /// Defterde varsa anlamı (kelimenin kartı daha önce açılmış).
        let anlam: String?
    }

    struct Kasaba {
        let satir: KartYeriSatiri
        let renk: HalkaRengi?
    }

    let yer: Yer
    let anahtar: KelimeAnahtari
    let lemma: String
    /// Kartın içeriği; gelmediyse nil.
    let kart: KartIcerigi?
    let tur: SozcukTuru?
    let hata: KartHatasi?
    let hal: KartHali
    /// Eş ve zıtlar, yakınlık sırasıyla; kart gelmeden de dolabilir.
    let ciftler: [KartCiftGrubu]
    /// Kelimenin sözlük verisinden bilinen Türkçesi.
    let veriAnlami: String?
    /// Veriyle dolu kartta eksik olanın notu (`KartVeriNotu`).
    let veriNotu: KartVeriBilgisi?
    /// Resim alanı çizilir mi.
    let resimAlani: Bool
    /// Resim alanının hâli (resim, çiziliyor, sakin not, iskelet, resimsiz).
    let resim: KartResmi
    /// Resim halkasının rengi; kart gelmeden nötr.
    let halka: HalkaRengi
    /// "a", "an" ya da "some"; iki türlüde ve isim olmayanda nil (o zaman `HalkaIsareti(halka:)`).
    let artikel: String?
    /// "Kasabada nerede" satırı; kasabaya girmeyen kelimede ya da kart gelmeden nil.
    let kasaba: Kasaba?
    /// İskelette kasaba satırının ve "Nasıl kurulmuş?" panelinin yeri tutulsun mu.
    let kasabaBeklenir: Bool
    let kurulusBeklenir: Bool
    /// Kelimenin resmi çizilir mi (işlev sözcüğü ve özel ad çizilmez).
    let cizilir: Bool
    let okunus: KartOkunuslari
    /// Kelimenin parçaları; parçasızsa boş.
    let tuglalar: [Tugla]
    let aile: [AileOgesi]
    /// "Daha fazla" düğmesinin başlığı ve satırları; gösterilecek bir şey yoksa nil / boş.
    let dahaFazlaBasligi: String?
    let satirlar: [KartSatiri]
    let fazla: Binding<Bool>
    let yenidenCizGorunur: Bool
    /// "Resmi yeniden çiz" kapalıysa nedeni.
    let yenidenCizEngeli: String?
    let ayarlarTamam: Bool
    /// Kelime şu an seslendiriliyor.
    let okunuyor: Bool

    let kapat: () -> Void
    let seslendir: () -> Void
    let yenidenCiz: () -> Void
    let yenidenDene: () -> Void
    /// Parça simgesinin çizim durumu.
    let parcaDurumu: (Tugla) -> CizimDurumu
    /// Eş ya da zıt sözcüğün kartını açar.
    let ciftAc: (String, KartCiftGrubu) -> Void

    /// Kartın anlamı; kart gelmediyse sözlük verisininki.
    var anlam: String? { kart?.anlam ?? veriAnlami }

    var yukleniyor: Bool { kart == nil && hata == nil }
    /// Diskteki resmin yolu (`SVGResmi`); resim yoksa nil.
    var resimYolu: String? { if case .resim(let yol, _) = resim { yol } else { nil } }

    init(durum: UygulamaDurumu, anahtar: KelimeAnahtari, yer: Yer, fazla: Binding<Bool>, kapat: @escaping () -> Void) {
        let kayit = durum.kelimeler[anahtar]
        let kart = kayit?.kart
        let istek = durum.kartIstegi.flatMap { $0.anahtar == anahtar ? $0 : nil }
        let tur = kayit?.tur ?? istek?.tur
        let turBelli = kayit?.turBiliniyor ?? istek?.cozumlu ?? true
        let hata = kart == nil && durum.acikKart == anahtar ? durum.kartHatasi : nil
        let cizim = kart.map { durum.cizimDurumu(.kelime(anahtar, anlam: $0.anlam)) } ?? .yok
        let halka = kart.map { halkaRengi(sayilabilirlik: $0.sayilabilirlik, duzensiz: $0.duzensiz, tur: tur) } ?? .notr
        // Kasabadaki yer: türü belli değilse ya da kasabaya girmeyen türse nil (satır yok).
        let yeri = turBelli ? tur.flatMap { kasabaYeri(tur: $0, sayilabilirlik: kart?.sayilabilirlik) } : nil

        self.yer = yer
        self.anahtar = anahtar
        lemma = anahtar.lemma
        self.kart = kart
        self.tur = tur
        self.hata = hata
        self.halka = halka
        let resim = KartMantigi.resim(kart: kart, tur: tur, durum: cizim, guncel: kayit?.guncelCizim?.dosya,
                                      kartHatasi: hata != nil, turBelli: turBelli)
        self.resim = resim
        // Açık kartınki hazırdır (metnin kaydıyla kurulur); kapanırken geçişte duran kart kendininkini bulur.
        let cift = (durum.acikKart == anahtar ? durum.kartCifti : nil)
            ?? kartCiftiBul(lemma: anahtar.lemma, yuzey: istek?.yuzey, isaret: istek?.isaret, kayit: nil,
                            dizin: durum.ciftAnligi.dizin)
        let ciftler = KartCiftleri.gruplar(cift, sozler: [anahtar.lemma, istek?.yuzey].compactMap { $0 }, dil: uygulamaDili)
        let hal = KartMantigi.hal(kart: kart, ciftVar: !ciftler.isEmpty, anlam: cift?.veriAnlami, hata: hata)
        self.ciftler = ciftler
        veriAnlami = cift?.veriAnlami
        self.hal = hal
        veriNotu = KartMantigi.veriNotu(hal: hal, hata: hata,
                                        ornekte: durum.ornekModu && !durum.ekranModu && hata == .ayarYok)
        resimAlani = KartMantigi.resimAlani(hal: hal, hata: hata, resim: resim)
        okunus = kart.map { okunuslar($0, olcun: durum.seslendirici.olcun) } ?? KartOkunuslari(ana: nil, diger: nil)
        artikel = KartMantigi.artikel(lemma: anahtar.lemma, halka: halka, okunus: kart?.okunus)
        kasaba = kart.flatMap { kart in
            guard let yeri,
                  let satir = kartYeriSatiri(yeri, cizimVar: kayit?.guncelCizim != nil, parcacik: anahtar.parcacik,
                                             duzensiz: kart.duzensiz) else { return nil }
            return Kasaba(satir: satir, renk: KartMantigi.yerRengi(yeri, duzensiz: kart.duzensiz))
        }
        kasabaBeklenir = yeri != nil
        cizilir = KartMantigi.cizilir(tur)
        kurulusBeklenir = kurulusPaneliBeklenir(anahtar, cizilir: KartMantigi.cizilir(tur))
        tuglalar = kart.map { KartMantigi.tuglalar($0.parcalar) } ?? []
        aile = (kart?.aile ?? []).enumerated().map { i, kelime in
            let l = kelime.lowercased()
            let anlam = (0...2).lazy
                .compactMap { durum.kelimeler[KelimeAnahtari(lemma: l, anlamNo: $0)]?.kart?.anlam }.first
            return AileOgesi(id: i, kelime: kelime,
                             simge: KartMantigi.aileSimgesi(kelime, parcalar: kart?.parcalar ?? []), anlam: anlam)
        }
        dahaFazlaBasligi = kart.flatMap { KartMantigi.dahaFazla($0) }
        satirlar = kart.map { kartSatirlari($0) } ?? []
        self.fazla = fazla
        yenidenCizGorunur = KartMantigi.yenidenCizGorunur(kart: kart, tur: tur)
        yenidenCizEngeli = KartMantigi.yenidenCizEngeli(cizim, turBelli: turBelli)
        ayarlarTamam = durum.ayarlarTamam
        okunuyor = durum.seslendirici.kelimeOkunuyor

        self.kapat = kapat
        seslendir = {
            let metin = KartMantigi.sesliMetin(lemma: anahtar.lemma)
            if durum.seslendirici.kelimeyiOku(metin) == .sesYok { durum.sesRehberiYeri = .kart }
        }
        yenidenCiz = { Task { await durum.yenidenCiz(anahtar) } }
        yenidenDene = { Task { await durum.kartYenidenDene() } }
        parcaDurumu = { durum.cizimDurumu(.parca(anahtar: $0.anahtar, anlam: $0.anlam)) }
        ciftAc = { sozcuk, grup in Task { await durum.ciftKartiAc(sozcuk, grup) } }
    }
}
#endif
