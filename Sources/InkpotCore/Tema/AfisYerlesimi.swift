#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

// Afiş temasının yerleşim aritmetiği. Birim her yerde pt, başlangıç sol üst, y aşağı doğru. Sayılar 1440×900
// taslaktandır (docs/tasarim/temalar/afis-oku.png); afişin içi 676×900'e göre ölçeklenir.

/// Geçersiz (sayı değil, sonsuz) ya da `enAz`dan küçük ölçü `enAz` sayılır.
func afisOlcusu(_ deger: CGFloat, enAz: CGFloat) -> CGFloat {
    deger.isFinite ? max(deger, enAz) : enAz
}

private func sikistir(_ x: CGFloat, _ alt: CGFloat, _ ust: CGFloat) -> CGFloat { min(max(x, alt), ust) }

// MARK: - Pencere

/// Pencerenin Oku çerçeveleri; pencere koordinatında, pt.
public struct AfisPencereYerlesimi: Equatable, Sendable {
    /// Soldaki 92 pt siyah gezinme rayı, tam boy.
    public let ray: CGRect
    /// Afiş. Genişte rayın yanında tam boy; darda metnin üstünde açılan kipsel katmanın çerçevesi.
    public let afis: CGRect
    /// Metin yarısı (zemin); darda rayın sağındaki bütün alan.
    public let metin: CGRect
    /// Başlığın ve gövdenin kaydığı sütun; en çok 760 pt, metin yarısının ortasında.
    public let sutun: CGRect
    /// "Dinle", "Kolaylaştır" satırı: sağa yaslanır, sütundan 18 pt taşar (düğmelerin iç payı).
    public let ustDugmeler: CGRect
    /// Yüzde çubuğu ve "Sonraki"; sütunun altında.
    public let altCubuk: CGRect
    /// Pencere en az 1080 pt: afiş metnin yanında. Değilse afiş üst katmandır.
    public let genis: Bool
}

/// `boyut`taki pencerenin Oku yerleşimi. 900×600'den küçük ya da geçersiz ölçü 900×600 sayılır.
public func afisPencereYerlesimi(boyut: CGSize) -> AfisPencereYerlesimi {
    let g = afisOlcusu(boyut.width, enAz: 900), h = afisOlcusu(boyut.height, enAz: 600)
    let rayEni: CGFloat = 92, icerik = g - rayEni
    let genis = g >= 1080
    let afis: CGRect
    let metin: CGRect
    if genis {
        let en = (icerik * 676 / 1348).rounded()
        afis = CGRect(x: rayEni, y: 0, width: en, height: h)
        metin = CGRect(x: rayEni + en, y: 0, width: icerik - en, height: h)
    } else {
        metin = CGRect(x: rayEni, y: 0, width: icerik, height: h)
        let en = min(676, icerik - 48), boy = min(900, h - 48)
        afis = CGRect(x: rayEni + (icerik - en) / 2, y: (h - boy) / 2, width: en, height: boy)
    }
    let sutunEni = min(760, metin.width - 112)
    let x = metin.minX + (metin.width - sutunEni) / 2
    let cubuk = CGRect(x: x, y: h - 74, width: sutunEni, height: 44)
    return AfisPencereYerlesimi(
        ray: CGRect(x: 0, y: 0, width: rayEni, height: h), afis: afis, metin: metin,
        sutun: CGRect(x: x, y: 86, width: sutunEni, height: cubuk.minY - 16 - 86),
        ustDugmeler: CGRect(x: x, y: 28, width: sutunEni + 18, height: 44), altCubuk: cubuk, genis: genis)
}

/// Rayın içi; ray koordinatında, pt.
public struct AfisRayYerlesimi: Equatable, Sendable {
    /// Bölüm düğmeleri, yukarıdan aşağı. Pencere düğmelerinin (ilk 68 pt) altından başlar.
    public let ogeler: [CGRect]
    /// Alttaki dikey "Inkpot"; öğelere yer kalmıyorsa `nil`.
    public let ad: CGRect?
}

