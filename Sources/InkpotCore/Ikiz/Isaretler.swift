import Foundation

// Eş/zıt işaretleri. Hazır metinde işaret verinin içindedir: `{cold|0b}` (0. çiftin b yanı), `{hat|v3}` (3. not).
// Kullanıcının kendi metninde `sozluk.txt` ile otomatik konur (`otomatikIsaretle`). Konumların birimi `Unicode.Scalar`'dır:
// `Character` birleşen imleri ve `\r\n`'yi tek sayar, iki yanı kaydırırdı.

/// Sayfadaki işaretli sözcük: sayfanın `ciftler` ya da `notlar` dizisindeki sıra.
public enum CiftIsareti: Equatable, Sendable {
    case cift(Int, CiftYani)
    case not(Int)
}

/// Bir sayfanın çiftleri. `isaretler`: belirteç sırası → işaret.
public struct SayfaCiftleri: Equatable, Sendable {
    public let isaretler: [Int: CiftIsareti]
    public let ciftler: [MetinGrubu]
    public let notlar: [SozNotu]

    public static let bos = SayfaCiftleri(isaretler: [:], ciftler: [], notlar: [])

    public init(isaretler: [Int: CiftIsareti], ciftler: [MetinGrubu], notlar: [SozNotu] = []) {
        self.isaretler = isaretler; self.ciftler = ciftler; self.notlar = notlar
    }
}

/// Tıklanan sözcüğün işareti. `obek`: işaret birden çok sözcüğü kapsıyorsa metindeki öbek ("give up").
public enum SozcukIsareti: Equatable, Sendable {
    case grup(MetinGrubu, CiftYani, obek: String?)
    case not(SozNotu, obek: String?)
}

// MARK: Hazır işaretler

/// Sayfalama boşlukları değiştirir (satır sonu → boşluk, çift boşluk → tek): konumlar boşluksuz akışta tutulur.
private func sik<S: Sequence>(_ s: S) -> [Unicode.Scalar] where S.Element == Unicode.Scalar {
    s.filter { !$0.properties.isWhitespace && $0.value != 0x200B }
}

private struct IsaretliParagraf {
    var duz: [Unicode.Scalar] = []
    /// Konumlar `duz`'dedir.
    var isaretler: [(aralik: Range<Int>, deger: CiftIsareti)] = []

    init(_ p: String) {
        let s = Array(p.unicodeScalars)
        var i = 0
        while i < s.count {
            if s[i] == "{", let (soz, deger, son) = Self.isaret(s, i) {
                isaretler.append((duz.count..<duz.count + soz.count, deger))
                duz += soz
                i = son
            } else {
                duz.append(s[i])
                i += 1
            }
        }
    }

    /// `{söz|12a}` ya da `{söz|v3}`; `i` açılış ayracındadır.
    private static func isaret(_ s: [Unicode.Scalar], _ i: Int) -> (ArraySlice<Unicode.Scalar>, CiftIsareti, son: Int)? {
        guard let boru = s[(i + 1)...].firstIndex(where: { "{|}".unicodeScalars.contains($0) }), s[boru] == "|", boru > i + 1,
              let kapanis = s[boru...].firstIndex(of: "}") else { return nil }
        let im = s[(boru + 1)..<kapanis]
        guard let bas = im.first, let sonu = im.last else { return nil }
        let sayi = bas == "v" ? im.dropFirst() : im.dropLast()
        guard !sayi.isEmpty, sayi.allSatisfy({ ("0"..."9").contains($0) }), let n = Int(String(String.UnicodeScalarView(sayi))) else { return nil }
        let soz = s[(i + 1)..<boru]
        if bas == "v" { return (soz, .not(n), kapanis + 1) }
        guard let yan = CiftYani(rawValue: String(sonu)) else { return nil }
        return (soz, .cift(n, yan), kapanis + 1)
    }
}

/// Paragrafın işaretsiz hâli.
public func duzParagraf(_ p: String) -> String { String(String.UnicodeScalarView(IsaretliParagraf(p).duz)) }

/// İşaretsiz gövde paragrafları; gövde başlık satırıyla başlıyorsa o satır atılır (başlık ayrıca konur).
func duzGovde(_ kayit: HazirKayit) -> [String] {
    let p = kayit.p.map(duzParagraf)
    let baslik = kayit.t.trimmingCharacters(in: .whitespacesAndNewlines)
    return p.first?.trimmingCharacters(in: .whitespacesAndNewlines) == baslik ? Array(p.dropFirst()) : p
}

