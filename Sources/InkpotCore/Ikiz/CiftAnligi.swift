import Foundation

/// Sözcüğün bir grubu ve oradaki yanı.
public struct YanliGrup: Equatable, Sendable {
    public let grup: CiftGrubu
    public let yan: CiftYani

    public init(grup: CiftGrubu, yan: CiftYani) { self.grup = grup; self.yan = yan }
}

/// Ortak listede karşılığı olmayan grubun kimliği: iki yanın ilk sözleri.
func turetilenKimlik(_ a: [String], _ b: [String]) -> String { "\((a.first ?? "").lowercased())|\((b.first ?? "").lowercased())" }

/// Ortak çift listesinin (`kelimeler.json`) ve sözlüğün değişmez dizini.
public final class CiftDizini: Sendable {
    static let bos = CiftDizini(gruplar: [], sozluk: nil)

    /// `k` → grup.
    let gruplar: [String: CiftGrubu]
    /// Küçük harfli söz → grupları, liste sırasıyla.
    private let sozcukler: [String: [YanliGrup]]
    private let sozluk: IsaretSozlugu?

    public init(gruplar: [CiftGrubu], sozluk: IsaretSozlugu?) {
        self.gruplar = Dictionary(gruplar.map { ($0.k, $0) }, uniquingKeysWith: { _, son in son })
        var sozcukler: [String: [YanliGrup]] = [:]
        for g in gruplar {
            for yan in [CiftYani.a, .b] { for w in g.sozler(yan) { sozcukler[w.lowercased(), default: []].append(YanliGrup(grup: g, yan: yan)) } }
        }
        self.sozcukler = sozcukler
        self.sozluk = sozluk
    }

    /// Sözcüğün geçtiği gruplar; çekimli biçim (`colder`) de olur. Çiftler listesinde yoksa otomatik işaretleyicinin sözlüğündeki grup.
    public func bul(_ sozcuk: String) -> [YanliGrup] {
        let s = ciftSozu(sozcuk), sozlukte = sozluk?.dizin[s] ?? []
        var gorulen = Set<String>()
        let listede = ([s] + sozlukte.map(\.soz)).flatMap { sozcukler[$0] ?? [] }.filter { gorulen.insert($0.grup.k).inserted }
        if !listede.isEmpty { return listede }
        guard let sozluk else { return [] }
        return sozlukte.compactMap { x in
            let g = sozluk.gruplar[x.grup], k = turetilenKimlik(g.a, g.b)
            guard gorulen.insert(k).inserted else { return nil }
            return YanliGrup(grup: CiftGrubu(k: k, a: g.a, b: g.b, ta: g.ta, tb: g.tb, lvl: g.duzey), yan: x.yan)
        }
    }

    /// Metindeki grubun ortak listedeki karşılığı: aynı kimlik; yoksa iki yanı da (ya da iki eş anlamlısı) aynı grupta olan.
    /// `yan`: metindeki `a` yanının ortak gruptaki yeri.
    public func ortakGrup(_ g: MetinGrubu) -> YanliGrup? {
        if let ayni = gruplar[turetilenKimlik(g.a, g.b)] { return YanliGrup(grup: ayni, yan: .a) }
        let zit = !g.b.isEmpty
        guard let x = g.a.first, let y = zit ? g.b.first : g.a.dropFirst().first else { return nil }
        let karsilar = sozcukler[y.lowercased()] ?? []
        return sozcukler[x.lowercased()]?.first { p in
            p.grup.b.isEmpty != zit && karsilar.contains { $0.grup.k == p.grup.k && ($0.yan != p.yan) == zit }
        }
    }

    /// Grubun defterdeki kimliği.
    public func kimlik(_ g: MetinGrubu) -> String { ortakGrup(g)?.grup.k ?? turetilenKimlik(g.a, g.b) }

    /// Ortak listede olmayan grubun kayıtla saklanan içeriği; olanınki nil.
    func saklanan(_ g: MetinGrubu, lvl: String?) -> CiftGrubu? {
        guard ortakGrup(g) == nil else { return nil }
        let duzey = lvl ?? g.a.first.flatMap { sozluk?.dizin[$0.lowercased()]?.first }.flatMap { sozluk?.gruplar[$0.grup].duzey } ?? ""
        return CiftGrubu(k: turetilenKimlik(g.a, g.b), a: g.a, b: g.b, ta: g.ta, tb: g.tb, lvl: duzey, n: g.n)
    }
}

public struct TekrarOzeti: Equatable, Sendable {
    /// Zamanlaması olan çift sayısı.
    public let tekrarda: Int
    /// Yarın akşam sorulacak çift sayısı.
    public let yarin: Int

