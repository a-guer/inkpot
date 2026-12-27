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
    public static let ogeArasi: CGFloat = 8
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
/// - **Sıkışma:** kenara sığmayan resimler birlikte, en az 40'a kadar küçülür. En küçük boyda da iki kenara
///   sığmayan kelimelerin en önemsizi (`olcu`; eşitse sayfada sonra gelen) düşer.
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

    // İki kenara en küçük boyda sığan en önemli kelimeler kalır.
    let kalan = sirali.indices
        .sorted { (-sirali[$0].oge.olcu.rawValue, $0) < (-sirali[$1].oge.olcu.rawValue, $1) }
        .prefix(2 * kapasite).sorted()
    // Dolup taşan kenarın öbür kenara en yakın sözcükleri oraya geçer (toplam sığdığı için yer vardır).
    for t in 0...1 {
        let buradakiler = kalan.filter { taraflar[$0] == t }
        guard buradakiler.count > kapasite else { continue }
        let yakinlik: (Int) -> CGFloat = { t == 0 ? -sirali[$0].x : sirali[$0].x }
        for i in buradakiler.sorted(by: { (yakinlik($0), -$0) < (yakinlik($1), -$1) }).prefix(buradakiler.count - kapasite) {
            taraflar[i] = 1 - t
        }
    }

    var yerler: [Int: KitapKenarYeri] = [:]
    for t in 0...1 {
        let sira = kalan.filter { taraflar[$0] == t }
        guard !sira.isEmpty else { continue }
        // Boylar: önce şeride, sonra yüksekliğe sığdır.
        let seritOrani = min(1, serit / k.tamSerit)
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
