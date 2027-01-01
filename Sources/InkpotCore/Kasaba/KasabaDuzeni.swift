import Foundation

// MARK: Öğeler

public enum KasabaOgesiTuru: Equatable, Sendable { case ev, vitrin, kose, tekne, tezgah }

/// Sahnede çizilecek bir öğe. Ölçüler görünüm noktasıdır; çerçeve sol-üst köşeden verilir.
public struct KasabaOgesi: Identifiable, Equatable, Sendable {
    public let id: KelimeAnahtari
    public let kelime: KasabaKelimesi
    public let tur: KasabaOgesiTuru
    public let x: Double
    public let y: Double
    public let genislik: Double
    public let yukseklik: Double
    public let resimMerkezX: Double
    public let resimMerkezY: Double
    public let resimCapi: Double
    /// Perspektif ölçeği `0,72^d`.
    public let k: Double
    /// Çizim sırası: büyük olan önde (yakın). İsabet testinde en büyük `z` kazanır.
    public let z: Int
    public let saydamlik: Double
    /// `k ≥ 0,3`: etiket hep görünür; uzaktakinde yalnız fareyle üstüne gelince.
    public let etiketHepGorunur: Bool
    /// Çatı biçimi (0…3, kelimeye kararlı).
    public let cati: Int
    /// Cephe rengi (tuvaldeki 9 renkten biri).
    public let renk: Int
    /// Sağ sıradaki öğe (vitrin ya da sağ sıradaki köşe; ev geometrisinin aynası).
    public let sagSira: Bool
    /// Teknenin iskelesi: phrasal verb'ün parçacığı (direkteki bayrak); diğer öğelerde ve iskelesiz teknede nil.
    public let iskele: String?
    /// Düzensiz fiilin teknesi: yelken mor.
    public let morYelken: Bool

    /// Nokta çerçevenin ya da resim dairesinin içinde mi.
    public func icerir(x px: Double, y py: Double) -> Bool {
        if px >= x, px <= x + genislik, py >= y, py <= y + yukseklik { return true }
        let dx = px - resimMerkezX, dy = py - resimMerkezY, r = resimCapi / 2
        return dx * dx + dy * dy <= r * r
    }
}

public struct KasabaSayilari: Equatable, Sendable {
    public let sayilabilir: Int
    public let sayilamaz: Int
    public let kose: Int
    public let tekne: Int
    public let tezgah: Int

    public init(sayilabilir: Int, sayilamaz: Int, kose: Int, tekne: Int, tezgah: Int) {
        self.sayilabilir = sayilabilir; self.sayilamaz = sayilamaz; self.kose = kose
        self.tekne = tekne; self.tezgah = tezgah
    }
}

// MARK: Yerleşim (K9, R2-15, §5.5)

/// Perspektifte uzaklaşan kasaba caddesi; caddenin ortasında, iki rıhtım arasında uzanan liman ağzı; en
/// sonda pazar. En yeni kelime en yakındır; ölçek `k = 0,72^d`, derinlik `d = konum − yürüyüş`.
///
/// - **Sıralar** (derinlik adımı 1): sol sıra sayılabilir isim evleri, sağ sıra sayılamaz isim vitrinleri;
///   her sıra kendi derinlik dizisidir. **Köşe binaları** (iki türlü isim) sıralardaki kavşaklardadır:
///   sıralar sürerken 6, 12, 18… derinliklerinden her biri bir köşe alır, köşeler sırayla sol, sağ, sol…
///   sıraya düşer. Kavşak yalnız o sıranın adımını alır, öbür sıra olağan sürer. Sıralar bitince kalan
///   köşeler aynı dönüşümle ardışık derinliklere dizilir. Köşe yoksa kavşak da yoktur (sıra boşluk
///   bırakmaz); en öndeki (0.) derinlik köşeye verilmez.
/// - **Liman** (orta şerit): tekneler bakanın önünden başlar, bir tekne adımı (1,4) geriden. Aynı
///   parçacıklı fiiller aynı iskelede ardışık (1,4 arayla); iskeleler en yeni teknelerinin sırasıyla,
///   aralarında yarım adım (0,7) boşluk. İskelesiz fiiller (`nil`) de bir iskele gibi sıralanır.
/// - **Pazar**: sıraların ve limanın bitiminden 1,5 sonra, dörder tezgâhlık sıralar.
///
/// Yalnız görünür penceredeki öğeler hesaplanır: binlerce evde de iş, görünen öğe sayısıyla orantılıdır.
public struct KasabaDuzeni: Sendable {
    /// Bir derinlik adımının kaydırma karşılığı (pt).
    public static let adimYuksekligi = 140.0

