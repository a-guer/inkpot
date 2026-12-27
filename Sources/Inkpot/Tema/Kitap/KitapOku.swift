#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının Oku'su. Sözleşme: `TemaKabugu.swift` (3. bölüm). Şimdilik ortak düzen.
struct KitapOku: TemaOkuDuzeni {
    let o: OkuBaglami

    static var ustSinir: CGFloat { StandartOku.ustSinir }

    var body: some View {
        StandartOku(o: o)
    }
}
#endif
