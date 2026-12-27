#if os(macOS)
import InkpotCore
import SwiftUI

/// Bir temanın küçük canlı önizlemesi (Ayarlar › Görünüm): yerleşimin küçük çizimi; renkler temanın paletinden, yazı
/// temanın kendi yazısıyla. Seçili temadan bağımsızdır; Akşam dışındakiler sistemin açık / koyu görünümünü izler.
struct TemaOnizleme: View {
    let tema: TemaKimligi
    @Environment(\.colorScheme) private var renkDuzeni

    private static let tasarimBoyu: CGFloat = 128

    private var koyu: Bool { tema.hepKoyu || renkDuzeni == .dark }

    private func renk(_ yol: KeyPath<TemaPaleti, RenkCifti>) -> Color {
        let c = TemaPaleti.palet(tema)[keyPath: yol]
        return Tema.Renk.sabit(koyu ? c.koyu : c.acik)
    }

    var body: some View {
        GeometryReader { g in
            // Çizimler 128 pt yüksekliğe göredir; daha küçük kutuda oranları bozulmadan küçülür.
            let olcek = g.size.height / Self.tasarimBoyu
            let en = g.size.width / max(olcek, 0.01), boy = Self.tasarimBoyu
            ZStack(alignment: .topLeading) {
                renk(\.zemin)
                switch tema {
                case .aksam: aksam(en, boy)
                case .pul: pul(en, boy)
                case .kitap: kitap(en, boy)
                case .afis: afis(en, boy)
                case .sahne: sahne(en, boy)
                }
            }
            .frame(width: en, height: boy, alignment: .topLeading)
            .scaleEffect(olcek, anchor: .topLeading)
        }
        .environment(\.locale, Locale(identifier: "en"))
        .accessibilityHidden(true)
    }

    // MARK: Parçalar

    private func kelime(_ boyut: CGFloat, _ metin: String = "bicycle") -> some View {
        Text(verbatim: metin)
            .font(Tema.Yazi.baslik(boyut, tema: tema))
            .lineLimit(1)
            .fixedSize()
    }

    /// Sayfadaki yazı satırları: temanın yazısı bu boyda okunmaz, ince çizgiler yerini tutar.
    private func satirlar(_ oranlar: [CGFloat], en: CGFloat, renk r: Color, aralik: CGFloat = 6) -> some View {
        VStack(alignment: .leading, spacing: aralik) {
            ForEach(Array(oranlar.enumerated()), id: \.offset) { _, o in
                Capsule().fill(r.opacity(0.42)).frame(width: en * o, height: 3)
            }
        }
    }

    private func nokta(_ r: Color, _ cap: CGFloat) -> some View {
        Circle().fill(Tema.Renk.resimKagidi)
            .overlay(Circle().strokeBorder(r, lineWidth: max(1.5, cap * 0.08)))
            .frame(width: cap, height: cap)
    }

    // MARK: Akşam: gece sahnesi, yüzen kâğıt, altta rıhtım