    static let perspektif = 0.72
    static let pencereOn = -0.7
    static let pencereArka = 9.8
    static let tezgahPencereArka = 6.0
    static let tekneAdimi = 1.4
    /// Yürürken tekne durağan liman başından (`tekneAdimi`) yakına gelince solar, bu derinlikte görünmez
    /// olur: tekne ve etiketi alttaki cam kartın altına inmez (12b).
    static let tekneOn = 1.0
    static let iskeleAraligi = 0.7
    static let koseAraligi = 6
    static let pazarAraligi = 1.5
    static let siraBasinaTezgah = 4
    static let etiketEsigi = 0.3
    /// Tekne ölçüleri: resim çapı `0,114·H·k`, iskele ekseninden yana kayma `0,05·W·k`, gövde eni ve
    /// yüksekliği resim çapına oranla. Liman kenarı da bunlardan hesaplanır (`KasabaLimani`).
    static let tekneCapOrani = 0.114
    static let tekneYanKaymasi = 0.05
    static let tekneGovdeEni = 1.5
    static let tekneGovdeYuksekligi = 0.31
    static let sahneGenisligi = 1190.0
    static let sahneYuksekligi = 900.0
    /// Sıra binasının (ev, vitrin, köşe) yüksekliği, `k = 1`.
    static let binaBoyu = 280.0

    /// Bir sıradaki bina: ev/vitrin ya da köşe.
    private struct SiraBinasi: Sendable {
        let kelime: KasabaKelimesi
        let kose: Bool
    }

    private let sayilabilirSayisi: Int
    private let sayilamazSayisi: Int
    private let koseSayisi: Int
    /// Sol ve sağ sıra, derinlik sırasıyla; derinlikler artan.
    private let sol: [SiraBinasi]
    private let solDerinlikleri: [Double]
    private let sag: [SiraBinasi]
    private let sagDerinlikleri: [Double]
    /// İskele sırasıyla (iskele içinde en yeni önce).
    private let tekneler: [KasabaKelimesi]
    private let tekneDerinlikleri: [Double]
    /// Teknenin iskele ekseninden yanı: −1 sol, +1 sağ.
    private let tekneYanlari: [Double]
    private let tezgahlar: [KasabaKelimesi]
    /// Sıraların derinlik adımı sayısı (köşeler dahil; yalnız köşelerde boş 0. adım dahil).
    private let caddeUzunlugu: Int

