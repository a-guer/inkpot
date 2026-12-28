#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Kitaplık karuselinde görünen bir kart.
public struct SahneKarti: Identifiable, Equatable, Sendable {
    /// Metnin listedeki sırası.
    public let sira: Int
    /// Pencere koordinatında (pt). Kenardaki kartlar taslaktaki gibi pencereden taşar.
    public let cerceve: CGRect
    /// 1 ortadaki büyük kart, 0 yan kart; geçişte arası (içerik bununla solar ya da büyür).
    public let yakinlik: CGFloat
    /// Köşe yarıçapı: yan 44, orta 60, `olcek` ile.
    public let kose: CGFloat

    public var id: Int { sira }
}

/// Kitaplık karuselinin yerleşimi.
public struct SahneKaruseli: Equatable, Sendable {
    /// Pencerede bir kısmı bile görünen kartlar, soldan sağa. Metin yoksa boş.
    public let kartlar: [SahneKarti]
    /// Ortadaki kartın durağan yeri; metin yokken boş durum da burada durur.
    public let merkez: CGRect
    /// Alttaki Yapıştır / Dosya / Bağlantı kapsülünün yeri (440×66; kapsül ortalanır).
    public let eylemler: CGRect
    /// Taslağa göre ölçek (1440×900'de 1): kart içi ölçüler bununla çarpılır.
    public let olcek: CGFloat
    /// Bir karttan ötekine sürükleme mesafesi (pt).
    public let adim: CGFloat
    /// Halka: son metinden sonra ilk gelir, her metnin iki yanında kart vardır.
    public let doner: Bool
}

/// Taslağa göre ölçek: genişlik sınırı iki yanda komşu kartları görünür bırakır.
private func sahneKaruselOlcegi(_ p: CGSize, ust: CGFloat, alt: CGFloat) -> CGFloat {
    min((alt - ust) / 640, 0.62 * p.width / 492, 1.35)
}

/// Karuseli yerleştirir. `konum` ortadaki kartın kesirli sırasıdır (2,5: 2 ile 3'ün arası); aralık dışı ya da
/// geçersiz değer sığdırılır. Orta kart 492×640, yan kart 320×450, aralık 20 (hepsi × `olcek`); aralık her kesirde
/// aynıdır, kartlar hiç çakışmaz. Ölçek pencereye göre 0,64…1,35. `sayi` ne olursa olsun yalnız görünen kartlar
/// hesaplanır. 900×600'den küçük ya da ölçülmemiş pencere 900×600 sayılır.
///
/// `halka` istenirse ve pencereye aynı anda sığandan çok metin varsa karusel döner (`doner`): `konum` sığdırılmaz, sarılır;
/// ilk metnin solunda sonuncular durur. Hiçbir metin iki kez görünmez.
public func sahneKaruseli(pencere: CGSize, sayi: Int, konum: CGFloat, halka: Bool = false) -> SahneKaruseli {
    let p = sahnePenceresi(pencere)
    func ara(_ alcak: CGFloat, _ tam: CGFloat) -> CGFloat { sahneAra(alcak, tam, yukseklik: p.height) }
    let eylemler = CGRect(x: (p.width - 440) / 2, y: p.height - 66 - ara(18, 30), width: 440, height: 66)
    let ust = sahneSekmeleri(pencere: p).maxY + ara(16, 38)
    let alt = eylemler.minY - ara(16, 52)
    let k = sahneKaruselOlcegi(p, ust: ust, alt: alt)
    let ortaY = (ust + alt) / 2

    func kart(_ i: Int, _ q: CGFloat) -> SahneKarti {
        let d = CGFloat(i) - q
        let t = min(abs(d), 1)
        let w = (492 - 172 * t) * k
        let h = (640 - 190 * t) * k
        // Ortadan ilk komşuya 426, sonrakilere 340: komşular arasındaki boşluk hep 20 kalır.
        let uzaklik = (426 * t + 340 * max(abs(d) - 1, 0)) * k
        let x = p.width / 2 + (d < 0 ? -uzaklik : uzaklik)
        return SahneKarti(sira: i, cerceve: CGRect(x: x - w / 2, y: ortaY + 3 * t * k - h / 2, width: w, height: h),
                          yakinlik: 1 - t, kose: (60 - 16 * t) * k)
    }

    // Kart ortadan kaç adım uzakta pencereden çıkar; iki yandaki bu aralığa en çok kaç kart sığar.
    let gorunen = 2 * (1 + (p.width / (2 * k) - 266) / 340)
    let doner = halka && sayi > Int(gorunen) + 1

    var kartlar: [SahneKarti] = []
    if doner {
        let q = sahneSar(konum, sayi)
        let yayilim = Int(gorunen / 2) + 1
        let orta = Int(q)
        kartlar = ((orta - yayilim)...(orta + 1 + yayilim)).map { i in
            let c = kart(i, q)
            return SahneKarti(sira: ((i % sayi) + sayi) % sayi, cerceve: c.cerceve, yakinlik: c.yakinlik, kose: c.kose)
        }.filter { $0.cerceve.maxX > 0 && $0.cerceve.minX < p.width }
    } else if sayi > 0 {
        let q = sahneSigdir(konum, sayi)
        let yayilim = Int((p.width / 2 / (340 * k)).rounded(.up)) + 1
        let orta = Int(q)
        kartlar = (max(0, orta - yayilim)...min(sayi - 1, orta + 1 + yayilim)).map { kart($0, q) }
            .filter { $0.cerceve.maxX > 0 && $0.cerceve.minX < p.width }
    }
    return SahneKaruseli(kartlar: kartlar, merkez: kart(0, 0).cerceve, eylemler: eylemler, olcek: k, adim: 426 * k,
                         doner: doner)
}

