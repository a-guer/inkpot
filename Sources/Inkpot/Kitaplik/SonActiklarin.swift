#if os(macOS)
import InkpotCore
import SwiftUI

/// En son açılan hazır metinler, tek sırada sığdığı kadar: kaldığın sayfadan açılır. Rafların üstünde, yalnız süzgeç boşken.
struct SonActiklarin: View {
    let metinler: [Metin]
    let okunanlar: Set<String>
    let ac: (String) -> Void

    /// Listenin başından kaçı gösterilebilir.
    static let enFazla = 6
    private static let kartBoyu: CGFloat = 70
    private static let aralik: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Son açtıkların")
                .font(Tema.Yazi.baslik(18))
                .foregroundStyle(Tema.Renk.zeminYazi)
                .accessibilityAddTraits(.isHeader)
            GeometryReader { g in
                let sutun = izgaraSutunSayisi(genislik: Double(g.size.width), enAz: 230, aralik: Double(Self.aralik))
                let en = max((g.size.width - CGFloat(sutun - 1) * Self.aralik) / CGFloat(sutun), 0)
                HStack(spacing: Self.aralik) {
                    ForEach(metinler.prefix(sutun)) { m in
                        kart(m).frame(width: en)
                    }
                }
            }
            .frame(height: Self.kartBoyu)
        }
        // Süzgecin parçası gibi durmasın.
        .padding(.top, 8)
        .padding(.bottom, 12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Son açtıkların"))
    }

    private func kart(_ m: Metin) -> some View {
        let kimlik = m.ikizId ?? ""
        let okundu = okunanlar.contains(kimlik)
        let yer = Self.yer(m, okundu: okundu)
        // Afiş'in yazısı geniştir.
        let punto: CGFloat = TemaDeposu.ortak.secili == .afis ? 13.5 : 15
        return Button { ac(kimlik) } label: {
            HStack(spacing: 11) {
                YolLambasi(yanik: okundu, boy: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: m.baslik)
                        .font(Tema.Yazi.baslik(punto, agirlik: 600))
                        .foregroundStyle(Tema.Renk.murekkep)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .environment(\.locale, ingilizceYerel)
                    Text(verbatim: yer)
                        .font(Tema.Yazi.arayuz(12.5))
                        .foregroundStyle(Tema.Renk.soluk)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                CizgiSimge(.sag, 14, kalinlik: 2.3)
                    .foregroundStyle(Tema.Renk.soluk)
            }
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .frame(height: Self.kartBoyu)
        }
        .buttonStyle(SonMetinBicimi())
        .help(m.baslik)
        .accessibilityLabel(Text(verbatim: "\(m.baslik), \(yer)"))
    }

    private static func yer(_ m: Metin, okundu: Bool) -> String {
        if okundu { return "Okudun" }
        let sayi = m.sayfalar.count
        return sayi > 1 ? "Sayfa \(min(max(m.sonSayfa, 0), sayi - 1) + 1) / \(sayi)" : "Kaldığın yerden aç"
    }
}

private struct SonMetinBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.satir, 16), style: .continuous)
            etiket
                .background(Tema.Renk.kartYuzeyi, in: sekil)
                .overlay(sekil.strokeBorder(Tema.Renk.murekkep.opacity(uzerinde ? 0.26 : 0.06),
                                            lineWidth: uzerinde ? 1.5 : 1).allowsHitTesting(false))
                .contentShape(sekil)
                .opacity(basili ? 0.75 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
