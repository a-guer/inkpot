import Foundation

// MARK: Arama

/// Aramada büyük/küçük harf, Türkçe `ı`/`i` ve aksan farkı yoktur ("sıcak" = "SICAK", "cafe" = "café").
public func aramaBicimi(_ s: String) -> String {
    let kucuk = s.lowercased()
    var sonuc = String.UnicodeScalarView()
    for c in kucuk.utf8.allSatisfy({ $0 < 128 }) ? kucuk.unicodeScalars : kucuk.decomposedStringWithCanonicalMapping.unicodeScalars {
        switch c.properties.generalCategory {
        case .nonspacingMark, .spacingMark, .enclosingMark: continue
        default: sonuc.append(c == "ı" ? "i" : c == "’" ? "'" : c)
        }
    }
    return String(sonuc)
}

/// Aranan metinler, aranacak biçimde. Sorgunun bütün parçaları metinde geçmelidir.
struct AramaSorgusu {
    private let parcalar: [String]

    init(_ sorgu: String) { parcalar = aramaBicimi(sorgu).split(whereSeparator: \.isWhitespace).map(String.init) }

    var bos: Bool { parcalar.isEmpty }
    /// Tek boşluklu, kırpılmış hâl.
    var metin: String { parcalar.joined(separator: " ") }

    func uyar(_ aranan: String) -> Bool { parcalar.allSatisfy { aranan.contains($0) } }
}

// MARK: Hazır kitaplık

/// Eski metin (`old`): bazı sözcükleri bugün az kullanılır.
public enum HazirDonem: CaseIterable, Sendable {
    case hepsi, yeni, eski

    public var ad: String {
        switch self {
        case .hepsi: "Hepsi"
        case .yeni: "Yalnız yeni"
        case .eski: "Yalnız eski"
        }
    }
}

public enum HazirSira: CaseIterable, Sendable {
    case uygun, kisa, ad

    public var ad: String {
        switch self {
        case .uygun: "Sana uygun"
        case .kisa: "Kısadan uzuna"
        case .ad: "A’dan Z’ye"
        }
    }
}

public struct HazirSuzgec: Equatable, Sendable {
    public var sorgu: String
    public var seviye: String?
    /// `KaynakSecenegi.deger`.
    public var kaynak: String?
    public var donem: HazirDonem
    public var sira: HazirSira

    public init(sorgu: String = "", seviye: String? = nil, kaynak: String? = nil, donem: HazirDonem = .hepsi, sira: HazirSira = .uygun) {
        self.sorgu = sorgu; self.seviye = seviye; self.kaynak = kaynak; self.donem = donem; self.sira = sira
    }
}

public struct KaynakSecenegi: Identifiable, Equatable, Sendable {
    public let deger: String
    public let ad: String
    public let sayi: Int

    public var id: String { deger }
}

/// Uygunluğun sırası: %85–97 aralığının içi 0, dışında aralığa uzaklık (kolay taraf biraz yeğlenir); bilinmiyorsa en sonda.
func uygunlukUzakligi(_ yuzde: Int?) -> Double {
    guard let yuzde else { return .infinity }
    if yuzde > 97 { return Double(yuzde - 97) }
    return yuzde < 85 ? Double(85 - yuzde) * 1.5 : 0
}

/// Hazır kitaplığın listesi (kolaydan zora) ve aranan metinleri.
public final class HazirDizin: Sendable {
    /// Bundan az metni olan kaynaklar "Öbür kaynaklar"da toplanır.
    private static let buyukKaynak = 12
    private static let oburKaynaklar = "*"

    public let liste: [HazirSatir]
    public let kaynaklar: [KaynakSecenegi]
    private let siralar: [String: Int]
    private let arama: [String]
    /// Başlık, A'dan Z'ye sıralama için: noktalama ve boşluk sayılmaz.
    private let adlar: [String]
    private let obur: Set<String>

