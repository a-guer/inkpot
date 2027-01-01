#if os(macOS)
import InkpotCore
import SwiftUI

extension EnvironmentValues {
    /// Kelime kartının yeri (pencerenin genişliğinden, `AnaGorunum`): geniş pencerede sayfanın yanında, dar pencerede
    /// kipsel katman.
    @Entry var kartKipi: KartKipi = .kipsel
    /// Gece sahnelerinin (Yol, Kasaba, Akşam yürüyüşü) denetimlerinin üstte ve altta bırakacağı yer (`GecePayi`).
    @Entry var gecePayi: GecePayi = GecePayi()
    /// Bölümü yuvarlak köşeli bir panonun içine koyan kabuk, köşenin yarıçapını yazar: kaydırılan sayfa köşeden taşmaz
    /// (`.panoyaKirp()`). nil: pano yok. Kabuk açıkken değişmez.
    @Entry var panoKosesi: CGFloat? = nil
}

/// Yol, Kasaba ve Akşam yürüyüşü bütün pencereyi kaplar; kabuk (kenar çubuğu, sekme, dock) üstlerinde durur. Tema kabuğunun
/// kapladığı yeri söyler: sahnenin caddesi `solu`dan pencerenin sağına ortalanır, çipler ve kartlar `ust` ile `alt`ın
/// arasında kalır.
struct GecePayi: Equatable, Sendable {
    var solu: CGFloat = 0
    var ust: CGFloat = 0
    var alt: CGFloat = 0
    /// Kasaba'nın çiplerinin `ust`e eklenen payı (üst satırı alçak kabukta çipler ayın üstüne binmesin).
    var cip: CGFloat = 0
    /// Kasaba'nın caddesi sonundan bu kadar adım önce biter: son tezgâhlar alttaki kartın ve dock'un üstünde kalır.
    var yolSonu: Double = 0

    /// Gece göğündeki hilalin ortası (pencerenin üstünden): 94; Kasaba'nın çipleri oradaysa onların hemen altı. Yürüyüşte de
    /// aynıdır, iki sahne arasında ay yer değiştirmez.
    var ayOrtasi: CGFloat {
        let ay: CGFloat = 94, yaricap: CGFloat = 23, cipBoyu: CGFloat = 40
        let cipUstu = ust + 22 + cip
        return cipUstu < ay + yaricap && cipUstu + cipBoyu > ay - yaricap ? cipUstu + cipBoyu + yaricap + 6 : ay
    }
}

/// Bir temanın kabuğunu (`XDuzen(d:icerik:)`) çizmek için gereken her şey. Bölümler, rozetler ve notlar hazırdır.
@MainActor
struct DuzenBaglami {
    /// Kabuğun bölümü. `Akşam yürüyüşü` ayrı bir öğe değildir: Kasaba'dan açılır.
    enum Oge: String, CaseIterable, Sendable { case oku, yol, kasaba, hikaye, kitaplik }

    @MainActor
    struct Satir: Identifiable {
        nonisolated let id: Oge
        let ad: String
        /// SF Symbol.
        let simge: String
        let secili: Bool
        /// Kasaba: bu akşamın sönük lambaları, kelime ve çift (≤ 12, birikmiş sayı değil); yoksa nil.
        var rozet: Int? = nil
        /// Hikâye: bekleyen hikâye var (sayısız nokta).
        var nokta = false
        /// VoiceOver etiketi ("Kasaba, bu akşam 6 lamba sönük").
        let erisim: String
        /// Bölümü açar (yay ile; "Hareketi azalt"ta solma).
        let ac: () -> Void
    }

