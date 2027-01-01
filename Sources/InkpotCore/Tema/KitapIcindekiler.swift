#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Kitaplık'ın sağ sayfasındaki "İçindekiler" listesinin ölçüleri (pt).
///
/// `resim`, `metin`, `yuzde` satırın kendi koordinatlarında; `satir(_:)` listenin içeriğinde (kaydırılan
/// alanda) verilir. Negatif adet 0, geçersiz ölçü 0 sayılır; sonuç hiç negatif olmaz.
public struct KitapIcindekiler: Equatable, Sendable {
    public static let baslik = "İçindekiler"
    /// Başlığın sağındaki küçük yazı.
    public static let yuzdeAciklamasi = "ne kadarını anlıyorsun"
    /// Hiç metin yokken listenin yerinde duran başlık ve cümle.
    public static let bosBaslik = "Bu sayfa şimdilik boş"
    public static let bosAciklama = "Açtığın her metin burada bir satır olur: resmi, adı ve ne kadarını anladığın."

    /// Kendi metinlerinin altındaki "Hazır kitaplıktan" bölümünün satırı: en çok dört öneri.
    public static func hazirSatir(oneri: Int) -> Int { min(max(oneri, 0), 4) }

    public let adet: Int
    /// Üstündeki 1 pt çizgi dahil.
    public let satirYuksekligi: CGFloat = 104
    public let resimBoyu: CGFloat = 86
    /// Sayfanın üstünden ilk satıra: 40 boşluk, başlık satırı, 18 boşluk.
    public let listeUstu: CGFloat = 107
    /// Listenin sayfadaki yüksekliği (altta 36 boşluk kalır).
    public let gorunenYukseklik: CGFloat
    /// Bütün satırların yüksekliği.
    public let icerikYuksekligi: CGFloat
    /// Satırın resmi, başlık (25 pt, en çok iki satır) + kaynak yazısı ve sağa dayalı yüzdesi (32 pt).
    public let resim: CGRect
    public let metin: CGRect
    public let yuzde: CGRect
    private let genislik: CGFloat

    /// `genislik` sayfanın iç genişliğidir (yan boşluklar düşülmüş).
    public init(adet: Int, sayfaYuksekligi: CGFloat, genislik: CGFloat) {
        func gecerli(_ x: CGFloat) -> CGFloat { x.isFinite ? max(x, 0) : 0 }
        self.adet = max(0, adet)
        self.genislik = gecerli(genislik)
        gorunenYukseklik = max(0, gecerli(sayfaYuksekligi) - listeUstu - 36)
        icerikYuksekligi = CGFloat(self.adet) * satirYuksekligi
        let bosluk: CGFloat = 18
        // "%100" 32 pt EB Garamond ile 67 pt'dir.
        let yuzdeGen: CGFloat = 72, yuzdeBoslugu: CGFloat = 10
        resim = CGRect(x: 0, y: (satirYuksekligi - resimBoyu) / 2, width: resimBoyu, height: resimBoyu)
        let metinX = resimBoyu + bosluk
        let metinGen = max(0, self.genislik - metinX - yuzdeBoslugu - yuzdeGen)
        metin = CGRect(x: metinX, y: 0, width: metinGen, height: satirYuksekligi)
        yuzde = CGRect(x: metinX + metinGen + yuzdeBoslugu, y: 0, width: yuzdeGen, height: satirYuksekligi)
    }

    /// Liste yerine `bosBaslik` ve `bosAciklama` gösterilir.
    public var bos: Bool { adet == 0 }
    /// Satırlar sayfaya sığmıyor: liste kendi içinde kayar.
    public var kayar: Bool { icerikYuksekligi > gorunenYukseklik }
    /// Kaydırmadan bütünüyle görünen satır sayısı (en çok `adet`).
    public var tamSatir: Int { min(adet, Int(min(gorunenYukseklik / satirYuksekligi, 1_000_000))) }

    /// `i`. satırın çerçevesi; `i` 0'dan başlar.
    public func satir(_ i: Int) -> CGRect {
        CGRect(x: 0, y: CGFloat(i) * satirYuksekligi, width: genislik, height: satirYuksekligi)
    }
}
