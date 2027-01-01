#if os(macOS)
import Foundation
import InkpotCore

// Kelime kartının saf mantığı (KartMantigiTests). Görünüm yalnız buradaki kararları çizer: resim
// alanının hâli ve sakin Türkçe metinleri, Lego tuğlaları, aile çiplerinin simgesi, "Daha fazla"
// başlığı, aha satırındaki vurgular ve kart hataları. Kasaba satırı (`kartYeriSatiri`), "Daha fazla"
// satırları ve halka rengi (`kartSatirlari`, `halkaRengi`) çekirdekte; sakin notlar (`KartNotu`,
// `KartEylemi`) hikâye kareleriyle ortak olduğu için çekirdekte (R4-15).

/// Kartın 280 pt resim alanında ne görünür.
enum KartResmi: Equatable, Sendable {
    /// Kart içeriği gelmedi: iskelet daire.
    case iskelet
    /// Sırada ya da çiziliyor: kâğıt dairede nefes alan kalem çizgisi.
    case ciziliyor
    /// Resim (göreli yol); yeni çizim başarısızsa eski resim kalır ve not yanında durur.
    case resim(String, not: KartNotu?)
    /// Resim yok ve çizilemedi: dairede sakin not.
    case not(KartNotu)
    /// Çizilmeyen sözcük (işlev sözcüğü, özel ad) ya da kart hatası: sessiz boş daire.
    case resimsiz
}

/// Kartın içeriğinin hâli.
enum KartHali: Equatable, Sendable {
    /// Kartın içeriği geldi.
    case dolu
    /// İçerik yok ama sözlük verisi var: anlam ya da eş ve zıtlar. İstek sürüyor ya da gelmemiş olabilir.
    case veri
    /// İçerik gelmedi, veri de yok.
    case hata
    /// İçerik bekleniyor.
    case iskelet
}

/// Sözlük verisiyle dolu kartın altındaki tek satır: ne eksik, neden ve varsa tek eylem.
struct KartVeriBilgisi: Equatable, Sendable {
    let metin: String
    /// SF Symbols adı.
    let simge: String
    let eylem: KartEylemi?
}

/// Lego tuğlası: bir biçimbirim, simgesi ve pastel tonu.
struct Tugla: Equatable, Identifiable, Sendable {
    let id: Int
    let anahtar: String
    let metin: String
    let anlam: String
    /// Parça simgesinin göreli yolu (`parcalar/<güvenli ad>.svg`).
    let simge: String
    /// `0..<KartMantigi.tonSayisi`: Tema'daki pastel zeminlerden biri.
    let ton: Int
}

/// Aha satırının bir parçası: tırnak içindeki kısım vurgulanır (tuvaldeki kalın "hastalar evi").
struct AhaParcasi: Equatable, Sendable {
    let metin: String
    let vurgu: Bool
}

/// Kart içeriği alınamadığında gösterilen sakin dil; uyarı penceresi açılmaz.
enum KartHatasi: Equatable, Sendable {
    case ayarYok, anahtar, baglanti, yogun, genel

    init(_ h: YZHatasi) {
        switch h {
        case .ayarYok: self = .ayarYok
        case .yetkisiz: self = .anahtar
        case .baglantiYok: self = .baglanti
        case .kotaDoldu: self = .yogun
        case .sunucu, .kesildi, .reddedildi, .bicim: self = .genel
        }
    }

    /// Anlam satırının yerinde duran kısa başlık. `ayarYok`: bağlantı hiç kurulmadıysa (adres ya da
    /// anahtar yok) kurulumu ister; kurulduysa adresi denetletir (M1, Oku şeridiyle aynı ayrım).
    func baslik(ayarlarTamam: Bool) -> String {
        switch self {
        case .ayarYok: ayarlarTamam ? "Bağlantı ayarı tamam değil" : "Bağlantı henüz kurulmadı"
        case .anahtar: "Anahtar kabul edilmedi"
        case .baglanti: "Şu an bağlantı yok"
        case .yogun: "Sunucu şu an yoğun"
        case .genel: "Bu sefer anlamı getiremedim"
        }
    }

