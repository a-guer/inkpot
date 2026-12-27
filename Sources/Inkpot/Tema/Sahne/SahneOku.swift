#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının Oku'su. Sözleşme: `TemaKabugu.swift` (3. bölüm). Şimdilik ortak düzen.
struct SahneOku: TemaOkuDuzeni {
    let o: OkuBaglami

    static var ustSinir: CGFloat { StandartOku.ustSinir }

    var body: some View {
        StandartOku(o: o)
    }
}
#endif