    /// Her dizi `eklenme` azalan (en yeni önce), eşitlikte `description` artan.
    public init(kelimeler: [KasabaKelimesi]) {
        let sirali = kelimeler.sorted(by: kasabaKelimesiSirasi)
        let sayilabilir = sirali.filter { $0.yer == .sayilabilirSira }
        let sayilamaz = sirali.filter { $0.yer == .sayilamazSira }
        let koseler = sirali.filter { $0.yer == .koseBasi }
        sayilabilirSayisi = sayilabilir.count
        sayilamazSayisi = sayilamaz.count
        koseSayisi = koseler.count
        tezgahlar = sirali.filter { $0.yer == .pazar }

        // Sıralar: kavşaklarda köşeler, sol ve sağa dönüşümlü.
        var sl: [SiraBinasi] = [], slD: [Double] = [], sg: [SiraBinasi] = [], sgD: [Double] = []
        var i = 0, j = 0, c = 0, s = 0
        while i < sayilabilir.count || j < sayilamaz.count || c < koseler.count {
            let siraKaldi = i < sayilabilir.count || j < sayilamaz.count
            let koseSolda = c.isMultiple(of: 2)
            let kose = c < koseler.count && s > 0 && (!siraKaldi || s.isMultiple(of: Self.koseAraligi))
            if kose {
                if koseSolda { sl.append(SiraBinasi(kelime: koseler[c], kose: true)); slD.append(Double(s)) }
                else { sg.append(SiraBinasi(kelime: koseler[c], kose: true)); sgD.append(Double(s)) }
                c += 1
            }
            if !(kose && koseSolda), i < sayilabilir.count {
                sl.append(SiraBinasi(kelime: sayilabilir[i], kose: false)); slD.append(Double(s)); i += 1
            }
            if !(kose && !koseSolda), j < sayilamaz.count {
                sg.append(SiraBinasi(kelime: sayilamaz[j], kose: false)); sgD.append(Double(s)); j += 1
            }
            s += 1
        }
        sol = sl; solDerinlikleri = slD; sag = sg; sagDerinlikleri = sgD
        caddeUzunlugu = s

        // Liman: iskeleler en yeni teknelerinin sırasıyla.
        var iskeleler: [(parcacik: String?, tekneler: [KasabaKelimesi])] = []
        var iskeleSirasi: [String?: Int] = [:]
        for t in sirali where t.yer == .liman {
            if let n = iskeleSirasi[t.parcacik] {
                iskeleler[n].tekneler.append(t)
            } else {
                iskeleSirasi[t.parcacik] = iskeleler.count
                iskeleler.append((t.parcacik, [t]))
            }
        }
        var tek: [KasabaKelimesi] = [], tekD: [Double] = [], yan: [Double] = []
        for (p, iskele) in iskeleler.enumerated() {
            for (n, t) in iskele.tekneler.enumerated() {
                // Liman bir tekne adımı geriden başlar: yürümeden en yakın tekne bile alt kartın (yürüyüş
                // çağrısı, altta ortada) üstünde kalır.
                tekD.append(Self.tekneAdimi * Double(tek.count + 1) + Self.iskeleAraligi * Double(p))
                // Yan, iskelede en eskiden sayılan sıradan: yeni fiil (n = 0'a girer) var olan teknelerin
                // yanını değiştirmez.
                let eskidenSira = iskele.tekneler.count - 1 - n
                yan.append(eskidenSira.isMultiple(of: 2) ? -1 : 1)
                tek.append(t)
            }
        }
        tekneler = tek
        tekneDerinlikleri = tekD
        tekneYanlari = yan
    }

    public var sayilar: KasabaSayilari {
        KasabaSayilari(sayilabilir: sayilabilirSayisi, sayilamaz: sayilamazSayisi, kose: koseSayisi,
                       tekne: tekneler.count, tezgah: tezgahlar.count)
    }

    /// Son teknenin derinliği (tek iskelede `tekne sayısı · 1,4`); tekne yoksa 0.
    private var limanSonu: Double { tekneDerinlikleri.last ?? 0 }

    /// Pazarın başlangıç derinliği `p0`: sıraların (köşeler dahil) ve limanın bitiminden sonra.
    var pazarBaslangici: Double {
        max(Double(caddeUzunlugu), limanSonu) + Self.pazarAraligi
    }

    private var tezgahSiraSayisi: Int {
        (tezgahlar.count + Self.siraBasinaTezgah - 1) / Self.siraBasinaTezgah
    }

    /// Yürünebilecek en büyük derinlik: son öğe en öne gelince durulur.
    public var yuruyusSiniri: Double {
        if !tezgahlar.isEmpty { return pazarBaslangici + Double(tezgahSiraSayisi - 1) }
        return max(0, Double(caddeUzunlugu - 1), limanSonu)
    }

    /// Görünür penceredeki öğeler, çizim sırasıyla (uzaktan yakına, `z` artan).
    public func gorunenler(yuruyus: Double, genislik W: Double, yukseklik H: Double) -> [KasabaOgesi] {
        guard yuruyus.isFinite, W.isFinite, H.isFinite, W > 0, H > 0 else { return [] }
        let o = Olcek(W: W, H: H)
        var sonuc: [KasabaOgesi] = []

        for (sira, derinlikler, sagda) in [(sol, solDerinlikleri, false), (sag, sagDerinlikleri, true)] {
            for r in Self.gorunurAralik(derinlikler, yuruyus: yuruyus, arka: Self.pencereArka) {
                let b = sira[r], d = derinlikler[r] - yuruyus
                sonuc.append(b.kose ? kose(b.kelime, d: d, sag: sagda, o)
                                    : ev(b.kelime, sagda ? .vitrin : .ev, d: d, sag: sagda, o))
            }
        }
        for j in Self.gorunurAralik(tekneDerinlikleri, yuruyus: yuruyus, on: Self.tekneOn, arka: Self.pencereArka) {
            sonuc.append(tekne(tekneler[j], yan: tekneYanlari[j], d: tekneDerinlikleri[j] - yuruyus, o))
        }
        let p0 = pazarBaslangici
        for r in Self.gorunurSiralar(sayi: tezgahSiraSayisi, adim: 1, baslangic: p0, yuruyus: yuruyus,
                                     arka: Self.tezgahPencereArka) {
            let ilk = r * Self.siraBasinaTezgah
            let son = min(tezgahlar.count, ilk + Self.siraBasinaTezgah)
            for i in ilk..<son {
                sonuc.append(tezgah(tezgahlar[i], sutun: i - ilk, n: son - ilk, d: p0 + Double(r) - yuruyus, o))
            }
        }
        return sonuc.sorted { $0.z < $1.z }
    }