    let durum: UygulamaDurumu
    let bolum: Bolum
    let satirlar: [Satir]
    /// Yol, Kasaba ya da Akşam yürüyüşü açık: arkada gece sahnesi, ortam koyu. Kabuk kendi zeminini çizmez.
    let gece: Bool
    /// Gece sahnesi kasabanınki: kasabanın toplamı yalnız orada söylenir, Yol'da değil.
    var kasabada: Bool { gece && bolum != .yol }
    /// Pencere geniş (≥ 1080): kart yanda.
    let genis: Bool
    /// Okuyucunun üstünde kipsel kart açık: kabuk soluk, kartın örtüsünün altında.
    let kipselKart: Bool
    /// Kipsel kart ya da Yol'un kipsel katmanı (`YolKatmani`) açık: kabuk kapalı (`.kabukKapali(d)`).
    let kipselKatman: Bool
    /// Pencerenin boyu; ilk ölçümden önce sıfır.
    let pencere: CGSize

    /// Oku açık.
    var oku: Bool { bolum.okuMu }

    /// `ciftAcik`: Yol'da çift ayrıntısı açık.
    init(durum: UygulamaDurumu, pencere: CGSize, hareketiAzalt: Bool, ciftAcik: Bool = false) {
        self.durum = durum
        self.pencere = pencere
        let bolum = durum.bolum
        self.bolum = bolum
        gece = bolum == .kasaba || bolum == .yuruyus || bolum == .yol
        genis = Inkpot.kartKipi(pencereGenisligi: pencere.width) == .yanda
        kipselKart = bolum.okuMu && durum.acikKart != nil && !genis
        kipselKatman = kipselKart || (bolum == .yol && (ciftAcik || durum.acikKart != nil))

        func gec(_ degistir: @escaping () -> Void) -> () -> Void {
            { withAnimation(Tema.Hareket.uygun(hareketiAzalt), degistir) }
        }
        // Bu akşamın sönük lambaları (≤ 12; birikmiş sayı değil, K6). 0'da rozet yok.
        let sonuk = durum.aksamSayisi
        let hikaye = durum.hikayeBekliyorMu
        satirlar = [
            Satir(id: .oku, ad: "Oku", simge: "book.pages", secili: bolum.okuMu, erisim: "Oku",
                  ac: gec { durum.okuyaGit() }),
            Satir(id: .yol, ad: "Yol", simge: "lamp.desk", secili: bolum == .yol, erisim: "Yol",
                  ac: gec { durum.bolum = .yol }),
            Satir(id: .kasaba, ad: "Kasaba", simge: "house", secili: bolum == .kasaba || bolum == .yuruyus,
                  rozet: sonuk > 0 ? sonuk : nil,
                  erisim: sonuk > 0 ? "Kasaba, bu akşam \(sonuk) lamba sönük" : "Kasaba",
                  ac: gec { durum.bolum = .kasaba }),
            Satir(id: .hikaye, ad: "Hikâye", simge: "square.grid.2x2", secili: bolum == .hikaye, nokta: hikaye,
                  erisim: hikaye ? HikayeMetni.kenarErisim : "Hikâye",
                  ac: gec { durum.bolum = .hikaye }),
            Satir(id: .kitaplik, ad: "Kitaplık", simge: "books.vertical", secili: bolum == .kitaplik,
                  erisim: "Kitaplık", ac: gec { durum.bolum = .kitaplik }),
        ]
    }

    func satir(_ o: Oge) -> Satir { satirlar.first { $0.id == o } ?? satirlar[0] }
}

/// Bölüm düğmesi: içeriği ve biçimi (`.buttonStyle`) tema çizer; açma, VoiceOver etiketi ve seçili hâli hazırdır.
struct BolumDugmesi<Etiket: View>: View {
    let satir: DuzenBaglami.Satir
    @ViewBuilder let etiket: Etiket

    init(_ satir: DuzenBaglami.Satir, @ViewBuilder etiket: () -> Etiket) {
        self.satir = satir
        self.etiket = etiket()
    }

    var body: some View {
        Button(action: satir.ac) { etiket }
            .accessibilityLabel(satir.erisim)
            .accessibilityAddTraits(satir.secili ? .isSelected : [])
    }
}

