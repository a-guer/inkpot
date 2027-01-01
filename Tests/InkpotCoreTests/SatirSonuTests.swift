#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

@Suite struct SatirSonuTests {
    /// Yarım satır görünmez; altı payın üstüne girince 6 pt içinde belirir.
    @Test(arguments: [(20.0, 0.0), (37, 0), (38, 0), (41, 0.5), (44, 1), (400, 1), (-50, 0)])
    func satirButunuyleGirinceBelirir(alt: Double, beklenen: Double) {
        #expect(abs(satirSaydamligi(gorunenAlt: alt, boy: 30, pay: 14) - beklenen) < 1e-9)
    }

    /// Sayfadan uzun kutu başlığıyla belirir; `ilk`ten kısa kutuda bütünü aranır.
    @Test func uzunKutuBasligiyla() {
        #expect(satirSaydamligi(gorunenAlt: 70, boy: 900, pay: 14) == 0)
        #expect(satirSaydamligi(gorunenAlt: 62, boy: 900, pay: 14, ilk: 48) == 1)
        #expect(satirSaydamligi(gorunenAlt: 50, boy: 900, pay: 14, ilk: 48) == 0)
        #expect(satirSaydamligi(gorunenAlt: 44, boy: 30, pay: 14, ilk: 48) == 1)
    }
}
