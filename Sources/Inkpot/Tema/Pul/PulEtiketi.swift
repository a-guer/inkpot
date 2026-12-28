#if os(macOS)
import SwiftUI

/// Düğmedeki `Label`: simgesi verilirse taslaktaki çizim, yoksa düğmenin kendi SF simgesi.
struct PulEtiketi: LabelStyle {
    let cizim: CizgiSimgesi?

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 9) {
            if let cizim {
                CizgiSimge(cizim)
            } else {
                configuration.icon.font(.system(size: 15, weight: .semibold))
            }
            configuration.title
        }
    }
}
#endif
