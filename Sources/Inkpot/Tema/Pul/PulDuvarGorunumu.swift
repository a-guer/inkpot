#if os(macOS)
import InkpotCore
import SwiftUI

/// Okuma sayfasının sağındaki pul duvarı: resmi olan bütün kelimeler, en yenisi önde. Pula tıklayınca kelimenin kartı
/// duvarın üstünde açılır. Az pul varken kalan yerler albümün boş yuvalarıdır; çok pulda duvar kayar.
struct PulDuvarGorunumu: View {
    let durum: UygulamaDurumu
    let alan: CGSize
    let acik: KelimeAnahtari?
    /// Açık kartın duvarın üstünde kapladığı yer (alanın koordinatında); kart kapalıyken nil.
    let kart: CGRect?
    let ac: (KelimeAnahtari) -> Void
    @State private var defter = PulDefteri()
    @State private var kaydirma: CGFloat = 0

    init(durum: UygulamaDurumu, alan: CGSize, acik: KelimeAnahtari?, kart: CGRect?,
         ac: @escaping (KelimeAnahtari) -> Void) {
        self.kart = kart
        self.durum = durum
        self.alan = alan
        self.acik = acik
        self.ac = ac
    }

    var body: some View {
        let pullar = defter.guncel(durum).pullar
        let duvar = PulDuvari(alan: alan, adet: pullar.count)
        let kalip = PulKalibi(olcu: duvar.pul)
        let boy = duvar.icerikYuksekligi
        let gizli = Set(kart.map { duvar.gizlenen($0.offsetBy(dx: 0, dy: kaydirma)) } ?? [])
        ScrollView {
            ZStack(alignment: .topLeading) {
                if !duvar.bosYuvalar.isEmpty {
                    PulBosYerler(kalip: kalip, yerler: duvar.bosYuvalar.map { duvar.cerceve($0).origin },
                                 renk: Tema.Renk.zeminYazi)
                        .frame(width: alan.width, height: boy)
                }
                izgara(pullar, duvar, kalip, gizli)
            }
            .frame(maxWidth: .infinity, minHeight: boy, alignment: .topLeading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.never)
        .scrollTargetBehavior(PulSatirDuragi(duvar: duvar))
        // Sıra sıra izlenir (duvar zaten sıra başında durur): kayarken her karede yeniden çizilmez.
        .onScrollGeometryChange(for: CGFloat.self) { [duvar] g in
            duvar.kaydirmaYeri(g.contentOffset.y + g.contentInsets.top)
        } action: { _, yeni in
            kaydirma = yeni
        }
        // Duvar bütün sıralarla biter: sonraki sıranın dişleri altta görünmez.
        .frame(height: duvar.gorunenYukseklik)
        .frame(height: alan.height, alignment: .top)
        .overlay {
            if pullar.isEmpty { bosNotu }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Pul albümü"))
    }

    private func izgara(_ pullar: [PulOgesi], _ duvar: PulDuvari, _ kalip: PulKalibi,
                        _ gizli: Set<Int>) -> some View {
        let sutun = GridItem(.fixed(duvar.pul.width), spacing: duvar.aralikX, alignment: .topLeading)
        return LazyVGrid(columns: Array(repeating: sutun, count: duvar.sutun), alignment: .leading,
                         spacing: duvar.aralikY) {
            ForEach(Array(pullar.enumerated()), id: \.element.id) { sira, pul in
                PulDugmesi(kalip: kalip, pul: pul, secili: acik == pul.id, ac: { ac(pul.id) })
                    // Kartın altında kalan pula klavye ve VoiceOver gitmez.
                    .disabled(gizli.contains(sira))
                    .accessibilityHidden(gizli.contains(sira))
            }
        }
        .padding(.top, PulDuvari.ustPay)
        .padding(.leading, duvar.cerceve(0).minX)
    }

    /// Hiç pul yokken boş yuvaların üstündeki sakin not.
    private var bosNotu: some View {
        Text("Resmi çizilen her kelime buraya pul olarak yapışır.")
            .font(Tema.Yazi.arayuz(15, .medium))
            .foregroundStyle(Tema.Renk.zeminYazi)
            .multilineTextAlignment(.center)
            .frame(maxWidth: 240)
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .background(Tema.Renk.zemin, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Tema.Renk.zeminYazi.opacity(0.22), lineWidth: 1)
            }
            .allowsHitTesting(false)
    }
}

/// Kaydırma bir sıranın başında durur: duvarın üstünde ve altında kesik pul kalmaz.
private struct PulSatirDuragi: ScrollTargetBehavior {
    let duvar: PulDuvari

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.y = duvar.kaydirmaYeri(target.rect.minY)
    }
}

/// Duvardaki pul: tıklayınca kart. Üstüne gelince pul hafifçe kalkar ("Hareketi azalt"ta yalnız parlar).
private struct PulDugmesi: View {
    let kalip: PulKalibi
    let pul: PulOgesi
    let secili: Bool
    let ac: () -> Void

    var body: some View {
        Button(action: ac) {
            PulPulu(kalip: kalip, oge: pul, dikis: PulRenk.duvarDikisi)
        }
        .buttonStyle(PulKalkisi())
        .accessibilityLabel(Text(verbatim: pul.damgali ? "\(pul.id.lemma), damgalı" : pul.id.lemma))
        .accessibilityHint(Text("Kelime kartını açar"))
        .accessibilityAddTraits(secili ? .isSelected : [])
    }
}

private struct PulKalkisi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        var body: some View {
            etiket
                .contentShape(Rectangle())
                .brightness(basili ? -0.05 : (uzerinde && hareketiAzalt ? 0.03 : 0))
                .scaleEffect(hareketiAzalt ? 1 : (basili ? 0.98 : (uzerinde ? 1.03 : 1)))
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}
#endif
