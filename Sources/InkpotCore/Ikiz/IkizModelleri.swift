import Foundation

// Uygulamayla gelen hazır metinlerin (Yol, hazır kitaplık) ve eş/zıt çiftlerin modelleri. Alan adları veri dosyalarınınkidir.

public let seviyeler = ["A1", "A2", "B1", "B2", "C1"]

/// Çiftin yanı: `a` ile `b` birbirinin zıddı, aynı yandakiler eş anlamlıdır.
public enum CiftYani: String, Codable, Sendable {
    case a, b

    public var karsi: CiftYani { self == .a ? .b : .a }
}

private extension KeyedDecodingContainer {
    /// Veride `1` olarak yazılan, yoksa kapalı olan işaret.
    func isaret(_ k: Key) throws -> Bool { try decodeIfPresent(Int.self, forKey: k) == 1 }
}

/// Yolun bir metni (`yol.json`), okuma sırasıyla.
public struct YolSatiri: Identifiable, Equatable, Sendable {
    public let id: String
    public let no: Int
    public let lvl: String
    public let t: String
    /// Türkçe başlık.
    public let tt: String
    /// Türkçe özet.
    public let s: String
    public let au: String
    public let y: String
    public let w: Int
    public let src: String
    /// Çiftlerinden örnekler: "big/small".
    public let k: [String]
    public let eski: Bool
    /// Bu uygulama için yazıldı.
    public let kendi: Bool

    public init(id: String, no: Int, lvl: String, t: String, tt: String = "", s: String = "", au: String = "", y: String = "",
                w: Int = 0, src: String = "", k: [String] = [], eski: Bool = false, kendi: Bool = false) {
        self.id = id; self.no = no; self.lvl = lvl; self.t = t; self.tt = tt; self.s = s; self.au = au; self.y = y
        self.w = w; self.src = src; self.k = k; self.eski = eski; self.kendi = kendi
    }
}

extension YolSatiri: Decodable {
    private enum CodingKeys: String, CodingKey { case id, no, lvl, t, tt, s, au, y, w, src, k, eski = "old", kendi = "own" }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func metin(_ k: CodingKeys) throws -> String { try c.decodeIfPresent(String.self, forKey: k) ?? "" }
        self.init(id: try c.decode(String.self, forKey: .id), no: try c.decode(Int.self, forKey: .no), lvl: try c.decode(String.self, forKey: .lvl),
                  t: try c.decode(String.self, forKey: .t), tt: try metin(.tt), s: try metin(.s), au: try metin(.au), y: try metin(.y),
                  w: try c.decode(Int.self, forKey: .w), src: try metin(.src), k: try c.decodeIfPresent([String].self, forKey: .k) ?? [],
                  eski: try c.isaret(.eski), kendi: try c.isaret(.kendi))
    }
}

/// Hazır kitaplığın bir metni (`kutuphane.json`).
public struct HazirSatir: Identifiable, Equatable, Sendable {
    public let id: String
    public let lvl: String
    public let t: String
    public let au: String
    public let w: Int
    public let src: String
    /// Metnin kaydının durduğu dosya, uzantısız (`k01`).
    public let f: String?
    public let k: [String]
    public let eski: Bool

    public init(id: String, lvl: String, t: String, au: String = "", w: Int = 0, src: String = "", f: String? = nil, k: [String] = [],
                eski: Bool = false) {
        self.id = id; self.lvl = lvl; self.t = t; self.au = au; self.w = w; self.src = src; self.f = f; self.k = k; self.eski = eski
    }
}

extension HazirSatir: Decodable {
    private enum CodingKeys: String, CodingKey { case id, lvl, t, au, w, src, f, k, eski = "old" }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try c.decode(String.self, forKey: .id), lvl: try c.decode(String.self, forKey: .lvl), t: try c.decode(String.self, forKey: .t),
                  au: try c.decodeIfPresent(String.self, forKey: .au) ?? "", w: try c.decode(Int.self, forKey: .w),
                  src: try c.decodeIfPresent(String.self, forKey: .src) ?? "", f: try c.decodeIfPresent(String.self, forKey: .f),
                  k: try c.decodeIfPresent([String].self, forKey: .k) ?? [], eski: try c.isaret(.eski))
    }
}