    public init(tekrarda: Int, yarin: Int) { self.tekrarda = tekrarda; self.yarin = yarin }
}

/// Kasabanın özeti bütün kayıtları gezer ama kasaba her kaydırma karesinde sorar: aynı sürüm ve günde (04:00'ten 04:00'e) bir
/// kez hesaplanır.
public struct TekrarOzetiOnbellegi: Sendable {
    private var surum: Int?
    private var gun: Range<Date>?
    private var ozet = TekrarOzeti(tekrarda: 0, yarin: 0)

    public init() {}

    public mutating func ozet(_ a: CiftAnligi, surum: Int, simdi: Date, takvim: Calendar) -> TekrarOzeti {
        if surum == self.surum, gun?.contains(simdi) == true { return ozet }
        let bas = min(Zamanlayici.gunBaslangici(simdi, takvim: takvim), simdi)
        gun = bas..<max(Zamanlayici.sonrakiGunBaslangici(simdi, takvim: takvim), simdi)
        self.surum = surum
        ozet = a.tekrarOzeti(simdi: simdi, takvim: takvim)
        return ozet
    }
}

/// Çift defterinin değişmez anlık görüntüsü: görünümler beklemeden buradan okur. Her yazıştan sonra yenisi gelir (`CiftDefteri`).
public struct CiftAnligi: Sendable {
    public static let bos = CiftAnligi(dizin: .bos, okunanlar: [:], kayitlar: [:])

    public let dizin: CiftDizini
    /// Okunan hazır metinlerin `ikizId`'leri ve okunma anları.
    public internal(set) var okunanlar: [String: Date]
    /// Grup kimliği → zamanlaması.
    var kayitlar: [String: CiftKaydi]

    public func okunduMu(_ ikizId: String) -> Bool { okunanlar[ikizId] != nil }

    public func tekrardaMi(_ g: CiftGrubu) -> Bool { kayitlar[g.k] != nil }

    /// Bu gruplardan tekrarda olmayanlar, yinelenmeden.
    public func tekrardaOlmayanlar(_ g: [MetinGrubu]) -> [MetinGrubu] {
        var gorulen = Set<String>()
        return g.filter {
            let k = dizin.kimlik($0)
            return kayitlar[k] == nil && gorulen.insert(k).inserted
        }
    }

    /// Bu akşam yakılmamış çiftler, en çok `sinir` − bugün yakılan. Önce bu akşam sorulup hatırlanmayanlar, sonra sırası
    /// gelenlerden hatırlama olasılığı en düşük olanlar; seçim akşam boyunca değişmez.
    public func sirasiGelenler(simdi: Date, takvim: Calendar, sinir: Int = OgrenmeDefteri.aksamSiniri) -> [CiftGrubu] {
        let bugun = Zamanlayici.gun(simdi, takvim: takvim)
        var adaylar: [(grup: CiftGrubu, sira: Double)] = []
        var yanan = 0
        for kayit in kayitlar.values {
            if kayit.yandi == bugun { yanan += 1; continue }
            guard let grup = dizin.gruplar[kayit.kimlik] ?? kayit.cift, !grup.a.isEmpty else { continue }
            let soruldu = kayit.gecmis.contains { $0.kaynak == .yuruyus && Zamanlayici.gun($0.tarih, takvim: takvim) == bugun }
            if !soruldu, !Zamanlayici.siradaMi(kayit.fsrs, simdi: simdi, takvim: takvim)
                || kayit.gecmis.bugunNotlandi(simdi: simdi, takvim: takvim) { continue }
            adaylar.append((grup, soruldu ? -1 : Zamanlayici.hatirlama(kayit.fsrs, simdi: simdi, takvim: takvim)))
        }
        adaylar.sort { $0.sira != $1.sira ? $0.sira < $1.sira : utf16Once($0.grup.k, $1.grup.k) }
        return adaylar.prefix(max(sinir - yanan, 0)).map(\.grup)
    }

    /// Kasabanın kartı için.
    public func tekrarOzeti(simdi: Date, takvim: Calendar) -> TekrarOzeti {
        let yarin = takvim.date(byAdding: .day, value: 1, to: simdi) ?? simdi
        return TekrarOzeti(tekrarda: kayitlar.count, yarin: sirasiGelenler(simdi: yarin, takvim: takvim).count)
    }
}

/// Dosyalardaki dizge sırası (UTF-16): Linux sürümü de böyle sıralar.
func utf16Once(_ x: String, _ y: String) -> Bool { x.utf16.lexicographicallyPrecedes(y.utf16) }
