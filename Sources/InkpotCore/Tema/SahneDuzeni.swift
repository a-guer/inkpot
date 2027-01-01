#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

// Sahne temasının ölçüleri. Birim görünüm noktası (pt), köken sol üst köşe. Taslak: 1440×900.

/// Geçerli pencere: 900×600'den küçük ya da ölçülmemiş (sonsuz, NaN) kenar en küçük değerine çıkar.
func sahnePenceresi(_ p: CGSize) -> CGSize {
    CGSize(width: p.width.isFinite ? max(p.width, 900) : 900, height: p.height.isFinite ? max(p.height, 600) : 600)
}

/// 600 yükseklikte `alcak`, 900 ve üstünde `tam`; arası doğrusal.
func sahneAra(_ alcak: CGFloat, _ tam: CGFloat, yukseklik: CGFloat) -> CGFloat {
    alcak + (tam - alcak) * min(max((yukseklik - 600) / 300, 0), 1)
}

/// Bu genişliğin altında üst satır daralır: sekme kapsülünün öğe payı küçülür, uygulamanın adı gizlenir.
public let sahneDarSinir: CGFloat = 1000

/// Üstte ortadaki beş bölümlü sekme kapsülü (580×56, dar pencerede 500×56; üstten 18); her bölümde aynı.
public func sahneSekmeleri(pencere: CGSize) -> CGRect {
    let w = sahnePenceresi(pencere).width, g: CGFloat = w < sahneDarSinir ? 500 : 580
    return CGRect(x: (w - g) / 2, y: 18, width: g, height: 56)
}

// MARK: - Cümle yazısı

/// Sahnedeki cümlenin yazısı.
public struct SahneYazisi: Equatable, Sendable {
    /// Punto, 26…50 (tam sayı).
    public let boy: CGFloat
    /// Satır yüksekliği: 1,24 × `boy`.
    public let satirYuksekligi: CGFloat
    /// Tahmini satır sayısı, en az 1.
    public let satir: Int
    /// Tahmini metin yüksekliği.
    public let yukseklik: CGFloat
    /// Tahmini metin verilen yüksekliğe sığıyor mu; false ise `boy` 26'dır ve metin kaymalıdır.
    public let sigar: Bool
}

/// `karakter` uzunluğundaki cümlenin `genislik`×`yukseklik` alana sığan en büyük puntosu (50'den 26'ya).
/// Onest 600, harf aralığı −0,035 em içindir; satır sayısı bilerek biraz fazla tahmin edilir (satır sonundaki
/// boşluk ve vurgu dolgusu için pay). Tek sözcüğün satıra sığdığına bakmaz: `genislik`'ten geniş birimi (uzun web
/// adresi) görünüm harften kırmalıdır. Geçersiz alanda 26 ve `sigar == false`.
public func sahneYazisi(karakter: Int, genislik: CGFloat, yukseklik: CGFloat) -> SahneYazisi {
    let g = genislik.isFinite ? max(genislik, 1) : 1
    let y = yukseklik.isFinite ? max(yukseklik, 0) : 0
    let n = CGFloat(min(max(karakter, 0), 1_000_000))
    func yazi(_ boy: CGFloat) -> SahneYazisi {
        let harf = 0.46 * boy
        // Satır başına ortalama yarım sözcük (6 harf) kırılmaya gider; vurgulu kelimenin dolgusu 28.
        let satir = max(1, Int(((n * harf + 28) / max(g - 6 * harf, harf)).rounded(.up)))
        let h = CGFloat(satir) * boy * 1.24
        return SahneYazisi(boy: boy, satirYuksekligi: boy * 1.24, satir: satir, yukseklik: h, sigar: h <= y)
    }
    for boy in stride(from: 50, to: 26, by: -1) {
        let s = yazi(CGFloat(boy))
        if s.sigar { return s }
    }
    return yazi(26)
}

