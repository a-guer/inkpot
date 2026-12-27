#if os(macOS)
import CoreText
import InkpotCore
import SwiftUI

// Afiş'in ortak dili: dev yazı ve ölçüsü, düz köşeli düğmeler, iki parçalı seçim. Ölçüler 1440×900 taslaktan
// (docs/tasarim/temalar/afis-*.png), yerleşim `InkpotCore/Tema/Afis*.swift`ten.

// MARK: - Yazı

enum AfisYazi {
    /// Dev yazının harf aralığı (em).
    static let devAralik: CGFloat = -0.045

    private static let olcuPuntosu: CGFloat = 100
    private static var devEksen: [Tema.Eksen: CGFloat] { [.wght: 850, .wdth: 125] }

    /// Afişin dev yazısı: Archivo, en geniş ve 850 ağırlık.
    static func dev(_ boyut: CGFloat) -> Font { Tema.yazi(.archivo, boyut, devEksen) }

    /// Arayüz yazısı, tam ağırlıkla (taslak 550, 650, 750, 800 kullanır).
    static func metin(_ boyut: CGFloat, _ agirlik: CGFloat = 650, en: CGFloat = 100) -> Font {
        Tema.yazi(.archivo, boyut, [.wght: agirlik, .wdth: en])
    }

    /// Dev yazının 1 puntodaki eni (harf aralığı dahil).
    static func devEni(_ metin: String, aralik: CGFloat = devAralik) -> CGFloat {
        en(metin, Tema.degiskenCT(.archivo, boyut: olcuPuntosu, eksenler: devEksen), aralik: aralik)
    }

    /// Arayüz yazısının `boyut` puntodaki eni, pt.
    static func metinEni(_ metin: String, _ boyut: CGFloat, _ agirlik: CGFloat, en genislik: CGFloat = 100,
                         aralik: CGFloat = 0) -> CGFloat {
        let ct = Tema.degiskenCT(.archivo, boyut: olcuPuntosu, eksenler: [.wght: agirlik, .wdth: genislik])
        return en(metin, ct, aralik: aralik) * boyut
    }

    private static func en(_ metin: String, _ ct: CTFont?, aralik: CGFloat) -> CGFloat {
        guard !metin.isEmpty else { return 0 }
        guard let ct else { return CGFloat(metin.count) * 0.62 }
        let nitelik: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): ct,
            NSAttributedString.Key(kCTKernAttributeName as String): NSNumber(value: Double(aralik * olcuPuntosu)),
        ]
        let dizgi = NSAttributedString(string: metin, attributes: nitelik)
        let satir = CTLineCreateWithAttributedString(dizgi as CFAttributedString)
        return CGFloat(CTLineGetTypographicBounds(satir, nil, nil, nil)) / olcuPuntosu
    }

    /// Dev kelimenin (ya da öbeğin) `alan`daki boyu.
    static func kelimeBoyu(_ metin: String, alan: CGSize, enCok: CGFloat = 106) -> AfisKelimeBoyu {
        let enler: [CGFloat] = sozcukler(metin).map { devEni($0) }
        let bosluk = devEni("n n") - 2 * devEni("n")
        return afisKelimeBoyu(sozcukEnleri: enler, boslukEni: bosluk, olcuPuntosu: 1, genislik: alan.width,
                              yukseklik: alan.height, enCok: enCok)
    }

    static func sozcukler(_ metin: String) -> [String] { metin.split(separator: " ").map { String($0) } }
}

/// Bir ya da iki satırlık dev kelime; satır yüksekliği punto × 0,95.
struct AfisDevKelime: View {
    let metin: String
    let boy: AfisKelimeBoyu

    private var satirlar: [String] {
        let s = AfisYazi.sozcukler(metin)
        guard let k = boy.kirilma, k > 0, k < s.count else { return [s.joined(separator: " ")] }
        return [s[..<k].joined(separator: " "), s[k...].joined(separator: " ")]
    }

    var body: some View {
        let punto = boy.punto * boy.sikisma
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(satirlar.enumerated()), id: \.offset) { _, satir in
                Text(verbatim: satir)
                    .font(AfisYazi.dev(punto))
                    .tracking(AfisYazi.devAralik * punto)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(height: punto * 0.95)
            }
        }
        .environment(\.locale, ingilizceYerel)
    }
}

