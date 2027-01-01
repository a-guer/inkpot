#if os(macOS)
import InkpotCore
import SwiftUI

/// Yürüyüşün eş ya da zıt anlamlı çifti: rıhtımda iki fener. Soldaki yanıktır ve sözcüğünü söyler; sağdaki "Göster"le
/// yanar. Aradaki işaret zıtta ↔, eş anlamlıda ≈. Türkçesi ve notu yalnız cevapta görünür. Kart ve düğmeler kelime
/// kartınınkilerdir; ses yoktur.
struct CiftKartiGorunumu: View {
    let cift: YuruyusCifti
    let gosterildi: Bool
    let olcu: YuruyusOlcu
    let goster: () -> Void
    let cevapla: (Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// İki fener yan yana sığmayan dar kartta çapları.
    private static let darFener: CGFloat = 118

    var body: some View {
        VStack(spacing: olcu.aralik) {
            HStack(spacing: 6) {
                CizgiSimge(.cift, 16)
                    .accessibilityHidden(true)
                Text(verbatim: "rıhtımda bir çift fener")
                    .font(Tema.Yazi.arayuz(13, .semibold))
            }
            .foregroundStyle(Tema.AcikKart.soluk)
            .accessibilityElement(children: .combine)
            ViewThatFits(in: .horizontal) {
                fenerler(olcu.fener)
                fenerler(Self.darFener)
            }
            // Kelime kartının resmiyle aynı yer: karttan karta geçerken düğmeler oynamaz.
            .frame(minHeight: olcu.resimAlani)
            if gosterildi {
                cevap
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: 10)))
            } else {
                YuruyusSoruBlogu(soru: cift.soru, ipucu: cift.ipucu, olcu: olcu, goster: goster)
                    .transition(.opacity)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.top, olcu.kartUst)
        .padding(.horizontal, 30)
        .padding(.bottom, olcu.kartAlt)
        .frame(maxWidth: .infinity)
        .modifier(YuruyusCami())
        .accessibilityElement(children: .contain)
    }

    private func fenerler(_ cap: CGFloat) -> some View {
        HStack(spacing: 14) {
            CiftFeneri(soz: cift.on, cap: cap, olcu: olcu)
            Text(verbatim: cift.isaret)
                .font(Tema.Yazi.arayuz(30, .medium))
                .foregroundStyle(Tema.AcikKart.soluk)
                .frame(width: 34)
                .accessibilityLabel(Text(verbatim: cift.isaretAdi))
            CiftFeneri(soz: gosterildi ? cift.arkalar.first ?? cift.arka : nil, cap: cap, olcu: olcu)
        }
        .accessibilityElement(children: .contain)
    }

    private var cevap: some View {
        VStack(spacing: olcu.aralik) {
            VStack(spacing: 6) {
                if let turkce = cift.turkceSatiri {
                    Text(verbatim: turkce)
                        .font(Tema.Yazi.baslik(olcu.soru, agirlik: 600))
                        .foregroundStyle(Tema.AcikKart.murekkep)
                }
                if let ingilizce = cift.ingilizceSatiri {
                    Text(verbatim: ingilizce)
                        .font(Tema.Yazi.baslik(olcu.anlam, agirlik: 500, italik: true))
                        .foregroundStyle(Tema.AcikKart.ikincil)
                        .environment(\.locale, ingilizceYerel)
                }
                if let not = cift.not {
                    Text(verbatim: not)
                        .font(Tema.Yazi.arayuz(13.5))
                        .foregroundStyle(Tema.AcikKart.ikincil)
                        .lineSpacing(2)
                        .frame(maxWidth: 380)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            YuruyusCevapDugmeleri(cevapla: cevapla)
        }
    }
}

/// Bir fener: yanıkken sıcak ışığın içinde sözcük, sönükken "?". Uzun söz küçülür; yalnız çok sözcüklü olan iki satıra iner.
private struct CiftFeneri: View {
    /// nil: sönük.
    let soz: String?
    let cap: CGFloat
    let olcu: YuruyusOlcu

    var body: some View {
        let yanik = soz != nil
        ZStack {
            Circle()
                .fill(AksamRenkleri.amberIsilti(0.6))
                .frame(width: cap + 16, height: cap + 16)
                .blur(radius: 17)
                .opacity(yanik ? 1 : 0)
                .accessibilityHidden(true)
            Circle()
                .fill(yanik ? AksamRenkleri.krem : AksamRenkleri.sonukFener)
                .overlay {
                    Circle()
                        .strokeBorder(yanik ? AksamRenkleri.yanik : AksamRenkleri.resimHalkasi, lineWidth: YuruyusOlcu.halka)
                }
                .frame(width: cap, height: cap)
                .accessibilityHidden(true)
            if let soz {
                Text(verbatim: soz)
                    .font(Tema.Yazi.baslik(olcu.kelime * 0.82, agirlik: 650))
                    .foregroundStyle(Tema.AcikKart.murekkep)
                    .lineLimit(soz.contains(" ") ? 2 : 1)
                    .minimumScaleFactor(0.4)
                    .frame(width: cap - 2 * YuruyusOlcu.halka - 22)
                    .environment(\.locale, ingilizceYerel)
                    .transition(.opacity)
            } else {
                Text(verbatim: "?")
                    .font(Tema.Yazi.baslik(olcu.kelime * 1.1, agirlik: 600))
                    .foregroundStyle(AksamRenkleri.krem.opacity(0.62))
                    .accessibilityLabel(Text(verbatim: "bilinmiyor"))
                    .transition(.opacity)
            }
        }
        .frame(width: cap, height: cap)
    }
}

private extension AksamRenkleri {
    /// Sönük fenerin camı (`#2E2A2A`); halkası `resimHalkasi`.
    static let sonukFener = renk(0x2E2A2A)
}
#endif
