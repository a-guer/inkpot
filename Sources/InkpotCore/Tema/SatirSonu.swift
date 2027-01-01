#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Kaydırılan sayfanın altında yarım satır görünmesin: satırın saydamlığı (0…1). `gorunenAlt` görünür alanın alt kenarı, satırın
/// tepesine göre; satır, altı o kenarın `pay` üstüne girince 6 pt içinde belirir. `ilk` verilirse yalnız o kadar yüksek üst
/// kısmı aranır: uzun kutu, başlığı göründüğünde belirir.
public func satirSaydamligi(gorunenAlt: CGFloat, boy: CGFloat, pay: CGFloat, ilk: CGFloat = .infinity) -> Double {
    Double(min(max((gorunenAlt - min(boy, ilk) - pay + 6) / 6, 0), 1))
}