    /// Aha satırının yerinde duran açıklama.
    func metin(ayarlarTamam: Bool) -> String {
        switch self {
        case .ayarYok: ayarlarTamam ? "Ayarlar'daki sunucu adresini kontrol et"
                                    : "Ayarlar'dan sunucu adresini ve anahtarı gir"
        case .anahtar: "Ayarlar'daki anahtarı kontrol et"
        case .baglanti: "Bağlantı gelince kendiliğinden getiririm"
        case .yogun: "Biraz sonra yeniden dene"
        case .genel: "Bir daha denersen büyük ihtimalle gelir"
        }
    }

    var simge: String {
        switch self {
        case .ayarYok: "gearshape"
        case .anahtar: "key"
        case .baglanti: "wifi.slash"
        case .yogun: "hourglass"
        case .genel: "exclamationmark.circle"
        }
    }

    var eylem: KartEylemi {
        switch self {
        case .ayarYok, .anahtar: .ayarlariAc
        case .baglanti, .yogun, .genel: .yenidenDene
        }
    }

    /// Kart sözlük verisiyle doluyken altta duran tek satır: ne eksik ve neden.
    var veriNotu: String {
        switch self {
        case .ayarYok: "Resim ve okunuş için Claude bağlantısı gerekir"
        case .anahtar: "Resim ve okunuş için anahtarı kontrol et"
        case .baglanti: "Resim ve okunuş bağlantı gelince gelir"
        case .yogun: "Resim ve okunuş için sunucu şu an yoğun"
        case .genel: "Resim ve okunuş bu sefer gelmedi"
        }
    }
}

/// Kartın ölçüleri. `normal` tuvaldeki değerlerdir (280 pt resim, 64 pt parça simgesi, Fraunces 58);
/// `sikisik` aynı düzeni orantılı küçültür. Hangisi kullanılacağına alan ve içerikten bağımsız
/// `normalTahmini` ile çekirdekteki `kartOlcusuSec` karar verir (içerik gelince değişmez).
struct KartOlcu: Equatable, Sendable {
    /// Normal ölçüde parça panelli, iki satır aha'lı kartın (ve iskeletinin) yüksekliği, içerikten bağımsız
    /// tahmin: ci-11'de `kart-uzun` (bicycle, normal ölçü) 751 pt; birkaç pt pay. Dar (alt alta) düzende
    /// resim alanı ve aralık eklenir. Tahmini aşan içerik seçilen ölçüde kaydırılır.
    static func normalTahmini(dar: Bool) -> CGFloat {
        let yan: CGFloat = 760
        return dar ? yan + normal.resimAlani + 24 : yan
    }

    /// En çok genişlik (tuval).
    static let enGenis: CGFloat = 900
    /// Bu genişliğin altında resim ve yazı alt alta durur (tuvaldeki flex-wrap).
    static let darGenislik: CGFloat = 720
    /// Düğme satırının yüksekliği (sistem `.extraLarge` kapsül).
    static let dugmeYuksekligi: CGFloat = 44
    /// Tuğla çıkıntılarının yüksekliği.
    static let cikinti: CGFloat = 7
    /// Kartın üstünde ve altında en az bırakılan pay.
    static let disPay: CGFloat = 16