/// `ogeSayisi` bölümlü ray. Öğeler 72×68, sığmazsa birlikte alçalır. Negatif sayı 0, 600'den küçük ya da
/// geçersiz yükseklik 600 sayılır.
public func afisRayYerlesimi(yukseklik: CGFloat, ogeSayisi: Int) -> AfisRayYerlesimi {
    let h = afisOlcusu(yukseklik, enAz: 600), n = max(0, ogeSayisi)
    let adim = min(76, (h - 68 - 18) / CGFloat(max(1, n)))
    let ogeler = (0..<n).map { CGRect(x: 10, y: 68 + CGFloat($0) * adim, width: 72, height: adim * 68 / 76) }
    let ad = CGRect(x: 30, y: h - 26 - 104, width: 32, height: 104)
    return AfisRayYerlesimi(ogeler: ogeler, ad: (ogeler.last?.maxY ?? 68) + 12 <= ad.minY ? ad : nil)
}

// MARK: - Afişin içi

/// Afişin içi; afişin kendi koordinatında, pt. Kart kapalıyken de aynı çerçeveler kullanılır (anlam ve
/// parçalar çizilmez), kart açılınca hiçbir şey yerinden oynamaz.
public struct AfisIcYerlesimi: Equatable, Sendable {
    /// Açık daire: sağdan ve üstten taşabilir, afişe kırpılır. Taslaktaki gibi dev kelimenin ilk satırının üst
    /// yarısına iner; satırın gövdesi hep `zemin` üstünde kalır.
    public let daire: CGRect
    /// Dev resim (kare).
    public let resim: CGRect
    /// "a" / "some" kutusu; ön ek yoksa `nil`. Dairenin kenarına binebilir, resme ve kelimeye değmez.
    public let onEk: CGRect?
    /// Ön ekin puntosu; ön ek yoksa 0.
    public let onEkPuntosu: CGFloat
    /// Dev kelime (`afisKelimeBoyu`): satır aralığı punto × 0,95, sola yaslı.
    public let kelime: CGRect
    /// Anlam, IPA ve Seslendir'in satırı.
    public let anlamSatiri: CGRect
    /// Satırın anlam ve IPA payı; uzun anlam burada küçülür.
    public let anlam: CGRect
    /// Anlamın puntosu (24…32); IPA bunun 0,625'i.
    public let anlamPuntosu: CGFloat
    /// Seslendir düğmesi; `sesYazili` değilse yalnız simge (44×44).
    public let sesDugmesi: CGRect
    public let sesYazili: Bool
    /// Alttaki siyah parça şeridi (900 pt'lik afişte 140 pt, alçaldıkça 104'e iner).
    public let serit: CGRect
    /// İki türlü kelimenin ikinci zemini: şeride kadar sağ yarı. Daire de bu çizgiden (kendi ortasından değil)
    /// bölünür; çok geniş ve alçak afişte bütünüyle bu yarıdadır.
    public let sagYari: CGRect
}

private struct AfisOlculeri {
    let g, h, yatay, dikey, serit: CGFloat
    /// Kelimenin alt kenarı.
    let kelimeAlti: CGFloat

    init(_ boyut: CGSize) {
        g = afisOlcusu(boyut.width, enAz: 360)
        h = afisOlcusu(boyut.height, enAz: 480)
        yatay = sikistir(g / 676, 0.75, 1.6)
        dikey = sikistir(h / 900, 0.5, 1)
        serit = sikistir(h * 0.2, 104, 140)
        kelimeAlti = h - serit - 40 * dikey - 44 - 13.3 * dikey
    }

    var kelimeAlani: CGSize {
        CGSize(width: g - 70 * yatay, height: min(2 * 106 * 0.95, h * 0.2245))
    }
}

/// Dev kelimeye ayrılan en geniş ve en yüksek alan, pt; `afisKelimeBoyu`'na verilir. 900 pt'lik afişte
/// 106 puntoluk iki satır sığar. Afiş 360×480'den küçükse 360×480 sayılır.
public func afisKelimeAlani(boyut: CGSize) -> CGSize { AfisOlculeri(boyut).kelimeAlani }

