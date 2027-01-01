#if os(macOS)
import InkpotCore
import SwiftUI

/// Kartın "Eş ve zıt" bölümünün temaya göre görünüşü; varsayılanı ortak kartınkidir.
struct KartCiftBicimi {
    var ortali = false
    var baslik: Font = Tema.Yazi.arayuz(13, .semibold)
    /// Başlığın harf aralığı (pt).
    var baslikAraligi: CGFloat = 0
    var baslikRengi: Color = Tema.Renk.soluk

    /// Başlıkla grupların arası; grubun satırlarının arası.
    var aralik: CGFloat = 12
    var satirAraligi: CGFloat = 8
    /// Grupları ayıran çizgi ve altındaki pay; nil: yalnız aralık.
    var ayirici: (renk: Color, kalinlik: CGFloat, pay: CGFloat)? = (Tema.Renk.ayirici, 1, 12)

    var simge: Font = Tema.Yazi.arayuz(19, .medium)
    var simgeRengi: Color = Tema.Renk.soluk
    var simgeEni: CGFloat = 20
    var simgeArasi: CGFloat = 8

    /// Sözcüğün fosforlu kutusu.
    var soz: Font = Tema.Yazi.okuma(16, agirlik: 500)
    var sozRengi: Color = Tema.Renk.murekkep
    var sozBoyu: CGFloat = 30
    var sozPayi: CGFloat = 11
    var sozKosesi: CGFloat = min(Tema.Kose.cip, 15)
    /// Kutunun rengi; verilmezse metindeki izinki.
    var dolgu: ((CiftYani) -> Color)? = nil
    /// İz yazının yalnız ortasını boyar (kalemle çizilmiş gibi), kutuyu doldurmaz.
    var serit = false

    var anlam: Font = Tema.Yazi.arayuz(14)
    var not: Font = Tema.Yazi.arayuz(13)

    fileprivate func renk(_ yan: CiftYani, acikKart: Bool) -> Color {
        dolgu?(yan) ?? Tema.Renk.ciftRengi(yan, acikKart: acikKart).opacity(TemaPaleti.ciftIzi)
    }
}

/// Kartın "Eş ve zıt" bölümü: `≈` eş anlamlılar, `↔` zıtlar, Türkçeleri ve varsa not. Sözcüğe basınca onun kartı açılır. Renk
/// metindeki fosforlu izle aynıdır: grubun bir yanı sıcak, öbürü serin. Verisi olmayan kelimede boş; kart gelmeden de
/// (bağlantı yokken de) doludur. İlk iki grup açıktır, kalanını "N çift daha" açar.
///
/// Zemini ve iç payı tema verir.
struct KartCiftBolumu: View {
    let k: KartBaglami
    var bicim = KartCiftBicimi()
    /// Bütün grupları açılan kelime: kelime değişince bölüm kapalı başlar.
    @State private var acilan: String? = nil
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        if !k.ciftler.isEmpty {
            let hepsi = acilan == k.lemma
            let kalan = k.ciftler.count - KartCiftleri.acikGrup
            let gorunen = hepsi ? k.ciftler : Array(k.ciftler.prefix(KartCiftleri.acikGrup))
            VStack(alignment: bicim.ortali ? .center : .leading, spacing: bicim.aralik) {
                Text(verbatim: KartCiftleri.baslik(k.ciftler))
                    .font(bicim.baslik)
                    .tracking(bicim.baslikAraligi)
                    .foregroundStyle(bicim.baslikRengi)
                    .accessibilityAddTraits(.isHeader)
                ForEach(gorunen) { g in
                    grup(g, ilk: g.id == gorunen.first?.id)
                        .transition(.opacity)
                }
                if kalan > 0 { daha(hepsi, kalan) }
            }
            .frame(maxWidth: .infinity, alignment: bicim.ortali ? .center : .leading)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: hepsi)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: "Eş ve zıt"))
            .transition(.opacity)
        }
    }

    private func grup(_ g: KartCiftGrubu, ilk: Bool) -> some View {
        VStack(alignment: bicim.ortali ? .center : .leading, spacing: bicim.satirAraligi) {
            if !g.es.isEmpty {
                CiftSatiri(sozler: g.es, simge: "≈", ad: "Eş anlamlısı", anlam: g.esAnlam, yan: g.yan, b: bicim) { k.ciftAc($0, g) }
            }
            if !g.zit.isEmpty {
                CiftSatiri(sozler: g.zit, simge: "↔", ad: "Zıddı", anlam: zitAnlami(g), yan: g.yan.karsi, b: bicim) { k.ciftAc($0, g) }
            }
            if let not = g.not {
                Text(verbatim: not)
                    .font(bicim.not)
                    .foregroundStyle(Tema.Renk.soluk)
                    .multilineTextAlignment(bicim.ortali ? .center : .leading)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, bicim.ortali ? 0 : bicim.simgeEni + bicim.simgeArasi)
            }
        }
        .frame(maxWidth: .infinity, alignment: bicim.ortali ? .center : .leading)
        .padding(.top, ilk ? 0 : bicim.ayirici?.pay ?? 0)
        .overlay(alignment: .top) {
            if !ilk, let a = bicim.ayirici {
                Rectangle().fill(a.renk).frame(height: a.kalinlik).accessibilityHidden(true)
            }
        }
    }

    /// Eş satırı yoksa kelimenin bu gruptaki anlamı zıddının yanında söylenir.
    private func zitAnlami(_ g: KartCiftGrubu) -> String? {
        guard g.es.isEmpty, let es = g.esAnlam else { return g.zitAnlam }
        return [es, g.zitAnlam].compactMap { $0 }.joined(separator: " ↔ ")
    }

    private func daha(_ hepsi: Bool, _ kalan: Int) -> some View {
        Button { acilan = hepsi ? nil : k.lemma } label: {
            Text(verbatim: hepsi ? "Daha az" : "\(kalan) çift daha")
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.Renk.sayilabilir)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .padding(.leading, bicim.ortali ? 0 : bicim.simgeEni + bicim.simgeArasi)
        .accessibilityValue(Text(verbatim: hepsi ? "açık" : "kapalı"))
    }
}

