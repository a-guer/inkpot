#if os(macOS)
import SwiftUI

/// Ortak kabuk (kendi kabuğunu çizmeyen tema bunu kullanır): solda cam kenar çubuğu, sağda bölüm, arkada temanın
/// zemini ve iki parıltı.
struct StandartDuzen<Icerik: View>: View {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    static func gecePayi(_ pencere: CGSize) -> GecePayi { GecePayi(solu: AnaGorunum.icerikSolu) }

    var body: some View {
        HStack(spacing: 0) {
            KenarCubugu(d: d)
                .kabukKapali(d)
                .padding(AnaGorunum.kenarPayi)
            icerik
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            if let duzen = arkaDuzen {
                ArkaPlan(duzen: duzen)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
    }

    /// Gecede zemin konağın sahnesidir.
    private var arkaDuzen: ArkaPlan.Duzen? {
        switch d.bolum {
        case .yol, .kasaba, .yuruyus: nil
        case .oku: .oku
        case .kitaplik: .kitaplik
        case .hikaye: .hikaye
        }
    }
}
#endif
