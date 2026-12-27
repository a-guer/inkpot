#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahnenin zemini: düz renk ve üç büyük düz daire (`sahneDaireleri`). Oku ile Kitaplık arasında daireler yer değiştirir.
struct SahneZemini: View {
    let pencere: CGSize
    let kitaplik: Bool

    var body: some View {
        let yerler: [CGRect] = sahneDaireleri(pencere: pencere, kitaplik: kitaplik)
        let renkler: [Color] = [SahneRenk.mavi, SahneRenk.mor, SahneRenk.sari]
        Tema.Renk.zemin
            // Daireler bilerek taşar; katman zeminin boyunu değiştirmez.
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    ForEach(0..<renkler.count, id: \.self) { i in
                        if yerler.indices.contains(i) {
                            Circle().fill(renkler[i]).sahneYeri(yerler[i])
                        }
                    }
                }
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
#endif