    public init(_ liste: [HazirSatir]) {
        self.liste = liste
        siralar = Dictionary(liste.enumerated().map { ($0.element.id, $0.offset) }, uniquingKeysWith: { ilk, _ in ilk })
        arama = liste.map { aramaBicimi(([$0.t, $0.au, $0.src] + $0.k).joined(separator: " ")) }
        adlar = liste.map { aramaBicimi($0.t).filter { !$0.isPunctuation && !$0.isWhitespace } }
        let sayilar = Dictionary(grouping: liste, by: \.src).mapValues(\.count)
            .sorted { $0.value != $1.value ? $0.value > $1.value : aramaBicimi($0.key) < aramaBicimi($1.key) }
        var secenekler = sayilar.filter { $0.value >= Self.buyukKaynak }.map { KaynakSecenegi(deger: $0.key, ad: $0.key, sayi: $0.value) }
        let kuyruk = sayilar.filter { $0.value < Self.buyukKaynak }
        if !kuyruk.isEmpty {
            secenekler.append(KaynakSecenegi(deger: Self.oburKaynaklar, ad: "Öbür kaynaklar", sayi: kuyruk.reduce(0) { $0 + $1.value }))
        }
        kaynaklar = secenekler
        obur = Set(kuyruk.map(\.key))
    }

    public func satir(_ id: String) -> HazirSatir? { siralar[id].map { liste[$0] } }

    /// Görünen liste. `yuzde`: kimlik → anlama yüzdesi; bilinmiyorsa nil verilir ve "sana uygun" listenin sırasına düşer.
    public func suz(_ f: HazirSuzgec, yuzde: [String: Int]?) -> [HazirSatir] {
        let sorgu = AramaSorgusu(f.sorgu)
        let kalan = liste.indices.filter { i in
            let r = liste[i]
            if let seviye = f.seviye, r.lvl != seviye { return false }
            if let kaynak = f.kaynak, kaynak == Self.oburKaynaklar ? !obur.contains(r.src) : r.src != kaynak { return false }
            if f.donem != .hepsi, r.eski != (f.donem == .eski) { return false }
            return sorgu.uyar(arama[i])
        }
        /// Eşitlikte listenin sırası kalır.
        func sirala<A: Comparable>(_ anahtar: (Int) -> A) -> [HazirSatir] {
            kalan.map { (anahtar($0), $0) }.sorted { $0 < $1 }.map { liste[$0.1] }
        }
        switch f.sira {
        case .ad:
            return kalan.sorted {
                let s = adlar[$0].compare(adlar[$1], options: .numeric)
                return s == .orderedSame ? $0 < $1 : s == .orderedAscending
            }.map { liste[$0] }
        case .kisa: return sirala { liste[$0].w }
        case .uygun:
            guard let yuzde else { return kalan.map { liste[$0] } }
            return sirala { uygunlukUzakligi(yuzde[liste[$0].id]) }
        }
    }

    /// Rafta önerilenler: `atla`'da (okunmuş, açılmış) olmayan, çok kısa olmayan metinlerden yüzdesi 92'ye en yakın olanlar;
    /// kaynak kaynak sırayla, raf tek kitaptan dolmasın. Yüzde bilinmiyorsa kolaydan zora.
    public func onerilen(yuzde: [String: Int]?, atla: Set<String>, enFazla: Int = 8) -> [HazirSatir] {
        var adaylar = liste.enumerated().filter { !atla.contains($0.element.id) && $0.element.w >= 40 }
        if let yuzde {
            adaylar = adaylar.compactMap { aday in
                yuzde[aday.element.id].flatMap { uygunlukUzakligi($0) == 0 ? (abs($0 - 92), aday) : nil }
            }.sorted { ($0.0, $0.1.offset) < ($1.0, $1.1.offset) }.map(\.1)
        }
        var sira: [String] = [], kaynaklar: [String: [HazirSatir]] = [:]
        for r in adaylar.map(\.element) {
            if kaynaklar[r.src] == nil { sira.append(r.src) }
            kaynaklar[r.src, default: []].append(r)
        }
        var sonuc: [HazirSatir] = [], tur = 0
        while sonuc.count < enFazla {
            let eklenen = sira.compactMap { kaynaklar[$0].flatMap { $0.indices.contains(tur) ? $0[tur] : nil } }
            if eklenen.isEmpty { break }
            sonuc += eklenen
            tur += 1
        }
        return Array(sonuc.prefix(enFazla))
    }
}