/// Metnin boşluksuz akışı ve işaretlerinin oradaki yerleri, baştan sona.
private func hazirAkis(_ kayit: HazirKayit) -> (akis: [Unicode.Scalar], isaretler: [(aralik: Range<Int>, deger: CiftIsareti)]) {
    let akis = sik((kayit.t + duzGovde(kayit).joined()).unicodeScalars)
    let paragraflar = kayit.p.map(IsaretliParagraf.init)
    var bas = akis.count - paragraflar.reduce(0) { $0 + sik($1.duz).count }
    var isaretler: [(aralik: Range<Int>, deger: CiftIsareti)] = []
    for p in paragraflar {
        var i = 0
        for (aralik, deger) in p.isaretler {
            bas += sik(p.duz[i..<aralik.lowerBound]).count
            let son = bas + sik(p.duz[aralik]).count
            isaretler.append((bas..<son, deger))
            bas = son
            i = aralik.upperBound
        }
        bas += sik(p.duz[i...]).count
    }
    return (akis, isaretler)
}

/// Sayfanın işaretli sözcükleri. Öbeğin (`give up`) her sözcüğü işaretlidir. Bir belirtece iki işaret düşerse (`up-and-down`) çift
/// nottan, önce gelen sonrakinden önceliklidir. Belirteçler hazır metnin değilse (kolay sayfa, değişmiş veri) boştur: işaret yanlış
/// sözcüğe düşmez.
public func sayfaIsaretleri(_ kayit: HazirKayit, metin: Metin, sayfa: Int, belirtecler: [Belirtec]) -> [Int: CiftIsareti] {
    guard metin.sayfalar.indices.contains(sayfa) else { return [:] }
    let (akis, isaretler) = hazirAkis(kayit)
    let boylar = belirtecler.map { sik($0.metin.unicodeScalars) }
    var bas = metin.sayfalar[..<sayfa].reduce(0) { $0 + sik($1.unicodeScalars).count }
    let sayfaAkisi = boylar.flatMap(\.self)
    guard !sayfaAkisi.isEmpty, bas <= akis.count, akis[bas...].starts(with: sayfaAkisi),
          var k = isaretler.firstIndex(where: { $0.aralik.upperBound > bas }) else { return [:] }
    var sonuc: [Int: CiftIsareti] = [:]
    for (sira, b) in belirtecler.enumerated() {
        let son = bas + boylar[sira].count
        while k < isaretler.count, isaretler[k].aralik.upperBound <= bas { k += 1 }
        if b.kelimeMi {
            let dusen = isaretler[k...].prefix { $0.aralik.lowerBound < son }.map(\.deger)
            let cift = dusen.first { if case .cift = $0 { true } else { false } }
            if let secilen = cift ?? dusen.first { sonuc[sira] = secilen }
        }
        bas = son
    }
    return sonuc
}

// MARK: Otomatik işaretleyici

/// Sözlük sözünün türü; çekimleri buna bağlıdır. `x` değişmez.
public enum SozlukTuru: String, Sendable { case a, v, n, x }

/// `sozluk.txt`'nin bir satırı: `düzey|tür|a yanı|b yanı|Türkçe a|Türkçe b`.
public struct SozlukGrubu: Equatable, Sendable {
    public let duzey: String
    public let tur: SozlukTuru
    public let a: [String]
    public let b: [String]
    public let ta: String
    public let tb: String
}

/// İşaretlenen metnin bir sözcüğü; konumlar `paragraf`'ın `Unicode.Scalar`'larıdır.
public struct IsaretSozcugu: Equatable, Sendable {
    public let metin: String
    public let kucuk: String
    public let paragraf: Int
    public let aralik: Range<Int>
}

/// İşaretlenen metin: dilin bağlam kuralları (`IsaretDili.baskaAnlam`) bunun üstünde çalışır.
public struct IsaretMetni: Sendable {
    public let paragraflar: [[Unicode.Scalar]]
    public let sozcukler: [IsaretSozcugu]

    init(_ paragraflar: [[Unicode.Scalar]], dil: any IsaretDili) {
        self.paragraflar = paragraflar
        sozcukler = paragraflar.enumerated().flatMap { i, p in
            dil.sozcukler(p).map { r in
                let metin = String(String.UnicodeScalarView(p[r]))
                return IsaretSozcugu(metin: metin, kucuk: metin.lowercased(), paragraf: i, aralik: r)
            }
        }
    }
}