    /// Çerçevesi ya da resim dairesi noktayı içeren en öndeki öğe. Neredeyse görünmez (saydamlık < 0,05,
    /// solmakta olan yakın tekne) öğe isabet almaz.
    public func oge(x: Double, y: Double, yuruyus: Double, genislik: Double, yukseklik: Double) -> KasabaOgesi? {
        gorunenler(yuruyus: yuruyus, genislik: genislik, yukseklik: yukseklik)
            .filter { $0.saydamlik >= 0.05 && $0.icerir(x: x, y: y) }
            .max { $0.z < $1.z }
    }

    // MARK: Pencere

    /// `d = baslangic + adim·i − yuruyus` için `pencereOn ≤ d ≤ arka` olan sıralar. Aralık önce
    /// kapalı biçimde bulunur (binlerce öğe taranmaz), sonra kesin koşulla süzülür.
    static func gorunurSiralar(sayi: Int, adim: Double, baslangic: Double, yuruyus: Double,
                               arka: Double) -> [Int] {
        guard sayi > 0 else { return [] }
        let enAz = ((pencereOn + yuruyus - baslangic) / adim).rounded(.down) - 1
        let enCok = ((arka + yuruyus - baslangic) / adim).rounded(.up) + 1
        let alt = Int(max(0, min(Double(sayi), enAz)))
        let ust = Int(max(-1, min(Double(sayi - 1), enCok)))
        guard alt <= ust else { return [] }
        return (alt...ust).filter { i in
            let d = baslangic + adim * Double(i) - yuruyus
            return d >= pencereOn && d <= arka
        }
    }

    /// Artan `derinlikler` dizisinde `on ≤ d − yuruyus ≤ arka` olanlar (`on` öntanımlı `pencereOn`;
    /// teknelerde `tekneOn`): başlangıç ikili aramayla bulunur, yalnız penceredekiler gezilir.
    static func gorunurAralik(_ derinlikler: [Double], yuruyus: Double, on: Double = pencereOn,
                              arka: Double) -> [Int] {
        var alt = 0, ust = derinlikler.count
        while alt < ust {
            let orta = (alt + ust) / 2
            if derinlikler[orta] - yuruyus < on { alt = orta + 1 } else { ust = orta }
        }
        var sonuc: [Int] = []
        var i = alt
        while i < derinlikler.count, derinlikler[i] - yuruyus <= arka {
            sonuc.append(i)
            i += 1
        }
        return sonuc
    }

    // MARK: Geometri

    private struct Olcek {
        let W: Double
        let H: Double
        var sx: Double { W / KasabaDuzeni.sahneGenisligi }
        var sy: Double { H / KasabaDuzeni.sahneYuksekligi }

        func taban(_ k: Double) -> Double { sy * (470 + 380 * k) }
    }

    /// Sıra binası: solda ev, sağda (aynalı) vitrin.
    private func ev(_ kelime: KasabaKelimesi, _ tur: KasabaOgesiTuru, d: Double, sag: Bool, _ o: Olcek) -> KasabaOgesi {
        let k = pow(Self.perspektif, d)
        let h = o.sy * Self.binaBoyu * k
        let g = 0.58 * h
        let kenar = o.sx * (14 + 581 * (1 - k))
        let x = sag ? o.W - kenar - g : kenar
        let y = o.taban(k) - h
        let c = 0.5 * g
        return oge(kelime, tur, d: d, k: k, x: x, y: y, g: g, h: h,
                   resim: (x + g / 2, y + 0.22 * h + c / 2, c), sag: sag)
    }

