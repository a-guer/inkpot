#if os(macOS)
import InkpotCore
import SwiftUI

// Kitaplık'ın altındaki metin getirme kapsülü, üstünde açılan bağlantı alanı ve bırakma çerçevesi.

/// "Yapıştır ⌘V", "Dosya", "Bağlantı".
struct SahneGetirKapsulu: View {
    let k: KitaplikBaglami
    let baglantiAcik: Binding<Bool>
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 6) {
            Button(action: k.yapistir) { SahneEtiket("Yapıştır ⌘V", .yapistir) }
                .buttonStyle(SahneDugmesi(tur: .vurgu, yukseklik: 52))
                .help("Panodaki metni Kitaplık'a ekle (⌘V)")
                .accessibilityLabel(Text("Yapıştır"))
            Button(action: k.dosyaSec) { SahneEtiket("Dosya", .dosya) }
                .buttonStyle(SahneDugmesi(tur: .duz))
                .help("Metin dosyası ya da e-kitap seç (.txt, .md, .epub); pencereye de bırakabilirsin")
            Button { cevir() } label: { SahneEtiket("Bağlantı", .baglanti) }
                .buttonStyle(SahneDugmesi(tur: baglantiAcik.wrappedValue ? .koyu : .duz))
                .help("Bir web sayfasının metnini getir")
                .accessibilityValue(Text(baglantiAcik.wrappedValue ? "açık" : "kapalı"))
        }
        .padding(7)
        .fixedSize()
        .sahneCam(Capsule(style: .circular))
    }

    private func cevir() {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { baglantiAcik.wrappedValue.toggle() }
    }
}

/// Kapsülün üstündeki cam panel: bağlantı alanı, getirmenin durumu ve notu. Hiçbiri yoksa boş.
struct SahneGetirPaneli: View {
    let k: KitaplikBaglami
    let acik: Binding<Bool>
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var alanGorunur: Bool { acik.wrappedValue || !k.baglanti.wrappedValue.isEmpty || k.indiriliyor }
    private var gorunur: Bool { alanGorunur || k.kitapAciliyor || k.not != nil }

    var body: some View {
        ZStack(alignment: .bottom) {
            if gorunur {
                panel.transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: 10)))
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: gorunur)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: alanGorunur)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 10) {
            if alanGorunur { alan }
            KitaplikDurumSatiri(k: k, davet: nil)
            KitaplikNotSatiri(k: k)
        }
        .padding(14)
        .frame(width: 460, alignment: .leading)
        .sahneCam(RoundedRectangle(cornerRadius: 30, style: .circular), .panel)
        .accessibilityElement(children: .contain)
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }

    private var alan: some View {
        HStack(alignment: .top, spacing: 8) {
            KitaplikBaglantiAlani(k: k, genislik: nil)
            Button("Getir", action: k.baglantiGonder)
                .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: 44, yatayPay: 18))
                .disabled(k.baglantiKapali || k.indiriliyor || k.baglanti.wrappedValue.isEmpty)
                .help("Sayfayı indir ve Kitaplık'a ekle (↩)")
        }
    }
}

/// Pencerenin üstünde bir dosya ya da bağlantı sürüklenirken.
struct SahneBirakma: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(SahneRenk.vurgu.opacity(0.08))
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(SahneRenk.vurgu, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 9]))
            Label("Bırak, Kitaplık'a ekleyeyim", systemImage: "arrow.down.doc")
                .sahneYazisi(20, 600, sikilik: -0.01)
                .foregroundStyle(SahneRenk.vurguYazi)
                .padding(.horizontal, 28)
                .frame(height: 60)
                .background(SahneRenk.vurgu, in: Capsule(style: .circular))
        }
        .padding(10)
        .allowsHitTesting(false)
    }
}
#endif