/// Bir metindeki çift: `a` ve `b` metinde geçen sözler, `ta` ve `tb` Türkçeleri. Zıddı olmayan grupta `b` boştur.
public struct MetinGrubu: Equatable, Sendable {
    public var a: [String]
    public var b: [String]
    public var ta: String
    public var tb: String
    /// Kısa Türkçe kullanım notu.
    public var n: String?
    /// Metinde geçmeyen ama "ayrıca" gösterilen sözler.
    public var xa: [String]
    public var xb: [String]

    public init(a: [String], b: [String], ta: String, tb: String, n: String? = nil, xa: [String] = [], xb: [String] = []) {
        self.a = a; self.b = b; self.ta = ta; self.tb = tb; self.n = n; self.xa = xa; self.xb = xb
    }

    public init(_ g: CiftGrubu) { self.init(a: g.a, b: g.b, ta: g.ta, tb: g.tb, n: g.n) }

    public func sozler(_ yan: CiftYani) -> [String] { yan == .a ? a : b }
    public func turkce(_ yan: CiftYani) -> String { yan == .a ? ta : tb }
}

extension MetinGrubu: Decodable {
    private enum CodingKeys: String, CodingKey { case a, b, ta, tb, n, xa, xb }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(a: try c.decode([String].self, forKey: .a), b: try c.decodeIfPresent([String].self, forKey: .b) ?? [],
                  ta: try c.decode(String.self, forKey: .ta), tb: try c.decodeIfPresent(String.self, forKey: .tb) ?? "",
                  n: try c.decodeIfPresent(String.self, forKey: .n), xa: try c.decodeIfPresent([String].self, forKey: .xa) ?? [],
                  xb: try c.decodeIfPresent([String].self, forKey: .xb) ?? [])
    }
}

/// Ortak listenin çifti (`kelimeler.json`): bütün metinlerdeki sözler birleşik. `k` kimliğidir ve değişmez.
public struct CiftGrubu: Identifiable, Equatable, Sendable {
    public let k: String
    public let a: [String]
    public let b: [String]
    public let ta: String
    public let tb: String
    public let lvl: String
    /// Çiftin geçtiği metinlerin `ikizId`'leri.
    public let m: [String]
    public let n: String?

    public var id: String { k }

    public init(k: String, a: [String], b: [String], ta: String, tb: String, lvl: String, m: [String] = [], n: String? = nil) {
        self.k = k; self.a = a; self.b = b; self.ta = ta; self.tb = tb; self.lvl = lvl; self.m = m; self.n = n
    }

    public func sozler(_ yan: CiftYani) -> [String] { yan == .a ? a : b }
    public func turkce(_ yan: CiftYani) -> String { yan == .a ? ta : tb }
}

extension CiftGrubu: Codable {
    private enum CodingKeys: String, CodingKey { case k, a, b, ta, tb, lvl, m, n }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(k: try c.decode(String.self, forKey: .k), a: try c.decode([String].self, forKey: .a), b: try c.decode([String].self, forKey: .b),
                  ta: try c.decode(String.self, forKey: .ta), tb: try c.decode(String.self, forKey: .tb), lvl: try c.decode(String.self, forKey: .lvl),
                  m: try c.decodeIfPresent([String].self, forKey: .m) ?? [], n: try c.decodeIfPresent(String.self, forKey: .n))
    }

    /// Çift defterinde saklanan biçim: metin listesi yazılmaz.
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(k, forKey: .k)
        try c.encode(a, forKey: .a)
        try c.encode(b, forKey: .b)
        try c.encode(ta, forKey: .ta)
        try c.encode(tb, forKey: .tb)
        try c.encode(lvl, forKey: .lvl)
        try c.encodeIfPresent(n, forKey: .n)
    }
}

/// Metnin tek sözcük notu. Veride iki öğeli dizidir.
public struct SozNotu: Equatable, Sendable {
    public let soz: String
    public let turkce: String

    public init(soz: String, turkce: String) { self.soz = soz; self.turkce = turkce }
}

extension SozNotu: Decodable {
    public init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        self.init(soz: try c.decode(String.self), turkce: try c.decode(String.self))
    }
}

/// Metnin sorusu. Veride `[soru, [seçenekler], açıklama]` dizisidir; **ilk seçenek doğrudur** (`Alistirma` karıştırır).
public struct HazirSoru: Equatable, Sendable {
    public let soru: String
    public let secenekler: [String]
    public let aciklama: String

