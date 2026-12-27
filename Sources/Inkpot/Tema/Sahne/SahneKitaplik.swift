#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Şimdilik ortak düzen.
struct SahneKitaplik: View {
    let k: KitaplikBaglami

    var body: some View {
        StandartKitaplik(k: k)
    }
}
#endif