/// Taslaktaki dengeli satırlar (CSS `text-wrap: balance`): satır sayısını artırmayan en küçük genişlik; satırlar
/// `enGenis` yerine bu genişlikte kırılınca boyları yakın olur. `genislikler` satırda bölünmeyen birimlerin
/// (sözcük + yapışık noktalama) genişlikleri, `bosluk` aralarındaki boşluk. Boş girdide ya da geçersiz
/// `enGenis`'te 0; `enGenis`'i aşmaz. Sonuç en çok 0,5 pt fazladır.
public func sahneDengeliGenislik(genislikler: [CGFloat], bosluk: CGFloat, enGenis: CGFloat) -> CGFloat {
    guard enGenis.isFinite, enGenis > 0, !genislikler.isEmpty else { return 0 }
    let g = genislikler.map { $0.isFinite ? min(max($0, 0), enGenis) : 0 }
    let ara = bosluk.isFinite ? max(bosluk, 0) : 0
    func satir(_ sinir: CGFloat) -> Int {
        var n = 1
        var x = g[0]
        for w in g.dropFirst() {
            if x + ara + w > sinir { n += 1; x = w } else { x += ara + w }
        }
        return n
    }
    let hedef = satir(enGenis)
    var alt = g.max() ?? 0
    if satir(alt) == hedef { return alt }
    var ust = enGenis
    while ust - alt > 0.5 {
        let orta = (alt + ust) / 2
        if satir(orta) == hedef { ust = orta } else { alt = orta }
    }
    return ust
}

// MARK: - Oku sahnesi

/// Oku sahnesinin çerçeveleri; hepsi pencerenin içindedir. `halka`'nın içindeki `daire` ve öbürlerinin yerine geçen
/// `butunSayfa` dışında birbirlerine değmezler.
public struct SahneDuzeni: Equatable, Sendable {
    /// Sol üst: pencere düğmeleri ve (dar pencerede gizlenen) "Inkpot".
    public let marka: CGRect
    /// Üstte ortadaki sekme kapsülü.
    public let sekmeler: CGRect
    /// Sağ üstte boş yer (Ayarlar gibi bir düğme için; içerik sağa yaslanır).
    public let sagUst: CGRect
    /// Resmin cam halkası (`daire`'den her yana 10 geniş).
    public let halka: CGRect
    /// Öne çıkan kelimenin resmi; 120…420 çapında kare. 900 yükseklikte 318.
    public let daire: CGRect
    /// Önceki cümle, tek satır 20 punto (sığmazsa kısaltılır). Alçak pencerede uzun cümle yer isterse nil: gizlenir.
    /// Önceki cümle yokken de yeri boş kalır, sahne kaymaz.
    public let oncekiCumle: CGRect?
    /// Şimdiki cümle; metin üstten başlar, yatayda ortalıdır. `kayar` ise bu alanın içinde kayar.
    public let cumle: CGRect
    /// Sonraki cümle, `cumle`'nin hemen altında; `oncekiCumle` ile birlikte nil olur.
    public let sonrakiCumle: CGRect?
    /// Kelime çipleri (ortalı; geniş gelirse içinde yatay kayar). Kart kapalıyken de yeri durur.
    public let cipler: CGRect
    /// ← Dinle → kapsülünün yeri; 280 genişlik "Duraklat"a da yeter, kapsül ortalanır.
    public let denetimler: CGRect
    /// Sol alt: metnin adı ve yüzde (sola yaslı, sığmazsa kısaltılır).
    public let solEtiket: CGRect
    /// Sağ alt: Kolaylaştır ve Bütün sayfa (sağa yaslı).
    public let sagDugmeler: CGRect
    /// `sagDugmeler`'e iki düğme adıyla sığmıyor: yalnız simge gösterilir.
    public let sagKisa: Bool
    /// Sol kenardaki ilerleme çizgilerinin alanı; yüksekliği `sahneCizgileri`'ne verilir.
    public let cizgiler: CGRect
    /// "Bütün sayfa" açıkken cam panel: daire, cümleler ve çiplerin yerine geçer.
    public let butunSayfa: CGRect
    /// Cümlenin yazısı.
    public let yazi: SahneYazisi
    /// Cümle, yer açıldıktan sonra da `cumle`'ye sığmıyor (tahminde punto 26'dır, ölçümde daha büyük olabilir).
    public let kayar: Bool

    /// `solEtiket`'in üstündeki durum şeridinin eni. Dinle dururken kapsülü 232'dir, yerinden (280) dar: dar pencerede şerit
    /// ona 8 kalana dek uzar.
    public func durumEni(duruyor: Bool) -> CGFloat {
        duruyor ? max(solEtiket.width, denetimler.midX - 116 - 8 - solEtiket.minX) : solEtiket.width
    }
}