    /// Köşe binası (kavşakta, sırasının dış kenarında): sıra eviyle aynı yükseklikte, iki cepheli (0,8·h
    /// geniş); resmi evinki kadar, binanın ortasında ve evdeki yükseklikte.
    private func kose(_ kelime: KasabaKelimesi, d: Double, sag: Bool, _ o: Olcek) -> KasabaOgesi {
        let k = pow(Self.perspektif, d)
        let h = o.sy * Self.binaBoyu * k
        let g = 0.8 * h
        let kenar = o.sx * (14 + 581 * (1 - k))
        let x = sag ? o.W - kenar - g : kenar
        let y = o.taban(k) - h
        let c = 0.29 * h
        return oge(kelime, .kose, d: d, k: k, x: x, y: y, g: g, h: h,
                   resim: (x + g / 2, y + 0.22 * h + c / 2, c), sag: sag)
    }

    private func tekne(_ kelime: KasabaKelimesi, yan s: Double, d: Double, _ o: Olcek) -> KasabaOgesi {
        let k = pow(Self.perspektif, d)
        let taban = o.taban(k)
        let c = Self.tekneCapOrani * o.H * k
        let cx = o.W / 2 + s * Self.tekneYanKaymasi * o.W * k
        let govdeG = Self.tekneGovdeEni * c
        let govdeH = Self.tekneGovdeYuksekligi * c
        let cy = taban - govdeH - c / 2
        // Çerçeve = resim dairesi ∪ gövde; gövde daireden geniştir.
        let y = cy - c / 2
        return oge(kelime, .tekne, d: d, k: k, x: cx - govdeG / 2, y: y, g: govdeG, h: taban - y,
                   resim: (cx, cy, c), sag: false)
    }

    private func tezgah(_ kelime: KasabaKelimesi, sutun: Int, n: Int, d: Double, _ o: Olcek) -> KasabaOgesi {
        let k = pow(Self.perspektif, d)
        let taban = o.taban(k)
        let g = 0.12 * o.W * k
        let h = 0.9 * g
        let cx = o.W / 2 + (Double(sutun) - Double(n - 1) / 2) * 1.3 * g
        return oge(kelime, .tezgah, d: d, k: k, x: cx - g / 2, y: taban - h, g: g, h: h,
                   resim: (cx, taban - 0.55 * h, 0.5 * g), sag: false)
    }

    private func oge(_ kelime: KasabaKelimesi, _ tur: KasabaOgesiTuru, d: Double, k: Double, x: Double, y: Double,
                     g: Double, h: Double, resim: (x: Double, y: Double, cap: Double), sag: Bool) -> KasabaOgesi {
        let ozet = kararliOzet(kelime.anahtar.description)
        let teknede = tur == .tekne
        return KasabaOgesi(
            id: kelime.anahtar, kelime: kelime, tur: tur, x: x, y: y, genislik: g, yukseklik: h,
            resimMerkezX: resim.x, resimMerkezY: resim.y, resimCapi: resim.cap, k: k,
            z: Self.z(d: d, tur: tur),
            saydamlik: teknede ? Self.tekneSaydamligi(d) : (d < 0 ? max(0, 1 + d / -Self.pencereOn) : 1),
            etiketHepGorunur: k >= Self.etiketEsigi,
            cati: Int(ozet % 4), renk: Int((ozet >> 8) % 9), sagSira: sag,
            iskele: teknede ? kelime.parcacik : nil, morYelken: teknede && kelime.duzensiz)
    }

    /// Tekne `tekneAdimi`'nda ve gerisinde tam görünür; `tekneOn`'a doğru doğrusal solar.
    static func tekneSaydamligi(_ d: Double) -> Double {
        guard d < tekneAdimi else { return 1 }
        return min(1, max(0, (d - tekneOn) / (tekneAdimi - tekneOn)))
    }

    /// Yakın olan önde; aynı derinlikte tekne tezgâhın, tezgâh binanın önünde.
    static func z(d: Double, tur: KasabaOgesiTuru) -> Int {
        let sira = switch tur {
        case .ev, .vitrin, .kose: 0
        case .tezgah: 1
        case .tekne: 2
        }
        return Int(((pencereArka - d) * 1000).rounded()) * 3 + sira
    }
}

