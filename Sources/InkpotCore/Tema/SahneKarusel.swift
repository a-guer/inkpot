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

/// Bölüm sekmelerinin alt kenarı: ana kapsülün hemen altında (üstten 82) 42 pt yüksektirler.
public let sahneSekmelerininAlti: CGFloat = 124

/// Dönen karusel (`halka`), bölüm sekmelerine ve altlarındaki `ek` pt'ye yer açacak kadar küçülmüş: kartlar aynı orandadır,
/// alttaki kapsül yerinde kalır.
public func sahneSekmeliKarusel(pencere: CGSize, sayi: Int, konum: CGFloat, ek: CGFloat = 0) -> SahneKaruseli {
    let p = sahnePenceresi(pencere)
    let eylemler = sahneKaruseli(pencere: p, sayi: 0, konum: 0).eylemler
    let ust = sahneSekmeleri(pencere: p).maxY + sahneAra(16, 38, yukseklik: p.height)
    let yeniUst = sahneSekmelerininAlti + sahneAra(8, 12, yukseklik: p.height) + ek
    let alt = eylemler.minY - sahneAra(16, 52, yukseklik: p.height)
    let f = (alt - yeniUst) / (alt - ust)
    let s = sahneKaruseli(pencere: CGSize(width: p.width / f, height: p.height), sayi: sayi, konum: konum, halka: true)
    func cevir(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX * f, y: yeniUst + (r.minY - ust) * f, width: r.width * f, height: r.height * f)
    }
    let kartlar = s.kartlar.map {
        SahneKarti(sira: $0.sira, cerceve: cevir($0.cerceve), yakinlik: $0.yakinlik, kose: $0.kose * f)
    }
    return SahneKaruseli(kartlar: kartlar, merkez: cevir(s.merkez), eylemler: eylemler, olcek: s.olcek * f, adim: s.adim * f,
                         doner: s.doner)
}

/// Karuselin durağı: kendi metni, metin yokken davet kartı ya da hazır kitaplıktan öneri (kendi listelerindeki sırayla).
public enum SahneDuragi: Equatable, Sendable {
    case metin(Int)
    case bos
    case oneri(Int)
}

/// Karuselin sırası: önce metinlerin (yoksa davet kartı), ardından öneriler.
public struct SahneDuraklari: Equatable, Sendable {
    public let metin: Int
    public let bos: Bool
    public let oneri: Int

    public init(metin: Int, bos: Bool, oneri: Int) {
        self.metin = max(0, metin)
        self.bos = bos && metin <= 0
        self.oneri = max(0, oneri)
    }

    public var ilkOneri: Int { metin + (bos ? 1 : 0) }
    public var sayi: Int { ilkOneri + oneri }

    public func durak(_ i: Int) -> SahneDuragi? {
        guard i >= 0, i < sayi else { return nil }
        if i < metin { return .metin(i) }
        return i < ilkOneri ? .bos : .oneri(i - ilkOneri)
    }

    /// Alttaki sayaç: "3 / 8", davet kartında "8 öneri", önerilerde "Öneri 2 / 8".
    public func sayac(_ orta: Int) -> String {
        switch durak(orta) {
        case .metin(let i): "\(i + 1) / \(metin)"
        case .oneri(let i): "Öneri \(i + 1) / \(oneri)"
        case .bos, nil: "\(oneri) öneri"
        }
    }
}

/// Duraklar değişince ortadakinin yeni sırası. Listelerin başındaki `eskiKendi` / `kendi` tanesi kendi metinleridir: ilk
/// metinler gelince `ilk`, eklenen ya da silinen metinde `sahneKaruselSirasi`; öneriler değişince ortadaki kart ortada kalır,
/// gittiyse başa dönülür.
public func sahneDurakSirasi<Kimlik: Hashable>(eski: [Kimlik], eskiKendi: Int, yeni: [Kimlik], kendi: Int, orta: Int,
                                               ilk: Int) -> Int {
    guard !yeni.isEmpty else { return 0 }
    let uzadi = kendi > eskiKendi
    let yer = eski.indices.contains(orta) ? yeni.firstIndex(of: eski[orta]) : nil
    let hedef: Int
    if uzadi, eskiKendi == 0 {
        hedef = ilk
    } else if uzadi || (yer == nil && orta < eskiKendi) {
        hedef = sahneKaruselSirasi(eski: Array(eski.prefix(eskiKendi)), yeni: Array(yeni.prefix(kendi)), orta: orta)
    } else {
        hedef = yer ?? 0
    }
    return min(max(hedef, 0), yeni.count - 1)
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