// MARK: - Yerleştirme

extension View {
    /// Sol üst köşesi yığının sol üstü olan `ZStack(alignment: .topLeading)`te verilen çerçeveye koyar.
    func afisYeri(_ r: CGRect, _ hiza: Alignment = .topLeading) -> some View {
        frame(width: max(r.width, 0), height: max(r.height, 0), alignment: hiza)
            .offset(x: r.minX, y: r.minY)
    }
}

// MARK: - Renk

enum AfisRengi {
    /// Ray, şerit ve siyah yazı; iki görünümde de aynı.
    static var siyah: Color { Tema.Renk.sabit(0x0E1116) }
    static var beyaz: Color { Tema.Renk.sabit(0xFFFFFF) }
    static var sari: Color { Tema.Renk.sabit(0xFFCB2E) }
    /// İkinci düğmenin zemini.
    static var gri: Color { Tema.Renk.ikili(0xECEEF1, 0x2A313C) }
    /// Anlayış çubuğunun boş kısmı.
    static var iz: Color { Tema.Renk.ikili(0xE4E7EB, 0x2F3743) }
}

// MARK: - Düğmeler

/// Afiş'in düğmesi: köşesiz, düz renk. Üstüne gelince ve basılınca yazı renginde ton; basılınca hafifçe küçülür
/// ("Hareketi azalt"ta yalnız ton); kapalıyken soluk. `zemin` `.clear` ise yalnız yazı.
struct AfisDugme: ButtonStyle {
    var zemin: Color
    var yazi: Color
    var yukseklik: CGFloat = 44
    var yatayPay: CGFloat = 18
    var punto: CGFloat = 15
    /// `Label` simgesinin boyu ve yazıya uzaklığı.
    var simge: CGFloat = 18
    var aralik: CGFloat = 9
    /// Verilirse en sabittir (simge düğmesi).
    var en: CGFloat? = nil

    func makeBody(configuration: Configuration) -> some View {
        Govde(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let b: AfisDugme
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
        @Environment(\.isEnabled) private var etkin

        private var ton: Double {
            guard etkin else { return 0 }
            return basili ? 0.18 : (uzerinde ? 0.09 : 0)
        }

        var body: some View {
            etiket
                .labelStyle(AfisEtiket(simge: b.simge, aralik: b.aralik))
                .font(AfisYazi.metin(b.punto))
                .foregroundStyle(b.yazi)
                .lineLimit(1)
                .padding(.horizontal, b.en == nil ? b.yatayPay : 0)
                .frame(width: b.en, height: b.yukseklik)
                // Kenar yok: yoksa pencerenin tepesine yakın düğmenin zemini başlık çubuğunun altına uzar.
                .background(b.zemin, ignoresSafeAreaEdges: [])
                .overlay { b.yazi.opacity(ton).allowsHitTesting(false) }
                .contentShape(Rectangle())
                .scaleEffect(basili && !hareketiAzalt ? 0.98 : 1)
                .opacity(etkin ? 1 : 0.45)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}

/// Simgesi yazısından büyük etiket.
struct AfisEtiket: LabelStyle {
    let simge: CGFloat
    let aralik: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: aralik) {
            configuration.icon.font(.system(size: simge * 0.9, weight: .semibold))
            configuration.title
        }
    }
}

/// Yalnız basılınca ve üstüne gelince tonu değişen büyük alan (kutu, afiş, şerit parçası).
struct AfisAlanBicimi: ButtonStyle {
    var ton: Color = AfisRengi.siyah

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed, ton: ton)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        let ton: Color
        @State private var uzerinde = false

        var body: some View {
            etiket
                .overlay { ton.opacity(basili ? 0.12 : (uzerinde ? 0.05 : 0)).allowsHitTesting(false) }
                .contentShape(Rectangle())
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}

// MARK: - Simgeler

/// Rayın çizgi simgeleri: taslaktakilerin aynısı (24'lük kutuda, 2,2 kalınlık). SF Symbols karşılıkları farklı görünüyor.
struct AfisSimgesi: View {
    enum Ad { case oku, kasaba, hikaye, kitaplik }
    let ad: Ad
    let boyut: CGFloat
    /// 24'lük kutudaki çizgi kalınlığı.
    var kalinlik: CGFloat = 2.2