    public init(soru: String, secenekler: [String], aciklama: String) {
        self.soru = soru; self.secenekler = secenekler; self.aciklama = aciklama
    }
}

extension HazirSoru: Decodable {
    public init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        self.init(soru: try c.decode(String.self), secenekler: try c.decode([String].self), aciklama: try c.decode(String.self))
        guard !secenekler.isEmpty else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "seçenek yok") }
    }
}

/// Hazır metnin bütün kaydı (`a1.json` … `c1.json`, `k01.json` …).
public struct HazirKayit: Identifiable, Equatable, Sendable {
    public let id: String
    public let t: String
    /// Türkçe başlık; yalnız yol metinlerinde.
    public let tt: String?
    public let au: String
    public let y: String
    public let w: Int
    public let src: String
    public let url: String
    public let lic: String
    public let lvl: String
    /// Türkçe özet; yalnız yol metinlerinde.
    public let s: String?
    /// İşaretli paragraflar: `{cold|0b}` (0. çiftin b yanı), `{hat|v3}` (3. not).
    public let p: [String]
    public let g: [MetinGrubu]
    public let v: [SozNotu]
    public let q: [HazirSoru]
    public let no: Int?
    public let eski: Bool
    public let kendi: Bool
    public let duzeltildi: Bool
    public let bolum: Bool
    public let yenilendi: Bool

    public init(id: String, t: String, tt: String? = nil, au: String = "", y: String = "", w: Int = 0, src: String = "", url: String = "",
                lic: String = "", lvl: String, s: String? = nil, p: [String], g: [MetinGrubu] = [], v: [SozNotu] = [], q: [HazirSoru] = [],
                no: Int? = nil, eski: Bool = false, kendi: Bool = false, duzeltildi: Bool = false, bolum: Bool = false, yenilendi: Bool = false) {
        self.id = id; self.t = t; self.tt = tt; self.au = au; self.y = y; self.w = w; self.src = src; self.url = url; self.lic = lic
        self.lvl = lvl; self.s = s; self.p = p; self.g = g; self.v = v; self.q = q; self.no = no
        self.eski = eski; self.kendi = kendi; self.duzeltildi = duzeltildi; self.bolum = bolum; self.yenilendi = yenilendi
    }

    /// Metnin sonundaki kaynak satırı.
    public var kunye: KaynakKunyesi {
        func dolu(_ s: String) -> String? { s.isEmpty ? nil : s }
        if kendi {
            return KaynakKunyesi(yazar: dolu(au), yil: nil, kaynak: nil, lisans: nil, adres: nil, notlar: ["bu uygulama için yazıldı"],
                                 metin: "Bu metin bu uygulama için yazıldı.")
        }
        let notlar = [eski ? "eski metin" : nil, yenilendi ? "yazımı bugünküne çevrildi" : nil, bolum ? "uzun bir metinden bölüm" : nil,
                      duzeltildi ? "kaynaktaki yazım hatası düzeltildi" : nil].compactMap(\.self)
        let yazan = [dolu(au), dolu(y)].compactMap(\.self).joined(separator: ", ")
        return KaynakKunyesi(yazar: dolu(au), yil: dolu(y), kaynak: dolu(src), lisans: dolu(lic),
                             adres: url.hasPrefix("https://") ? URL(string: url) : nil, notlar: notlar,
                             metin: ([dolu(yazan), dolu(src), dolu(lic)].compactMap(\.self) + notlar).joined(separator: " · "))
    }

    /// Panoya giden metin: başlık, atıf ve işaretsiz gövde.
    public var panoMetni: String {
        let k = kunye
        let atif = kendi ? "" : [k.yazar, k.kaynak, k.lisans].compactMap(\.self).joined(separator: " · ")
        return ([atif.isEmpty ? t : "\(t)\n\(atif)"] + duzGovde(self)).joined(separator: "\n\n")
    }
}