    var icPay: CGFloat
    var resim: CGFloat
    var halka: CGFloat
    var bolumAraligi: CGFloat
    var ustAralik: CGFloat
    var baslik: CGFloat
    /// Kelimenin yanındaki "a/an" / "some" / "≠" çipinin yazısı (Fraunces italik).
    var halkaIsareti: CGFloat
    /// Kelimenin altındaki IPA (Newsreader).
    var okunus: CGFloat
    var anlam: CGFloat
    var aha: CGFloat
    var ahaSatirAraligi: CGFloat
    var panelUst: CGFloat
    var panelAlt: CGFloat
    var panelYatay: CGFloat
    var panelAraligi: CGFloat
    var tuglaGenisligi: CGFloat
    /// Tuğla, işaret ve sonuç arasındaki boşluk.
    var tuglaArasi: CGFloat
    var tuglaUst: CGFloat
    var tuglaAlt: CGFloat
    var tuglaAraligi: CGFloat
    var parcaSimgesi: CGFloat
    var tuglaMetin: CGFloat
    var isaret: CGFloat
    var sonuc: CGFloat
    var cipYuksekligi: CGFloat
    var cipUstPay: CGFloat

    var resimAlani: CGFloat { resim + 2 * halka }

    static let normal = KartOlcu(
        icPay: 32, resim: 280, halka: 6, bolumAraligi: 26, ustAralik: 32,
        baslik: 58, halkaIsareti: 19, okunus: 20, anlam: 22, aha: 19, ahaSatirAraligi: 7,
        panelUst: 22, panelAlt: 20, panelYatay: 24, panelAraligi: 18,
        tuglaGenisligi: 140, tuglaArasi: 18, tuglaUst: 14, tuglaAlt: 12, tuglaAraligi: 6, parcaSimgesi: 64, tuglaMetin: 21,
        isaret: 36, sonuc: 30, cipYuksekligi: 40, cipUstPay: 14)

    static let sikisik = KartOlcu(
        icPay: 24, resim: 216, halka: 6, bolumAraligi: 18, ustAralik: 28,
        baslik: 48, halkaIsareti: 17, okunus: 18, anlam: 20, aha: 17, ahaSatirAraligi: 5,
        panelUst: 16, panelAlt: 14, panelYatay: 20, panelAraligi: 12,
        tuglaGenisligi: 128, tuglaArasi: 18, tuglaUst: 10, tuglaAlt: 10, tuglaAraligi: 4, parcaSimgesi: 52, tuglaMetin: 19,
        isaret: 30, sonuc: 26, cipYuksekligi: 36, cipUstPay: 12)

    /// Sayfanın yanındaki (yaklaşık 400 pt) kart: resim üstte, yazı ortada; ölçü alana göre değişmez, kart kendi içinde
    /// kaydırılır. İki tuğla ve işaretleri en dar yan kartta da (330 pt) geniş harfli yazıyla bir satıra sığar.
    static let yanda = KartOlcu(
        icPay: 24, resim: 232, halka: 6, bolumAraligi: 20, ustAralik: 20,
        baslik: 44, halkaIsareti: 16, okunus: 18, anlam: 20, aha: 17, ahaSatirAraligi: 5,
        panelUst: 16, panelAlt: 16, panelYatay: 16, panelAraligi: 14,
        tuglaGenisligi: 96, tuglaArasi: 8, tuglaUst: 10, tuglaAlt: 10, tuglaAraligi: 4, parcaSimgesi: 48, tuglaMetin: 18,
        isaret: 24, sonuc: 26, cipYuksekligi: 36, cipUstPay: 12)

    /// Kartın açılıştaki üst kenarı: ilk ölçülen yükseklikle ortalanır, en az `disPay`.
    static func ustKonum(alan: CGFloat, kart: CGFloat) -> CGFloat {
        max(disPay, ((alan - kart) / 2).rounded())
    }

    /// Kart, üstü `disPay`'de duran (alan − 2·disPay) yüksek kutunun içinde üste hizalanır; sabit üst
    /// kenara (`ust`) varmak için gereken dikey kaydırma. Henüz ölçülmediyse (nil) kart ortada, 0.
    static func ustKaydirmasi(ust: CGFloat?) -> CGFloat {
        guard let ust else { return 0 }
        return ust - disPay
    }

