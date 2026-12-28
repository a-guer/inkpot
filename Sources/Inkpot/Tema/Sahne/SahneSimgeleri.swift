#if os(macOS)
import InkpotCore
import SwiftUI

// Sahne'nin çizgi simgeli düğmeleri.

/// Dinle / Duraklat / Devam et: davranış ortak `OkuDinleDugmesi` ile aynı (`o.dinle`, ses rehberinin çapası), simge
/// taslağın üçgeni.
struct SahneDinleDugmesi: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let ad = dinleDugmesi(o.dinleme).ad
        Button(action: o.dinle) {
            HStack(spacing: 10) {
                CizgiSimge(o.dinleme == .okunuyor ? .duraklat : .oyna, 18)
                Text(ad)
                    .fixedSize()
                    .contentTransition(.opacity)
            }
        }
        .anchorPreference(key: SesRehberiCapasi.self, value: .bounds) { [.dinle: $0] }
        .help("\(ad) · Boşluk")
        .accessibilityLabel(Text(ad))
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }
}

/// Simge ve ad; taslaktaki 10 pt aralıkla.
struct SahneEtiket: View {
    let ad: String
    let simge: CizgiSimgesi

    init(_ ad: String, _ simge: CizgiSimgesi) {
        self.ad = ad
        self.simge = simge
    }

    var body: some View {
        HStack(spacing: 10) {
            CizgiSimge(simge)
            Text(ad)
        }
    }
}
#endif