/// Kabuğun kutuları: kasabada kasabanın toplamı, yoksa "Bu oturumda N yeni ev"; altında örnek kitaplık ya da bağlantı
/// notu. Hiçbiri yoksa boş. Tema bir köşeye koyar. Kendi yerleşimini çizen tema tek tek kullanır: `KenarSayaci`,
/// `KenarNotu`.
struct KenarNotlari: View {
    let d: DuzenBaglami

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            KenarSayaci(d: d)
            KenarNotu(d: d)
                .padding(.top, KenarNotu.gorunur(d) ? 6 : 0)
        }
    }
}

/// Kasabada kasabanın toplamı, yoksa bu oturumda kartı açılan kelimeler; ikisi de yoksa boş.
struct KenarSayaci: View {
    let d: DuzenBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            if d.kasabada {
                KasabaToplamKarti(toplam: kasabaToplami(kasaba: d.durum.kasaba, sehir: d.durum.kasabaSehir))
                    .transition(.opacity)
            } else if !d.durum.oturumKelimeleri.isEmpty {
                OturumKutusu(anahtarlar: d.durum.oturumKelimeleri, kelimeler: d.durum.kelimeler)
                    .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.oturumKelimeleri)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.kasabada)
    }
}

/// Örnek kitaplık notu ya da "Bağlantı gerekli" (Ayarlar düğmesiyle); gerekmiyorsa boş. Her kabuk bir yerde göstermek
/// zorundadır: bağlantısız uygulama resim çizemez.
struct KenarNotu: View {
    let d: DuzenBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Gösterilecek not var.
    static func gorunur(_ d: DuzenBaglami) -> Bool {
        d.durum.yuklendi && (d.durum.ornekModu || !d.durum.ayarlarTamam)
    }

    var body: some View {
        ZStack {
            if d.durum.yuklendi && d.durum.ornekModu {
                KenarOrnekNotu(kurulamadi: d.durum.ornekKurulamadi)
                    .transition(.opacity)
            } else if d.durum.yuklendi && !d.durum.ayarlarTamam {
                BaglantiNotu(erisimYok: d.durum.anahtarErisimiYok)
                    .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.ayarlarTamam)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.anahtarErisimiYok)
    }
}

extension View {
    /// Kaydırma görünümü kabuğun panosunun yuvarlak köşelerinde biter (`panoKosesi`); panosuz kabukta kendi kenarında.
    func panoyaKirp() -> some View { modifier(PanoKirpmasi()) }

    /// Kipsel katman açıkken kabuk kapalıdır; yandaki kart kabuğu kapatmaz. Oku'daki kartın arkasında ayrıca soluktur,
    /// `bulanik` ise sayfa gibi bulanık (pencere kenarına dayanmayan kabukta). Yol'da karartma katmanın örtüsündendir.
    func kabukKapali(_ d: DuzenBaglami, bulanik: Bool = false) -> some View {
        modifier(KabukKapali(kapali: d.kipselKatman, soluk: d.kipselKart, bulanik: bulanik))
    }
}

private struct PanoKirpmasi: ViewModifier {
    @Environment(\.panoKosesi) private var kose

    @ViewBuilder
    func body(content: Content) -> some View {
        if let kose {
            content
                // Kaydırma çubuğu da köşelerin arasında kalır.
                .contentMargins(.vertical, kose, for: .scrollIndicators)
                .clipShape(RoundedRectangle(cornerRadius: kose, style: .continuous))
        } else {
            content
        }
    }
}

private struct KabukKapali: ViewModifier {
    let kapali: Bool
    let soluk: Bool
    let bulanik: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    func body(content: Content) -> some View {
        content
            .disabled(kapali)
            .blur(radius: soluk && bulanik ? 3 : 0)
            .opacity(soluk ? 0.7 : 1)
            .accessibilityHidden(kapali)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: kapali)
    }
}
#endif