    /// İçerik değişince üst kenar yerinde kalır, kart aşağı uzar; yalnız alt kenar alanı aşacaksa
    /// gerektiği kadar yukarı çıkar. Kart kısalınca üst kenar inmez.
    static func ustKonum(onceki: CGFloat, alan: CGFloat, kart: CGFloat) -> CGFloat {
        max(disPay, min(onceki, alan - disPay - kart))
    }
}

enum KartMantigi {
    static let ciziliyorMetni = "Çiziliyor, yarım dakika kadar"
    /// Tuğla tonlarının sayısı (Tema.Renk.kapak'taki altı pastel).
    static let tonSayisi = 6

    /// Kartın hâli. İçerik gelmediyse sözlük verisi (eş ve zıtlar, anlam) hatadan öncedir: bağlantısız da bir şey söylenir.
    static func hal(kart: KartIcerigi?, ciftVar: Bool, anlam: String?, hata: KartHatasi?) -> KartHali {
        if kart != nil { return .dolu }
        if ciftVar || anlam != nil { return .veri }
        return hata == nil ? .iskelet : .hata
    }

    /// Veriyle dolu kartın notu; içerik hâlâ bekleniyorsa nil. Örnek kitaplık ağsızdır: orada Ayarlar da bir şey değiştirmez.
    static func veriNotu(hal: KartHali, hata: KartHatasi?, ornekte: Bool) -> KartVeriBilgisi? {
        guard hal == .veri, let hata else { return nil }
        if ornekte { return KartVeriBilgisi(metin: ornekKitaplikNotu, simge: "lock", eylem: nil) }
        return KartVeriBilgisi(metin: hata.veriNotu, simge: hata.simge, eylem: hata.eylem)
    }

    /// Resim alanı çizilsin mi: resmi hiç gelmeyecek kartta boş daire durmaz, yazı yayılır.
    static func resimAlani(hal: KartHali, hata: KartHatasi?, resim: KartResmi) -> Bool {
        if case .resim = resim { return true }
        guard let hata else { return true }
        return hal != .veri && hata != .ayarYok
    }

    /// Çekirdeğin tek kuralı (`SozcukTuru.cizilir`): işlev sözcüğü, özel ad ve sayı resim almaz
    /// (`KelimeServisi.ac` onlar için çizim istemez); türü belli olmayan kayıt da (K14) tür belli
    /// olana dek çizilmez. Tür henüz bilinmiyorsa (`nil`, kart isteği yok) çizilir sayılır.
    static func cizilir(_ tur: SozcukTuru?, turBelli: Bool = true) -> Bool {
        turBelli && (tur?.cizilir ?? true)
    }

    /// Kelimenin çizim işinin durumu ve diskteki son çizimden resim alanının hâli.
    static func resim(kart: KartIcerigi?, tur: SozcukTuru?, durum: CizimDurumu, guncel: String?,
                      kartHatasi: Bool = false, turBelli: Bool = true) -> KartResmi {
        switch durum {
        case .hazir(let yol):
            return .resim(yol, not: nil)
        case .sirada, .ciziliyor:
            return .ciziliyor
        case .baglantiYok, .anahtarHatali, .ayarHatali, .yogun, .yarin, .cizilemedi:
            let not = notu(durum)!
            if let guncel { return .resim(guncel, not: not) }
            return .not(not)
        case .yok:
            if let guncel { return .resim(guncel, not: nil) }
            guard let _ = kart else { return kartHatasi ? .resimsiz : .iskelet }
            // Kart geldi, kelimenin çizimi sıraya giriyor (durum birazdan gelir).
            guard cizilir(tur) else { return .resimsiz }
            return turBelli ? .ciziliyor : .not(.turBekleniyor)
        }
    }

    private static func notu(_ durum: CizimDurumu) -> KartNotu? {
        switch durum {
        case .baglantiYok: .baglantiYok
        case .anahtarHatali: .anahtarHatali
        case .ayarHatali: .ayarHatali
        case .yogun: .yogun
        case .yarin: .yarin
        case .cizilemedi: .cizilemedi
        default: nil
        }
    }

