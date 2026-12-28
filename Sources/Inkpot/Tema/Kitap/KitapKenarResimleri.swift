#if os(macOS)
import InkpotCore
import SwiftUI

/// Sayfanın iki kenarında, sözcüğünün satırı hizasında duran resimler. Yerler çekirdektendir (`kitapKenarYerleri`);
/// burada yalnız sözcüklerin ölçülen çerçeveleri sütun koordinatlarına çevrilir.
struct KitapKenarResimleri: View {
    let o: OkuBaglami
    let ogeler: [KitapKenarOgesi]
    /// Sözcüklerin yerleri ve ölçülen görünümün boyu; görünüm sayfa genişliğindedir, sütun ortasındadır.
    let sozcukler: [Int: CGRect]
    let boyut: CGSize
    let duzen: KitapDuzeni
    let gorus: KitapGorus
    /// Kaydırılmamış sayfanın görünen altı ve metnin satır yüksekliği (pt).
    let ilkEkran: CGFloat
    let satirYuksekligi: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var sutunX: CGFloat { ((boyut.width - duzen.metinSutunu) / 2).rounded() }

    private var yerler: [KitapKenarYeri] {
        let x: CGFloat = sutunX
        let konumlar: [Int: CGPoint] = sozcukler.mapValues { CGPoint(x: $0.midX - x, y: $0.midY) }
        return kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: duzen.kenarAlani(yukseklik: boyut.height),
                                 ilkEkran: ilkEkran, satirYuksekligi: satirYuksekligi)
    }

    var body: some View {
        let yerler: [KitapKenarYeri] = self.yerler
        ZStack(alignment: .topLeading) {
            ForEach(yerler) { yer in
                if o.parcalar.indices.contains(yer.oge.parca) {
                    KitapKenarResmi(o: o, yer: yer, parca: o.parcalar[yer.oge.parca])
                        .modifier(KitapAltindaGizli(gorus: gorus, alt: yer.altyazi.maxY))
                        .offset(x: sutunX + yer.altyazi.minX, y: yer.resim.minY)
                        .transition(.opacity)
                }
            }
        }
        .frame(width: boyut.width, height: boyut.height, alignment: .topLeading)
        // Kart açılınca seçili resim büyür, yakınındakiler yer açar; kaydırma ve pencere boyu animasyonsuz izlenir.
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.acikKart)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: yerler.map(\.id))
        .opacity(o.model.metinGizli ? 0 : 1)
        // Sözcüğün kendisi okunur ve kartı açar; resim onun tekrarıdır.
        .accessibilityHidden(true)
    }
}

/// Sayfanın altında yarım resim durmaz: altyazısıyla birlikte bütün sığınca belirir.
private struct KitapAltindaGizli: ViewModifier {
    let gorus: KitapGorus
    let alt: CGFloat

    func body(content: Content) -> some View {
        let gorunur: Bool = alt <= gorus.alt + 1
        content
            .opacity(gorunur ? 1 : 0)
            .allowsHitTesting(gorunur)
            .animation(Tema.Hareket.solma, value: gorunur)
    }
}

private struct KitapKenarResmi: View {
    let o: OkuBaglami
    let yer: KitapKenarYeri
    let parca: OkumaParcasi

    var body: some View {
        let fare: OkumaFaresi = o.model.fare
        Button {
            fare.tiklandi(parca.id)
            o.kartAc(parca)
        } label: {
            VStack(spacing: KitapKenarKurali.altyaziArasi) {
                KitapResmi(yol: yer.oge.resim, boyut: yer.resim.width)
                Text(verbatim: yer.oge.altyazi)
                    .font(KitapYazi.italik(16))
                    .foregroundStyle(KitapRenk.yazi(SozcukGorunumu.halka(parca)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: yer.altyazi.width, height: yer.altyazi.height)
                    .environment(\.locale, ingilizceYerel)
            }
            .opacity(yer.oge.saydamlik)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { fare.resim(parca.id, $0) }
        .pointerStyle(.link)
    }
}
#endif
