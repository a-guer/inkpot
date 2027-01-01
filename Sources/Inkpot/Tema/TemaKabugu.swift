#if os(macOS)
import InkpotCore
import SwiftUI

// ┌─────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
// │ TEMA SÖZLEŞMESİ: bir tema yazmak için önce burayı oku                                                             │
// └─────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘
//
// Her temanın dört görünümü `Tema/<Ad>/` klasöründedir ve yalnız o klasör değişir:
//
//   XDuzen<Icerik>(d: DuzenBaglami, icerik:)   kabuk: gezinme, zemin, notlar; bölümü (`icerik`) yerleştirir
//   XOku(o: OkuBaglami)                        Oku: metin, sayfa, dinle, kart yeri
//   XKart(k: KartBaglami)                      kelime kartı
//   XKitaplik(k: KitaplikBaglami)              Kitaplık
//
// Görünümler yalnız YERLEŞTİRİR ve BOYAR. Veri, ağ, ses, öğrenme sinyalleri, klavye ve katmanlar (baloncuk, cümle
// çevirisi, ses rehberi, bölüm listesi, silme onayı, dosya bırakma) konaktadır ve her düzende kendiliğinden çalışır.
// Bir görünümü yazana dek `Standart*` karşılığı kullanılır; dördü birbirinden bağımsızdır.
//
//
// 1. RENK, YAZI, KÖŞE  (Tema.swift, TemaYazi.swift, Dugmeler.swift, CamYuzey.swift)
//
//   Tema.Renk.*      Hep seçili temadan. Pencere zemini üstünde doğrudan duran yazı `zeminYazi` / `zeminIkincil`; kâğıt,
//                    kart ya da cam üstünde `murekkep` / `ikincil` / `soluk`; `dugme` dolgusu üstünde `dugmeYazi`.
//                    Kelimenin rengi `halkaTonu(halka)` / `halkaDolgusu(halka)` (iki türlüde yarı mavi yarı kehribar).
//                    Temanın kendi sabitleri kendi klasöründe: `Tema.Renk.ikili(0xAÇIK, 0xKOYU)`, `Tema.Renk.sabit(0x…)`.
//   Tema.Yazi.*      baslik(boyut, agirlik: 500…650), okuma(boyut, agirlik:), arayuz(boyut, .semibold), okunus(boyut)
//                    (IPA: yalnız bununla; tema yazılarında ʊ ɪ ʃ ˈ eksiktir). Kendi eksenlerinle:
//                    `Tema.yazi(.archivo, 118, [.wght: 850, .wdth: 125])`: bütün eksenleri yaz, varsayılanları normal
//                    ağırlık değildir. `.fontWeight` ve `.bold()` bu yazılarda çalışmaz.
//   Tema.Kose.*      yuzey, kart, cip, dugme, satir.
//   Düğme            `.buttonStyle(.tema(.dolu | .cam() | .cam(vurgulu: true) | .sade, zeminde:, yukseklik:, yazi:))`,
//                    `CamDaireBicimi(boyut:)`, `OkuDenetimBicimi`. Kendi biçimin de olur: üstüne gelme, basılma, kapalı
//                    hâl ve "Hareketi azalt" senin.
//   Cam              `.camYuzey(sekil)` (yüzey), `.camDenetim(sekil)` (küçük denetim); "Saydamlığı azalt"ta opaktırlar.
//                    Süsler `.accessibilityHidden(true)`. Hareket `Tema.Hareket.uygun(hareketiAzalt)`.
//
//
// 2. KABUK: XDuzen(d:icerik:)  (DuzenBaglami.swift)
//
//   `d.satirlar`: Oku, Yol, Kasaba, Hikâye, Kitaplık; `BolumDugmesi(satir) { … }` ile çizilir (rozet ve nokta senin).
//   `KenarNotlari(d:)` (ya da `KenarSayaci` + `KenarNotu`) bir yerde durmalıdır. Gezinmeye `.kabukKapali(d)`.
//   Kipsel kartın örtüsü içeriğin dışına taşıp bütün pencereyi kaplar: içerik kırpılmaz (`clipped`, `clipShape`) ve
//   gezinmenin üstünde durur (yığında sonra gelir ya da kart açıkken `zIndex`). Gecede tersi: Yol'un sahnesi opaktır ve
//   kabuğun altına uzanır, kabuk içeriğin üstündedir. Yol'un kipsel katmanı kabuğun dışındadır (`YolKatmani`).
//   `icerik`: açık bölüm; verdiğin alanı doldurur. Oku ve Kitaplık senin görünümlerindir; Hikâye ortak ekrandır: zemin
//   üstünde `zeminYazi` ile yazar, kendi dış payı 26/28/28'dir.
//   Pencerenin sol üstünde trafik ışıkları vardır: yaklaşık 96 × 40 pt boş kalır. Pencere en az 900 × 600.
//
//   GECE (`d.gece`: Yol, Kasaba, Akşam yürüyüşü; kasabanın toplamı yalnız `d.kasabada`): zemini konak çizer (tam pencere sahne) ve ortam her temada koyudur. Kabuk
//   zemin ÇİZMEZ; `icerik` pencerenin bütün yüksekliğini ve `gecePayi.solu`dan sağ kenara kadar olan genişliği kaplar
//   (binalar sahnenin caddesine oturur). Kabuk bunun üstünde yüzer: `static func gecePayi(_ pencere:)` solda kaplanan
//   sütunu ve üstte / altta örtülen şeridi söyler; Kasaba'nın çipleri ve kartları o şeritlerden kaçar.
//
//
// 3. OKU: XOku(o:)  (OkuBaglami.swift, OkuMetni.swift, OkuParcalari.swift)
//
//   Metin      `OkuMetni(o, bicim: OkuMetniBicimi(...))`: bütün sayfa. Biçim: yazı katı, satır yüksekliği, satır
//              genişliği, ortalama, renk, resim (`.daire(halka:)`, `.kare(kenar:kose:)`, `.yok`), alt çizgi, seçili
//              sözcüğün zemini. Bir kısmı: `OkuMetni(o, bicim:, parcalar: o.dilim([(belirteç, metin)]))`.
//   Kaydırma   `OkuKaydirma(o) { … }`: içine metin ve ayak. Kaydırmayan düzen gösterdikçe `o.goruldu(belirtecler:)` çağırır;
//              sayfa okurun yerinden açılınca (tema değişti) ya da `sozcukSozcuk: true` ile yalnız görünen sözcükleri bildirir.
//   Kart       `OkuKarti(o)` geniş pencerede senin kartını gösterir, kart kapalıyken ve dar pencerede boştur (orada
//              konak kipsel açar). Yer: `if o.kartYanda { OkuKarti(o) } else if let k = o.oneCikan() { … }`. Kartı sayfaya
//              yaymak için `OkuKarti(o) { k in … }`.
//   Öne çıkan  `o.oneCikan()`: kartı açık, son bakılan ya da resimli ilk kelimenin özeti. Türkçe taşımaz; Türkçe yalnız
//              kartta görünür. Resimli sözcük yoksa nil: sakin bir yer tutucu çiz.
//   Denetimler `OkuDinleDugmesi`, `OkuBoyutDugmesi`, `OkuKolayDenetimi`, `OkuOncekiDugmesi`, `OkuSonrakiDugmesi`,
//              `OkuBolumDugmesi` (e-kitap), `OkuAnlayis`, `OkuKolayCipi`, `OkuSeridi` (durum şeridi: metnin üstüne
//              `.overlay`). HEPSİ bir yerde olmalıdır: şerit tanıma hatasını ve bağlantı notunu taşır.
//   Kenar resmi `.okuSozcukKonumlari { yerler, boyut in … }`: resimli sözcüklerin yerleri (belirteç sırası → CGRect),
//              `OkuMetni`yi saran görünümün koordinatlarında; kaydırılan içeriğe konur, onunla kayar.
//   Yön tuşu   `.okuYatayOk(o) { fark in … }`: ←/→ önce sana gelir; `false` dönersen sayfa çevrilir.
//   Sayfa      Sayfaya bağlı kendi parçana `.id(o.sayfa).transition(o.gecis)`. Boş kâğıda `.okuBosTiklama(o)`, kendi
//              cam çubuğunun içeriğine `.kartBulaniklastir()` (kipsel kart).
//   Yer        `o.model.yer` (0…1): okurun sayfadaki yeri. `OkuKaydirma` kendisi yazar ve tema değişince ona döner;
//              kaydırmayan düzen yazar ve ilk çizimde `OkumaYeri.belirtec` ile okur.
//   `static var ustSinir`: metnin üstünde duran çubuğun altı (pt, Oku alanının tepesinden); baloncuklar üstüne çıkmaz.
//
//
// 4. KART: XKart(k:)  (KartBaglami.swift, KartParcalari.swift, KelimeKarti.swift)
//
//   İki yerde çizilir. `k.yer == .kipsel` (dar pencere): konak cam yüzeyi, kaydırmayı, kapatma düğmesini ve Esc'i verir;
//   sen yalnız içeriği çizersin, yükseklik içerikten gelir (`maxHeight: .infinity` verme). `.yanda` (geniş pencere):
//   zemini, kaydırmayı (`KartKaydirma(k) { … }`; kipselde kendini kaldırır) ve `KartKapatDugmesi(k:)`yi sen koyarsın.
//   Hâller: `k.hata` (→ `KartHataGorunumu`), `k.kart == nil` (→ `KartIskeletSatirlari`: kelime ve resim hemen görünür,
//   gövde iskelettir), dolu kart. `KartResmiGorunumu` çizilen / çizilemeyen / yarın çizilecek resmi kendi yönetir.
//   Parçalar: KartSesDugmesi, KartOkunusu, KartAha, KartKurulusPaneli, KartParcaSimgesi, HalkaIsareti, KartKasabaSatiri,
//   KartNotSatiri, KartDahaFazlaDugmesi + DahaFazlaBolumu(...).kartFazlaBasi(), KartYenidenCizDugmesi. Örnek: StandartKart.
//
//
// 5. KİTAPLIK: XKitaplik(k:)  (KitaplikBaglami.swift, KitaplikParcalari.swift)
//
//   `k.ogeler`: metinler. `KitaplikOgeDugmesi(oge) { … }` açar ve menüsünü taşır; `KitaplikResimleri(oge, enFazla:)
//   { yollar in … }` ilk sayfanın resimleridir; `KitaplikSurumSecimi(oge:)` düğmenin DIŞINA konur (iç içe düğme olmaz).
//   Getirme: `KitaplikYapistirDugmesi`, `KitaplikDosyaDugmesi`, `KitaplikBaglantiAlani`, `KitaplikDurumSatiri`,
//   `KitaplikNotSatiri`; `k.birakmaHedefi` doğruyken bırakma daveti. `KitaplikBosDurumu`, `KitaplikAcilisSeridi` de
//   bir yerde durmalıdır. Kaydırma senindir. 0, 1 ve 40 metin; uzun başlık; 900 × 600.
//
//
// 6. DENEMEK
//
//   `gh api -X POST …/mac.yml/dispatches -f 'inputs[is]=ekran' -f 'inputs[tema]=<ad>' -f 'inputs[suz]=^<ad>-'`;
//   uygulamada `--tema <ad> --pencere 1440x900`. Swift 6 uyarısız derlenir.

