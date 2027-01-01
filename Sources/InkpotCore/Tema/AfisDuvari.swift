#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

// Kitaplığın afiş duvarı: boşluksuz, değişik boylu kutular (docs/tasarim/temalar/afis-kitaplik.png). Birim pt,
// başlangıç duvarın sol üstü. Duvar üst üste bloklardır; her blok yan yana sütunlara, her sütun üst üste kutulara
// bölünür, böylece boşluk ve çakışma olamaz. İlk blok tam bir ekrandır ve getirme kutusunu taşır.

/// Duvardaki bir metnin kutusu.
public struct AfisKutusu: Equatable, Sendable {
    /// Metnin verilen listedeki sırası.
    public let sira: Int
    public let cerceve: CGRect
    /// `AfisRenkleri.kutu(_:)` sırası (0…5): `sira % 6`, komşusuyla aynıysa sonraki boş renk.
    public let renkSirasi: Int
}

public struct AfisDuvari: Equatable, Sendable {
    /// Metin sırasıyla.
    public let kutular: [AfisKutusu]
    /// "Ne okuyoruz?" kutusu; hep ilk ekranda, en az 280 pt yüksek.
    public let getir: CGRect
    /// Dikey kaydırmanın içerik yüksekliği; en az ekran kadar.
    public let yukseklik: CGFloat
}

/// Duvarın ilk ekranı: altında hazır kitaplığın rafı varsa 40 pt'si görünür ki aşağıda bir şey olduğu anlaşılsın. Alçak
/// pencerede (kalan 560'tan azsa) duvar kısalmaz.
public func afisDuvarYuksekligi(gorunen: CGFloat, rafVar: Bool) -> CGFloat {
    let kalan = gorunen - 40
    return rafVar && kalan >= 560 ? kalan : gorunen
}

private let enAzEn: CGFloat = 300
private let enAzBoy: CGFloat = 240
private let enAzGetirEni: CGFloat = 360
private let enAzGetirBoyu: CGFloat = 280

private struct Blok {
    var metinler: [CGRect]
    var getir: CGRect?
    var maliyet: Double
}

/// `metinSayisi` metnin duvarı. `genislik`: rayın sağındaki en; `ekranYuksekligi`: görünen yükseklik. En 300'den,
/// yükseklik 520'den küçük ya da geçersizse o değer sayılır; negatif sayı 0'dır. Metin yoksa getirme kutusu bütün
/// ekrandır. Kutular en az 300×240'tır. Aynı girdi hep aynı duvarı verir.
public func afisDuvari(genislik: CGFloat, ekranYuksekligi: CGFloat, metinSayisi: Int) -> AfisDuvari {
    let g = afisOlcusu(genislik, enAz: enAzEn), ekran = afisOlcusu(ekranYuksekligi, enAz: 520)
    let n = max(0, metinSayisi)
    let ilk = ilkBlok(g, ekran, n)
    var cerceveler = ilk.metinler
    var y = ekran
    // Kalan metinler, birbirine yakın sayıda kutulu bloklara.
    let sutun = min(5, max(1, Int((g / 420).rounded())))
    let kalan = n - cerceveler.count, blokSayisi = (kalan + 2 * sutun) / (2 * sutun + 1)
    for j in 0..<blokSayisi {
        let adet = kalan / blokSayisi + (j < kalan % blokSayisi ? 1 : 0)
        let (b, h) = sonrakiBlok(g, ekran, adet, j)
        cerceveler += b.metinler.map { $0.offsetBy(dx: 0, dy: y) }
        y += h
    }
    var kutular: [AfisKutusu] = []
    for (i, c) in cerceveler.enumerated() {
        // Komşu ancak yakın sıradadır; uzaktakilere bakmamak çok metinde hızı korur.
        let dolu = Set(kutular.suffix(40).filter { komsu($0.cerceve, c) }.map(\.renkSirasi))
        let renk = (0..<6).map { (i + $0) % 6 }.first { !dolu.contains($0) } ?? i % 6
        kutular.append(AfisKutusu(sira: i, cerceve: c, renkSirasi: renk))
    }
    return AfisDuvari(kutular: kutular, getir: ilk.getir ?? CGRect(x: 0, y: 0, width: g, height: ekran), yukseklik: y)
}