extension HazirKayit: Decodable {
    private enum CodingKeys: String, CodingKey {
        case id, t, tt, au, y, w, src, url, lic, lvl, s, p, g, v, q, no
        case eski = "old", kendi = "own", duzeltildi = "dz", bolum = "ex", yenilendi = "yz"
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func metin(_ k: CodingKeys) throws -> String { try c.decodeIfPresent(String.self, forKey: k) ?? "" }
        self.init(id: try c.decode(String.self, forKey: .id), t: try c.decode(String.self, forKey: .t), tt: try c.decodeIfPresent(String.self, forKey: .tt),
                  au: try metin(.au), y: try metin(.y), w: try c.decode(Int.self, forKey: .w), src: try metin(.src), url: try metin(.url),
                  lic: try metin(.lic), lvl: try c.decode(String.self, forKey: .lvl), s: try c.decodeIfPresent(String.self, forKey: .s),
                  p: try c.decode([String].self, forKey: .p), g: try c.decodeIfPresent([MetinGrubu].self, forKey: .g) ?? [],
                  v: try c.decodeIfPresent([SozNotu].self, forKey: .v) ?? [], q: try c.decodeIfPresent([HazirSoru].self, forKey: .q) ?? [],
                  no: try c.decodeIfPresent(Int.self, forKey: .no), eski: try c.isaret(.eski), kendi: try c.isaret(.kendi),
                  duzeltildi: try c.isaret(.duzeltildi), bolum: try c.isaret(.bolum), yenilendi: try c.isaret(.yenilendi))
    }
}

/// Metnin kaynağı; `metin` hazır tek satırdır. `adres` yalnız https bağlantısıdır.
public struct KaynakKunyesi: Equatable, Sendable {
    public let yazar: String?
    public let yil: String?
    public let kaynak: String?
    public let lisans: String?
    public let adres: URL?
    /// "eski metin" gibi küçük açıklamalar.
    public let notlar: [String]
    public let metin: String
}

/// Başka sitedeki bir metnin bağlantısı (`baglantilar.json`).
public struct DisBaglanti: Identifiable, Equatable, Sendable {
    public let t: String
    public let lvl: String
    public let src: String
    public let url: String
    public let enIyi: Bool
    public let k: [String]

    public var id: String { url }

    public init(t: String, lvl: String, src: String, url: String, enIyi: Bool = false, k: [String] = []) {
        self.t = t; self.lvl = lvl; self.src = src; self.url = url; self.enIyi = enIyi; self.k = k
    }
}

extension DisBaglanti: Decodable {
    private enum CodingKeys: String, CodingKey { case t, lvl, src, url, enIyi = "best", k }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(t: try c.decode(String.self, forKey: .t), lvl: try c.decode(String.self, forKey: .lvl), src: try c.decode(String.self, forKey: .src),
                  url: try c.decode(String.self, forKey: .url), enIyi: try c.isaret(.enIyi), k: try c.decodeIfPresent([String].self, forKey: .k) ?? [])
    }
}

/// Metinlerin sıklık bantları (`bantlar.json`). Satır: `[işlev, girmeyen, listesiz, bant…]`; sondaki boş bantlar yazılmaz.
public struct BantTablosu: Equatable, Sendable, Decodable {
    /// Bantların üst sıraları, artan.
    public let sinirlar: [Int]
    public let metinler: [String: [Int]]

    public init(sinirlar: [Int], metinler: [String: [Int]]) { self.sinirlar = sinirlar; self.metinler = metinler }
}

/// Hazır verinin sayıları (`sayi.json`).
public struct IkizSayilari: Equatable, Sendable {
    /// Düzey → yoldaki metin sayısı.
    public let yol: [String: Int]
    /// Yolun sözcük sayısı.
    public let yolk: Int
    public let kut: Int
    public let kutk: Int
    public let kel: Int
    public let link: Int
    /// Yalnız örnek metinler var (açık depodan derlenen kopya).
    public let ornek: Bool

    public init(yol: [String: Int], yolk: Int, kut: Int, kutk: Int, kel: Int, link: Int, ornek: Bool = false) {
        self.yol = yol; self.yolk = yolk; self.kut = kut; self.kutk = kutk; self.kel = kel; self.link = link; self.ornek = ornek
    }
}

extension IkizSayilari: Decodable {
    private enum CodingKeys: String, CodingKey { case yol, yolk, kut, kutk, kel, link, ornek }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(yol: try c.decode([String: Int].self, forKey: .yol), yolk: try c.decode(Int.self, forKey: .yolk), kut: try c.decode(Int.self, forKey: .kut),
                  kutk: try c.decode(Int.self, forKey: .kutk), kel: try c.decode(Int.self, forKey: .kel), link: try c.decode(Int.self, forKey: .link),
                  ornek: try c.isaret(.ornek))
    }
}