    /// "Resmi yeniden çiz" görünür mü (kart var, sözcük çizilir).
    /// Türü belli olmayan kayıtta düğme görünür ama kapalıdır (`yenidenCizEngeli`).
    static func yenidenCizGorunur(kart: KartIcerigi?, tur: SozcukTuru?) -> Bool {
        kart != nil && cizilir(tur)
    }

    /// "Resmi yeniden çiz" basılabilir mi: çizim sürerken ya da kuyruk bir engeli beklerken kapalı.
    static func yenidenCizilebilir(kart: KartIcerigi?, tur: SozcukTuru?, durum: CizimDurumu,
                                   turBelli: Bool = true) -> Bool {
        yenidenCizGorunur(kart: kart, tur: tur) && yenidenCizEngeli(durum, turBelli: turBelli) == nil
    }

    /// Düğme kapalıysa nedeni (ipucu ve düğmenin yanındaki kısa not); açıksa nil. Kuyruk bu durumlarda
    /// yeni çizim istemez, düğme sessizce boşa basılmasın.
    static func yenidenCizEngeli(_ durum: CizimDurumu, turBelli: Bool = true) -> String? {
        if !turBelli { return "Tür belli olunca çizebilirim" }
        return switch durum {
        case .sirada, .ciziliyor: "Resim çiziliyor"
        case .baglantiYok: "Bağlantı gelince çizerim"
        case .yogun: "Sunucu yoğun, biraz sonra çizerim"
        case .anahtarHatali: "Önce Ayarlar'daki anahtarı düzelt"
        case .ayarHatali: "Önce Ayarlar'daki adresi düzelt"
        case .yarin: "Bugünlük çizim hakkı doldu"
        case .yok, .hazir, .cizilemedi: nil
        }
    }

    // MARK: Tuğlalar

    static func tuglalar(_ parcalar: [Parca]) -> [Tugla] {
        var sonuc: [Tugla] = []
        for (i, p) in parcalar.enumerated() {
            var t = ton(p.anahtar)
            // Yan yana iki tuğla aynı renkte durmasın.
            if let onceki = sonuc.last?.ton, onceki == t { t = (t + 1) % tonSayisi }
            sonuc.append(Tugla(id: i, anahtar: p.anahtar, metin: p.metin, anlam: p.anlam,
                               simge: parcaSimgesiYolu(p.anahtar), ton: t))
        }
        return sonuc
    }

    /// Parçanın pastel tonu: FNV-1a 32 karması (Swift'in `hashValue`'su süreç başına değişir; bu
    /// değişmez), aynı parça her kelimede aynı renktedir.
    static func ton(_ anahtar: String) -> Int {
        var h: UInt32 = 0x811C_9DC5
        for b in anahtar.utf8 {
            h ^= UInt32(b)
            h = h &* 0x0100_0193
        }
        return Int(h % UInt32(tonSayisi))
    }

    /// "= kelime" altındaki satır: parça anlamları "+" ile, ardından kelimenin anlamı.
    static func sonucSatiri(_ kart: KartIcerigi) -> (sol: String, anlam: String) {
        (kart.parcalar.map(\.anlam).joined(separator: " + "), kart.anlam)
    }

    // MARK: Aile

    /// Aile kelimesinin içinde geçen en uzun parçanın simgesi. Eşleşme kuralı çekirdekte (`aileParcasi`,
    /// KartSatirlariTests): 3+ harfli parça her yerde, 2 harfli yalnız başta ya da sonda (un-, -ly).
    static func aileSimgesi(_ kelime: String, parcalar: [Parca]) -> String? {
        aileParcasi(kelime, parcalar: parcalar).map { parcaSimgesiYolu($0.anahtar) }
    }

    // MARK: Daha fazla

