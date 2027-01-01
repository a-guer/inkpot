#if os(macOS)
import InkpotCore
import SwiftUI

/// Çiftin bütünü: iki yanın bütün sözcükleri, kartları, notu ve geçtiği bütün metinler. Esc, × ve dışarı tıklama kapatır.
struct CiftAyrintisi: View {
    private static let genislik: CGFloat = 580
    let g: CiftGrubu
    let harita: YolHaritasi
    let hal: YolHali
    let kapat: () -> Void
    let ac: (String) -> Void
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool

    /// Üstüne kelime kartı açıldı: Esc ve odak onundur.
    private var kartAltinda: Bool { durum.acikKart != nil }

    var body: some View {
        ZStack {
            // Örtü kabuğu da kaplar (`YolKatmani`).
            Color.black.opacity(0.42)
                .padding(-3000)
                .contentShape(Rectangle().inset(by: -3000))
                .onTapGesture(perform: kapat)
                .accessibilityHidden(true)
            pano
                .padding(24)
                .transition(hareketiAzalt ? .opacity : .scale(scale: 0.96).combined(with: .opacity))
        }
        .accessibilityElement(children: .contain)
        .accessibilityHidden(kartAltinda)
    }

    private var pano: some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.yuzey, 26), style: .continuous)
        // Uzun ayrıntı alçak pencerede kayar.
        return ViewThatFits(in: .vertical) {
            govde
            ScrollView { govde }
        }
        .frame(width: Self.genislik)
        .background(Tema.Renk.sabit(0x20204C), in: sekil)
        .clipShape(sekil)
        .overlay(sekil.strokeBorder(Tema.Renk.sabit(0xFFFFFF, 0.14), lineWidth: 1).allowsHitTesting(false))
        .contentShape(sekil)
        .overlay(alignment: .topTrailing) {
            Button(action: kapat) {
                CizgiSimge(.kapat, 16, kalinlik: 2.3)
                    .foregroundStyle(IkizGecesi.yazi)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(YolSessizBicimi(kose: 17, zemin: 0.08))
            .help("Kapat")
            .accessibilityLabel("Kapat")
            .padding(10)
        }
        .shadow(color: .black.opacity(0.45), radius: 40, y: 24)
        .background { EscDugmesi(etkin: !kartAltinda, eylem: kapat) }
        .focusable()
        .focusEffectDisabled()
        .focused($odakta)
        .focusSection()
        .onAppear { odakta = true }
        .onChange(of: kartAltinda) { _, altta in
            if !altta { odakta = true }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: [g.a.first, g.b.first].compactMap { $0 }.joined(separator: " ve ")))
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, kapat)
    }

    private var govde: some View {
        let tekrarda = durum.ciftAnligi.tekrardaMi(g), metinler = Set(g.m.compactMap(harita.sira)).sorted()
        return VStack(alignment: .leading, spacing: 14) {
            CiftPencereleri(g: g, iri: true, kartAc: kartAc)
            if let not = g.n, !not.isEmpty {
                Text(verbatim: not)
                    .font(Tema.Yazi.arayuz(14.5))
                    .foregroundStyle(Tema.Renk.sabit(0xF3EEE4))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                YolLambasi(yanik: tekrarda, boy: 18)
                Text(tekrarda ? "Tekrarda: akşam yürüyüşünde karşına çıkar." : "Geçtiği bir metni okuyunca tekrara girer.")
                    .font(Tema.Yazi.arayuz(13))
                    .foregroundStyle(IkizGecesi.ikincil)
            }
            if !metinler.isEmpty {
                Text("Geçtiği metinler")
                    .font(Tema.Yazi.arayuz(13, .semibold))
                    .foregroundStyle(IkizGecesi.sicak)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 2)
                VStack(spacing: 0) {
                    ForEach(metinler, id: \.self) { metinSatiri(harita.liste[$0], okundu: hal.okunan[$0]) }
                }
                .padding(EdgeInsets(top: -8, leading: -10, bottom: 0, trailing: -10))
            }
        }
        .padding(EdgeInsets(top: 52, leading: 24, bottom: 22, trailing: 24))
    }

    private func metinSatiri(_ r: YolSatiri, okundu: Bool) -> some View {
        Button {
            kapat()
            ac(r.id)
        } label: {
            HStack(spacing: 12) {
                YolLambasi(yanik: okundu, boy: 20)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: r.t)
                        .font(Tema.Yazi.baslik(15, agirlik: 600))
                        .foregroundStyle(Tema.Renk.sabit(0xF3EEE4))
                        .environment(\.locale, ingilizceYerel)
                    Text(verbatim: r.tt)
                        .font(Tema.Yazi.arayuz(12.5))
                        .foregroundStyle(IkizGecesi.ikincil)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: r.lvl)
                    .font(Tema.Yazi.arayuz(12, .semibold))
                CizgiSimge(.sag, 14, kalinlik: 2.2)
            }
            .foregroundStyle(IkizGecesi.soluk)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .buttonStyle(YolSessizBicimi(kose: 12, uzerindeki: 0.09))
        .accessibilityLabel(Text(verbatim: "\(r.t), \(r.tt), \(r.lvl)\(okundu ? ", okundu" : "")"))
    }

    /// Sözcüğün kelime kartı; yapay zekâ kapalıyken de kartın çift bölümü grubundan dolar.
    private func kartAc(_ yan: CiftYani) {
        guard let soz = g.sozler(yan).first else { return }
        let karsi = yan.karsi
        func dolu(_ s: String) -> String? { s.isEmpty ? nil : s }
        let grup = KartCiftGrubu(k: g.k, yan: yan, es: Array(g.sozler(yan).dropFirst()), zit: g.sozler(karsi), esAnlam: dolu(g.turkce(yan)),
                                 zitAnlam: dolu(g.turkce(karsi)), not: g.n)
        Task { await durum.ciftKartiAc(soz, grup) }
    }
}
#endif