/// Kapağın deseni (0…3) ve iki rengi (0…5): kimlikten, hep aynı.
public struct KapakDeseni: Equatable, Sendable {
    public let desen: Int
    public let renk: Int
    public let oteki: Int
}

public func kapakDeseni(_ id: String) -> KapakDeseni {
    let n = Int(id.unicodeScalars.reduce(7 as UInt32) { $0 &* 31 &+ $1.value }), renk = n % 6
    return KapakDeseni(desen: (n >> 5) % 4, renk: renk, oteki: (renk + 1 + (n >> 9) % 5) % 6)
}

/// Metnin örnek çifti: `hot/cold` → iki yan; zıddı olmayanda `b` nil, `kapot~stuk` → "kapot, stuk".
public func ciftYanlari(_ k: String) -> (a: String, b: String?) {
    guard let i = k.firstIndex(of: "/") else { return (k.replacingOccurrences(of: "~", with: ", "), nil) }
    return (String(k[..<i]), String(k[k.index(after: i)...]))
}

/// Bağlantı satırları: arama ve seviye; listenin sırası kalır.
public func baglantiListesi(_ l: [DisBaglanti], sorgu: String, seviye: String?) -> [DisBaglanti] {
    let sorgu = AramaSorgusu(sorgu)
    return l.filter {
        (seviye == nil || $0.lvl == seviye) && (sorgu.bos || sorgu.uyar(aramaBicimi(([$0.t, $0.src] + $0.k).joined(separator: " "))))
    }
}

// MARK: Çiftler

public struct CiftSuzgeci: Equatable, Sendable {
    public var sorgu: String
    public var seviye: String?
    /// Yalnız tekrarda olanlar.
    public var tekrarda: Bool

    public init(sorgu: String = "", seviye: String? = nil, tekrarda: Bool = false) {
        self.sorgu = sorgu; self.seviye = seviye; self.tekrarda = tekrarda
    }
}

public final class CiftArama: Sendable {
    private let kayitlar: [(grup: CiftGrubu, sozler: [String], metin: String)]

    public init(_ g: [CiftGrubu]) {
        kayitlar = g.map { g in
            let turkceler = [g.ta, g.tb].flatMap { $0.split { ",;(".contains($0) }.map(String.init) }
            let sozler = (g.a + g.b + turkceler).map { aramaBicimi($0.trimmingCharacters(in: .whitespacesAndNewlines)) }.filter { !$0.isEmpty }
            return (g, sozler, (sozler + [aramaBicimi(g.ta), aramaBicimi(g.tb)]).joined(separator: " "))
        }
    }

    /// Sorgunun kendisi olan söz önce, onunla başlayan sonra, içinde geçen en sonda; eşitlikte listenin sırası (kolaydan zora).
    public func suz(_ f: CiftSuzgeci, tekrarda: (CiftGrubu) -> Bool) -> [CiftGrubu] {
        let sorgu = AramaSorgusu(f.sorgu), aranan = sorgu.metin
        let kalan = kayitlar.filter { k in
            (f.seviye == nil || k.grup.lvl == f.seviye) && sorgu.uyar(k.metin) && (!f.tekrarda || tekrarda(k.grup))
        }
        if sorgu.bos { return kalan.map(\.grup) }
        let siralar = kalan.map { k in k.sozler.contains(aranan) ? 0 : k.sozler.contains { $0.hasPrefix(aranan) } ? 1 : 2 }
        return (0...2).flatMap { s in kalan.indices.filter { siralar[$0] == s }.map { kalan[$0].grup } }
    }
}