// MARK: - Sözleşme

/// Temanın kabuğu.
@MainActor
protocol TemaDuzeni: View {
    /// Gece sahnelerinin üstünde kabuğun kapladığı yer.
    static func gecePayi(_ pencere: CGSize) -> GecePayi
}

/// Temanın Oku'su.
@MainActor
protocol TemaOkuDuzeni: View {
    /// Metnin üstünde duran çubuğun altı: resim ve çeviri baloncuğu bunun üstüne çıkmaz (Oku alanının tepesinden, pt).
    static var ustSinir: CGFloat { get }
    init(o: OkuBaglami)
}

// MARK: - Kabuk

/// Pencerenin kabuğu: seçili temanın düzeni. Tema değişince 0,25 sn'lik çapraz solma ("Hareketi azalt"ta da solma).
/// İçerik her temada yeniden kurulur (`@State`'i silinir, `onDisappear` çalışır): bölümden gerçekten çıkınca yapılacaklar ve
/// tema değişince kalması gerekenler kabuğun dışındaki `BolumOturumu` ve `BolumSurucusu`ndadır.
struct TemaKabugu<Icerik: View>: View {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    var body: some View {
        let tema = TemaDeposu.ortak.secili
        ZStack {
            switch tema {
            case .aksam: AksamDuzen(d: d) { icerik }.transition(.opacity)
            case .pul: PulDuzen(d: d) { icerik }.transition(.opacity)
            case .kitap: KitapDuzen(d: d) { icerik }.transition(.opacity)
            case .afis: AfisDuzen(d: d) { icerik }.transition(.opacity)
            case .sahne: SahneDuzen(d: d) { icerik }.transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(Tema.Hareket.tema, value: tema)
    }
}

extension TemaKabugu where Icerik == EmptyView {
    /// Seçili temanın gece payları.
    static func gecePayi(_ pencere: CGSize) -> GecePayi {
        switch TemaDeposu.ortak.secili {
        case .aksam: AksamDuzen<EmptyView>.gecePayi(pencere)
        case .pul: PulDuzen<EmptyView>.gecePayi(pencere)
        case .kitap: KitapDuzen<EmptyView>.gecePayi(pencere)
        case .afis: AfisDuzen<EmptyView>.gecePayi(pencere)
        case .sahne: SahneDuzen<EmptyView>.gecePayi(pencere)
        }
    }
}

// MARK: - Bölümler

/// Seçili temanın Oku'su.
struct TemaOku: View {
    let o: OkuBaglami

