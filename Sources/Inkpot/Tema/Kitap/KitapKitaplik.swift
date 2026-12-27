#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Şimdilik ortak düzen.
struct KitapKitaplik: View {
    let k: KitaplikBaglami

    var body: some View {
        StandartKitaplik(k: k)
    }
}
#endif
