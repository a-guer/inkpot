#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının kelime kartı. Sözleşme: `TemaKabugu.swift` (4. bölüm). Şimdilik ortak kart.
struct PulKart: View {
    let k: KartBaglami

    var body: some View {
        StandartKart(k: k)
    }
}
#endif
