#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Şimdilik ortak düzen.
struct AksamKitaplik: View {
    let k: KitaplikBaglami

    var body: some View {
        StandartKitaplik(k: k)
    }
}
#endif
