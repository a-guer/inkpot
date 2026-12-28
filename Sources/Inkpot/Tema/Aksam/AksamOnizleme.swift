#if os(macOS)
import InkpotCore
import SwiftUI

/// Kart kapalıyken yerinde duran ikinci panel: sayfadan bir kelimenin resmi ve adı, altında sayfanın iki kelimesi daha.
/// Türkçesi yazılmaz; tıklanan kelimenin kartı burada açılır. Sayfada resimli kelime yokken (henüz tanınmadı ya da resmi
/// yok) yalnız bir yönlendirme.
struct AksamOnizleme: View {
    let o: OkuBaglami
    /// Karttaki resmin çapı (taslakta 256).
    let resimCapi: CGFloat

    init(o: OkuBaglami, resimCapi: CGFloat) {
        self.o = o
        self.resimCapi = resimCapi
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: AksamOlcu.panelKosesi, style: .continuous)
        GeometryReader { g in
            ZStack {
                if let ozet = o.model.metinGizli ? nil : o.oneCikan() {
                    kelime(ozet, alan: g.size)
                        .id(ozet.anahtar)
                        .transition(.opacity)
                } else {
                    bos
                        .transition(.opacity)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .aksamCam(sekil, .panel)
        .background { AksamGolgesi(kose: AksamOlcu.panelKosesi) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Bu sayfadan kelimeler"))
    }

    private func kelime(_ ozet: KelimeOzeti, alan: CGSize) -> some View {
        let dar = alan.width < 470
        let komsular = alan.height < 500 ? [] : oburleri(ozet)
        return VStack(spacing: 0) {
            Spacer(minLength: 18)
            Button { ac(ozet) } label: {
                VStack(spacing: 16) {
                    resim(ozet)
                    AksamKelimeYazisi(artikel: ozet.artikel, lemma: ozet.lemma, halka: ozet.halka, punto: dar ? 38 : 46)
                        .frame(height: AksamKelimeYazisi.satir(dar ? 38 : 46))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(AksamSolanBicim())
            .pointerStyle(.link)
            .help("Kelimenin kartını aç")
            .accessibilityHint(Text("Kelimenin kartını açar"))
            if let okunus = ozet.okunus {
                Text(verbatim: okunus)
                    .font(Tema.Yazi.okunus(16))
                    .foregroundStyle(Tema.Renk.soluk)
                    .environment(\.locale, ingilizceYerel)
                    .padding(.top, 6)
            }
            if !komsular.isEmpty {
                HStack(spacing: 12) {
                    ForEach(komsular, id: \.anahtar) { k in kutu(k, dar: dar) }
                }
                .frame(maxWidth: 520)
                .padding(.top, 26)
            }
            Spacer(minLength: 16)
            yonlendirme("Bir kelimeye dokun, kartı burada açılsın.")
        }
        .padding(.horizontal, dar ? 24 : 34)
        .padding(.bottom, 24)
    }

    /// Karttaki resim ve ışık; burada biraz büyük durur.
    private func resim(_ ozet: KelimeOzeti) -> some View {
        let halka: CGFloat = 5
        return SVGResmi(ozet.resim, boyut: resimCapi, cerceve: false, solarak: true)
            .padding(halka)
            .background { Circle().fill(Tema.Renk.halkaDolgusu(ozet.halka)) }
            .background {
                Circle()
                    .fill(AksamTon.sari.opacity(0.35))
                    .blur(radius: 35)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }

    /// Sayfanın bir başka kelimesi, karttaki parça kutusunun biçiminde.
    private func kutu(_ ozet: KelimeOzeti, dar: Bool) -> some View {
        Button { ac(ozet) } label: {
            HStack(spacing: 12) {
                SVGResmi(ozet.resim, boyut: dar ? 46 : 58, cerceve: false, solarak: true)
                Text(verbatim: ozet.lemma)
                    .font(Tema.Yazi.baslik(19, agirlik: 600))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .environment(\.locale, ingilizceYerel)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10)
            .padding(.leading, 10)
            .padding(.trailing, 12)
            .background(AksamTon.kutu, in: RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous))
        }
        .buttonStyle(AksamSolanBicim())
        .pointerStyle(.link)
        .help("Kelimenin kartını aç")
        .accessibilityHint(Text("Kelimenin kartını açar"))
    }

    /// Sayfadaki sırayla, öne çıkandan başka ilk iki resimli kelime.
    private func oburleri(_ ozet: KelimeOzeti) -> [KelimeOzeti] {
        var gorulen: Set<String> = [ozet.lemma.lowercased()]
        var sonuc: [KelimeOzeti] = []
        for p in o.govde where p.resim != nil {
            guard let a = p.anahtar, gorulen.insert(a.lemma.lowercased()).inserted else { continue }
            sonuc.append(o.ozet(a, parca: p))
            if sonuc.count == 2 { break }
        }
        return sonuc
    }

    private func ac(_ ozet: KelimeOzeti) {
        if let p = ozet.parca { o.kartAc(p) } else { o.kartAc(ozet.anahtar) }
    }

    private func yonlendirme(_ metin: String) -> some View {
        Text(metin)
            .font(Tema.Yazi.arayuz(14))
            .foregroundStyle(Tema.Renk.soluk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var bos: some View {
        VStack(spacing: 18) {
            Text(verbatim: "Aa")
                .font(Tema.Yazi.baslik(84, agirlik: 600))
                .foregroundStyle(AksamTon.sari.opacity(0.55))
                .accessibilityHidden(true)
            yonlendirme("Bir kelimeye dokun: resmi, anlamı ve\nnasıl kurulduğu burada açılır.")
        }
        .padding(.horizontal, 34)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Basılınca hafifçe solan, üstüne gelince biraz aydınlanan düğme biçimi (resim ve kutu kendileri çizer).
private struct AksamSolanBicim: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        AksamSolanGovde(etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct AksamSolanGovde<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false

    var body: some View {
        etiket
            .brightness(uzerinde ? 0.04 : 0)
            .opacity(basili ? 0.75 : 1)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
