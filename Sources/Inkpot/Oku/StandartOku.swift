#if os(macOS)
import InkpotCore
import SwiftUI

/// Ortak Oku (kendi düzenini çizmeyen tema bunu kullanır; tuvaldeki `Main.dc.html`): cam araç çubuğu ve kâğıt sayfa.
/// Geniş pencerede kart açılınca kâğıt sola çekilir, kart sağında durur.
struct StandartOku: TemaOkuDuzeni {
    let o: OkuBaglami
    /// Kâğıdın sütununun ve bütün Oku alanının genişliği.
    @State private var genislik: CGFloat = 0
    @State private var alan: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(o: OkuBaglami) { self.o = o }

    /// Kâğıdın en çok genişliği ve araç çubuğunun yüksekliği (tuval).
    static let kagitGenisligi: CGFloat = 820
    static let cubukYuksekligi: CGFloat = 56
    static let yanPay: CGFloat = 24
    static var kagidaKadar: CGFloat { AnaGorunum.kenarPayi + cubukYuksekligi + 22 }
    /// Baloncuk ve çeviri bu çizginin üstüne çıkmaz (araç çubuğunun altı).
    static var ustSinir: CGFloat { AnaGorunum.kenarPayi + cubukYuksekligi + 8 }

    var body: some View {
        ZStack(alignment: .top) {
            HStack(spacing: 0) {
                OkuKaydirma(o) {
                    kagit
                        .padding(.top, Self.kagidaKadar)
                        .padding(.horizontal, Self.yanPay)
                        .padding(.bottom, 32)
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { genislik = $0 }
                if o.kartYanda {
                    OkuKarti(o)
                        .frame(width: min(max(alan * 0.4, 330), 396))
                        .padding(.top, Self.kagidaKadar)
                        .padding(.trailing, Self.yanPay)
                        .padding(.bottom, Self.yanPay)
                        .transition(hareketiAzalt ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                }
            }
            AracCubugu(o: o)
                .padding(.top, AnaGorunum.kenarPayi)
                .padding(.horizontal, Self.yanPay)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { alan = $0 }
    }

    private var kagit: some View {
        // Dar sütunda (kart yanda açık) kâğıdın iç payı da daralır: satır başına yeterince sözcük kalsın.
        let pay: CGFloat = genislik > 0 && genislik < 520 ? 24 : (genislik > 0 && genislik < 700 ? 36 : 72)
        return VStack(alignment: .leading, spacing: 0) {
            OkuMetni(o)
            MetninSonu(o)
            ayak.padding(.top, 30)
        }
        .padding(.top, 56)
        .padding(.horizontal, pay)
        .padding(.bottom, 40)
        .frame(maxWidth: Self.kagitGenisligi)
        .background {
            let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
            sekil.fill(Tema.Renk.sayfa)
                .shadow(color: Color.black.opacity(0.10), radius: 30, y: 20)
                .overlay { sekil.strokeBorder(Tema.Renk.murekkep.opacity(0.05), lineWidth: 0.5) }
                .okuBosTiklama(o)
        }
        .overlay(alignment: .top) { OkuSeridi(o: o).padding(.top, 14) }
        .overlay(alignment: .topLeading) {
            OkuKolayCipi(o: o)
                .padding(.top, 16)
                .padding(.leading, 20)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))
    }

    private var ayak: some View {
        HStack(spacing: 12) {
            Text(genislik > 0 && genislik < 700 ? "Sayfa \(o.sayfa + 1) / \(o.toplam)"
                 : "Sayfa \(o.sayfa + 1) / \(o.toplam) · Tıkla: kartı açılır.")
                .font(Tema.Yazi.arayuz(13))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.soluk)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            OkuOncekiDugmesi(o: o)
                .buttonStyle(.tema(.cam()))
            OkuSonrakiDugmesi(o: o)
                .buttonStyle(.tema(.dolu))
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 20)
        .overlay(alignment: .top) {
            Rectangle().fill(Tema.Renk.ayirici).frame(height: 0.5)
        }
    }
}

// MARK: - Araç çubuğu

/// Tuvaldeki cam araç çubuğu: başlık, anlayış yüzdesi, sayfa göstergesi, Dinle, Kolaylaştır, yazı boyutu. Denetimler
/// tuvaldeki gibi 40 pt cam kapsül/daire; çubuğun köşesiyle eş merkezli durmak için sağda 8 pt pay.
private struct AracCubugu: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(o.baslik)
                    .font(Tema.Yazi.baslik(18, agirlik: 600))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .environment(\.locale, ingilizceYerel)
                    .accessibilityAddTraits(.isHeader)
                // E-kitapta açık bölüm; tıklanınca bölüm listesi satırın altında açılır (R4-17).
                OkuBolumDugmesi(o: o)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            OkuAnlayis(o: o)
                .padding(.horizontal, 6)

            Text("\(o.sayfa + 1) / \(o.toplam)")
                .font(Tema.Yazi.arayuz(13, .medium))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.ikincil)
                .contentTransition(.numericText())
                .padding(.horizontal, 8)
                .accessibilityLabel(Text("Sayfa \(o.sayfa + 1) / \(o.toplam)"))

            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    OkuDinleDugmesi(o: o)
                        .buttonStyle(OkuDenetimBicimi(vurgulu: o.dinleme == .okunuyor))
                    OkuKolayDenetimi(o: o)
                    OkuCiftDugmesi(o: o)
                        .buttonStyle(CamDaireBicimi(boyut: 40))
                    OkuBoyutDugmesi(o: o)
                        .buttonStyle(CamDaireBicimi(boyut: 40))
                }
            }
        }
        // Kipsel kart açıkken içerik bulanıklaşır, cam çubuk solar (örtünün altında geri çekilir).
        .kartBulaniklastir(3, saydamlik: 0.5)
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .frame(height: StandartOku.cubukYuksekligi)
        .frame(maxWidth: StandartOku.kagitGenisligi)
        .camYuzey(RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 15, y: 8)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzde)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.yuzdeNotu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.bolumKonumu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }
}
#endif