/// Öğretilen dilin işaret kuralları.
public protocol IsaretDili: Sendable {
    /// Sözlük sözcüğünün metinde aranan çekimleri, kendisi dahil.
    func cekimler(_ soz: String, tur: SozlukTuru) -> Set<String>
    /// Çok anlamlı olduğu için hiç işaretlenmeyen sözcükler.
    var atlanan: Set<String> { get }
    /// Her metinde geçen sözcükler: çift sayılmaları için iki yan daha yakın olmalı.
    var yakinOlmali: Set<String> { get }
    /// Paragrafın sözcükleri, baştan sona.
    func sozcukler(_ paragraf: [Unicode.Scalar]) -> [Range<Int>]
    /// `m.sozcukler[sira]`, sözlük sözcüğü `soz`'ün `grup`'taki anlamında kullanılmamış.
    func baskaAnlam(_ soz: String, sira: Int, _ m: IsaretMetni, grup: SozlukGrubu) -> Bool
    /// Kart isteğinin bağlam cümlesi: "opposite of", "similar to".
    var karsitSozu: String { get }
    var yakinSozu: String { get }
}

/// Uygulamanın öğrettiği dil.
public let uygulamaDili: any IsaretDili = IngilizceIsaret()

/// Otomatik işaretleyicinin çözülmüş sözlüğü.
public final class IsaretSozlugu: Sendable {
    struct Giris: Equatable, Sendable {
        let grup: Int
        let yan: CiftYani
        /// Sözlükteki söz; dizinin anahtarı onun bir çekimidir.
        let soz: String
    }

    let dil: any IsaretDili
    let gruplar: [SozlukGrubu]
    /// Küçük harfli çekim → sözlükteki yerleri, dosya sırasıyla.
    let dizin: [String: [Giris]]

    /// `#` ile başlayan, boş ve alanı eksik satırlar atlanır.
    public init(_ metin: String, dil: any IsaretDili) {
        self.dil = dil
        var gruplar: [SozlukGrubu] = []
        var dizin: [String: [Giris]] = [:]
        for satir in metin.split(whereSeparator: \.isNewline) where !satir.hasPrefix("#") {
            let alanlar = satir.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard alanlar.count >= 6 else { continue }
            let sozler = { (s: String) in s.split(separator: ",").map(String.init) }
            let g = SozlukGrubu(duzey: alanlar[0], tur: SozlukTuru(rawValue: alanlar[1]) ?? .x, a: sozler(alanlar[2]), b: sozler(alanlar[3]),
                                ta: alanlar[4], tb: alanlar[5])
            guard !g.a.isEmpty else { continue }
            for (yan, liste) in [(CiftYani.a, g.a), (.b, g.b)] {
                for soz in liste where !dil.atlanan.contains(soz) {
                    for c in dil.cekimler(soz, tur: g.tur) { dizin[c, default: []].append(Giris(grup: gruplar.count, yan: yan, soz: soz)) }
                }
            }
            gruplar.append(g)
        }
        self.gruplar = gruplar
        self.dizin = dizin
    }

    /// Çift sözcüğünün türü (sözlükteki aynı gruptan); bilinmiyorsa nil. `komsular`: grubun öbür sözcükleri (aynı yazılışlı başka
    /// anlam karışmasın: light, right).
    public func tur(_ sozcuk: String, komsular: [String]) -> SozcukTuru? {
        let s = ciftSozu(sozcuk), k = Set(komsular.map(ciftSozu))
        let turler = Set((dizin[s] ?? []).map { gruplar[$0.grup] }.filter { ($0.a + $0.b).contains { $0 != s && k.contains($0) } }.map(\.tur))
        guard turler.count == 1 else { return nil }
        switch turler.first {
        case .a: return .sifat
        case .v: return .fiil
        case .n: return .isim
        case .x, nil: return nil
        }
    }
}

/// Karşılaştırılan söz: kırpılmış, küçük harfli, düz kesme işaretli.
func ciftSozu(_ s: String) -> String {
    s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().replacingOccurrences(of: "’", with: "'")
}

/// İki yanı birbirine bu kadar sözcükten uzaksa çift sayılmaz.
private let uzaklik = 45
private let degismezUzakligi = 14
private let yakinUzaklik = 25
private let esUzakligi = 30

private struct Isaretleme {
    /// Ham değerler, eşit uzaklıkta sıralama ölçütüdür.
    enum Tur: String { case zit = "ant", esA = "syna", esB = "synb"
        var yanlar: [CiftYani] { switch self { case .zit: [.a, .b]; case .esA: [.a]; case .esB: [.b] } }
    }

    struct Bulunan { let grup: Int; let tur: Tur }