/// Bir kenarı paylaşıyorlar mı (köşe değmesi sayılmaz).
private func komsu(_ a: CGRect, _ b: CGRect) -> Bool {
    let x = min(a.maxX, b.maxX) - max(a.minX, b.minX), y = min(a.maxY, b.maxY) - max(a.minY, b.minY)
    return x > -0.5 && y > -0.5 && max(x, y) > 0.5
}

/// Biri geniş (560 : 394) `c` sütunun enleri; geniş sütun küsuratı alır. Sığmazsa `nil`.
private func sutunEnleri(_ g: CGFloat, _ c: Int, genis: Int) -> [CGFloat]? {
    guard c > 1 else { return [g] }
    let dar = max(enAzEn, (g / (CGFloat(c - 1) + 560 / 394)).rounded())
    let buyuk = g - dar * CGFloat(c - 1)
    guard buyuk >= enAzEn else { return nil }
    return (0..<c).map { $0 == genis ? buyuk : dar }
}

/// `h`yi `k` (1…3) değişik boya böler, hiçbiri `enAzBoy`dan kısa değil. Sığmazsa `nil`.
private func satirBoylari(_ h: CGFloat, _ k: Int, ters: Bool) -> [CGFloat]? {
    guard (1...3).contains(k), h >= CGFloat(k) * enAzBoy else { return nil }
    let oranlar: [CGFloat] = k == 1 ? [1] : k == 2 ? [340, 560] : [340, 280, 280]
    let toplam = oranlar.reduce(0, +)
    // Kısa kalan satır en az boya çıkar; farkı ve küsuratı en uzun satır öder, o da kısa kalırsa eşit bölünür.
    var boylar = oranlar.map { max(enAzBoy, (h * $0 / toplam).rounded()) }
    let buyuk = k == 2 ? 1 : 0
    boylar[buyuk] += h - boylar.reduce(0, +)
    if boylar[buyuk] < enAzBoy { boylar = Array(repeating: h / CGFloat(k), count: k) }
    return ters ? boylar.reversed() : boylar
}

/// Sütunları kutulara çevirir; satırı 0 olan sütun atlanır. `nil`: sığmadı.
private func diz(_ enler: [CGFloat], _ satirlar: [Int], h: CGFloat) -> [CGRect]? {
    var kutular: [CGRect] = []
    var x: CGFloat = 0
    var kullanim = [0, 0, 0, 0]
    for (en, k) in zip(enler, satirlar) {
        defer { x += en }
        guard k > 0 else { continue }
        guard k <= 3, let boylar = satirBoylari(h, k, ters: kullanim[k] % 2 == 1) else { return nil }
        kullanim[k] += 1
        var y: CGFloat = 0
        for b in boylar {
            kutular.append(CGRect(x: x, y: y, width: en, height: b))
            y += b
        }
    }
    return kutular
}

/// `adet` kutunun `c` sütuna dağılımı; artanlar `kayma`dan başlayarak sondan verilir.
private func dagit(_ adet: Int, _ c: Int, kayma: Int = 0) -> [Int] {
    var s = Array(repeating: adet / c, count: c)
    for i in 0..<(adet % c) { s[((c - 1 - i - kayma) % c + c) % c] += 1 }
    return s
}

/// Kutuların taslaktan (yaklaşık 1,15 : 1, ekranın yedide biri) uzaklığı.
private func maliyet(_ kutular: [CGRect], ekranAlani: CGFloat) -> Double {
    guard !kutular.isEmpty else { return 0 }
    var toplam = 0.0, enKotu = 0.0, alan = 0.0
    for k in kutular {
        let l: Double = log(Double(k.width / k.height) / 1.15)
        toplam += l * l
        enKotu = max(enKotu, l * l)
        alan += Double(k.width * k.height)
    }
    let adet = Double(kutular.count)
    let hedef: Double = min(max(Double(ekranAlani) / 7, 120_000), 320_000)
    let boyFarki: Double = abs(log(alan / adet / hedef))
    return toplam / adet + 0.5 * enKotu + 0.15 * boyFarki
}