/// `boyut`taki afişin içi. `kelimeYuksekligi`: `AfisKelimeBoyu.yukseklik` (alanı aşan değer alana
/// sığdırılır; geçersiz ya da 24'ten küçük değer 24 sayılır). `onEkEni`: ön ekin 1 puntodaki eni (ölçülen en ÷
/// punto); 0 ya da geçersizse ön ek yok.
/// `kelimeSatiri`: `AfisKelimeBoyu.satir`; daire ilk satırın en çok %44'üne biner. `bindir` yanlışsa (sistemin
/// artırılmış kontrastı) daire kelimenin üstünde biter.
/// Afiş 360×480'den küçük ya da geçersizse 360×480 sayılır. Zemin parçaları (`daire`, `sagYari`) dışında hiçbir
/// çerçeve afişten taşmaz; ön ek, resim, kelime, anlam, düğme ve şerit birbirine değmez.
public func afisIcYerlesimi(boyut: CGSize, kelimeYuksekligi: CGFloat, onEkEni: CGFloat = 0, kelimeSatiri: Int = 1,
                            bindir: Bool = true) -> AfisIcYerlesimi {
    let o = AfisOlculeri(boyut)
    let g = o.g, alan = o.kelimeAlani
    let kelimeBoyu = min(afisOlcusu(kelimeYuksekligi, enAz: 24), alan.height)
    let kelime = CGRect(x: 34 * o.yatay, y: o.kelimeAlti - kelimeBoyu, width: alan.width, height: kelimeBoyu)

    let satir = CGRect(x: 40 * o.yatay, y: o.h - o.serit - 40 * o.dikey - 44, width: g - 76 * o.yatay, height: 44)
    let yazili = g >= 600
    let sesEni: CGFloat = yazili ? 131 : 44
    let ses = CGRect(x: satir.maxX - sesEni, y: satir.minY, width: sesEni, height: 44)

    // Kelimenin üstü: taslakta 676×562. Fazla yükseklik resmin üstüne ve altına, fazla en sağına bölünür.
    let ust = kelime.minY
    let s = min(g / 676, ust / 562)
    let dikeyPay = (ust - 562 * s) / 2, yatayPay = (g - 676 * s) / 3
    var resim = CGRect(x: g - 500 * s - yatayPay, y: 30 * s + dikeyPay, width: 500 * s, height: 500 * s)
    // Taslakta daire kelimenin 100,7 pt'lik satırına 44 pt iner (y = -34). Küçük puntoda pay satırla küçülür.
    let binme = bindir ? min(44 * s, 0.44 * kelimeBoyu / CGFloat(max(1, kelimeSatiri))) : 0
    let daire = CGRect(x: g - 546 * s - yatayPay, y: ust + binme - 640 * s - dikeyPay, width: 640 * s,
                       height: 640 * s)

    var onEk: CGRect?
    var punto: CGFloat = 0
    if onEkEni.isFinite, onEkEni > 0 {
        punto = min(150, 270 / onEkEni) * sikistir(s, 0.4, 1.6)
        let kutu = CGRect(x: 36 * o.yatay, y: 30 * o.dikey, width: onEkEni * punto, height: punto * 0.95)
        onEk = kutu
        let bosluk = 8 * s
        if resim.minX < kutu.maxX + bosluk, resim.minY < kutu.maxY + bosluk {
            // Resim ön eke değecekse küçülür: ya sağına ya altına, hangisi büyükse.
            let yan = min(resim.width, g - kutu.maxX - bosluk)
            let altUst = kutu.maxY + bosluk
            let alt = min(resim.width, ust - 12 * s - altUst)
            if yan >= alt {
                resim = CGRect(x: max(kutu.maxX + bosluk, g - yan - yatayPay), y: resim.midY - yan / 2,
                               width: yan, height: yan)
            } else {
                resim = CGRect(x: g - alt - yatayPay, y: max(altUst, min(resim.minY, ust - 12 * s - alt)),
                               width: alt, height: alt)
            }
        }
    }
    return AfisIcYerlesimi(
        daire: daire, resim: resim, onEk: onEk, onEkPuntosu: punto, kelime: kelime, anlamSatiri: satir,
        anlam: CGRect(x: satir.minX, y: satir.minY, width: ses.minX - 16 - satir.minX, height: 44),
        anlamPuntosu: 32 * min(1, o.yatay), sesDugmesi: ses, sesYazili: yazili,
        serit: CGRect(x: 0, y: o.h - o.serit, width: g, height: o.serit),
        sagYari: CGRect(x: g / 2, y: 0, width: g / 2, height: o.h - o.serit))
}