/// Oku sahnesini yerleştirir. `karakter` şimdiki cümlenin uzunluğu (`metin.count`). `olculenYukseklik` verilirse
/// (görünüm metni `yazi` ile ölçmüşse) tahmin yerine o kullanılır, `yazi` değişmez; geçersizse yok sayılır.
///
/// Daire ve cümlenin üst kenarı olağan cümlelerde yalnız pencereye bağlıdır: cümle değişince resim zıplamaz.
/// Uzun cümlede sırayla punto küçülür, daire 120'ye dek küçülür, komşu cümleler gizlenir, metin kayar.
/// 900×600'den küçük ya da ölçülmemiş pencere 900×600 sayılır.
public func sahneDuzeni(pencere: CGSize, karakter: Int, olculenYukseklik: CGFloat? = nil) -> SahneDuzeni {
    let p = sahnePenceresi(pencere)
    let (w, h) = (p.width, p.height)
    func ara(_ alcak: CGFloat, _ tam: CGFloat) -> CGFloat { sahneAra(alcak, tam, yukseklik: h) }

    // Alt sıra ve kenarlar.
    let sekmeler = sahneSekmeleri(pencere: p)
    let ustYan = sekmeler.minX - 16 - 24
    let denetimler = CGRect(x: (w - 280) / 2, y: h - 82, width: 280, height: 64)
    let altYan = denetimler.minX - 16 - 24
    let sagGenislik = min(altYan, 420)
    let solGenislik = min(altYan, 520)
    let etiketY = h - 70

    // İçerik sütunu: ilerleme çizgilerinin sağında, ortalı.
    let kenar = 90 + 40 * min(max((w - 900) / 540, 0), 1)
    let cipY = denetimler.minY - ara(14, 34) - ara(64, 88)
    let cipler = CGRect(x: kenar, y: cipY, width: w - 2 * kenar, height: ara(64, 88))
    let g = min(1080, w - 2 * kenar)
    let x = (w - g) / 2

    // Dikey: 900'den yüksek pencerede fazlalık önce daireye, sonra dört satırlık cümleye, kalanı iki uca.
    let (aralik, komsu) = (ara(8, 18), CGFloat(26))
    let (cumleUstu, cumleAlti) = (ara(6, 10), ara(6, 12))
    let taban = cipY - ara(10, 16)
    let fazla = max(h - 900, 0)
    let buyume = min(102, fazla * 0.35)
    let kayma = max(0, fazla - buyume - 86) / 2
    let ust = sekmeler.maxY + ara(8, 14) + kayma
    var cap = ara(120, 318) + buyume

    let komsulu = aralik + komsu + cumleUstu
    func alan(_ cap: CGFloat, komsuVar: Bool) -> CGFloat {
        let bas = ust + cap + 20 + (komsuVar ? komsulu : aralik)
        return taban - (komsuVar ? cumleAlti + komsu : 0) - bas
    }
    var komsuVar = true
    var yazi = sahneYazisi(karakter: karakter, genislik: g, yukseklik: alan(cap, komsuVar: true))
    if !yazi.sigar {
        cap = max(120, cap - (yazi.yukseklik - alan(cap, komsuVar: true)).rounded(.up))
        yazi = sahneYazisi(karakter: karakter, genislik: g, yukseklik: alan(cap, komsuVar: true))
        if !yazi.sigar {
            komsuVar = false
            yazi = sahneYazisi(karakter: karakter, genislik: g, yukseklik: alan(cap, komsuVar: false))
        }
    }
    // Ölçüm tahmini aşarsa (büyük harfli metin) yer aynı sırayla açılır; punto değişmez, yoksa ölçüm hiç durulmazdı.
    let boy = olculenYukseklik.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? yazi.yukseklik
    if komsuVar, boy > alan(cap, komsuVar: true) {
        cap = max(120, cap - (boy - alan(cap, komsuVar: true)).rounded(.up))
        komsuVar = boy <= alan(cap, komsuVar: true)
    }
    let enCok = alan(cap, komsuVar: komsuVar)
    let halka = CGRect(x: (w - cap) / 2 - 10, y: ust, width: cap + 20, height: cap + 20)
    let cumle = CGRect(x: x, y: halka.maxY + (komsuVar ? komsulu : aralik), width: g, height: min(boy, enCok))

    // Çizgiler taslaktaki gibi biraz yukarıda (393/900) ortalanır.
    let cizgiOrtasi = h * 393 / 900
    let cizgiYari = min(cizgiOrtasi - (sekmeler.maxY + 24), etiketY - 24 - cizgiOrtasi)

    return SahneDuzeni(
        // Trafik ışıklarının sırası: sistem onları 52 pt'lik başlık şeridinde ortalar.
        marka: CGRect(x: 24, y: 0, width: min(ustYan, 320), height: 52),
        sekmeler: sekmeler,
        sagUst: CGRect(x: w - 24 - min(ustYan, 320), y: 18, width: min(ustYan, 320), height: 56),
        halka: halka,
        daire: CGRect(x: (w - cap) / 2, y: ust + 10, width: cap, height: cap),
        oncekiCumle: komsuVar ? CGRect(x: x, y: halka.maxY + aralik, width: g, height: komsu) : nil,
        cumle: cumle,
        sonrakiCumle: komsuVar ? CGRect(x: x, y: cumle.maxY + cumleAlti, width: g, height: komsu) : nil,
        cipler: cipler,
        denetimler: denetimler,
        solEtiket: CGRect(x: 24, y: etiketY, width: solGenislik, height: 48),
        sagDugmeler: CGRect(x: w - 24 - sagGenislik, y: etiketY, width: sagGenislik, height: 48),
        sagKisa: sagGenislik < 308,
        cizgiler: CGRect(x: 34, y: cizgiOrtasi - cizgiYari, width: 26, height: 2 * cizgiYari),
        butunSayfa: CGRect(x: (w - min(900, w - 2 * kenar)) / 2, y: sekmeler.maxY + 14,
                           width: min(900, w - 2 * kenar), height: denetimler.minY - 16 - sekmeler.maxY - 14),
        yazi: yazi,
        kayar: boy > enCok)
}

