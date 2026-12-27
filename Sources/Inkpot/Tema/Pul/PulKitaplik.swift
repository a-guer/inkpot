#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Şimdilik ortak düzen.
struct PulKitaplik: View {
    let k: KitaplikBaglami

    var body: some View {
        StandartKitaplik(k: k)
    }
}
#endif