private func okumaSirasi(_ k: [CGRect]) -> [CGRect] {
    k.sorted { ($0.minY, $0.minX) < ($1.minY, $1.minX) }
}

/// Tam ekran blok: en çok `n` metin ve getirme kutusu. Ya getirme ilk metnin altındadır (taslak) ya da son
/// sütunun tamamıdır (az metin, basık ekran).
private func ilkBlok(_ g: CGFloat, _ h: CGFloat, _ n: Int) -> Blok {
    guard n > 0 else { return Blok(metinler: [], getir: CGRect(x: 0, y: 0, width: g, height: h), maliyet: 0) }
    let getirBoyu = min(max((h * 340 / 900).rounded(), enAzGetirBoyu), h - enAzBoy)
    // Tek sütun her ende geçerlidir: ilk metin üstte, getirme altta.
    var enIyi = Blok(metinler: [CGRect(x: 0, y: 0, width: g, height: h - getirBoyu)],
                     getir: CGRect(x: 0, y: h - getirBoyu, width: g, height: getirBoyu), maliyet: 0)
    // Taslakta ilk metin duvarın 560/1348'idir. Çok metinde sütun eklemek onu daraltır: yeğlenen, taslağın ilk
    // ekranını koruyup kalan metinleri alta almaktır.
    let ilkEn = Double(min(560, g * 560 / 1348))
    func deger(_ b: Blok) -> Double {
        let kalan = n - b.metinler.count
        let daralma: Double = b.metinler.first.map { max(0, log(ilkEn / Double($0.width))) } ?? 0
        return maliyet(b.metinler + [b.getir].compactMap { $0 }, ekranAlani: g * h) + 2 * daralma
            + (kalan == 0 ? 0 : kalan == 1 ? 0.9 : kalan == 2 ? 0.44 : 0.4)
    }
    enIyi.maliyet = deger(enIyi)
    func dene(_ metinler: [CGRect], _ getir: CGRect) {
        var b = Blok(metinler: okumaSirasi(metinler), getir: getir, maliyet: 0)
        b.maliyet = deger(b)
        if b.maliyet < enIyi.maliyet - 1e-9 { enIyi = b }
    }
    let enCokSutun = min(8, Int(g / enAzEn))
    guard enCokSutun >= 2 else { return enIyi }
    for c in 2...enCokSutun {
        guard let enler = sutunEnleri(g, c, genis: 0) else { continue }
        for adet in 1...min(n, 3 * c) {
            if enler[0] >= enAzGetirEni, adet >= c,
               let sag = diz(Array(enler[1...]), dagit(adet - 1, c - 1), h: h) {
                dene([CGRect(x: 0, y: 0, width: enler[0], height: h - getirBoyu)] + sag.map { $0.offsetBy(dx: enler[0], dy: 0) },
                     CGRect(x: 0, y: h - getirBoyu, width: enler[0], height: getirBoyu))
            }
            if enler[c - 1] >= enAzGetirEni, adet >= c - 1,
               let sol = diz(Array(enler[..<(c - 1)]), dagit(adet, c - 1), h: h) {
                dene(sol, CGRect(x: g - enler[c - 1], y: 0, width: enler[c - 1], height: h))
            }
        }
    }
    return enIyi
}

