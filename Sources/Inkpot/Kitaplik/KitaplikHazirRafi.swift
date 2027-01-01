#if os(macOS)
import InkpotCore
import SwiftUI

/// "Metinlerin"in altındaki öneri rafı: hazır kitaplıktan çoğunu anlayacağın metinler. Öneri yoksa (hepsi okunmuş ya da
/// kitaplık daha okunmamış) yeri de yoktur. Yerini ve genişliğini tema verir.
struct KitaplikHazirRafi: View {
    let k: KitaplikBaglami
    let genislik: CGFloat
    /// Afiş'in siyah bandı.
    var siyahta = false

    private static let enAz: CGFloat = 212
    private static let aralik: CGFloat = 16

    private var sutun: Int {
        izgaraSutunSayisi(genislik: Double(max(genislik, 0)), enAz: Double(Self.enAz), aralik: Double(Self.aralik))
    }

    var body: some View {
        if !k.onerilenler.isEmpty {
            let sutun = self.sutun
            VStack(alignment: .leading, spacing: 14) {
                bas
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: Self.aralik, alignment: .top),
                                         count: sutun), spacing: Self.aralik) {
                    ForEach(k.onerilenler.prefix(sutun < 4 ? sutun * 2 : sutun)) { r in
                        HazirKart(r: r, yuzde: k.hazirYuzde(r.id), okundu: false, aciliyor: k.acilan == r.id) {
                            k.hazirAc(r.id)
                        }
                    }
                }
            }
            .frame(width: max(genislik, 0), alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: "Hazır kitaplıktan öneriler"))
        }
    }

    private var bas: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("Hazır kitaplık")
                .font(Tema.Yazi.baslik(24))
                .tracking(siyahta ? -0.84 : 0)
                .foregroundStyle(siyahta ? Color.white : Tema.Renk.zeminYazi)
                .fixedSize()
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: k.oneriAciklamasi)
                .font(Tema.Yazi.arayuz(14))
                .foregroundStyle(siyahta ? Color.white.opacity(0.74) : Tema.Renk.zeminIkincil)
                .truncationMode(.tail)
            Spacer(minLength: 0)
            HepsiniGor(k: k, yazi: Tema.Yazi.arayuz(14, .semibold),
                       renk: siyahta ? AfisRengi.sari : Tema.Renk.zeminVurgu)
        }
        .lineLimit(1)
    }
}

extension KitaplikBaglami {
    /// Önerilerin neye göre sıralandığı.
    var oneriAciklamasi: String {
        biliniyor ? "Çoğunu anlayacağın metinler" : "Kolaydan zora, okunmayı bekleyen metinler"
    }
}
#endif
