#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının Oku'su. Sözleşme: `TemaKabugu.swift` (3. bölüm). Şimdilik ortak düzen.
struct PulOku: TemaOkuDuzeni {
    let o: OkuBaglami

    static var ustSinir: CGFloat { StandartOku.ustSinir }

    var body: some View {
        StandartOku(o: o)
    }
}
#endif