    let metin: IsaretMetni
    /// Sözcük sırası → sözlükteki yeri. Bir sözcük tek grubundur.
    private(set) var kullanilan: [Int: IsaretSozlugu.Giris] = [:]
    private(set) var bulunan: [Bulunan] = []

    private struct Gecis { let k: Int; let soz: String }

    init(_ paragraflar: [[Unicode.Scalar]], _ sozluk: IsaretSozlugu) {
        let dil = sozluk.dil, gruplar = sozluk.gruplar
        metin = IsaretMetni(paragraflar, dil: dil)
        var gecisler: [Int: [CiftYani: [Gecis]]] = [:]
        for (k, t) in metin.sozcukler.enumerated() {
            for g in sozluk.dizin[t.kucuk.replacingOccurrences(of: "’", with: "'")] ?? []
            where !dil.baskaAnlam(g.soz, sira: k, metin, grup: gruplar[g.grup]) {
                gecisler[g.grup, default: [:]][g.yan, default: []].append(Gecis(k: k, soz: g.soz))
            }
        }

        func enYakin(_ x: [Gecis], _ y: [Gecis], _ uyar: (Gecis, Gecis) -> Bool) -> Int? {
            var d: Int?
            for i in x { for j in y where uyar(i, j) { d = min(d ?? .max, abs(i.k - j.k)) } }
            return d
        }
        var adaylar: [(d: Int, grup: Int, tur: Tur)] = []
        for (grup, o) in gecisler {
            let g = gruplar[grup], a = o[.a] ?? [], b = o[.b] ?? []
            func esAday(_ l: [Gecis], _ tur: Tur) {
                if let d = enYakin(l, l, { $0.soz != $1.soz }), d <= esUzakligi { adaylar.append((d + 20, grup, tur)) }
            }
            if g.b.isEmpty { esAday(a, .esA); continue }
            var sinir = g.tur == .x ? degismezUzakligi : uzaklik
            if (g.a + g.b).contains(where: dil.yakinOlmali.contains) { sinir = min(sinir, yakinUzaklik) }
            if let d = enYakin(a, b, { $0.k != $1.k }), d <= sinir {
                adaylar.append((d, grup, .zit))
            } else {
                esAday(a, .esA)
                esAday(b, .esB)
            }
        }
        adaylar.sort { ($0.d, $0.grup, $0.tur.rawValue) < ($1.d, $1.grup, $1.tur.rawValue) }

        // Yakın çift önce.
        for (_, grup, tur) in adaylar {
            let bos = tur.yanlar.map { yan in (gecisler[grup]?[yan] ?? []).filter { kullanilan[$0.k] == nil } }
            if bos.contains(where: \.isEmpty) { continue }
            if tur != .zit, Set(bos[0].map(\.soz)).count < 2 { continue }
            for (yan, l) in zip(tur.yanlar, bos) { for x in l { kullanilan[x.k] = .init(grup: grup, yan: yan, soz: x.soz) } }
            bulunan.append(Bulunan(grup: grup, tur: tur))
        }
    }
}

/// JavaScript `\s`: verideki işaretler Linux'takiyle aynı yerden bölünsün.
func duzenliBosluk(_ s: Unicode.Scalar) -> Bool { s.properties.isWhitespace && s.value != 0x85 || s.value == 0xFEFF }

/// Boş satırla ayrılan paragraflar.
private func paragraflariBul(_ s: [Unicode.Scalar]) -> [Range<Int>] {
    var sonuc: [Range<Int>] = []
    var bas = 0, i = 0
    while i < s.count {
        guard s[i] == "\n" else { i += 1; continue }
        let bosluk = s[i...].prefix(while: duzenliBosluk)
        if let son = bosluk.lastIndex(of: "\n"), son > i {
            sonuc.append(bas..<i)
            bas = son + 1
            i = bas
        } else { i += 1 }
    }
    return sonuc + [bas..<s.count]
}