    /// Açılır bölümün düğme başlığı; gösterilecek bir şey yoksa nil (düğme görünmez). Çekirdekte
    /// (`dahaFazlaBasligi`, Linux'ta sınanır).
    static func dahaFazla(_ kart: KartIcerigi) -> String? { dahaFazlaBasligi(kart) }

    /// Bölümün başlık–değer satırları: çoğul, biçimler, kalıplar, örnek, dikkat (`InkpotCore.dahaFazlaSatirlari`).
    static func dahaFazlaSatirlari(_ kart: KartIcerigi) -> [(baslik: String, deger: String)] {
        InkpotCore.dahaFazlaSatirlari(kart)
    }

    // MARK: Aha

    /// Tırnak içindeki kısımlar ("…", “…”, „…”) vurgulanır; tırnaklar vurgunun içinde kalır.
    static func ahaParcalari(_ aha: String) -> [AhaParcasi] {
        let kapanislar: [Character: Set<Character>] = ["\"": ["\""], "“": ["”"], "„": ["”", "“"]]
        var sonuc: [AhaParcasi] = []
        var duz = ""
        var i = aha.startIndex
        while i < aha.endIndex {
            let c = aha[i]
            if let kapanis = kapanislar[c],
               let son = aha[aha.index(after: i)...].firstIndex(where: { kapanis.contains($0) }) {
                if !duz.isEmpty { sonuc.append(AhaParcasi(metin: duz, vurgu: false)); duz = "" }
                sonuc.append(AhaParcasi(metin: String(aha[i...son]), vurgu: true))
                i = aha.index(after: son)
            } else {
                duz.append(c)
                i = aha.index(after: i)
            }
        }
        if !duz.isEmpty { sonuc.append(AhaParcasi(metin: duz, vurgu: false)) }
        return sonuc
    }

    // MARK: Artikel

    /// Kelimenin önünde yazılan küçük sözcük: sayılabilirde "a" ya da "an", sayılamazda "some"; iki türlüde, çoğulda ve
    /// isim olmayanda nil (iki türlünün işareti `HalkaIsareti`dir). "a" / "an" sese göre: IPA varsa ilk ses, yoksa ilk harf
    /// ("an hour", "a university").
    static func artikel(lemma: String, halka: HalkaRengi, okunus: String?) -> String? {
        switch halka {
        case .sayilabilir: unluyleBaslar(lemma: lemma, okunus: okunus) ? "an" : "a"
        case .sayilamaz: "some"
        case .ikili, .duzensiz, .notr: nil
        }
    }

    private static func unluyleBaslar(lemma: String, okunus: String?) -> Bool {
        let gecilen = Set("/[]() ˈˌ'.")
        if let ses = okunus?.first(where: { !gecilen.contains($0) }) {
            return "aeiouæɑɒɔəɛɜɪʊʌɐɚɝ".contains(String(ses).lowercased().prefix(1))
        }
        return lemma.lowercased().first.map { "aeiou".contains($0) } ?? false
    }

    /// Kasabadaki yerin rengi: sayılabilir sıra mavi, sayılamaz sıra kehribar, köşe başı iki renk, düzensiz fiilin
    /// teknesi mor; düzenli fiil ve pazar renksiz.
    static func yerRengi(_ yer: KasabaYeri, duzensiz: Bool) -> HalkaRengi? {
        switch yer {
        case .sayilabilirSira: .sayilabilir
        case .sayilamazSira: .sayilamaz
        case .koseBasi: .ikili
        case .liman: duzensiz ? .duzensiz : nil
        case .pazar: nil
        }
    }

    // MARK: Erişilebilirlik

    static func resimEtiketi(_ kelime: String) -> String { "\(kelime) resmi" }

    /// Kartın ses düğmesinin okuduğu metin: İngilizcede a/an kelimeye katılmaz, her türde yalnız lemma.
    static func sesliMetin(lemma: String) -> String { lemma }
}
#endif