// MARK: Liman geometrisi (§5.5)

/// Limanın sahnedeki geometrisi: ufuk, derinlik ölçeğine göre taban çizgisi ve su şeridinin rıhtım kenarı.
/// Bütün yanal ölçüler `k` ile orantılıdır (tek kaçış noktası): tekneler `tekneYariGenisligi · k` içinde,
/// sıra binalarının iç kenarı `(581·sx − 162,4·sy) · k`, köşe binalarınınki `(581·sx − 224·sy) · k`
/// uzaklıktadır. Su şeridi tekneyle köşe binası arasındaki boşluğun %40'ında biter: tekneler suda, binalar
/// rıhtımda kalır. Çok dar ve yüksek pencerede köşeye yer kalmasa da şerit teknelerden dar olmaz.
public struct KasabaLimani: Equatable, Sendable {
    public let genislik: Double
    public let yukseklik: Double
    /// `k = 1`'de tekne çerçevesinin orta eksenden en uzak kenarı.
    public let tekneYariGenisligi: Double
    /// `k = 1`'de orta eksenden rıhtım kenarına uzaklık.
    public let yariGenislik: Double

    /// Liman ağzı: rıhtımlar öğe penceresinin arka sınırında (`0,72^9,8`) biter; ötesi açık deniz.
    public static let agizOlcegi = pow(KasabaDuzeni.perspektif, KasabaDuzeni.pencereArka)

    init(genislik W: Double, yukseklik H: Double) {
        genislik = W
        yukseklik = H
        let sx = W / KasabaDuzeni.sahneGenisligi, sy = H / KasabaDuzeni.sahneYuksekligi
        // Tekne çerçevesinin eksenden en uzak kenarı (`KasabaDuzeni.tekne` ile aynı sabitler).
        let tekne = KasabaDuzeni.tekneYanKaymasi * W + KasabaDuzeni.tekneGovdeEni / 2 * KasabaDuzeni.tekneCapOrani * H
        let kose = 581 * sx - 224 * sy
        tekneYariGenisligi = tekne
        yariGenislik = tekne + 0.4 * max(0, kose - tekne)
    }

    private var sy: Double { yukseklik / KasabaDuzeni.sahneYuksekligi }
    /// Ufuk çizgisi (`k = 0`).
    public var ufuk: Double { sy * 470 }
    /// `k` ölçeğindeki öğelerin taban çizgisi.
    public func taban(_ k: Double) -> Double { sy * (470 + 380 * k) }
    /// Taban çizgisi `y` olan ölçek (ufkun üstünde 0).
    public func olcek(y: Double) -> Double { max(0, (y / sy - 470) / 380) }
    /// `k` ölçeğinde orta eksenden rıhtım kenarına uzaklık.
    public func kenar(_ k: Double) -> Double { yariGenislik * k }
}

extension KasabaDuzeni {
    public static func liman(genislik: Double, yukseklik: Double) -> KasabaLimani {
        KasabaLimani(genislik: genislik, yukseklik: yukseklik)
    }

    /// En öndeki evin ve vitrinin (`k = 1`) çatısının üst kenarı; kabuğun sağ kenardaki sekmeleri bunun üstünde biter.
    public static func onCatiUstu(yukseklik: Double) -> Double { yukseklik / sahneYuksekligi * (470 + 380 - binaBoyu) }

    /// Pazar iskelesinin derinlik aralığı: ilk tezgâh sırasının 0,75 önünden son sıranın 0,6 ardına.
    /// Tekneler ve binalar hep önündedir (pazar onların bitiminden 1,5 sonra başlar). Tezgâh yoksa nil.
    public var pazarIskelesi: ClosedRange<Double>? {
        guard tezgahSiraSayisi > 0 else { return nil }
        let p0 = pazarBaslangici
        return (p0 - 0.75)...(p0 + Double(tezgahSiraSayisi - 1) + 0.6)
    }
}

// MARK: Kasaba metinleri (R2-16)

public enum KasabaAltDugmesi: Equatable, Sendable { case yuruyus, okumayaGit }

public struct KasabaAltKarti: Equatable, Sendable {
    public let baslik: String
    public let aciklama: String
    public let dugme: KasabaAltDugmesi?