    static var ustSinir: CGFloat {
        switch TemaDeposu.ortak.secili {
        case .aksam: AksamOku.ustSinir
        case .pul: PulOku.ustSinir
        case .kitap: KitapOku.ustSinir
        case .afis: AfisOku.ustSinir
        case .sahne: SahneOku.ustSinir
        }
    }

    var body: some View {
        switch TemaDeposu.ortak.secili {
        case .aksam: AksamOku(o: o)
        case .pul: PulOku(o: o)
        case .kitap: KitapOku(o: o)
        case .afis: AfisOku(o: o)
        case .sahne: SahneOku(o: o)
        }
    }
}

/// Seçili temanın kelime kartı.
struct TemaKarti: View {
    let k: KartBaglami

    var body: some View {
        switch TemaDeposu.ortak.secili {
        case .aksam: AksamKart(k: k)
        case .pul: PulKart(k: k)
        case .kitap: KitapKart(k: k)
        case .afis: AfisKart(k: k)
        case .sahne: SahneKart(k: k)
        }
    }
}

/// Seçili temanın Kitaplık'ı.
struct TemaKitaplik: View {
    let k: KitaplikBaglami

    var body: some View {
        switch TemaDeposu.ortak.secili {
        case .aksam: AksamKitaplik(k: k)
        case .pul: PulKitaplik(k: k)
        case .kitap: KitapKitaplik(k: k)
        case .afis: AfisKitaplik(k: k)
        case .sahne: SahneKitaplik(k: k)
        }
    }
}
#endif
