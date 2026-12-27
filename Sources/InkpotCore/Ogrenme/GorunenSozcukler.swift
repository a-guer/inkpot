#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Kaydırılan sayfada ekrana gerçekten gelen sözcükler. Sayfa ortasından açılabildiğinde (Sahne'nin "Bütün sayfa"sı,
/// okurun cümlesinden) görülen en alt nokta yetmez: üstte kalan, hiç gösterilmeyen sözcükleri de görülmüş yapar.
///
/// Sözcüklerin yerleri ve kaydırma ayrı ayrı gelir; `belirtecler` o an görünenlerdir, toplamı ziyaret tutar
/// (`SayfaZiyareti.gosterildi`). Bütün ölçüler içeriğin koordinatında, pt.
public struct GorunenSozcukler: Equatable, Sendable {
    /// Belirteç sırası → sözcüğün yeri.
    public var yerler: [Int: CGRect] = [:]
    /// Yazı ekranda ve yerleşmiş (sürüm geçişi bitti, gizli değil). Değilse hiçbir şey görülmüş sayılmaz.
    public var hazir = false
    /// Sayfanın açılacağı yer (0…1); oraya kaydırılana dek ekrandaki tepe okura gösterilmiş sayılmaz.
    private var donus: Double?
    private var bas = 0.0
    private var son = 0.0

    /// `donus`: okurun saklanan yeri (`OkumaYeri`); 0 ise sayfa tepeden açılır.
    public init(donus: Double = 0) {
        self.donus = donus.isFinite && donus > 0 ? donus : nil
    }

    /// Kaydırma ya da yerleşim değişti. `solma`: altta devamı varken okunmayacak kadar solan yükseklik.
    public mutating func kaydirildi(konum: Double, icerik: Double, kap: Double, solma: Double = 0) {
        guard konum.isFinite, icerik.isFinite, kap.isFinite, icerik > 0, kap > 0 else { return }
        if let d = donus {
            // Yerine geldi (konum tepeden ayrıldı) ya da kaydıracak yer yok.
            guard konum >= 1 || OkumaYeri.konum(oran: d, icerik: icerik, kap: kap) == nil else { return }
            donus = nil
        }
        bas = konum
        son = konum + kap
        if son < icerik - 2 { son -= max(0, solma) }
    }

    /// Şu an görünen sözcüklerin belirteçleri: ortası görünen kısımda olanlar. Sayfanın ilk sözcüğü görünüyorsa ondan
    /// önceki gizli başlık da görülmüştür (cümle cümle okurken ve öbür temalardaki gibi).
    public var belirtecler: Set<Int> {
        guard hazir, donus == nil, son > bas else { return [] }
        var sonuc = Set<Int>()
        for (i, r) in yerler where Double(r.midY) >= bas && Double(r.midY) <= son { sonuc.insert(i) }
        if let ilk = yerler.keys.min(), ilk > 0, sonuc.contains(ilk) { sonuc.formUnion(0..<ilk) }
        return sonuc
    }
}