/// Bir yanın satırı: simge, sözcükler ve Türkçeleri; sığmayan alta iner. Ortalı satırda simge ilk sözcüğün yanında kalır,
/// sola yaslıda sütunun başında durur.
private struct CiftSatiri: View {
    let sozler: [String]
    let simge: String
    let ad: String
    let anlam: String?
    let yan: CiftYani
    let b: KartCiftBicimi
    let ac: (String) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: b.simgeArasi) {
            if !b.ortali { isaret }
            SarmaDuzeni(yatay: 7, dikey: 7, ortala: b.ortali) {
                if b.ortali { isaret }
                ForEach(Array(sozler.enumerated()), id: \.offset) { _, s in
                    Button { ac(s) } label: { Text(verbatim: s) }
                        .buttonStyle(KartCiftSozu(yan: yan, b: b))
                        .help("\(s) kartını aç")
                        .accessibilityHint(Text(verbatim: "Kartını açar"))
                        .environment(\.locale, ingilizceYerel)
                }
                if let anlam {
                    Text(verbatim: anlam)
                        .font(b.anlam)
                        .foregroundStyle(Tema.Renk.ikincil)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 3)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: ad))
    }

    private var isaret: some View {
        Text(verbatim: simge)
            .font(b.simge)
            .foregroundStyle(b.simgeRengi)
            .frame(width: b.simgeEni, height: b.sozBoyu)
            .help(ad)
            .accessibilityHidden(true)
    }
}

/// Eş ya da zıt sözcüğün düğmesi: metindeki izin renginde kutu. "Karşıtlığı artır"da izin altında çizgi de vardır.
struct KartCiftSozu: ButtonStyle {
    let yan: CiftYani
    let b: KartCiftBicimi

    func makeBody(configuration: Configuration) -> some View {
        Govde(yan: yan, b: b, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let yan: CiftYani
        let b: KartCiftBicimi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
        @Environment(\.colorSchemeContrast) private var karsitlik
        @Environment(\.acikKart) private var acikKart

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: b.sozKosesi, style: .continuous)
            let renk = b.renk(yan, acikKart: acikKart)
            etiket
                .font(b.soz)
                .foregroundStyle(b.sozRengi)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, b.sozPayi)
                .padding(.vertical, b.serit ? 1 : 3)
                .frame(minHeight: b.sozBoyu)
                .background {
                    if b.serit {
                        GeometryReader { g in
                            sekil.fill(renk)
                                .frame(height: g.size.height * 0.76)
                                .offset(y: g.size.height * 0.14)
                        }
                    } else {
                        sekil.fill(renk)
                    }
                }
                .overlay { sekil.fill(b.sozRengi.opacity(uzerinde ? 0.07 : 0)).allowsHitTesting(false) }
                .overlay(alignment: .bottom) {
                    if karsitlik == .increased {
                        Rectangle().fill(b.sozRengi).frame(height: 2).padding(.horizontal, b.sozPayi * 0.6)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(sekil)
                .scaleEffect(basili && !hareketiAzalt ? 0.97 : 1)
                .onHover { uzerinde = $0 }
                .pointerStyle(.link)
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}
#endif