/// Sürüklerken kesirli konum: `kayma` parmağın yatay yolu (pt, sağa artı), `adim` `SahneKaruseli.adim`.
/// Uçlarda durur (`doner` ise başa sarar); geçersiz girdide `baslangic`; metin yoksa 0.
public func sahneKaruselKonumu(baslangic: Int, kayma: CGFloat, adim: CGFloat, sayi: Int, doner: Bool = false) -> CGFloat {
    let yol = kayma.isFinite && adim.isFinite && adim > 0 ? kayma / adim : 0
    let konum = CGFloat(baslangic) - yol
    return doner ? sahneSar(konum, sayi) : sahneSigdir(konum, sayi)
}

/// Sürükleme bırakılınca ortaya oturacak kartın sırası: en yakın kart; `adim`'ın beşte birinden uzun bir
/// sürükleme en az bir kart ilerletir. Uçlarda durur (`doner` ise başa sarar); geçersiz girdide `baslangic`; metin yoksa 0.
public func sahneKaruselHedefi(baslangic: Int, kayma: CGFloat, adim: CGFloat, sayi: Int, doner: Bool = false) -> Int {
    let bas = sahneSigdir(CGFloat(baslangic), sayi)
    guard kayma.isFinite, adim.isFinite, adim > 0 else { return Int(bas) }
    let yol = -kayma / adim
    var hedef = (bas + yol).rounded()
    if hedef == bas, abs(yol) > 0.2 { hedef += yol > 0 ? 1 : -1 }
    return Int(doner ? sahneSar(hedef, sayi) : sahneSigdir(hedef, sayi))
}

/// Liste değişince ortadaki kartın yeni sırası: liste uzadıysa ilk yeni metin; yoksa ortadaki metin nereye gittiyse
/// orası; ortadaki silindiyse yerine geçen (sonuncuysa bir önceki). Liste boşsa 0.
public func sahneKaruselSirasi<Kimlik: Hashable>(eski: [Kimlik], yeni: [Kimlik], orta: Int) -> Int {
    guard !yeni.isEmpty else { return 0 }
    if yeni.count > eski.count {
        let bilinen = Set(eski)
        if let i = yeni.firstIndex(where: { !bilinen.contains($0) }) { return i }
    }
    if eski.indices.contains(orta), let i = yeni.firstIndex(of: eski[orta]) { return i }
    return min(max(orta, 0), yeni.count - 1)
}

/// `q`, 0 ile `sayi` arasına sarılmış (`sayi` hariç); geçersizse ve metin yoksa 0.
private func sahneSar(_ q: CGFloat, _ sayi: Int) -> CGFloat {
    guard sayi > 0, q.isFinite else { return 0 }
    let n = CGFloat(sayi)
    let r = q - (q / n).rounded(.down) * n
    return r >= 0 && r < n ? r : 0
}

private func sahneSigdir(_ q: CGFloat, _ sayi: Int) -> CGFloat {
    guard sayi > 0, q.isFinite else { return 0 }
    return min(max(q, 0), CGFloat(sayi - 1))
}
