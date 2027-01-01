#if os(macOS)
import InkpotCore
import SwiftUI

/// Hazır kitaplığın kartı: kapağı, başlığı, yazarı ve kaynağı, sözcük sayısı, anlama yüzdesi. Okunan metnin lambası yanar.
/// Uzun rafta durduğu için yalnız değer alır: diske bakmaz, durumu izlemez.
struct HazirKart: View {
    static let boy: CGFloat = 236
    private static let kapakBoyu: CGFloat = 104

    let r: HazirSatir
    let yuzde: Int?
    let okundu: Bool
    let aciliyor: Bool
    let ac: () -> Void

    private var pul: Bool { TemaDeposu.ortak.secili == .pul }
    /// Afiş'in yazısı geniştir, satırları sıktır: uzun başlık üçüncü satıra sığar.
    private var baslikSatiri: Int { TemaDeposu.ortak.secili == .afis ? 3 : 2 }

    var body: some View {
        let pul = self.pul
        let kenar: CGFloat = pul ? 2 : 4
        Button(action: ac) {
            VStack(alignment: .leading, spacing: 0) {
                kapak(pul)
                Text(verbatim: r.t)
                    .font(Tema.Yazi.baslik(16.5, agirlik: pul ? 700 : 650))
                    .tracking(pul ? -0.25 : 0)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .lineLimit(baslikSatiri)
                    .multilineTextAlignment(.leading)
                    .environment(\.locale, ingilizceYerel)
                    .padding(.top, pul ? 10 : 11)
                    .padding(.horizontal, kenar)
                Text(verbatim: r.kunye)
                    .font(Tema.Yazi.arayuz(12.5))
                    .foregroundStyle(Tema.Renk.soluk)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .padding(.top, 3)
                    .padding(.horizontal, kenar)
                Spacer(minLength: 0)
                alt(pul)
                    .padding(.horizontal, kenar)
            }
            .padding(EdgeInsets(top: pul ? 14 : 10, leading: pul ? 14 : 10, bottom: pul ? 13 : 12, trailing: pul ? 14 : 10))
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Self.boy)
        }
        .buttonStyle(RafKartiBicimi(pul: pul))
        .help(okundu ? "\(r.t) · Okudun" : r.t)
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityValue(Text(verbatim: aciliyor ? "açılıyor" : ""))
    }

    @ViewBuilder
    private func kapak(_ pul: Bool) -> some View {
        Group {
            if pul {
                PulHazirKapagi(id: r.id, k: r.k)
            } else {
                HazirKapak(id: r.id, k: r.k)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Self.kapakBoyu)
        .overlay(alignment: .topLeading) {
            Text(verbatim: r.lvl)
                .font(Tema.Yazi.arayuz(11, .bold))
                .foregroundStyle(pul ? PulHazirKapagi.yazi : Tema.Renk.murekkep)
                .padding(.horizontal, 7)
                .frame(height: 19)
                .background(pul ? PulHazirKapagi.kagit : Tema.Renk.sayfa.opacity(0.74),
                            in: RoundedRectangle(cornerRadius: pul ? 6 : min(Tema.Kose.cip, 8), style: .continuous))
                .padding(.leading, pul ? 14 : 8)
                .padding(.top, pul ? 14 : 8)
        }
        .overlay(alignment: .topTrailing) {
            if okundu {
                YolLambasi(yanik: true, boy: 20)
                    .padding(.trailing, pul ? 12 : 7)
                    .padding(.top, pul ? 11 : 6)
            }
        }
    }

    private func alt(_ pul: Bool) -> some View {
        HStack(spacing: 8) {
            if aciliyor {
                ProgressView().controlSize(.small).scaleEffect(0.85)
            } else {
                Text(verbatim: r.eski ? "\(r.sozcukSayisi) · eski" : r.sozcukSayisi)
                    .font(Tema.Yazi.arayuz(12.5))
                    .foregroundStyle(Tema.Renk.ikincil)
            }
            Spacer(minLength: 0)
            if let yuzde {
                Text(verbatim: "%\(yuzde)")
                    .font(pul ? Tema.Yazi.baslik(16, agirlik: 800) : Tema.Yazi.arayuz(12.5, .bold))
                    .foregroundStyle(pul ? PulHazirKapagi.yuzde : Tema.Renk.murekkep)
            }
        }
        .lineLimit(1)
        .frame(height: 18)
    }

    private var etiket: String {
        var p = [r.t, r.kunye, r.lvl, r.sozcukSayisi]
        if r.eski { p.append("eski metin") }
        if let yuzde { p.append("%\(yuzde) anlıyorsun") }
        if okundu { p.append("okundu") }
        return p.joined(separator: ", ")
    }
}

extension HazirSatir {
    /// "Yazar · kaynak"; yazarı bilinmeyende yalnız kaynak.
    var kunye: String { au.isEmpty ? src : "\(au) · \(src)" }
    var sozcukSayisi: String { "\(binlik(w)) sözcük" }
}

/// Raf kartının yüzeyi: üstüne gelince hafifçe büyür, basılınca çöker. Pul'da kart kımıldamaz, gölgesi derinleşir;
/// "Hareketi azalt"ta yalnız kenarı belirir.
struct RafKartiBicimi: ButtonStyle {
    let pul: Bool

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, pul: pul, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let pul: Bool
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        private var olcek: CGFloat {
            if hareketiAzalt { return 1 }
            if basili { return pul ? 0.99 : 0.98 }
            return uzerinde && !pul ? 1.015 : 1
        }

        var body: some View {
            etiket
                .background { RafKartiZemini(pul: pul, uzerinde: uzerinde) }
                .contentShape(RoundedRectangle(cornerRadius: RafKartiZemini.kose(pul: pul), style: .continuous))
                .scaleEffect(olcek)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}

/// Raf kartlarının (hazır metin, bağlantı) ortak kâğıdı.
struct RafKartiZemini: View {
    let pul: Bool
    let uzerinde: Bool

    static func kose(pul: Bool) -> CGFloat { pul ? 12 : min(Tema.Kose.kart, 18) }

    /// Saydam kâğıdın (Akşam, Sahne) altına gölge düşmez, yoksa kart kararır.
    private var golge: Double {
        switch TemaDeposu.ortak.secili {
        case .pul: uzerinde ? 0.28 : 0
        case .aksam, .sahne: 0
        case .kitap, .afis: uzerinde ? 0.13 : 0.08
        }
    }
    private var kenar: Color {
        pul ? PulHazirKapagi.kenar : Tema.Renk.murekkep.opacity(uzerinde ? 0.18 : 0.06)
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: Self.kose(pul: pul), style: .continuous)
        ZStack {
            sekil.fill(Tema.Renk.kartYuzeyi)
                .shadow(color: .black.opacity(golge), radius: pul ? 12 : 9, y: pul ? 8 : 6)
            sekil.strokeBorder(kenar, lineWidth: 1)
        }
    }
}
#endif
