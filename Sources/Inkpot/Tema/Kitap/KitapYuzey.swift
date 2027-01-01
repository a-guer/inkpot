#if os(macOS)
import InkpotCore
import SwiftUI

// Açık kitap temasının ortak parçaları: renkler, yazılar, kitabın kendisi (yığın, sayfalar, kıvrım), resimler ve düğme
// biçimleri. Ölçüler taslaktan (1440 × 900) ve `KitapDuzeni`'nden gelir.

extension EnvironmentValues {
    /// Kitabın yayılımı; `KitapDuzen` pencereden bir kez hesaplar, sayfalar aynı ölçüyü okur.
    @Entry var kitapDuzeni: KitapDuzeni = KitapDuzeni(pencere: CGSize(width: 1440, height: 900))
}

extension View {
    /// Sol üst köşeye hizalı yığında görünümü `r` çerçevesine koyar.
    func kitapYeri(_ r: CGRect, _ hiza: Alignment = .center) -> some View {
        frame(width: max(r.width, 0), height: max(r.height, 0), alignment: hiza)
            .offset(x: r.minX, y: r.minY)
    }
}

// MARK: - Renk

enum KitapRenk {
    static var yiginAlt: Color { Tema.Renk.ikili(0xE4E4DF, 0x34302D) }
    static var yiginUst: Color { Tema.Renk.ikili(0xF1F1ED, 0x292523) }
    /// İçindekiler satırlarının ve sayfa içi ayırıcıların çizgisi.
    static var cizgi: Color { Tema.Renk.ikili(0xC9CCD0, 0x443F3B) }
    /// "Getir": bağlantı alanındaki yazı düğmesi.
    static var bordo: Color { Tema.Renk.ikili(0x8A2338, 0xE9A3B2) }

    /// Kelimenin rengiyle yazı (altyazı, tanımlık, "+"); renksiz kelimede taslağın gri mavisi.
    static func yazi(_ h: HalkaRengi) -> Color {
        h == .notr ? Tema.Renk.ikili(0x5C6470, 0xADA79D) : Tema.Renk.halkaTonu(h)
    }

    /// Büyük resmin zemini. Koyuda da açık kalır (basılı bir levha gibi, yalnız kısık): çizimler koyu çizgilidir.
    static func levha(_ h: HalkaRengi) -> AnyShapeStyle {
        let mavi = Tema.Renk.ikili(0xDCE8FA, 0xB4C5DE), turuncu = Tema.Renk.ikili(0xFCE3D2, 0xE3C3AC)
        switch h {
        case .sayilabilir: return AnyShapeStyle(mavi)
        case .sayilamaz: return AnyShapeStyle(turuncu)
        case .ikili:
            return AnyShapeStyle(LinearGradient(colors: [mavi, turuncu], startPoint: .topLeading,
                                                endPoint: .bottomTrailing))
        case .duzensiz: return AnyShapeStyle(Tema.Renk.ikili(0xE9E0F4, 0xC8BBDB))
        case .notr: return AnyShapeStyle(Tema.Renk.ikili(0xE9EBEE, 0xC6C4BF))
        }
    }

    /// Kartı açık sözcüğün metindeki zemini: levhanın rengi; koyuda sayfadan az açık.
    static func sozcukZemini(_ h: HalkaRengi) -> Color {
        switch h {
        case .sayilabilir, .ikili: Tema.Renk.ikili(0xDCE8FA, 0x26374F)
        case .sayilamaz: Tema.Renk.ikili(0xFCE3D2, 0x4A3324)
        case .duzensiz: Tema.Renk.ikili(0xE9E0F4, 0x3A3049)
        case .notr: Tema.Renk.ikili(0xE9EBEE, 0x35322F)
        }
    }