    var body: some View {
        AfisSimgeCizgisi(ad: ad)
            .stroke(style: StrokeStyle(lineWidth: kalinlik * boyut / 24, lineCap: .round, lineJoin: .round))
            .frame(width: boyut, height: boyut)
            .accessibilityHidden(true)
    }
}

private struct AfisSimgeCizgisi: Shape {
    let ad: AfisSimgesi.Ad

    func path(in r: CGRect) -> Path {
        var p = Path()
        func n(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        switch ad {
        case .oku:
            p.move(to: n(2, 5))
            p.addCurve(to: n(12, 6), control1: n(5, 4), control2: n(8, 4))
            p.addCurve(to: n(22, 5), control1: n(16, 4), control2: n(19, 4))
            p.addLine(to: n(22, 19))
            p.addCurve(to: n(12, 20), control1: n(19, 18), control2: n(16, 18))
            p.addCurve(to: n(2, 19), control1: n(8, 18), control2: n(5, 18))
            p.closeSubpath()
            p.move(to: n(12, 6))
            p.addLine(to: n(12, 20))
        case .kasaba:
            p.addLines([n(3, 11), n(8, 6), n(13, 11), n(13, 20), n(3, 20)])
            p.closeSubpath()
            p.addLines([n(13, 13), n(17, 9), n(21, 13), n(21, 20), n(13, 20)])
        case .hikaye:
            for x: CGFloat in [3, 13] {
                for y: CGFloat in [4, 13] {
                    p.addRoundedRect(in: CGRect(x: x, y: y, width: 8, height: 7), cornerSize: CGSize(width: 1.5, height: 1.5))
                }
            }
        case .kitaplik:
            p.addRect(CGRect(x: 4, y: 4, width: 4, height: 16))
            p.addRect(CGRect(x: 10, y: 4, width: 4, height: 16))
            p.addLines([n(16, 5), n(19.5, 4), n(22.5, 19), n(19, 20)])
            p.closeSubpath()
        }
        let s = min(r.width, r.height) / 24
        return p.applying(CGAffineTransform(a: s, b: 0, c: 0, d: s, tx: r.minX, ty: r.minY))
    }
}

// MARK: - Asıl / Kolay

/// İki parçalı köşesiz "Asıl | Kolay": seçili parça yazı renginde dolu. Oku'da ve Kitaplık kutusunda.
struct AfisSurumSecimi: View {
    let kolay: Bool
    var hazirlaniyor = false
    /// Seçili parçanın dolgusu ve seçilmeyenin yazısı.
    let dolu: Color
    /// Seçili parçanın yazısı.
    let doluYazi: Color
    /// Seçilmeyen parçanın zemini.
    let iz: Color
    var yukseklik: CGFloat = 36
    var punto: CGFloat = 14
    var yatayPay: CGFloat = 14
    let sec: (Bool) -> Void

    var body: some View {
        HStack(spacing: 0) {
            parca(kolay: false)
            parca(kolay: true)
        }
        .animation(Tema.Hareket.solma, value: kolay)
        .animation(Tema.Hareket.solma, value: hazirlaniyor)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Metin sürümü"))
    }

    private func parca(kolay surum: Bool) -> some View {
        let secili = surum == kolay
        let etiket = surumEtiketi(kolay: surum, yuzde: nil)
        return Button { if !secili { sec(surum) } } label: {
            HStack(spacing: 6) {
                if surum && hazirlaniyor {
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityHidden(true)
                }
                Text(etiket.metin).fixedSize()
            }
        }
        .buttonStyle(AfisDugme(zemin: secili ? dolu : iz, yazi: secili ? doluYazi : dolu, yukseklik: yukseklik,
                               yatayPay: yatayPay, punto: punto))
        .accessibilityLabel(Text(etiket.erisim))
        .accessibilityAddTraits(secili ? .isSelected : [])
    }
}
#endif
