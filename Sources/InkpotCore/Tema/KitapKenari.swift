#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

// MARK: Ölçü

/// Kenar boşluğundaki resmin öğrenme durumuna göre ölçüsü. Sıra önem sırasıdır: yer kalmazsa önce küçük
/// olan (oturmuş kelime) düşer, seçili kelime en son.
public enum KitapKenarOlcusu: Int, CaseIterable, Comparable, Sendable {
    case oturdu, tanidik, yeni, secili

    /// `OkumaParcasi`'nın `resimBoyutu` ve `resimSaydamligi` değerlerinden. Sınırlar `ResimDestegi`
    /// değerlerinin ortasıdır: soluk ya da tanıdıktan belirgin küçük resim oturmuş kelimedir. Boyut yoksa
    /// (ya da NaN) yeni. Kartı açık kelime (`secili`) her durumda seçilidir.
    public init(resimBoyutu: Double?, resimSaydamligi: Double, secili: Bool = false) {
        let boyut = resimBoyutu ?? ResimDestegi.yeni.boyut
        if secili {
            self = .secili
        } else if resimSaydamligi < 1 || boyut < (ResimDestegi.oturdu.boyut + ResimDestegi.tanidik.boyut) / 2 {
            self = .oturdu
        } else if boyut < (ResimDestegi.tanidik.boyut + ResimDestegi.yeni.boyut) / 2 {
            self = .tanidik
        } else {
            self = .yeni
        }
    }

    /// İstenen kenar (pt), 96 pt'lik şeritte.
    public var boyut: CGFloat {
        switch self {
        case .oturdu: 50
        case .tanidik: 66
        case .yeni: 78
        case .secili: 92
        }
    }

    /// Resmin ve altyazının saydamlığı.
    public var saydamlik: Double { self == .oturdu ? 0.5 : 1 }

    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

// MARK: Öğeler

/// Kenar boşluğunda bir kez görünen resimli kelime.
public struct KitapKenarOgesi: Identifiable, Equatable, Sendable {
    public let id: KelimeAnahtari
    /// Hizalanacağı parçanın (`OkumaParcasi.id`) kimliği: kelimenin sayfadaki ilk resimli geçişi.
    public let parca: Int
    /// Resmin altındaki italik yazı.
    public let altyazi: String
    /// Göreli SVG yolu.
    public let resim: String
    public let olcu: KitapKenarOlcusu
    /// İstenen kenar (pt).
    public let boyut: CGFloat
    /// Altyazının rengi için (§5.4).
    public let sayilabilirlik: Sayilabilirlik?
    public let duzensiz: Bool

    public var saydamlik: Double { olcu.saydamlik }

    /// `boyut` verilmezse ölçününki.
    public init(id: KelimeAnahtari, parca: Int, altyazi: String, resim: String, olcu: KitapKenarOlcusu,
                boyut: CGFloat? = nil, sayilabilirlik: Sayilabilirlik? = nil, duzensiz: Bool = false) {
        self.id = id; self.parca = parca; self.altyazi = altyazi; self.resim = resim
        self.olcu = olcu; self.boyut = boyut ?? olcu.boyut
        self.sayilabilirlik = sayilabilirlik; self.duzensiz = duzensiz
    }
}

/// Sayfa parçalarının kenar öğeleri, ilk geçiş sırasıyla. Aynı kelime (lemma + anlam) bir kez, ilk resimli
/// geçişiyle; resimsiz ya da çözülmemiş parça girmez. Altyazı metindeki yazılıştır (büyük harf korunur:
/// "English" bozulmaz); iki sözcüklü fiilde fiilin bütünü ("pick up"), çünkü parça onun yalnız bir sözcüğüdür.
/// Başlığı ayrı gösterilen sayfada yalnız gövdenin parçaları verilmeli.
public func kitapKenarOgeleri(parcalar: [OkumaParcasi], secili: KelimeAnahtari?) -> [KitapKenarOgesi] {
    var gorulen: Set<KelimeAnahtari> = []
    return parcalar.compactMap { p in
        guard let a = p.anahtar, let resim = p.resim, gorulen.insert(a).inserted else { return nil }
        return KitapKenarOgesi(id: a, parca: p.id, altyazi: a.phrasalMi ? a.lemma : p.metin, resim: resim,
                               olcu: KitapKenarOlcusu(resimBoyutu: p.resimBoyutu, resimSaydamligi: p.resimSaydamligi,
                                                      secili: a == secili),
                               sayilabilirlik: p.sayilabilirlik, duzensiz: p.duzensiz)
    }
}

// MARK: Yerleşim

public enum KitapKenarTarafi: Equatable, Sendable { case sol, sag }

/// Metin sütunu ve iki yanındaki resim şeritleri, sütun koordinatlarında (pt; sütunun sol üstü 0,0).
/// Geçersiz ya da negatif ölçü 0 sayılır.
public struct KitapKenarAlani: Equatable, Sendable {
    /// Şeridin genişliği; resim ve altyazı bunun içinde kalır.
    public let serit: CGFloat
    /// Şerit ile sütun arası.
    public let ara: CGFloat
    /// Sütunun genişliği.
    public let sutun: CGFloat
    public let yukseklik: CGFloat