// MARK: - Parça şeridi

/// Siyah şeridin içi ("rain + coat"); şeridin kendi koordinatında, pt.
public struct AfisSeridi: Equatable, Sendable {
    /// Her parça: solda `resim` çaplı yuvarlak, 12 pt sonra sözcük ve altında anlamı.
    public let parcalar: [CGRect]
    /// Parçaların arasındaki "+" kutuları; parça sayısının bir eksiği.
    public let artilar: [CGRect]
    /// Parça resminin çapı (140 pt'lik şeritte 84).
    public let resim: CGFloat
    /// Sözcüğün puntosu (22, alçak şeritte daha küçük); anlamınki bunun 16/22'si.
    public let sozcukPuntosu: CGFloat
    /// Sol ve sağ pay.
    public let kenar: CGFloat
    /// Paylar dahil içeriğin eni; `kayar` ise şeritten geniştir.
    public let icerikEni: CGFloat
    /// Parçalar sığmıyor: şerit yatay kayar.
    public let kayar: Bool
}

/// `metinEnleri`: her parçanın yazı eni, pt, 22 puntoda (sözcük 22, anlam 16 puntoda; geniş olanı). Alçak
/// şeritte enler puntoyla birlikte küçülür. Sığmazsa önce aralar daralır, sonra uzun yazılar kısalır, sonra şerit
/// kayar. Geçersiz ya da 48'den küçük en 48 sayılır (o da alçak şeritte orantılı küçülür). `afisEni`: şeridin bir
/// kısmı başka denetimdeyse afişin bütün eni; sol pay ondan gelir ve dev kelimeyle hizalı kalır.
public func afisSeridi(boyut: CGSize, metinEnleri: [CGFloat], afisEni: CGFloat? = nil) -> AfisSeridi {
    let g = afisOlcusu(boyut.width, enAz: 360), h = afisOlcusu(boyut.height, enAz: 104)
    let olcek = min(1, h / 140), kenar = 36 * sikistir(max(afisEni ?? g, g) / 676, 0.75, 1.6)
    let resim = 84 * olcek, n = metinEnleri.count
    var enler = metinEnleri.map { ($0.isFinite ? max($0, 48) : 48) * olcek }
    func toplam(_ e: [CGFloat], _ ara: CGFloat) -> CGFloat {
        2 * kenar + e.reduce(0, +) + CGFloat(n) * (resim + 12) + CGFloat(max(0, n - 1)) * ara
    }
    let genisAra: CGFloat = 82, darAra: CGFloat = 42, artiEni: CGFloat = 30
    var ara = genisAra
    if n > 1, toplam(enler, ara) > g {
        ara = max(darAra, ara - (toplam(enler, ara) - g) / CGFloat(n - 1))
    }
    if toplam(enler, ara) > g {
        // Ortak üst sınır: yalnız uzun yazılar kısalır.
        var alt: CGFloat = 48 * olcek, ust = enler.max() ?? alt
        for _ in 0..<40 {
            let orta = (alt + ust) / 2
            if toplam(enler.map { min($0, orta) }, ara) <= g { alt = orta } else { ust = orta }
        }
        enler = enler.map { min($0, alt) }
    }
    var parcalar: [CGRect] = [], artilar: [CGRect] = []
    var x = kenar
    for (i, e) in enler.enumerated() {
        if i > 0 {
            artilar.append(CGRect(x: x + (ara - artiEni) / 2, y: (h - artiEni) / 2, width: artiEni, height: artiEni))
            x += ara
        }
        parcalar.append(CGRect(x: x, y: (h - resim) / 2, width: resim + 12 + e, height: resim))
        x += resim + 12 + e
    }
    let icerik = toplam(enler, ara), kayar = icerik > g + 0.01
    return AfisSeridi(parcalar: parcalar, artilar: artilar, resim: resim, sozcukPuntosu: 22 * olcek, kenar: kenar,
                      icerikEni: kayar ? icerik : g, kayar: kayar)
}
