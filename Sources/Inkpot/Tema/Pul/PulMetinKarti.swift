#if os(macOS)
import InkpotCore
import SwiftUI

/// Kitaplık'taki metin kartı: üstte metnin ilk üç pulu, altında başlık, kaynak ve büyük yüzde. "Asıl / Kolay" seçimi açma
/// düğmesinin dışındadır ve başlığın boş ikinci satırına oturur: bütün kartlar taslaktaki boyda kalır.
struct PulMetinKarti: View {
    let oge: KitaplikBaglami.Oge
    let duzen: PulKitaplikDuzeni
    let kalip: PulKalibi
    /// Resim yolundan pul (kelime, renk, damga).
    let resimden: [String: PulOgesi]

    var body: some View {
        KitaplikOgeDugmesi(oge) {
            ZStack(alignment: .topLeading) {
                KitaplikResimleri(oge) { yollar in
                    PulUclusu(yollar: yollar ?? [], duzen: duzen, kalip: kalip, resimden: resimden)
                }
                PulMetinYazisi(oge: oge)
                    .frame(width: duzen.yaziAlani.width, height: duzen.yaziAlani.height)
                    .offset(x: duzen.yaziAlani.minX, y: duzen.yaziAlani.minY)
            }
            .frame(width: duzen.kart.width, height: duzen.kart.height, alignment: .topLeading)
        }
        .buttonStyle(PulMetinKartiBicimi())
        .overlay(alignment: .topLeading) {
            KitaplikSurumSecimi(oge: oge)
                .frame(width: duzen.secimAlani.width)
                .padding(.leading, duzen.secimAlani.minX)
                .padding(.top, duzen.secimAlani.minY)
        }
        .accessibilityElement(children: .contain)
    }
}

/// Kartın pulları, ortalı. Resim yokken (ya da yüklenirken) üç boş pul yeri: resimler çizildikçe dolar.
private struct PulUclusu: View {
    let yollar: [String]
    let duzen: PulKitaplikDuzeni
    let kalip: PulKalibi
    let resimden: [String: PulOgesi]

    var body: some View {
        ZStack(alignment: .topLeading) {
            if yollar.isEmpty {
                PulBosYerler(kalip: kalip, yerler: duzen.pulCerceveleri(adet: 3).map(\.origin),
                             renk: Tema.Renk.murekkep)
                    .frame(width: duzen.kart.width, height: duzen.yaziAlani.minY)
                    .transition(.opacity)
            } else {
                let yerler = duzen.pulCerceveleri(adet: yollar.count)
                ForEach(Array(yollar.prefix(yerler.count).enumerated()), id: \.element) { sira, yol in
                    pul(yol)
                        .offset(x: yerler[sira].minX, y: yerler[sira].minY)
                        .transition(.opacity)
                }
            }
        }
        .frame(width: duzen.kart.width, height: duzen.yaziAlani.minY, alignment: .topLeading)
        .animation(Tema.Hareket.solma, value: yollar)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func pul(_ yol: String) -> some View {
        if let oge = resimden[yol] {
            PulPulu(kalip: kalip, oge: oge)
        } else {
            PulPulu(kalip: kalip, resim: yol, etiket: "", yuz: .notr, damgali: false)
        }
    }
}

/// Başlık üstte (en çok iki satır; altında sürüm seçimi varsa tek satır), kaynak ve yüzde altta.
private struct PulMetinYazisi: View {
    let oge: KitaplikBaglami.Oge

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: oge.baslik)
                .font(PulYazi.baslik(25, 700))
                .tracking(-0.75)
                .lineSpacing(-2)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(oge.kolayVar ? 1 : 2)
                .minimumScaleFactor(oge.kolayVar ? 0.7 : 0.85)
                .multilineTextAlignment(.leading)
                .environment(\.locale, ingilizceYerel)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            altSatir
        }
    }

    private var altSatir: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: oge.kaynakSatiri)
                    .font(PulYazi.baslik(15, 450))
                    .foregroundStyle(Tema.Renk.murekkep)
                if let not = oge.yuzdeNotu, oge.yuzde != nil {
                    Text(verbatim: not)
                        .font(Tema.Yazi.arayuz(12.5))
                        .foregroundStyle(Tema.Renk.soluk)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            if let yuzde = oge.yuzde {
                Text(verbatim: "%\(yuzde)")
                    .font(PulYazi.baslik(26))
                    .tracking(-0.78)
                    .foregroundStyle(PulRenk.yuzde)
                    .contentTransition(.numericText(value: Double(yuzde)))
                    .fixedSize()
                    .help(Text(verbatim: "Bu metnin %\(yuzde)\(yuzdeBelirtmeEki(yuzde)) anlıyorsun"))
            }
        }
    }
}

/// Krem kart; üstüne gelince gölgesi derinleşir, basılınca hafifçe küçülür ("Hareketi azalt"ta yalnız ton).
private struct PulMetinKartiBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: 12, style: .continuous)
            etiket
                .background {
                    sekil.fill(PulRenk.metinKarti)
                        .shadow(color: Color.black.opacity(uzerinde ? 0.28 : 0), radius: 12, y: 8)
                }
                .overlay {
                    sekil.strokeBorder(PulRenk.kenar, lineWidth: 1).allowsHitTesting(false)
                }
                .overlay {
                    sekil.fill(Tema.Renk.murekkep.opacity(basili ? 0.05 : 0)).allowsHitTesting(false)
                }
                .contentShape(sekil)
                .scaleEffect(basili && !hareketiAzalt ? 0.99 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}
#endif