    public init(serit: CGFloat, ara: CGFloat, sutun: CGFloat, yukseklik: CGFloat) {
        func gecerli(_ x: CGFloat) -> CGFloat { x.isFinite ? min(max(x, 0), 1_000_000) : 0 }
        self.serit = gecerli(serit); self.ara = gecerli(ara)
        self.sutun = gecerli(sutun); self.yukseklik = gecerli(yukseklik)
    }

    /// Sütunun solunda: x negatiftir.
    public var solSerit: CGRect { CGRect(x: -ara - serit, y: 0, width: serit, height: yukseklik) }
    public var sagSerit: CGRect { CGRect(x: sutun + ara, y: 0, width: serit, height: yukseklik) }
}

/// Kenar resminin yeri, sütun koordinatlarında (pt).
public struct KitapKenarYeri: Identifiable, Equatable, Sendable {
    public let oge: KitapKenarOgesi
    public let taraf: KitapKenarTarafi
    /// Kare, şeritte ortalı, kenarı en az 40.
    public let resim: CGRect
    /// Şeridin bütün genişliği; uzun kelime buraya sığacak kadar küçülür.
    public let altyazi: CGRect

    public var id: KelimeAnahtari { oge.id }
}

/// Kenar yerleşiminin değişmezleri (pt).
public enum KitapKenarKurali {
    public static let enAzResim: CGFloat = 40
    /// Resim ile altyazısı arası, altyazının yüksekliği, alt alta iki öğe arası.
    public static let altyaziArasi: CGFloat = 3
    public static let altyaziYuksekligi: CGFloat = 20
    public static let ogeArasi: CGFloat = 16
    /// Resimlerin havası: oturmuş ve tanıdık kelimeler bu boya yer kalmayacaksa düşer; yeni ve seçili kelime için resimler
    /// `enAzResim`'e kadar küçülür.
    public static let rahatResim: CGFloat = 64
    /// Dolu bir kenarda boş bırakılan pay (yüksekliğin oranı).
    public static let havaPayi: CGFloat = 0.14
    /// Ölçülerin tam uygulandığı şerit genişliği; darında orantılı küçülür.
    public static let tamSerit: CGFloat = 96
    /// Ortaları bundan az farklı sözcükler aynı satırdadır (ölçülen çerçeveler bir puan oynayabilir).
    public static let satirPayi: CGFloat = 12
}

/// Resimli kelimeleri iki kenara dağıtır; sonuç okuma sırasındadır (satır, sonra x).
///
/// - `konumlar`: `OkumaParcasi.id` → sözcüğün x ortası ve satırının y ortası, sütun koordinatlarında.
///   Konumu olmayan ya da geçersiz kelime (henüz ölçülmedi) yerleşmez; geçersiz x sütunun ortası sayılır.
/// - **Taraf** yalnız konumlardan seçilir: sözcüğe yakın kenar, orası doluysa öbürü. Aynı satırda soldaki
///   resmin sözcüğü hep sağdakininkinden önce gelir. Boylardan bağımsızdır: görünen bir kelime seçilip
///   büyüyünce hiçbir resim kenar değiştirmez. Yalnız yer yetmediği için **düşmüş** bir kelime önem
///   kazanıp geri gelirse (seçilince) biri düşer ve başka resimler kenar değiştirebilir.
/// - **Yer:** resmin ortası satırın ortasında; üsttekiyle çakışan aşağı itilir, alttan taşan küme yukarı
///   kayar. Resim ve altyazı şeridin ve `0…yukseklik`'in dışına çıkmaz, hiçbiri çakışmaz.
/// - **Sıkışma:** iki kenar 64'lük (dar şeritte orantılı) resimlerle doluyorsa en önemsiz kelime düşer (`olcu`; eşitse
///   sayfada sonra gelen): önce oturmuşlar, sonra tanıdıklar. Yeni ve seçili kelime bunun için düşmez; resimler
///   birlikte, en az 40'a kadar küçülür, o da yetmezse sonuncular düşer.
/// - 40'tan dar şeritte ya da tek resme yetmeyen yükseklikte boş.
public func kitapKenarYerleri(ogeler: [KitapKenarOgesi], konumlar: [Int: CGPoint],
                              alan: KitapKenarAlani) -> [KitapKenarYeri] {
    let k = KitapKenarKurali.self
    let altyazi = k.altyaziArasi + k.altyaziYuksekligi
    // Tam sayılarla: yuvarlama hatası çakışma ya da taşma doğurmaz.
    let yukseklik = alan.yukseklik.rounded(.down), serit = alan.serit.rounded(.down)
    let kapasite = Int((yukseklik + k.ogeArasi) / (k.enAzResim + altyazi + k.ogeArasi))
    guard serit >= k.enAzResim, kapasite > 0 else { return [] }

    // Okuma sırası; aynı kelime bir kez.
    let orta = alan.sutun / 2
    var gorulen: Set<KelimeAnahtari> = []
    var sirali = ogeler
        .compactMap { o -> (oge: KitapKenarOgesi, y: CGFloat, x: CGFloat, satir: Int)? in
            guard let p = konumlar[o.parca], p.y.isFinite else { return nil }
            return (o, min(max(p.y, 0), yukseklik), p.x.isFinite ? min(max(p.x, 0), alan.sutun) : orta, 0)
        }
        .sorted { ($0.y, $0.x, $0.oge.parca) < ($1.y, $1.x, $1.oge.parca) }
    // Satır numarası; satırın içinde y'nin küçük farkı değil x sıralar.
    var satirBasi = sirali.first?.y ?? 0
    for i in sirali.indices.dropFirst() {
        let yeniSatir = sirali[i].y - satirBasi >= k.satirPayi
        if yeniSatir { satirBasi = sirali[i].y }
        sirali[i].satir = sirali[i - 1].satir + (yeniSatir ? 1 : 0)
    }
    sirali = sirali
        .sorted { ($0.satir, $0.x, $0.oge.parca) < ($1.satir, $1.x, $1.oge.parca) }
        .filter { gorulen.insert($0.oge.id).inserted }

    // Taraflar: bütün kelimeler yeni kelime boyundaymış gibi. Her satırın ilk m sözcüğü sola, kalanı sağa;
    // toplam itilmesi (ve uzak kenara gidenlerin küçük cezası) en az olan m.
    let varsayilan = min(KitapKenarOlcusu.yeni.boyut, serit)
    var dolu: [CGFloat] = [0, 0]
    var taraflar: [Int] = []
    while taraflar.count < sirali.count {
        let bas = taraflar.count
        let satir = sirali[bas...].prefix { $0.satir == sirali[bas].satir }
        var enIyi: (bedel: CGFloat, sol: Int, dolu: [CGFloat])?
        for m in (0...satir.count).reversed() {
            var bedel: CGFloat = 0, d = dolu
            for (j, s) in satir.enumerated() {
                let t = j < m ? 0 : 1
                let istenen = max(0, s.y - varsayilan / 2)
                bedel += max(0, d[t] - istenen)
                if orta > 0, t != (s.x > orta ? 1 : 0) { bedel += 40 * abs(s.x - orta) / orta }
                d[t] = max(d[t], istenen) + varsayilan + altyazi + k.ogeArasi
            }
            if enIyi.map({ bedel < $0.bedel }) ?? true { enIyi = (bedel, m, d) }
        }
        guard let secim = enIyi else { break }
        taraflar += satir.indices.map { $0 - bas < secim.sol ? 0 : 1 }
        dolu = secim.dolu
    }

    // İki kenara rahat boyda sığan en önemli kelimeler kalır; yeni ve seçili kelimeler en küçük boyda sığdıkça.
    let seritOrani = min(1, serit / k.tamSerit)
    let rahatBoy = max((k.rahatResim * seritOrani).rounded(.down), k.enAzResim)
    let rahat = min(kapasite, max(1, Int((yukseklik + k.ogeArasi) / (rahatBoy + altyazi + k.ogeArasi))))
    let korunan = sirali.filter { $0.oge.olcu >= .yeni }.count
    let kalan = sirali.indices
        .sorted { (-sirali[$0].oge.olcu.rawValue, $0) < (-sirali[$1].oge.olcu.rawValue, $1) }
        .prefix(min(2 * kapasite, max(2 * rahat, korunan))).sorted()
    let kenarSiniri = min(kapasite, max(rahat, (kalan.count + 1) / 2))
    // Dolup taşan kenarın öbür kenara en yakın sözcükleri oraya geçer (toplam sığdığı için yer vardır).
    for t in 0...1 {
        let buradakiler = kalan.filter { taraflar[$0] == t }
        guard buradakiler.count > kenarSiniri else { continue }
        let yakinlik: (Int) -> CGFloat = { t == 0 ? -sirali[$0].x : sirali[$0].x }
        for i in buradakiler.sorted(by: { (yakinlik($0), -$0) < (yakinlik($1), -$1) }).prefix(buradakiler.count - kenarSiniri) {
            taraflar[i] = 1 - t
        }
    }

    var yerler: [Int: KitapKenarYeri] = [:]
    for t in 0...1 {
        let sira = kalan.filter { taraflar[$0] == t }
        guard !sira.isEmpty else { continue }
        // Boylar: önce şeride, sonra yüksekliğe sığdır.
        var boylar = sira.map { i -> CGFloat in
            let b = sirali[i].oge.boyut
            return b.isFinite ? min(max((b * seritOrani).rounded(.down), k.enAzResim), serit) : k.enAzResim
        }
        let n = CGFloat(sira.count)
        let resimlere = yukseklik - n * altyazi - (n - 1) * k.ogeArasi
        let toplam = boylar.reduce(0, +)
        if toplam > resimlere {
            let oran = (resimlere - n * k.enAzResim) / (toplam - n * k.enAzResim)
            boylar = boylar.map { k.enAzResim + ((($0 - k.enAzResim) * oran).rounded(.down)) }
        } else {
            // Neredeyse dolu kenarda rahat boya doğru küçülür: araları açılır, resimler satırlarına yakın durur.
            // Seçili kelimenin resmi büyük kalır.
            let taban = zip(sira, boylar).map { sirali[$0].oge.olcu == .secili ? $1 : min($1, rahatBoy) }
            let tabanToplami = taban.reduce(0, +)
            let hedef = max(tabanToplami, resimlere - yukseklik * k.havaPayi)
            if toplam > hedef {
                let oran = (hedef - tabanToplami) / (toplam - tabanToplami)
                boylar = zip(boylar, taban).map { $1 + (($0 - $1) * oran).rounded(.down) }
            }
        }
        // Yukarıdan aşağıya it, sonra alttan taşanı yukarı çek.
        var ustler: [CGFloat] = []
        var sinir: CGFloat = 0
        for (j, i) in sira.enumerated() {
            let ust = max(sinir, (sirali[i].y - boylar[j] / 2).rounded())
            ustler.append(ust)
            sinir = ust + boylar[j] + altyazi + k.ogeArasi
        }
        sinir = yukseklik
        for j in ustler.indices.reversed() {
            ustler[j] = min(ustler[j], sinir - boylar[j] - altyazi)
            sinir = ustler[j] - k.ogeArasi
        }
        let cerceve = t == 0 ? alan.solSerit : alan.sagSerit
        for (j, i) in sira.enumerated() {
            let b = boylar[j]
            yerler[i] = KitapKenarYeri(
                oge: sirali[i].oge, taraf: t == 0 ? .sol : .sag,
                resim: CGRect(x: cerceve.minX + (cerceve.width - b) / 2, y: ustler[j], width: b, height: b),
                altyazi: CGRect(x: cerceve.minX, y: ustler[j] + b + k.altyaziArasi,
                                width: cerceve.width, height: k.altyaziYuksekligi))
        }
    }
    return kalan.compactMap { yerler[$0] }
}

// MARK: Görünen alan

/// Kaydırılan sayfanın altında kesik satır görünmesin: son bütün satırın alt kenarı. Bütün satırlar görünüyorsa nil;
/// hiçbiri bütün sığmıyorsa `gorunen` (kesilir, boş sayfa görünmez).
/// - `satirlar`: satırların (ya da sözcüklerin; yinelenebilir, sırasız) y ortaları; `gorunen`: görünen alanın altı.
public func kitapGorunenAlt(satirlar: [CGFloat], satirYuksekligi: CGFloat, gorunen: CGFloat) -> CGFloat? {
    let yarim = satirYuksekligi / 2
    var son: CGFloat?, eksik = false
    for y in satirlar where y.isFinite {
        if y + yarim - kitapSatirPayi <= gorunen { son = max(son ?? y, y) } else { eksik = true }
    }
    guard eksik else { return nil }
    return son.map { $0 + yarim } ?? gorunen
}

/// Satır kutusunun yazının altında kalan boş payı (pt): bu kadarı görünmese de satır bütündür.
private let kitapSatirPayi: CGFloat = 6

/// Uzun sayfada kenar yerleri: kaydırmadan görünen satırların resimleri `ilkEkran`'ın üstünde kalır (altta yarım resim
/// durmaz), kalanlar altında başlar. Alttaki alana sığmayan resim konmaz. Sayfa `ilkEkran`'a sığıyorsa bölünmez.
/// - `ilkEkran`: kaydırılmamış sayfanın görünen altı, sütun koordinatlarında (pt).
public func kitapKenarYerleri(ogeler: [KitapKenarOgesi], konumlar: [Int: CGPoint], alan: KitapKenarAlani,
                              ilkEkran: CGFloat, satirYuksekligi: CGFloat) -> [KitapKenarYeri] {
    guard ilkEkran.isFinite, ilkEkran >= 120, ilkEkran < alan.yukseklik else {
        return kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
    }
    func ustte(_ o: KitapKenarOgesi) -> Bool {
        (konumlar[o.parca]?.y ?? 0) + satirYuksekligi / 2 - kitapSatirPayi <= ilkEkran
    }
    func bolum(_ y: CGFloat) -> KitapKenarAlani {
        KitapKenarAlani(serit: alan.serit, ara: alan.ara, sutun: alan.sutun, yukseklik: y)
    }
    let ust = kitapKenarYerleri(ogeler: ogeler.filter(ustte), konumlar: konumlar, alan: bolum(ilkEkran))
    let bas = ilkEkran.rounded(.up) + KitapKenarKurali.ogeArasi
    let alt = kitapKenarYerleri(ogeler: ogeler.filter { !ustte($0) },
                                konumlar: konumlar.mapValues { CGPoint(x: $0.x, y: $0.y - bas) },
                                alan: bolum(alan.yukseklik - bas))
    return ust + alt.map {
        KitapKenarYeri(oge: $0.oge, taraf: $0.taraf, resim: $0.resim.offsetBy(dx: 0, dy: bas),
                       altyazi: $0.altyazi.offsetBy(dx: 0, dy: bas))
    }
}

// MARK: Alıntı

/// Öne çıkan kelimenin sayfadaki cümlesi, kelimenin iki yanından bölünmüş (kelime ayrı renkte yazılır).
public struct KitapAlintisi: Equatable, Sendable {
    public let once: String
    public let kelime: String
    public let sonra: String
}

/// `parca` belirtecinin cümlesi; paragraf sınırını aşmaz, satır sonları boşluk olur. Tek sözcüklü ya da karşı sayfaya
/// sığmayacak kadar uzun (> 240 harf) cümlede nil.
public func kitapAlintisi(parca: Int, belirtecler: [Belirtec]) -> KitapAlintisi? {
    guard let c = paragrafCumlesi(iceren: parca, belirtecler: belirtecler), c.aralik.contains(parca),
          c.metin.count <= 240 else { return nil }
    func duz(_ r: Range<Int>) -> String {
        String(belirtecler[r].map(\.metin).joined().map { $0.isNewline ? " " : $0 })
    }
    var once = String(duz(c.aralik.lowerBound..<parca).drop { $0.isWhitespace })
    var sonra = duz((parca + 1)..<(c.aralik.upperBound + 1))
    // Son belirteç sonraki cümlenin açılan tırnağını da taşıyabilir (". “").
    while let son = sonra.last, son.isWhitespace || "“‘„«([".contains(son)
        || (son == "\"" && sonra.dropLast().last?.isWhitespace == true) { sonra.removeLast() }
    // Açılan tırnağı önceki belirteçte kalmış konuşma.
    let butun = once + sonra
    if butun.filter({ $0 == "”" }).count > butun.filter({ $0 == "“" }).count { once = "“" + once }
    guard (once + sonra).contains(where: \.isLetter) else { return nil }
    return KitapAlintisi(once: once, kelime: belirtecler[parca].metin, sonra: sonra)
}
