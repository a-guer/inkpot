#if os(macOS)
import InkpotCore
import SwiftUI

/// Afiş temasının kelime kartı. Sözleşme: `TemaKabugu.swift` (4. bölüm). Şimdilik ortak kart.
struct AfisKart: View {
    let k: KartBaglami

    var body: some View {
        StandartKart(k: k)
    }
}
#endif