    /// Bölümün sekmesi: seçili tam renk, öbürleri %80 parlaklıkta (taslak); koyuda hepsi biraz daha kısık.
    static func sekme(_ o: DuzenBaglami.Oge, secili: Bool) -> Color {
        switch (o, secili) {
        case (.oku, true): Tema.Renk.ikili(0x2F7D5B, 0x2B7354)
        case (.oku, false): Tema.Renk.ikili(0x266449, 0x1F523C)
        case (.yol, true): Tema.Renk.ikili(0x8059AE, 0x7651A1)
        case (.yol, false): Tema.Renk.ikili(0x66478B, 0x513871)
        case (.kasaba, true): Tema.Renk.ikili(0xC89A2B, 0xB88E28)
        case (.kasaba, false): Tema.Renk.ikili(0xA07B22, 0x83651C)
        case (.hikaye, true): Tema.Renk.ikili(0x1F5FB8, 0x1D57A9)
        case (.hikaye, false): Tema.Renk.ikili(0x194C93, 0x143E78)
        case (.kitaplik, true): Tema.Renk.ikili(0xD2643C, 0xC15C37)
        case (.kitaplik, false): Tema.Renk.ikili(0xA85030, 0x8A4227)
        }
    }
}

// MARK: - Yazı

/// Taslağın iki yazısı, taslağın punto değerleriyle. (`Tema.Yazi.arayuz` Alegreya Sans'ı ayrıca büyütür; burada ölçü
/// taslaktaki gibidir.)
enum KitapYazi {
    /// Taslakta 500; macOS yazıyı tarayıcıdan kalın çizdiği için 460 aynı görünür.
    static func serif(_ punto: CGFloat, _ agirlik: CGFloat = 460) -> Font {
        Tema.yazi(.garamond, punto, [.wght: agirlik])
    }
    static func italik(_ punto: CGFloat, _ agirlik: CGFloat = 400) -> Font {
        Tema.yazi(.garamondItalik, punto, [.wght: agirlik])
    }
    static func duz(_ punto: CGFloat) -> Font { Tema.yazi(.alegreya, punto) }
    static func orta(_ punto: CGFloat) -> Font { Tema.yazi(.alegreyaOrta, punto) }
    static func kalin(_ punto: CGFloat) -> Font { Tema.yazi(.alegreyaKalin, punto) }
}

// MARK: - Kitap

/// Masadaki açık kitap: altta görünen sayfa kenarları, sayfalar ve ortadaki kıvrımın gölgesi. Yalnız süstür.
struct KitapYigini: View {
    let duzen: KitapDuzeni

    var body: some View {
        let kose = KitapDuzeni.sayfaKosesi
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: kose)
                .fill(KitapRenk.yiginAlt)
                .shadow(color: Color.black.opacity(0.45), radius: 30, x: 0, y: 30)
                .kitapYeri(duzen.yiginAlt)
            RoundedRectangle(cornerRadius: kose)
                .fill(KitapRenk.yiginUst)
                .kitapYeri(duzen.yiginUst)
            sayfalar
            kivrim
                .kitapYeri(duzen.kivrim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// İki sayfa tek kâğıttır: aralarında çizgi görünmez, ayrımı kıvrımın gölgesi yapar.
    private var sayfalar: some View {
        let sag: CGRect = duzen.sagSayfa ?? duzen.solSayfa
        return RoundedRectangle(cornerRadius: KitapDuzeni.sayfaKosesi)
            .fill(Tema.Renk.sayfa)
            .kitapYeri(duzen.solSayfa.union(sag))
    }

    private var kivrim: some View {
        let duraklar: [Gradient.Stop] = duzen.kivrimDuraklari.map { d in
            Gradient.Stop(color: Tema.Renk.ikili(0x1E232D, 0x000000, acikAlfa: d.saydamlik,
                                                 koyuAlfa: min(d.saydamlik * 2.4, 1)),
                          location: d.konum)
        }
        return Rectangle()
            .fill(LinearGradient(stops: duraklar, startPoint: .leading, endPoint: .trailing))
    }
}

// MARK: - Resim

/// Sayfada duran küçük resim. Açıkta kâğıtsız (çizim doğrudan sayfada, taslaktaki gibi); koyuda çizginin görünmesi için
/// krem daire üstünde. `raster`: çizimin hazırlandığı boy; ekrandaki boy değişince yeniden çizilmez, ölçeklenir.
struct KitapResmi: View {
    let yol: String?
    let boyut: CGFloat
    var raster: CGFloat = 96
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        let koyu: Bool = renkDuzeni == .dark
        let sekil: ResimSekli = koyu ? .daire : .serbest
        let kagit: Color? = koyu ? nil : Color.clear
        SVGResmi(yol, boyut: raster, cerceve: false, yerTutucu: false, solarak: true, sekil: sekil, kagit: kagit)
            .scaleEffect(boyut / raster)
            .frame(width: boyut, height: boyut)
    }
}