    private func aksam(_ en: CGFloat, _ boy: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [renk(\.zemin), Tema.Renk.sabit(0x342E66), Tema.Renk.sabit(0x6A4A7C)],
                           startPoint: .top, endPoint: .bottom)
            Circle().fill(Tema.Renk.sabit(0xFFF1CF)).frame(width: 13, height: 13).offset(x: en - 30, y: 10)
            ForEach(0..<9, id: \.self) { i in
                Circle().fill(.white.opacity(0.7)).frame(width: 1.5, height: 1.5)
                    .offset(x: en * CGFloat((i * 37 + 11) % 100) / 100, y: CGFloat((i * 13 + 6) % 34))
            }
            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(renk(\.sayfa))
                .overlay(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 8) {
                        kelime(13).foregroundStyle(renk(\.murekkep))
                        satirlar([0.9, 1, 0.7, 0.95], en: en * 0.36, renk: renk(\.murekkep))
                    }
                    .padding(9)
                }
                .frame(width: en * 0.48, height: boy * 0.62)
                .offset(x: en * 0.07, y: boy * 0.13)
            RoundedRectangle(cornerRadius: 7, style: .continuous).fill(renk(\.sayfa))
                .overlay { nokta(renk(\.sayilabilir), 34) }
                .frame(width: en * 0.32, height: boy * 0.62)
                .offset(x: en * 0.60, y: boy * 0.13)
            Capsule().fill(.white.opacity(0.16)).frame(width: en * 0.52, height: 12)
                .overlay(alignment: .leading) { Capsule().fill(renk(\.dugme)).frame(width: en * 0.14, height: 12) }
                .offset(x: en * 0.24, y: boy - 20)
        }
    }

    // MARK: Pul: yeşil masa, beyaz sayfa, pul duvarı

    private func pul(_ en: CGFloat, _ boy: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            kelime(11, "Inkpot").foregroundStyle(renk(\.zeminYazi)).offset(x: 10, y: 7)
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(renk(\.sayfa))
                .overlay(alignment: .topLeading) {
                    satirlar([0.8, 1, 0.65, 0.95, 0.75, 1], en: en * 0.42, renk: renk(\.murekkep), aralik: 8).padding(10)
                }
                .frame(width: en * 0.52, height: boy - 38)
                .offset(x: 10, y: 28)
            let tonlar: [UInt32] = [0xF5C445, 0xEE8A5B, 0x7FB6D9, 0xF2A7B5, 0x9CC9A0, 0xC5A9E0, 0xF7DE8D, 0x8CC7C1, 0xE9B27C]
            ForEach(0..<9, id: \.self) { i in
                Rectangle().fill(Tema.Renk.sabit(0xFFFDF8))
                    .overlay { Rectangle().fill(Tema.Renk.sabit(tonlar[i])).padding(2.5) }
                    .frame(width: en * 0.11, height: 25)
                    .rotationEffect(.degrees(i % 2 == 0 ? -1.5 : 1.5))
                    .offset(x: en * (0.60 + 0.125 * CGFloat(i % 3)), y: 28 + CGFloat(i / 3) * 31)
            }
        }
    }

    // MARK: Açık kitap: iki sayfa, kenarda resimler

    private func kitap(_ en: CGFloat, _ boy: CGFloat) -> some View {
        let sayfaEni = en * 0.43
        return HStack(spacing: 0) {
            Rectangle().fill(renk(\.sayfa))
                .overlay(alignment: .topLeading) {
                    HStack(alignment: .top, spacing: 7) {
                        VStack(spacing: 14) {
                            nokta(renk(\.sayilabilir), 15)
                            nokta(renk(\.sayilamaz), 15)
                        }
                        satirlar([1, 0.9, 1, 0.8, 0.95, 0.6], en: sayfaEni * 0.58, renk: renk(\.murekkep), aralik: 7)
                    }
                    .padding(9)
                }
                .frame(width: sayfaEni)
            LinearGradient(colors: [.black.opacity(0.22), .black.opacity(0.02)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 5)
                .background(renk(\.sayfa))
            Rectangle().fill(renk(\.sayfa))
                .overlay {
                    VStack(spacing: 7) {
                        nokta(renk(\.sayilabilir), 40)
                        kelime(15).foregroundStyle(renk(\.murekkep))
                    }
                }
                .frame(width: sayfaEni)
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .frame(width: en, height: boy - 24)
        .offset(y: 12)
    }

    // MARK: Afiş: siyah şerit, renkli afiş, beyaz metin

    private func afis(_ en: CGFloat, _ boy: CGFloat) -> some View {
        HStack(spacing: 0) {
            Tema.Renk.sabit(0x0F1216).frame(width: en * 0.08)
            ZStack(alignment: .topLeading) {
                // Taslaktaki afiş: taşan açık daire, resim, altta dev kelime ve siyah şerit.
                Tema.Renk.sabit(koyu ? 0x2A66F0 : 0x2B6BFF)
                Circle().fill(Tema.Renk.sabit(koyu ? 0x8FB6F2 : 0x9CC3FF))
                    .frame(width: boy * 0.72, height: boy * 0.72)
                    .offset(x: en * 0.13, y: -boy * 0.08)
                nokta(.white, boy * 0.44).offset(x: en * 0.21, y: boy * 0.08)
                kelime(16, "bicycle").tracking(-0.7).foregroundStyle(.white).offset(x: 7, y: boy * 0.57)
                Tema.Renk.sabit(0x0F1216).frame(height: boy * 0.16).offset(y: boy * 0.84)
            }
            .frame(width: en * 0.48)
            .clipped()
            ZStack(alignment: .topLeading) {
                renk(\.sayfa)
                satirlar([0.9, 1, 0.7, 1, 0.85, 0.95, 0.5], en: en * 0.32, renk: renk(\.murekkep), aralik: 9)
                    .padding(11)
            }
        }
    }

    // MARK: Sahne: düz zeminde üç büyük daire, cam halkada kocaman resim, tek cümle

    private func sahne(_ en: CGFloat, _ boy: CGFloat) -> some View {
        let taslak = CGSize(width: 1440, height: 900)
        let k = max(en / taslak.width, boy / taslak.height)
        let daireler: [CGRect] = sahneDaireleri(pencere: taslak, kitaplik: false)
        let renkler: [UInt32] = koyu ? [0x24437A, 0x3B3566, 0x5B4A34] : [0x8DBDF3, 0xC7B8EA, 0xFFD98A]
        return ZStack(alignment: .topLeading) {
            ForEach(0..<renkler.count, id: \.self) { i in
                if daireler.indices.contains(i) {
                    Circle().fill(Tema.Renk.sabit(renkler[i]))
                        .frame(width: daireler[i].width * k, height: daireler[i].height * k)
                        .offset(x: daireler[i].minX * k, y: daireler[i].minY * k)
                }
            }
            VStack(spacing: 6) {
                Circle().fill(.white.opacity(koyu ? 0.12 : 0.5))
                    .overlay { nokta(renk(\.sayilabilir), 44) }
                    .overlay { Circle().strokeBorder(.white.opacity(koyu ? 0.3 : 0.9), lineWidth: 1) }
                    .frame(width: 54, height: 54)
                kelime(12, "Her bicycle is old.").foregroundStyle(renk(\.zeminYazi))
                Capsule().fill(.white.opacity(koyu ? 0.12 : 0.55)).frame(width: 46, height: 13)
                    .overlay { Capsule().fill(renk(\.dugme)).frame(width: 20, height: 9) }
            }
            .frame(width: en, height: boy)
        }
        .frame(width: en, height: boy, alignment: .topLeading)
        .clipped()
    }
}
#endif