/// Kullanıcının kendi sayfası. `cift`'in `a` ve `b`'si yalnız bu sayfada geçen sözcüklerdir (hazır metninki gibi).
public func otomatikIsaretle(_ belirtecler: [Belirtec], sozluk: IsaretSozlugu) -> SayfaCiftleri {
    let ham = belirtecler.flatMap(\.metin.unicodeScalars), paragraflar = paragraflariBul(ham)
    let i = Isaretleme(paragraflar.map { Array(ham[$0]) }, sozluk)
    guard !i.bulunan.isEmpty else { return .bos }

    // Birbirinden uzak iki yan ayrı ayrı bulunabilir: aynı grup iki kez, `esA` ve `esB` olarak geçer.
    struct Yer: Hashable { let grup: Int; let yan: CiftYani }
    var yeri: [Yer: Int] = [:]
    var ciftler: [MetinGrubu] = []
    for (n, x) in i.bulunan.enumerated() {
        for yan in x.tur.yanlar { yeri[Yer(grup: x.grup, yan: yan)] = n }
        let g = sozluk.gruplar[x.grup]
        switch x.tur {
        case .zit: ciftler.append(MetinGrubu(a: [], b: [], ta: g.ta, tb: g.tb))
        case .esA: ciftler.append(MetinGrubu(a: [], b: [], ta: g.ta, tb: ""))
        // Yalnız b yanının eş anlamlıları bulunduysa grubun tek yanı onlardır.
        case .esB: ciftler.append(MetinGrubu(a: [], b: [], ta: g.tb, tb: ""))
        }
    }
    var isaretler: [Int: CiftIsareti] = [:]
    var sira = 0, son = belirtecler[0].metin.unicodeScalars.count
    for (k, g) in i.kullanilan.sorted(by: { $0.key < $1.key }) {
        guard let cift = yeri[Yer(grup: g.grup, yan: g.yan)] else { continue }
        let yan = i.bulunan[cift].tur == .esB ? .a : g.yan
        if yan == .a { if !ciftler[cift].a.contains(g.soz) { ciftler[cift].a.append(g.soz) } }
        else if !ciftler[cift].b.contains(g.soz) { ciftler[cift].b.append(g.soz) }
        let sozcuk = i.metin.sozcukler[k], konum = paragraflar[sozcuk.paragraf].lowerBound + sozcuk.aralik.lowerBound
        while konum >= son { sira += 1; son += belirtecler[sira].metin.unicodeScalars.count }
        if isaretler[sira] == nil { isaretler[sira] = .cift(cift, yan) }
    }
    return SayfaCiftleri(isaretler: isaretler, ciftler: ciftler)
}

// MARK: Gösterilen sayfa

/// Gösterilen sayfanın çiftleri: hazır metnin asıl sayfasında veriden gelir, kendi metinlerinde ve kolay sayfada otomatik konur.
/// `kayit`: hazır metnin kaydı; henüz okunmadıysa ya da veride yoksa nil ve sayfa işaretsizdir.
public func sayfaCiftleri(kayit: HazirKayit?, metin: Metin, sayfa: Int, belirtecler: [Belirtec], sozluk: IsaretSozlugu?) -> SayfaCiftleri {
    if metin.ikizId != nil {
        guard let kayit else { return .bos }
        let isaretler = sayfaIsaretleri(kayit, metin: metin, sayfa: sayfa, belirtecler: belirtecler)
        let asil = metin.sayfalar.indices.contains(sayfa) && belirtecler.map(\.metin).joined() == metin.sayfalar[sayfa]
        if !isaretler.isEmpty || asil { return SayfaCiftleri(isaretler: isaretler, ciftler: kayit.g, notlar: kayit.v) }
    }
    return sozluk.map { otomatikIsaretle(belirtecler, sozluk: $0) } ?? .bos
}

/// Gösterilen sayfada `sira` numaralı belirtecin işareti; işaretsizse nil.
public func sozcukIsareti(_ c: SayfaCiftleri, belirtecler: [Belirtec], sira: Int) -> SozcukIsareti? {
    guard let im = c.isaretler[sira], belirtecler.indices.contains(sira) else { return nil }
    let obek = isaretliObek(belirtecler, c.isaretler, sira)
    switch im {
    case .cift(let n, let yan): return c.ciftler.indices.contains(n) ? .grup(c.ciftler[n], yan, obek: obek) : nil
    case .not(let n): return c.notlar.indices.contains(n) ? .not(c.notlar[n], obek: obek) : nil
    }
}

/// İşaret birden çok sözcüğü kapsıyorsa metindeki öbek ("keeping wild salmon safe"); değilse nil.
private func isaretliObek(_ belirtecler: [Belirtec], _ isaretler: [Int: CiftIsareti], _ sira: Int) -> String? {
    func uc(_ sirali: some Sequence<Int>) -> Int {
        var son = sira
        for n in sirali {
            guard belirtecler[n].kelimeMi else { continue }
            guard isaretler[n] == isaretler[sira] else { break }
            son = n
        }
        return son
    }
    let bas = uc((0..<sira).reversed()), son = uc((sira + 1)..<belirtecler.count)
    guard bas < son else { return nil }
    let soz = belirtecler[bas...son].map(\.metin).joined()
    return soz.unicodeScalars.contains { ".!?;\n".unicodeScalars.contains($0) } ? nil : soz
}
