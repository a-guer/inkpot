#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının kelime kartı. Sözleşme: `TemaKabugu.swift` (4. bölüm). Şimdilik ortak kart.
struct AksamKart: View {
    let k: KartBaglami

    var body: some View {
        StandartKart(k: k)
    }
}
#endif
