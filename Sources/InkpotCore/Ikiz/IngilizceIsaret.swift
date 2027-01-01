import Foundation

private func kume(_ s: String) -> Set<String> { Set(s.split(separator: " ").map(String.init)) }

private let duzensiz: [String: [String]] = Dictionary("""
    come came coming;go went gone;buy bought;sell sold;give gave given;take took taken;begin began begun;stop stopped;find found;\
    lose lost;win won;hate hated hating;forget forgot forgotten;leave left;sit sat;stand stood;sleep slept;wake woke woken waking;\
    push pushed;lend lent;teach taught;learn learnt;spend spent;send sent;throw threw thrown;catch caught;build built;\
    rise rose risen;fall fell fallen;grow grew grown;shrink shrank shrunk;let let;forbid forbade forbidden;hide hid hidden;\
    show showed shown;keep kept;hurt hurt;freeze froze frozen;sink sank sunk;sow sowed sown;speak spoke spoken;choose chose chosen;\
    get got;bear bore borne;hit hit;strike struck;beat beaten;steal stole stolen;lie lied;die died dying;cry cried cries;weep wept;\
    make made;withdraw withdrew;leap leapt;forbid forbade;drop dropped dropping;plan planned;grin grinned grinning;\
    admit admitted admitting;permit permitted permitting;rob robbed robbing;scream screamed;shut shut;read read;deny denied;\
    bless blessed;melt melted;mislead misled;rub;wed
    """.split(separator: ";").map { satir in
        let s = satir.split(separator: " ").map(String.init)
        return (s[0], Array(s.dropFirst()))
    }, uniquingKeysWith: { _, son in son })
private let cogul = ["man": "men", "woman": "women", "child": "children", "wife": "wives", "life": "lives", "thief": "thieves", "grown-up": "grown-ups"]
private let derecesiz = kume("good bad well little useful useless right wrong dead alive asleep awake afraid ill more")
private let duzenliDe = kume("stop push hate drop cry plan")
private let ciftlenenFiiller = kume("begin forget admit permit")

private func unluMu(_ c: Character?) -> Bool { c.map { "aeiou".contains($0) } ?? false }

private func heceSayisi(_ w: String, _ unluler: String) -> Int {
    w.split { !unluler.contains($0) }.count
}

/// Son ünsüzü çiftlenen kısa sözcük: big → bigger, stop → stopped.
private func ciftlenir(_ w: String) -> Bool {
    let h = Array(w)
    return h.count > 2 && !"aeiouwxy".contains(h[h.count - 1]) && unluMu(h[h.count - 2]) && !unluMu(h[h.count - 3]) && heceSayisi(w, "aeiou") == 1
}

// Sözcüğün komşularına bakıp sözlükteki anlamda kullanılmadığını söyleyen kurallar.
private let kindOnce = kume("a this that what every some any same of")
private let thereSonra = kume("is are was were will has had must may once lived came would could can")
private let pastOnce = kume("walked ran went just flew drove rode")
private let noOnce = kume("said say or")
private let newSonra = kume("york zealand england orleans testament mexico jersey delhi south hampshire")
private let uniteSonra = kume("states kingdom nations into")
private let certainOnce = kume("a of in for to under at with")
private let makeSure = kume("make makes made making")
private let closeSonra = kume("to by at behind up together enough beside")
private let closeOnce = kume("very so too stood came come crept sat kept stay stayed get got drew")
private let cryOnce = kume("battle war a the loud great")
private let sehir = kume("town city towns cities")
private let greatSonra = kume("deal many britain grandmother grandfather")

/// İngilizcenin işaret kuralları.
public struct IngilizceIsaret: IsaretDili {
    public init() {}

    public let atlanan = kume("want well back over make bear green dear base cross plain with in out on off mean like company then minute fixed present")
    public let yakinOlmali = kume("""
        come go give take start stop find lose open close work play rest ask keep leave light hard little few much many spring right left wood \
        picks pick fix fall let
        """)
    public let karsitSozu = "opposite of"
    public let yakinSozu = "similar to"

    public func cekimler(_ w: String, tur: SozlukTuru) -> Set<String> {
        var f: Set = [w]
        guard tur != .x, !w.contains(where: { $0 == " " || $0 == "-" }) else { return f }
        func ekle(_ x: String...) { f.formUnion(x) }
        let son = w.last.map(String.init) ?? "", kok = String(w.dropLast())
        let unsuzY = w.hasSuffix("y") && !unluMu(kok.last)
        func sIle(_ ekler: [String]) -> String { w + (ekler.contains(where: w.hasSuffix) ? "es" : "s") }
        switch tur {
        case .x: break
        case .a:
            guard heceSayisi(w, "aeiouy") <= 2, !derecesiz.contains(w) else { break }
            if w.hasSuffix("e") { ekle(w + "r", w + "st") }
            else if unsuzY { ekle(kok + "ier", kok + "iest") }
            else if ciftlenir(w) { ekle(w + son + "er", w + son + "est") }
            else { ekle(w + "er", w + "est") }
        case .n:
            if let c = cogul[w] { ekle(c) }
            else if unsuzY { ekle(kok + "ies") }
            else { ekle(sIle(["s", "sh", "ch", "x"])) }
        case .v:
            ekle(unsuzY ? kok + "ies" : sIle(["s", "sh", "ch", "x", "o"]))
            var govde = w
            if w.hasSuffix("e"), !w.hasSuffix("ee") { govde = kok }
            else if ciftlenir(w) || ciftlenenFiiller.contains(w) { govde = w + son }
            if w == "die" { govde = "dy" }
            if w == "lie" { govde = "ly" }
            ekle(govde + "ing")
            f.formUnion(duzensiz[w] ?? [])
            if duzensiz[w] == nil || duzenliDe.contains(w) { ekle(unsuzY ? kok + "ied" : w.hasSuffix("e") ? w + "d" : govde + "ed") }
        }
        return f
    }

