#if os(macOS)
import InkpotCore
import SwiftUI

/// Kart kapalıyken karşı sayfa: sayfadan bir kelimenin resmi ve adı, kartla aynı yerlerde, altında kelimenin metinde
/// geçtiği cümle (yalnız İngilizce). Türkçesi yazılmaz; resme
/// tıklayınca kartı açılır. Sayfada resimli sözcük yoksa (henüz tanınmadı ya da resmi yok) yalnız bir yönlendirme.
struct KitapOneCikan: View {
    let o: OkuBaglami
    let duzen: KitapDuzeni

    var body: some View {
        Group {
            if let ozet = o.oneCikan() {
                kelime(ozet)
                    .id(ozet.anahtar)
                    .transition(.opacity)
            } else {
                bos
                    .transition(.opacity)
            }
        }
        .padding(.top, duzen.kartIci.ust)
        .padding(.horizontal, duzen.kartIci.yan)
        .padding(.bottom, duzen.kartIci.alt)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func kelime(_ ozet: KelimeOzeti) -> some View {
        VStack(spacing: 0) {
            Button { ac(ozet) } label: {
                VStack(spacing: 0) {
                    KitapLevhaZemini(halka: ozet.halka, boyut: duzen.kartResmi) {
                        resim(ozet)
                    }
                    KitapKelimeYazisi(artikel: ozet.artikel, lemma: ozet.lemma, halka: ozet.halka,
                                      punto: kitapKelimePuntosu(duzen))
                        .padding(.top, 16)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(KitapSolanBicim())
            .pointerStyle(.link)
            .help("Kelimenin kartını aç")
            .accessibilityLabel(Text(ozet.lemma))
            .accessibilityHint(Text("Kelimenin kartını açar"))
            if let okunus = ozet.okunus {
                Text(verbatim: okunus)
                    .font(Tema.Yazi.okunus(17))
                    .foregroundStyle(Tema.Renk.soluk)
                    .environment(\.locale, ingilizceYerel)
                    .padding(.top, 8)
            }
            Spacer(minLength: 14)
            alinti(ozet)
            Spacer(minLength: 14)
            yonlendirme("Bir kelimeye dokun, burada açılsın.")
        }
    }

    /// Kelimenin sayfadaki cümlesi, kelime kendi renginde: boş kalan alt yarıyı kitabın kendi sözüyle doldurur.
    @ViewBuilder
    private func alinti(_ ozet: KelimeOzeti) -> some View {
        if let p = ozet.parca, let a = kitapAlintisi(parca: p.id, belirtecler: o.belirtecler) {
            let punto: CGFloat = (27 * min(max(duzen.olcek, 0.8), 1.15)).rounded()
            let kelime: Text = Text(verbatim: a.kelime).foregroundStyle(KitapRenk.yazi(ozet.halka))
            VStack(spacing: 20) {
                Rectangle()
                    .fill(KitapRenk.cizgi)
                    .frame(width: 64, height: 1)
                    .accessibilityHidden(true)
                Text("\(Text(verbatim: a.once))\(kelime)\(Text(verbatim: a.sonra))")
                    .font(KitapYazi.italik(punto))
                    .foregroundStyle(Tema.Renk.ikincil)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .lineLimit(5)
                    .minimumScaleFactor(0.7)
                    .environment(\.locale, ingilizceYerel)
            }
            .frame(maxWidth: 440)
        }
    }

    private func ac(_ ozet: KelimeOzeti) {
        if let p = ozet.parca { o.kartAc(p) } else { o.kartAc(ozet.anahtar) }
    }

    private func resim(_ ozet: KelimeOzeti) -> some View {
        let b: CGFloat = kitapLevhaResmi(duzen.kartResmi)
        return SVGResmi(ozet.resim, boyut: b, cerceve: false, solarak: true, sekil: .serbest, kagit: Color.clear)
    }

    private func yonlendirme(_ metin: String) -> some View {
        Text(metin)
            .font(KitapYazi.duz(17))
            .foregroundStyle(Tema.Renk.soluk)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var bos: some View {
        VStack(spacing: 14) {
            Text(verbatim: "Aa")
                .font(KitapYazi.italik(96))
                .foregroundStyle(Tema.Renk.murekkep.opacity(0.16))
                .accessibilityHidden(true)
            Rectangle()
                .fill(KitapRenk.cizgi)
                .frame(width: 64, height: 1)
                .accessibilityHidden(true)
            // Bağlantı kurulmamışken kart yalnız sözlük verisidir.
            yonlendirme(o.durum.ayarlarTamam || o.durum.ornekModu ? "Bir kelimeye dokun: resmi, anlamı ve\nnasıl kurulduğu bu sayfada açılır."
                        : "Bir kelimeye dokun: anlamı, eş ve\nzıt anlamlıları bu sayfada açılır.")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Basılınca hafifçe solan, kendisi bir şey çizmeyen düğme biçimi.
struct KitapSolanBicim: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(Tema.Hareket.dokunus, value: configuration.isPressed)
    }
}
#endif
