#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının kelime kartı. Sözleşme: `TemaKabugu.swift` (4. bölüm). Şimdilik ortak kart.
struct KitapKart: View {
    let k: KartBaglami

    var body: some View {
        StandartKart(k: k)
    }
}
#endif
