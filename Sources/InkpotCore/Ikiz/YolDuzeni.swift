import Foundation

// Kıyı yolunun geometrisi: lambaların yoldaki yeri, durakların köyleri, bakış ve izdüşüm.
//
// Yolun ekrandaki kıvrımı sabittir (kompozisyon hep aynı), dünya onun üstünde akar: `d` adım uzaktaki nokta `k` ölçeğiyle ufka
// yaklaşır, `k = 1` kaldığın lambanın durduğu yerdir. Listenin kayması yürüyüşün kendisidir.

/// Yolun durağı. `satirlar`: listedeki metinleri; `yer`: köyün ilk adımı.
public struct YolDuragi: Identifiable, Equatable, Sendable {
    public let lvl: String
    public let ad: String
    public let cumle: String
    public let satirlar: Range<Int>
    public let yer: Double

    public var id: String { lvl }
}

private func durakAdi(_ lvl: String) -> (ad: String, cumle: String) {
    switch lvl {
    case "A1": ("İskele", "Yol burada başlar: kısa, ritmik metinler.")
    case "A2": ("Balıkçı barınağı", "Günlük hayat, küçük öyküler.")
    case "B1": ("Çarşı", "Haberler, masallar, merak edilen şeyler.")
    case "B2": ("Tepe mahallesi", "Daha uzun cümleler, yaşanmış öyküler.")
    case "C1": ("Deniz feneri", "Denemeler ve klasikler; yolun sonu.")
    default: (lvl, "")
    }
}

public struct YolDuzeni: Equatable, Sendable {
    /// Durağın köyü ilk lambasından önce başlar: aradaki boşluk (adım).
    private static let koyBoslugu = 5.0

    /// Satır sırası → lambanın adımı.
    public let yerler: [Double]
    public let duraklar: [YolDuragi]
    public let boy: Double

    public init(_ liste: [YolSatiri]) {
        var yerler: [Double] = [], duraklar: [YolDuragi] = [], yer = 0.0, i = 0
        while i < liste.count {
            let son = liste[i...].firstIndex { $0.lvl != liste[i].lvl } ?? liste.count
            let (ad, cumle) = durakAdi(liste[i].lvl)
            duraklar.append(YolDuragi(lvl: liste[i].lvl, ad: ad, cumle: cumle, satirlar: i..<son, yer: yer))
            if i > 0 { yer += Self.koyBoslugu }
            for _ in i..<son {
                yerler.append(yer)
                yer += 1
            }
            i = son
        }
        self.yerler = yerler; self.duraklar = duraklar; boy = yer
    }
}

// MARK: Bakış

public struct YolNoktasi: Equatable, Sendable {
    public let x: Double
    public let y: Double
    /// Ölçek: ön planda 1, ufukta 0.
    public let k: Double
}

/// Lambanın başı (`x`, `y`, yarıçapı `r`) ve direğinin bastığı yer (`taban`).
public struct YolLambaYeri: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let taban: Double
    public let k: Double
    public let r: Double
}

/// Sahnenin kamerası listeninkinden bu kadar adım geridedir: kaldığın lamba önde durur.
public let ondekiYol = 2.4

/// Kıvrım: `√k` → yolun ortası (sahne eninin oranı). Ön planda sağda, körfezi dönerken solda, ufukta fenerin burnunda.
private enum Kivrim {
    static let adim = 400

    private static let noktalar: [(x: Double, y: Double)] = [
        (0, 0.735), (0.16, 0.715), (0.24, 0.63), (0.32, 0.5), (0.42, 0.405), (0.54, 0.4), (0.68, 0.475), (0.82, 0.6), (1, 0.79),
        (1.25, 1.08), (1.6, 1.55),
    ]

    /// Her karede yüzlerce kez sorulur: 0…1,6 arası çizelge.
    static let cizelge = (0...(adim + 1)).map { deger(Double($0) / Double(adim) * 1.6) }

    /// Tekdüze olmayan aralıkta Catmull–Rom; dışında uçlar.
    private static func deger(_ p: Double) -> Double {
        let n = noktalar
        if p <= 0 { return n[0].y }
        let i = max(1, n.firstIndex { $0.x >= p } ?? n.count - 1)
        func egim(_ a: Int, _ b: Int) -> Double { (n[b].y - n[a].y) / (n[b].x - n[a].x) }
        let m1 = i > 1 ? egim(i - 2, i) : egim(0, 1), m2 = i < n.count - 1 ? egim(i - 1, i + 1) : egim(i - 1, i)
        let u = n[i].x - n[i - 1].x, t = (p - n[i - 1].x) / u, t2 = t * t, t3 = t2 * t
        let bas = (2 * t3 - 3 * t2 + 1) * n[i - 1].y + (t3 - 2 * t2 + t) * u * m1
        return bas + (3 * t2 - 2 * t3) * n[i].y + (t3 - t2) * u * m2
    }
}