    public init(baslik: String, aciklama: String, dugme: KasabaAltDugmesi?) {
        self.baslik = baslik; self.aciklama = aciklama; self.dugme = dugme
    }
}

/// Kasabanın altındaki cam kart: boş kasaba, bu akşamın sönük lambaları ve eş/zıt çiftleri (`cift`) ya da hepsi yanık.
/// `tekrarda`, `yarin`: zamanlaması olan ve yarın akşam sorulacak çift sayısı; `cizilebilir`: yapay zekâ bağlı, kelimeler
/// resimlenebilir. Bu üçüne yalnız ev yokken bakılır.
public func kasabaAltKarti(sonuk: Int, evSayisi: Int, cift: Int = 0, tekrarda: Int = 0, yarin: Int = 0,
                           cizilebilir: Bool = true) -> KasabaAltKarti {
    if cift > 0 {
        let sure = yuruyusSuresiMetni(sonuk + cift)
        return sonuk > 0
            ? KasabaAltKarti(baslik: "Bu akşam \(sonuk) evin ışığı söndü.",
                             aciklama: "Yolda \(cift) eş ve zıt çift de var. \(sure).", dugme: .yuruyus)
            : KasabaAltKarti(baslik: "Bu akşam \(cift) çift seni bekliyor.",
                             aciklama: "Eş ve zıt anlamlarını yürürken hatırla. \(sure).", dugme: .yuruyus)
    }
    if evSayisi == 0 {
        if tekrarda > 0 {
            return yarin > 0
                ? KasabaAltKarti(baslik: "Yarın akşam \(yarin) çift seni bekliyor.",
                                 aciklama: "Eş ve zıt anlamlarını yürürken hatırlayacaksın.", dugme: .okumayaGit)
                : KasabaAltKarti(baslik: "Bu akşam sorulacak çift yok.",
                                 aciklama: "\(tekrarda) eş ve zıt çift tekrarda; sırası gelince akşam sorulur.",
                                 dugme: .okumayaGit)
        }
        if !cizilebilir {
            return KasabaAltKarti(baslik: "Kasaban seni bekliyor.",
                                  aciklama: "Yoldan bir metin okuyup “Okudum” dersen eş ve zıtları yarın akşam burada sorulur. "
                                      + "Evler için Ayarlar’dan bağlantıyı kur.",
                                  dugme: .okumayaGit)
        }
        return KasabaAltKarti(baslik: "Kasaban seni bekliyor.",
                              aciklama: "Bir metinde bir kelimeye tıkladığında ilk ev buraya yerleşir.",
                              dugme: .okumayaGit)
    }
    if sonuk > 0 {
        return KasabaAltKarti(baslik: "Bu akşam \(sonuk) evin ışığı söndü.",
                              aciklama: "Kısa bir yürüyüşle yakarsın. \(yuruyusSuresiMetni(sonuk)).",
                              dugme: .yuruyus)
    }
    return KasabaAltKarti(baslik: "Bu akşam bütün ışıklar yanıyor.",
                          aciklama: "Cadde boyunca yürümek için kaydır.", dugme: nil)
}

/// Üstteki sayı çipleri: sol sıra, liman, sağ sıra; köşe başı ve pazar yalnız doluyken (ortada).
public func kasabaCipleri(_ s: KasabaSayilari) -> [String] {
    var c = ["a/an sırası · \(s.sayilabilir) ev", "limanda \(s.tekne) tekne · fiiller",
             "some sırası · \(s.sayilamaz) vitrin"]
    if s.kose > 0 { c.append("köşe başında \(s.kose) bina") }
    if s.tezgah > 0 { c.append("pazarda \(s.tezgah) tezgâh") }
    return c
}

/// VoiceOver etiketi.
public func ogeErisimMetni(_ o: KasabaOgesi) -> String {
    let yer = switch o.tur {
    case .ev: "a/an sırasında ev"
    case .vitrin: "some sırasında vitrin"
    case .kose: "köşe başında bina"
    case .tekne:
        "limanda" + (o.iskele.map { " \($0) iskelesinde" } ?? "") + (o.morYelken ? " mor yelkenli" : "") + " tekne"
    case .tezgah: "pazarda tezgâh"
    }
    return "\(o.kelime.lemma), \(yer), \(o.kelime.sonuk ? "ışığı sönük" : "ışığı yanıyor")"
}
