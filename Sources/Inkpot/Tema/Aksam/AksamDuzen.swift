#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının kabuğu. Sözleşme: `TemaKabugu.swift` (2. bölüm). Şimdilik ortak kabuk.
struct AksamDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    static func gecePayi(_ pencere: CGSize) -> GecePayi { StandartDuzen<Icerik>.gecePayi(pencere) }

    var body: some View {
        StandartDuzen(d: d) { icerik }
    }
}
#endif