/// Sahnenin bakışı. `sahneEni`: panelin solunda kalan en; `ust`, `alt`, `sol`: kabuğun kapladığı (yol onun sağında kıvrılır, deniz
/// altına uzanır).
public struct YolBakisi: Equatable, Sendable {
    /// Perspektifin derinliği: bu kadar adım ötede her şey yarı boydadır.
    private static let derinlik = 9.0
    /// Kamera bundan yakındaki şeyleri çizmez.
    public static let enYakin = -4.2
    /// Direğin durduğu kenar (deniz tarafı) ve boyu (ön planda `birim`'in bu kadarı).
    private static let lambaYani = -0.9, lambaBoyu = 0.62

    public let ufuk: Double
    public let on: Double
    public let derin: Double
    public let yariEn: Double
    /// Eşyanın boyu: kamera ön plandaki lambadan yüksektedir, lambanın başı ufkun altında kalır.
    public let birim: Double
    private let x0: Double
    private let en: Double

    /// `kay`: sahne bu kadar sağa kayar, boyu değişmez.
    public init(boyut: CGSize, sahneEni: Double, ust: Double, alt: Double, sol: Double, kay: Double = 0) {
        let h = Double(boyut.height)
        x0 = sol * 0.8 + kay
        en = sahneEni - sol * 0.8
        ufuk = (ust + (h - ust - alt) * 0.3).rounded()
        on = h - alt - max(46, (h - alt) * 0.085)
        derin = on - ufuk
        yariEn = min(en * 0.155, derin * 0.42)
        birim = min(derin * 0.6, en * 0.5)
    }

    /// `d` adım öndeki nokta. `yan`: −1 yolun deniz kenarı, 1 kara kenarı, ötesi kara (birim: yolun yarı eni).
    public func nokta(_ d: Double, yan: Double = 0) -> YolNoktasi {
        let k = 1 / (1 + d / Self.derinlik)
        let p = min(max(k, 0).squareRoot() / 1.6, 1) * Double(Kivrim.adim), i = Int(p), c = Kivrim.cizelge
        return YolNoktasi(x: x0 + (c[i] + (c[i + 1] - c[i]) * (p - Double(i))) * en + yan * yariEn * k, y: ufuk + derin * k, k: k)
    }

    /// `k` ölçeğindeki yerde yolun ortası; 0 ufuktaki burun.
    public func yatay(_ k: Double) -> Double { nokta(k > 0 ? Self.derinlik * (1 / k - 1) : .infinity).x }

    /// Görünmeyecek kadar yakındaysa nil.
    public func lamba(_ d: Double) -> YolLambaYeri? {
        if d < Self.enYakin { return nil }
        let n = nokta(d, yan: Self.lambaYani)
        return YolLambaYeri(x: n.x, y: n.y - Self.lambaBoyu * birim * n.k, taban: n.y, k: n.k, r: 0.075 * birim * n.k)
    }

    /// Fareye en yakın lambanın satır sırası. Yakınlar öncelikli: üst üste düşen uzak lambalardan öndeki seçilir. Ayırt edilemeyecek
    /// kadar uzaktakiler seçilmez.
    public func lambaBul(_ yerler: [Double], kamera: Double, x: Double, y: Double) -> Int? {
        var bulunan: Int?, enIyi = Double.infinity
        for (i, yer) in yerler.enumerated() {
            guard let l = lamba(yer - kamera) else { continue }
            if l.k < 0.07 { break }
            let pay = max(11, 2.4 * l.r)
            // Direk de lambanındır.
            let dy = y < l.y ? l.y - y : y > l.taban ? y - l.taban : 0
            let u = hypot((x - l.x) * (y > l.y + pay ? 1.8 : 1), dy)
            if u < pay, u - l.k * 6 < enIyi {
                enIyi = u - l.k * 6
                bulunan = i
            }
        }
        return bulunan
    }
}

/// Kaldığın lamba "Kaldığın yer" kartının arkasında kalmasın diye sahnenin sağa kayması (`YolBakisi.kay`). `kartSagi`: kartın
/// sağ kenarı, `b`: kaymamış bakış. Geniş pencerede 0.
public func yolKaymasi(_ b: YolBakisi, kartSagi: Double, sahneEni: Double) -> Double {
    guard let l = b.lamba(ondekiYol) else { return 0 }
    let halka = 46 * l.k + 8
    return max(0, min(kartSagi + halka, sahneEni - halka) - l.x).rounded(.up)
}

// MARK: Arama