/// İlk ekranın altındaki blok; geniş sütunun yeri `j` ile döner. Alçak ekranda bir ekrandan uzun
/// olabilir: kısıtlansa dar pencerede üç satırlı sütun kurulamaz, kutular tam enli şeritlere dönerdi.
private func sonrakiBlok(_ g: CGFloat, _ ekran: CGFloat, _ adet: Int, _ j: Int) -> (Blok, CGFloat) {
    // Tek sütun her zaman sığar.
    let tekBoy = max(enAzBoy, min(ekran, (g / 2).rounded()))
    var enIyi = Blok(metinler: (0..<adet).map { CGRect(x: 0, y: CGFloat($0) * tekBoy, width: g, height: tekBoy) },
                     getir: nil, maliyet: 0)
    enIyi.maliyet = maliyet(enIyi.metinler, ekranAlani: g * ekran)
    var boy = tekBoy * CGFloat(adet)
    let enCokSutun = min(8, Int(g / enAzEn), adet)
    guard enCokSutun >= 2 else { return (enIyi, boy) }
    for c in 2...enCokSutun {
        guard let enler = sutunEnleri(g, c, genis: [c - 1, c / 2, 0][j % 3]) else { continue }
        let satirlar = dagit(adet, c, kayma: j)
        for birim: CGFloat in [240, 270, 300, 340, 400, 480, 560, 640] {
            let h = birim * CGFloat(satirlar.max() ?? 1)
            guard h <= max(ekran, 1020), let k = diz(enler, satirlar, h: h) else { continue }
            let m = maliyet(k, ekranAlani: g * ekran)
            if m < enIyi.maliyet - 1e-9 {
                enIyi = Blok(metinler: okumaSirasi(k), getir: nil, maliyet: m)
                boy = h
            }
        }
    }
    return (enIyi, boy)
}

// MARK: - Boş duvar

/// Boş Kitaplık'ın sağındaki afişin dev yazısının puntosu: en uzun satır, iki yanda 30 pt payla `genislik`e sığar; en çok
/// 72. `satirEnleri`: satırların 1 puntodaki eni. Geçersiz ya da 120'den küçük genişlik 120 sayılır.
public func afisBosPuntosu(genislik: CGFloat, satirEnleri: [CGFloat]) -> CGFloat {
    let em = satirEnleri.filter { $0.isFinite && $0 > 0 }.max() ?? 1
    // 1 pt: ölçü ile çizim arasındaki fark satırı taşırmasın.
    return max(min(72, ((afisOlcusu(genislik, enAz: 120) - 61) / em).rounded(.down)), 1)
}

// MARK: - Kutunun içi

/// Bir metin kutusunun içi; kutunun kendi koordinatında, pt.
public struct AfisKutuIci: Equatable, Sendable {
    /// Büyük kutu (en az 360×480): 64 punto yüzde, büyük başlık.
    public let buyuk: Bool
    /// Sol pay.
    public let kenar: CGFloat
    public let yuzdePuntosu: CGFloat
    /// Sol üstte dev yüzde.
    public let yuzde: CGRect
    public let baslikPuntosu: CGFloat
    /// Başlığın en çok satırı (2, dar büyük kutuda 3); uzunu kısaltılır. Satır yüksekliği punto × 1,02.
    public let baslikSatiri: Int
    /// Altta başlık ve 8 pt altında 15 puntoluk kaynak satırı; içerik alta yaslanır.
    public let baslik: CGRect
    /// İlk resim (kare). İçine çizilen çember yüzdeye değmez; boş köşesi yüzdenin kutusuna girebilir (taslaktaki gibi).
    public let resim: CGRect
    /// Sağ üst köşeden taşan daire; kutuya kırpılır, başlığa inmez.
    public let daire: CGRect
}

