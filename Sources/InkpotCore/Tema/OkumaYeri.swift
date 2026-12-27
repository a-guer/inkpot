import Foundation

/// Okurun sayfadaki yeri, düzenden bağımsız: ekranın tepesindeki metnin sayfadaki oranı (0…1). Tema değişince yeni
/// düzen bununla aynı yerden açılır: kaydıran düzen kaydırma konumuna, cümle cümle gösteren düzen (Sahne) belirtece çevirir.
public enum OkumaYeri {
    /// Kaydırma konumundan oran; ölçülmemiş içerikte ve tepede 0.
    public static func oran(konum: Double, icerik: Double) -> Double {
        guard konum.isFinite, icerik.isFinite, icerik > 0 else { return 0 }
        return min(1, max(0, konum / icerik))
    }

    /// Belirteç sırasından oran.
    public static func oran(belirtec: Int, sayi: Int) -> Double {
        oran(konum: Double(belirtec), icerik: Double(sayi))
    }

    /// Orana karşılık gelen kaydırma konumu: sona taşmaz. Yer tepedeyse, içerik kaba sığıyorsa ya da ölçü yoksa nil.
    public static func konum(oran: Double, icerik: Double, kap: Double) -> Double? {
        guard oran.isFinite, oran > 0, icerik.isFinite, kap.isFinite, kap > 0, icerik > kap else { return nil }
        let k = min(min(1, oran) * icerik, icerik - kap)
        return k >= 1 ? k : nil
    }

    /// Orana karşılık gelen belirteç; yer tepedeyse ya da belirteç yoksa nil.
    public static func belirtec(oran: Double, sayi: Int) -> Int? {
        guard oran.isFinite, oran > 0, sayi > 0 else { return nil }
        // Oran belirteç sırasından geldiyse bölme payı bir öncekine düşürmesin.
        return min(sayi - 1, Int((min(1, oran) * Double(sayi) + 1e-6).rounded(.down)))
    }
}