// MARK: - İlerleme çizgileri

/// Sol kenardaki bir ilerleme çizgisi.
public struct SahneCizgisi: Identifiable, Equatable, Sendable {
    public enum Durum: Int, Equatable, Sendable { case gecmis, simdi, gelecek }

    /// Yukarıdan aşağı sıra.
    public let id: Int
    /// Çizginin gösterdiği cümleler; sıkışmadıkça tek cümle.
    public let cumleler: ClosedRange<Int>
    public let durum: Durum
    /// Çizgi alanının sol üst köşesine göre; 12×6, şimdiki 26×6.
    public let cerceve: CGRect

    /// Taslaktaki saydamlık: şimdiki 1, geçmiş 0,35, gelecek 0,18.
    public var saydamlik: Double {
        switch durum {
        case .gecmis: 0.35
        case .simdi: 1
        case .gelecek: 0.18
        }
    }
}

/// Sayfanın ilerleme çizgileri, `yukseklik` içinde dikey ortalı. Aralık 9 pt'dir; sığmazsa 4'e dek daralır, o da
/// yetmezse ardışık cümleler eşit öbeklerle tek çizgide toplanır. `simdiki` aralık dışındaysa sığdırılır.
/// Cümle yoksa ya da yükseklik 6'dan küçük veya geçersizse boş.
public func sahneCizgileri(cumleSayisi n: Int, simdiki: Int, yukseklik: CGFloat) -> [SahneCizgisi] {
    guard n > 0, yukseklik.isFinite, yukseklik >= 6 else { return [] }
    let simdi = min(max(simdiki, 0), n - 1)
    let m = Int(min(CGFloat(n), ((yukseklik + 4) / 10).rounded(.down)))
    let ara = m > 1 ? min(9, (yukseklik - CGFloat(6 * m)) / CGFloat(m - 1)) : 0
    let ust = max(0, (yukseklik - CGFloat(6 * m) - ara * CGFloat(m - 1)) / 2)
    return (0..<m).map { k in
        let r = (k * n / m)...((k + 1) * n / m - 1)
        let durum: SahneCizgisi.Durum = r.contains(simdi) ? .simdi : r.upperBound < simdi ? .gecmis : .gelecek
        return SahneCizgisi(id: k, cumleler: r, durum: durum,
                            cerceve: CGRect(x: 0, y: ust + CGFloat(k) * (6 + ara), width: durum == .simdi ? 26 : 12, height: 6))
    }
}

// MARK: - Zemin

/// Zemindeki üç büyük daire: ortadaki mavi, sol alttaki mor, sağdaki sarı (bu sırayla çizilir). Süstür: bilerek
/// pencereden taşar ve öğelerin arkasında kalır. Pencereyle birlikte büyür; geçersiz pencere 900×600 sayılır.
public func sahneDaireleri(pencere: CGSize, kitaplik: Bool) -> [CGRect] {
    let p = sahnePenceresi(pencere)
    let k = max(p.width / 1440, p.height / 900)
    func daire(_ x: CGFloat, _ y: CGFloat, _ cap: CGFloat) -> CGRect { CGRect(x: x, y: y, width: cap * k, height: cap * k) }
    if kitaplik {
        return [daire(p.width / 2 - 430 * k, -60 * k, 860), daire(-60 * k, p.height - 420 * k, 380),
                daire(p.width - 340 * k, 120 * k, 380)]
    }
    return [daire(p.width / 2 - 380 * k, -250 * k, 760), daire(-110 * k, p.height - 240 * k, 360),
            daire(p.width - 230 * k, p.height - 390 * k, 300)]
}