/// `boyut`taki kutunun içi. `yuzdeEni`: "%93" yazısının 1 puntodaki eni (ölçülen en ÷ punto); geçersizse 2,65.
/// Büyük kutuda daire yüzdenin altına girebilir (taslaktaki gibi), `yaziDairedeOkunur` (`AfisKutuRengi`) yanlışsa
/// giremez; küçük kutuda yüzde, resim ve daire arasında hep en az 10 pt boşluk vardır. 300×240'tan küçük ya da geçersiz ölçü
/// 300×240 sayılır.
/// `surumlu`: yüzdenin altında 28 pt'lik Asıl/Kolay seçimi de var.
public func afisKutuIci(boyut: CGSize, yuzdeEni: CGFloat = 2.65, yaziDairedeOkunur: Bool = true,
                        surumlu: Bool = false) -> AfisKutuIci {
    let g = afisOlcusu(boyut.width, enAz: enAzEn), h = afisOlcusu(boyut.height, enAz: enAzBoy)
    let em = yuzdeEni.isFinite && yuzdeEni > 0 ? yuzdeEni : 2.65
    let buyuk = g >= enAzGetirEni && h >= 480
    let olcek = buyuk ? min(max(min(g, h) / 560, 1), 1.6) : 1
    let kenar = (buyuk ? 26 : 22) * olcek
    let yuzdePuntosu = min((buyuk ? 64 : 40) * olcek, g * 0.5 / em)
    let yuzde = CGRect(x: kenar, y: (buyuk ? 26 : 20) * olcek, width: em * yuzdePuntosu, height: yuzdePuntosu * 0.95)

    let punto = buyuk ? min(max(33 + (g - 394) * 17 / 166, 30), 72) : min(max(23 + (h - 280) / 30, 22), 30)
    let satir = buyuk && g < 480 ? 3 : 2
    let baslikBoyu = CGFloat(satir) * punto * 1.02 + 8 + 18
    let baslik = CGRect(x: kenar, y: h - (buyuk ? 24 : 18) * olcek - baslikBoyu, width: g - kenar - 20, height: baslikBoyu)

    let sagPay: CGFloat = buyuk ? 14 : 0, ustPay: CGFloat = buyuk ? 14 : 2
    let istenen = buyuk ? min(g * 0.84, h * 0.72) : min(190 + (h - 280) * 0.267, g * 0.9)
    /// Resmin ve küçük kutuda dairenin uzak durduğu yer: yüzde ve altındaki sürüm seçimi.
    let engel = surumlu ? CGRect(x: yuzde.minX, y: yuzde.minY, width: max(yuzde.width, 94), height: yuzde.height + 34) : yuzde
    let bosluk: CGFloat = buyuk ? 0 : 10
    /// Engelin (x, y) noktasına uzaklığı.
    func uzaklik(_ x: CGFloat, _ y: CGFloat) -> CGFloat {
        let dx = max(engel.minX - x, 0, x - engel.maxX), dy = max(engel.minY - y, 0, y - engel.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
    // Ya yüzdenin yanında, üst köşede ya da altında; hangisi büyükse.
    var yan: CGFloat = 0, ust = min(istenen, baslik.minY - ustPay)
    func yandaSigar(_ s: CGFloat) -> Bool {
        uzaklik(g - sagPay - s / 2, ustPay + s / 2) >= s / 2 + bosluk
            && (buyuk || uzaklik(g - 0.41 * s, 0.41 * s) >= 0.57 * s + bosluk)
    }
    if yandaSigar(ust) {
        yan = ust
    } else {
        for _ in 0..<40 {
            let orta = (yan + ust) / 2
            if yandaSigar(orta) { yan = orta } else { ust = orta }
        }
    }
    let altBasi = engel.maxY + max(bosluk, 4)
    let alt = min(istenen, baslik.minY - altBasi, g - 2 * sagPay)
    let s = max(yan, alt)
    let kayma = yan >= alt ? 0 : (baslik.minY - altBasi - alt) / 2
    let resim = CGRect(x: g - sagPay - s, y: yan >= alt ? ustPay : altBasi + kayma, width: s, height: s)

    let r = 0.57 * s
    var x = g - 0.41 * s, y = 0.41 * s + kayma
    if !buyuk || !yaziDairedeOkunur {
        let pay = max(bosluk, 2)
        if yan < alt {
            // Resim altta: daire önce resme doğru iner, yetmezse sağa kayar.
            let dx = max(engel.minX - x, 0, x - engel.maxX)
            if dx < r + pay {
                let gereken = engel.maxY + ((r + pay) * (r + pay) - dx * dx).squareRoot()
                y = max(y, min(gereken, resim.midY, baslik.minY - r))
            }
        }
        let dy = max(engel.minY - y, 0, y - engel.maxY)
        if dy < r + pay { x = max(x, engel.maxX + ((r + pay) * (r + pay) - dy * dy).squareRoot()) }
    }
    return AfisKutuIci(buyuk: buyuk, kenar: kenar, yuzdePuntosu: yuzdePuntosu, yuzde: yuzde, baslikPuntosu: punto,
                       baslikSatiri: satir, baslik: baslik, resim: resim,
                       daire: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
}