// MARK: - Düğmeler

/// Kitabın düğmeleri: 44 pt yüksek, 8 pt köşe. `dolu`: kapak renginde; `cerceve`: 1,5 pt mürekkep çerçeve; `sade`:
/// yalnız yazı (sayfanın ayağı).
struct KitapDugmesi: ButtonStyle {
    enum Tur { case dolu, cerceve, sade }

    var tur: Tur = .sade
    var yazi: CGFloat = 17
    var yukseklik: CGFloat = 44
    var yatayPay: CGFloat = 14
    var renk: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        KitapDugmeGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct KitapDugmeGovdesi<Etiket: View>: View {
    let b: KitapDugmesi
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.isEnabled) private var etkin
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var sekil: RoundedRectangle { RoundedRectangle(cornerRadius: min(8, b.yukseklik / 2)) }

    private var yaziRengi: Color {
        if let renk = b.renk { return renk }
        switch b.tur {
        case .dolu: return Tema.Renk.dugmeYazi
        case .cerceve: return Tema.Renk.murekkep
        case .sade: return Tema.Renk.soluk
        }
    }

    /// Üstüne gelme ve basılma tonu.
    private var ton: Double {
        guard etkin else { return 0 }
        if b.tur == .dolu { return basili ? 0.18 : (uzerinde ? 0.09 : 0) }
        return basili ? 0.12 : (uzerinde ? 0.06 : 0)
    }

    var body: some View {
        etiket
            .labelStyle(CizgiEtiketi())
            .font(KitapYazi.orta(b.yazi))
            .foregroundStyle(yaziRengi)
            .lineLimit(1)
            .padding(.horizontal, b.yatayPay)
            .frame(height: b.yukseklik)
            .background { zemin }
            .contentShape(sekil)
            .scaleEffect(basili && !hareketiAzalt ? 0.98 : 1)
            .opacity(etkin ? 1 : 0.5)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    private var zemin: some View {
        ZStack {
            if b.tur == .dolu { sekil.fill(Tema.Renk.dugme) }
            sekil.fill((b.tur == .dolu ? Color.white : Tema.Renk.murekkep).opacity(ton))
            if b.tur == .cerceve { sekil.strokeBorder(Tema.Renk.murekkep, lineWidth: 1.5) }
        }
    }
}

/// Yalnız simgeli kare düğme (sayfa çevirme, yazı boyutu, kapatma, ses).
struct KitapSimgeBicimi: ButtonStyle {
    var boyut: CGFloat = 34
    var simge: CGFloat = 14
    var renk: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        KitapSimgeGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct KitapSimgeGovdesi<Etiket: View>: View {
    let b: KitapSimgeBicimi
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.isEnabled) private var etkin

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: 8)
        let ton: Double = basili ? 0.12 : (uzerinde ? 0.06 : 0)
        etiket
            .font(.system(size: b.simge, weight: .medium))
            .foregroundStyle(b.renk ?? Tema.Renk.soluk)
            .frame(width: b.boyut, height: b.boyut)
            .background(sekil.fill(Tema.Renk.murekkep.opacity(etkin ? ton : 0)))
            .contentShape(sekil)
            .opacity(etkin ? 1 : 0.5)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