public final class YolArama: Sendable {
    private let metinler: [String]

    public init(_ l: [YolSatiri]) {
        metinler = l.map { aramaBicimi((["\($0.no)", $0.t, $0.tt, $0.s, $0.au, $0.src] + $0.k).joined(separator: " ")) }
    }

    /// Sorguya uyan satırların sırası; boş sorguda nil.
    public func ara(_ sorgu: String) -> [Int]? {
        let sorgu = AramaSorgusu(sorgu)
        return sorgu.bos ? nil : metinler.indices.filter { sorgu.uyar(metinler[$0]) }
    }
}

// MARK: Yolun listesi

/// Listenin dikey yerleşimi: durak başlıkları ve satırlar, sabit boylarla.
public struct YolListeDuzeni: Equatable, Sendable {
    public static let metinBoyu = 140.0, durakBoyu = 104.0, sonBoslugu = 28.0

    private enum Oge: Equatable, Sendable { case durak(Int), metin(Int) }

    public let boy: Double
    /// Satır sırası → y.
    public let metinY: [Double]
    public let durakY: [Double]
    private let ogeler: [(oge: Oge, y: Double)]
    private let duraklar: [YolDuragi]

    public init(_ d: [YolDuragi]) {
        var ogeler: [(oge: Oge, y: Double)] = [], metinY: [Double] = [], durakY: [Double] = [], y = 0.0
        for (i, durak) in d.enumerated() {
            ogeler.append((.durak(i), y))
            durakY.append(y)
            y += Self.durakBoyu
            for sira in durak.satirlar {
                ogeler.append((.metin(sira), y))
                metinY.append(y)
                y += Self.metinBoyu
            }
        }
        boy = ogeler.isEmpty ? 0 : y + Self.sonBoslugu
        self.metinY = metinY; self.durakY = durakY; self.ogeler = ogeler; duraklar = d
    }

    public static func == (a: YolListeDuzeni, b: YolListeDuzeni) -> Bool { a.duraklar == b.duraklar }

    /// `y`'yi içeren öğe (ikili arama); liste boşsa nil.
    private func oge(_ y: Double) -> (oge: Oge, y: Double)? {
        guard !ogeler.isEmpty else { return nil }
        var a = 0, b = ogeler.count - 1
        while a < b {
            let orta = (a + b + 1) / 2
            if ogeler[orta].y <= y { a = orta } else { b = orta - 1 }
        }
        return ogeler[a]
    }

    /// Şeritte seçili durak: yapışık başlığın hemen altındaki öğeninki.
    public func durak(kayma: Double) -> Int {
        switch oge(kayma + Self.durakBoyu + 4)?.oge {
        case .durak(let i)?: i
        case .metin(let sira)?: duraklar.firstIndex { sira < $0.satirlar.upperBound } ?? 0
        case nil: 0
        }
    }

    /// Listenin kayması → kameranın adımı. Bakış çizgisi listenin başında üstte, sonunda altta: iki uçtaki lambaya da varılır.
    /// `kayma(sira:gorunen:)` tersidir.
    public func kamera(yerler: [Double], kayma: Double, gorunen: Double) -> Double {
        let oran = min(max(kayma / max(1, boy - gorunen), 0), 1)
        let cizgi = kayma + Self.durakBoyu + oran * (gorunen - Self.durakBoyu - Self.sonBoslugu) - Self.metinBoyu * oran
        guard let (oge, y) = oge(cizgi) else { return 0 }
        switch oge {
        case .durak(let i):
            let ilk = duraklar[i].satirlar.lowerBound, once = ilk > 0 ? yerler[ilk - 1] + 1 : yerler[0]
            return once + (yerler[ilk] - once) * min(1, (cizgi - y) / Self.durakBoyu)
        case .metin(let sira): return yerler[sira] + min(1, max(0, (cizgi - y) / Self.metinBoyu))
        }
    }

    /// O satırın lambası tam önde olsun diye listenin kayması.
    public func kayma(sira: Int, gorunen: Double) -> Double {
        guard metinY.indices.contains(sira) else { return 0 }
        let enCok = max(1, boy - gorunen)
        // cizgi(kayma) = y  →  kayma·(1 + c/enCok) = y − başlık
        let c = gorunen - Self.durakBoyu - Self.sonBoslugu - Self.metinBoyu
        return min(max((metinY[sira] - Self.durakBoyu) / (1 + c / enCok), 0), enCok)
    }
}

/// Yol panelinin eni, pencerenin enine göre.
public func yolPanelEni(_ pencere: Double) -> Double {
    pencere >= 1240 ? 452 : pencere >= 1000 ? 396 : pencere >= 800 ? 344 : 320
}