    /// Harfler; içinde tek bir kesme işareti ya da tire olabilir (`don't`, `well-known`).
    public func sozcukler(_ p: [Unicode.Scalar]) -> [Range<Int>] {
        func harf(_ i: Int) -> Bool { i < p.count && (("a"..."z").contains(p[i]) || ("A"..."Z").contains(p[i])) }
        var sonuc: [Range<Int>] = []
        var i = 0
        while i < p.count {
            guard harf(i) else { i += 1; continue }
            var son = i + 1
            while harf(son) || (son < p.count && "'’-".unicodeScalars.contains(p[son]) && harf(son + 1)) { son += 1 }
            sonuc.append(i..<son)
            i = son
        }
        return sonuc
    }

    public func baskaAnlam(_ w: String, sira k: Int, _ m: IsaretMetni, grup: SozlukGrubu) -> Bool {
        let T = m.sozcukler, t = T[k], kucuk = t.kucuk
        let sonra = k + 1 < T.count ? T[k + 1].kucuk : "", once = k > 0 ? T[k - 1].kucuk : ""
        let buyukHarfli = t.metin.first != kucuk.first
        if w == "kind", sonra == "of" || kindOnce.contains(once) { return true }
        if kucuk == "there", thereSonra.contains(sonra) { return true }
        if w == "past", pastOnce.contains(once) { return true }
        if w == "no", kucuk == "no", !sonra.isEmpty, !noOnce.contains(once) { return true }
        if w == "before", once.isEmpty { return false }
        if kucuk == "cried" || kucuk == "cries", bagirmak(m.paragraflar[t.paragraf], t.aralik) { return true }
        if w == "look", kucuk == "looks" { return true }
        if w == "new", newSonra.contains(sonra) { return true }
        if w == "unite" || w == "divide", uniteSonra.contains(sonra) || buyukHarfli { return true }
        if w == "certain", certainOnce.contains(once) { return true }
        if w == "certain" || w == "sure", makeSure.contains(once) { return true }
        if w == "close", kucuk == "close", closeSonra.contains(sonra) || closeOnce.contains(once) { return true }
        if w == "cry", cryOnce.contains(once) { return true }
        if w == "rested" || w == "fresh" { return true }
        if w == "country", !T[max(0, k - 9)..<min(T.count, k + 10)].contains(where: { sehir.contains($0.kucuk) }) { return true }
        if w == "great", greatSonra.contains(sonra) { return true }
        if w == "white" || w == "black" || w == "brown", buyukHarfli, !once.isEmpty { return true }
        if kucuk == "longer", once == "no" || once == "any" { return true }
        if kucuk == "short", once == "in" { return true }
        if kucuk == "second" || kucuk == "may" { return true }
        if kucuk == "left", w != "leave" { return true }
        return kucuk == "means"
    }

    /// "Wait!" cried Tom: ağlamak değil, bağırmak.
    private func bagirmak(_ q: [Unicode.Scalar], _ r: Range<Int>) -> Bool {
        func biri(_ s: Unicode.Scalar?, _ kume: String) -> Bool { s.map(kume.unicodeScalars.contains) ?? false }
        func once(_ n: Int) -> ArraySlice<Unicode.Scalar> { q[max(0, r.lowerBound - n)..<r.lowerBound] }
        func sonra(_ n: Int) -> ArraySlice<Unicode.Scalar> { q[r.upperBound..<min(q.count, r.upperBound + n)] }

        // Önünde tırnak ya da virgül: `"Wait!" cried`.
        if biri(once(3).last { !duzenliBosluk($0) }, "\"”’'!?,") { return true }
        // Ardında söz başlıyor: `cried Tom, "Wait!"`.
        let pencere = sonra(36)
        for i in pencere.indices.prefix(31) {
            if biri(pencere[i], ":,"), biri(pencere[(i + 1)...].first { !duzenliBosluk($0) }, "\"“‘'-") { return true }
            if biri(pencere[i], ".!?") { break }
        }
        // Biraz önce tırnak kapanmış: `"Wait!" he cried`.
        if kapananTirnak(Array(once(28))) { return true }
        return String(String.UnicodeScalarView(sonra(5))).contains("out")
    }

    /// Kapanan tırnaktan sonra en çok 25 im var; aralarında nokta ya da yeni bir çift tırnak yok.
    private func kapananTirnak(_ s: [Unicode.Scalar]) -> Bool {
        for j in s.indices.reversed() {
            let kalan = s.count - j - 1
            if "\"”’".unicodeScalars.contains(s[j]), kalan <= 25 || (kalan == 26 && s.last == "\n") { return true }
            if "\".“”".unicodeScalars.contains(s[j]) { return false }
        }
        return false
    }
}
