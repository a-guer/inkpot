import Foundation

/// Sahnede duran bir cümlenin en çok sözcük (ve sayı) sayısı; daha uzunu bölünür.
public let sahneEnCokKelime = 28

/// Sahnede çizilecek tek parça: bir belirtecin cümlede görünen metni.
public struct SahneParcasi: Equatable, Sendable {
    /// Sayfadaki belirteç sırası (`OkumaParcasi.id` ile aynı).
    public let belirtec: Int
    /// Görünen metin. Sözcükte belirtecin kendisi; noktalamada boşluk koşuları tek boşluğa iner ve cümle
    /// sınırındaki belirtecin yalnız bu cümleye düşen kısmı kalır.
    public let metin: String
    public let kelimeMi: Bool
}

/// Sahnede tek başına duran cümle (uzun cümlede onun bir bölümü).
public struct SahneCumlesi: Equatable, Sendable {
    /// Belirteç aralığı; baştaki ve sondaki boşluk belirteçleri dışarıda. Sayfanın aralıkları sıralı ve ayrıktır.
    public let aralik: ClosedRange<Int>
    /// Soldan sağa çizilecek parçalar; hiç boş değildir. Açılan tırnak önceki cümleyi bitiren belirteçte
    /// olabilir (`. “`): o zaman ilk parça `aralik`'tan önceki belirtecin sırasını taşır.
    public let parcalar: [SahneParcasi]
    /// Görünen sözcük ve sayı adedi (1…`sahneEnCokKelime`).
    public let kelimeSayisi: Int

    /// Görünen metin: tek satır, baştaki ve sondaki boşluk kırpılmış.
    public var metin: String { parcalar.map(\.metin).joined() }
}

// MARK: - Sayfayı cümlelere ayırma

private enum Kesim { case cumle, paragraf, ic }

private func gorunurMu(_ b: Belirtec) -> Bool { b.kelimeMi || b.metin.contains { $0.isLetter || $0.isNumber } }

private func boslukKosulari(_ metin: String) -> [(bosluk: Bool, metin: String)] {
    var kosular: [(bosluk: Bool, metin: String)] = []
    for ch in metin {
        if let son = kosular.last, son.bosluk == ch.isWhitespace {
            kosular[kosular.count - 1].metin.append(ch)
        } else {
            kosular.append((ch.isWhitespace, String(ch)))
        }
    }
    return kosular
}

private func duzle(_ kosular: ArraySlice<(bosluk: Bool, metin: String)>) -> String {
    kosular.map { $0.bosluk ? " " : $0.metin }.joined()
}

/// Belirteç cümleyi bitiriyor mu: paragraf sınırı (en az iki satır sonlu boşluk koşusu, `paragrafCumlesi`'nin
/// kuralı) ya da `.!?` (`cumleAraligi`'nin kuralı). İkisi bir aradaysa paragraf.
/// Cümlenin içindeki nokta (`noktaKesmez`) kesmez.
private func kesimTuru(_ i: Int, _ hepsi: [Belirtec]) -> Kesim? {
    let b = hepsi[i]
    guard !gorunurMu(b) else { return b.metin.contains { ".!?".contains($0) } ? .cumle : nil }
    if boslukKosulari(b.metin).contains(where: { $0.bosluk && $0.metin.filter(\.isNewline).count >= 2 }) { return .paragraf }
    return b.metin.contains { ".!?".contains($0) } && !noktaKesmez(i, hepsi) ? .cumle : nil
}

// MARK: Cümleyi bitirmeyen noktalar

/// Ardından ad gelen unvanlar: noktaları hiçbir zaman cümle bitirmez.
private let sahneUnvanlari: Set<String> = [
    "mr", "mrs", "ms", "mx", "dr", "prof", "st", "capt", "col", "gen", "lt", "sgt", "rev", "sen", "gov", "mt",
    "vs", "approx",
]

/// Yalnız ardından sayı gelince kısaltma olanlar ("No. 5", "p. 12", "Dec. 25"); "No. He left." iki cümledir.
private let sahneSayiKisaltmalari: Set<String> = [
    "no", "nos", "p", "pp", "fig", "vol", "ch", "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct",
    "nov", "dec",
]

/// Cümle sonunda da durabilen kısaltmalar: yalnız ardından küçük harf gelirse cümle sürer.
private let sahneSonKisaltmalari: Set<String> = ["etc", "inc", "ltd", "co", "corp", "jr", "sr", "ave", "rd", "blvd"]

/// Cümle başında sık duran sözcükler: "Vitamin C. It…" ve "the U.S. They…" noktadan bölünür, "J. Smith" ve
/// "U.S. Army" bölünmez.
private let sahneCumleBaslari: Set<String> = [
    "a", "an", "the", "i", "he", "she", "it", "we", "you", "they", "his", "her", "its", "my", "our", "your", "their",
    "this", "that", "these", "those", "there", "here", "and", "but", "or", "so", "then", "in", "on", "at", "to", "for",
    "from", "with", "by", "of", "as", "if", "when", "while", "after", "before", "because", "now", "today", "yesterday",
    "what", "why", "how", "where", "who", "which", "is", "are", "was", "were", "do", "does", "did", "can", "no", "yes",
    "not", "some", "many", "most", "all", "one", "every", "each", "people",
]

/// `i` belirteci `.!?` taşısa da cümlenin içinde mi: ondalık ve saat (`3.5`), web ve e-posta adresi, kısaltma (`Mr.`,
/// `U.S.`, `e.g.`), ad baş harfi (`J. Smith`) ya da `etc.,`. Çevirinin kuralı (`cumleAraligi`) bunları bilmez; bu yalnız
/// sahnededir.
private func noktaKesmez(_ i: Int, _ b: [Belirtec]) -> Bool {
    guard i > 0, i + 1 < b.count, !gorunurMu(b[i]), gorunurMu(b[i - 1]), gorunurMu(b[i + 1]) else { return false }
    let m = b[i].metin
    let once = b[i - 1].metin
    let sonra = b[i + 1].metin
    guard m.contains(where: \.isWhitespace) else {
        // Boşluksuz: `3.5`, `example.com`, `U.S`. "end.The" ise boşluğu unutulmuş iki cümledir.
        if m == "." { return !(once.count > 1 && once.last?.isLowercase == true && sonra.first?.isUppercase == true) || adresIci(i, b) }
        return adresIci(i, b)
    }
    guard m.first == ".", m.filter({ ".!?".contains($0) }).count == 1 else { return false }
    let ardi = m.dropFirst()
    if let k = ardi.first, ",;:".contains(k) { return true }
    guard ardi.allSatisfy(\.isWhitespace), let ilk = sonra.first else { return false }
    let k = once.lowercased()
    if sahneUnvanlari.contains(k) { return true }
    if ilk.isNumber { return sahneSayiKisaltmalari.contains(k) }
    if ilk.isLowercase, sahneSonKisaltmalari.contains(k) { return true }
    guard once.count == 1, once.first?.isLetter == true else { return false }
    let noktali = i >= 3 && b[i - 2].metin == "." && b[i - 3].metin.count == 1 && b[i - 3].metin.first?.isLetter == true
    if noktali {
        // `a.m.`, `e.g.`, `U.S.`: küçük harf cümleyi sürdürür; büyük harfte yalnız büyük harfli kısaltma ad parçasıdır.
        return ilk.isLowercase || (once.first?.isUppercase == true && !sahneCumleBaslari.contains(sonra.lowercased()))
    }
    return once.first?.isUppercase == true && once != "I" && ilk.isUppercase && !sahneCumleBaslari.contains(sonra.lowercased())
}

/// `i`, boşluksuz yazılmış bir web ya da e-posta adresinin içinde mi (`https://a.com/x?y=1`, `www.a.com`, `ali@a.com`).
private func adresIci(_ i: Int, _ b: [Belirtec]) -> Bool {
    var k = i - 1
    // Adres en çok 40 belirteçtir: boşluksuz çok uzun metinde arama büyümez.
    while k >= 0, i - k <= 40, gorunurMu(b[k]) || !b[k].metin.contains(where: \.isWhitespace) {
        let m = b[k].metin
        if m.contains("://") || m == "@" || m.lowercased() == "www" { return true }
        k -= 1
    }
    return false
}

/// Kesim belirtecinin önceki cümlede kalan ve sonraki cümleye geçen kısımları.
private func kesimiBol(_ b: Belirtec, _ tur: Kesim) -> (kapanan: String, acilan: String) {
    let k = boslukKosulari(b.metin)
    if gorunurMu(b) { return (duzle(k[...]), "") }
    if tur == .paragraf {
        let sinir: ((bosluk: Bool, metin: String)) -> Bool = { $0.bosluk && $0.metin.filter(\.isNewline).count >= 2 }
        guard let ilk = k.firstIndex(where: sinir), let son = k.lastIndex(where: sinir) else { return (duzle(k[...]), "") }
        return (duzle(k[..<ilk]), duzle(k[(son + 1)...]))
    }
    // Sondaki, önünde boşluk olan açılan işaretler sonraki cümlenindir. Tire yalnız cümle başında konuşma açar.
    let acanlar = tur == .cumle ? "\"'“„«‹‘‚([{¿¡—–-•*" : "\"'“„«‹‘‚([{¿¡"
    var bas = k.count
    var i = k.count - 1
    while i > 0 {
        if !k[i].bosluk {
            guard k[i].metin.allSatisfy({ acanlar.contains($0) }) else { break }
            bas = i
        }
        i -= 1
    }
    return (duzle(k[..<bas]), duzle(k[bas...]))
}

/// Belirteç aralığı; `on` bu cümleye önceki kesimden geçen metin, `kesim` son belirtecin kesim türü.
private struct HamCumle {
    var bas: Int
    var son: Int
    var on: String
    var kesim: Kesim?
    var paragraf: Int
}

/// Virgülsüz de önünden bölünebilen sözcükler; öbek ortasında sık geçenler ("as", "so", "than", "then") yoktur.
private let sahneBaglaclari: Set<String> = [
    "and", "but", "or", "nor", "yet", "because", "although", "though", "while", "when", "where", "which",
    "who", "that", "if", "unless", "until", "before", "after", "since", "whereas",
]

/// Sayfayı sahne cümlelerine ayırır. Sınırlar çeviri ve dinlemeninkiler gibidir (`paragrafCumlesi`: `.!?` ve
/// paragraf sonu), noktasız başlık bu yüzden kendi cümlesidir. `baslik` (yalnız 0. sayfada verilir) sayfanın ilk
/// paragrafına eşitse o paragraf atlanır (`govdeBaslangici`).
///
/// - Gövdedeki her sözcük ve sayı tam bir cümlededir.
/// - Çevirinin kuralından ayrılan tek yer: kısaltma, ad baş harfi, ondalık ve web adresinin noktası bölmez
///   (`Mr. Smith`, `U.S. Army`, `3.5 km`, `www.example.com`; `noktaKesmez`).
/// - Sözcüksüz parça (`1.`) paragrafındaki komşusuna katılır; komşusu yoksa sayı kendi
///   cümlesidir, yalnız noktalama (`* * *`) düşer.
/// - `sahneEnCokKelime`'den uzun cümle ortasına en yakın noktalı virgül, virgül, tire, satır sonu ya da bağlaçta
///   bölünür; hiçbiri yoksa ortadaki boşlukta.
/// - Boş ya da sözcüksüz sayfada boş dizi.
public func sahneCumleleri(belirtecler b: [Belirtec], baslik: String? = nil) -> [SahneCumlesi] {
    let govde = govdeBaslangici(belirtecler: b, baslik: baslik)
    var hamlar: [HamCumle] = []
    var bas = govde
    var on = govde > 0 ? kesimiBol(b[govde - 1], .paragraf).acilan : ""
    var paragraf = 0
    for i in b.indices.dropFirst(govde) {
        let kesim = kesimTuru(i, b)
        guard kesim != nil || i == b.count - 1 else { continue }
        hamlar.append(HamCumle(bas: bas, son: i, on: on, kesim: kesim, paragraf: paragraf))
        if let kesim { on = kesimiBol(b[i], kesim).acilan }
        if kesim == .paragraf { paragraf += 1 }
        bas = i + 1
    }

    var cumleler: [HamCumle] = []
    var bekleyen: HamCumle?
    for (n, ham) in hamlar.enumerated() {
        var h = ham
        if let p = bekleyen {
            h.bas = p.bas
            h.on = p.on
            bekleyen = nil
        }
        let aralik = b[h.bas...h.son]
        if aralik.contains(where: \.kelimeMi) {
            cumleler.append(h)
            continue
        }
        let onceki = cumleler.last.flatMap { $0.paragraf == h.paragraf ? $0 : nil }
        let bitisik = onceki.map { o in !b[o.son].metin.contains(where: \.isWhitespace) } ?? false
        if !bitisik, n + 1 < hamlar.count, hamlar[n + 1].paragraf == h.paragraf {
            bekleyen = h
        } else if onceki != nil {
            cumleler[cumleler.count - 1].son = h.son
            cumleler[cumleler.count - 1].kesim = h.kesim
        } else if aralik.contains(where: gorunurMu) {
            cumleler.append(h)
        }
    }
    return cumleler.flatMap { uzunuBol($0, b) }.compactMap { sahneCumlesi($0, b) }
}

/// Uzun cümleyi, her parça en çok `sahneEnCokKelime` sözcük olana dek ortasına yakın bir yerden ikiye böler.
private func uzunuBol(_ h: HamCumle, _ b: [Belirtec]) -> [HamCumle] {
    let n = b[h.bas...h.son].reduce(0) { $0 + (gorunurMu($1) ? 1 : 0) }
    guard n > sahneEnCokKelime else { return [h] }
    var enIyi: (yer: Int, bedel: Double)?
    var sol = 0
    for i in h.bas..<h.son {
        if gorunurMu(b[i]) { sol += 1 }
        guard sol > 0, sol < n else { continue }
        var bedel = abs(Double(sol) - Double(n) / 2)
        // "Mr. | Smith" ve adresin ortası, başka yer varken bölünmez.
        let bosluklu = !gorunurMu(b[i]) && b[i].metin.contains(where: \.isWhitespace) && !noktaKesmez(i, b)
        let dogal = bosluklu && min(sol, n - sol) >= 5 ? sinirBedeli(i, b) : nil
        // Doğal sınır her zaman boşluktan, boşluk da boşluksuz yerden önce gelir.
        bedel += dogal ?? (bosluklu ? Double(n) : Double(3 * n))
        if bedel < enIyi?.bedel ?? .infinity { enIyi = (i, bedel) }
    }
    guard let yer = enIyi?.yer else { return [h] }
    var ilk = h
    ilk.son = yer
    ilk.kesim = .ic
    var son = h
    son.bas = yer + 1
    son.on = kesimiBol(b[yer], .ic).acilan
    return uzunuBol(ilk, b) + uzunuBol(son, b)
}

/// Boşluklu bir ara belirtecin cümle içi sınır olarak bedeli (sözcük biriminde; küçük olan yeğ); sınır değilse nil.
private func sinirBedeli(_ i: Int, _ b: [Belirtec]) -> Double? {
    let m = b[i].metin
    let baglac = i + 1 < b.count && sahneBaglaclari.contains(b[i + 1].metin.lowercased())
    if m.contains(where: { ";:".contains($0) || $0.isNewline }) { return 0 }
    if m.contains(where: { "—–".contains($0) }) { return 1 }
    if m.contains(",") { return baglac ? 1 : 3 }
    return baglac ? 5 : nil
}

/// Ham aralığı görünen parçalara çevirir; görünen bir şey kalmazsa nil.
private func sahneCumlesi(_ h: HamCumle, _ b: [Belirtec]) -> SahneCumlesi? {
    var parcalar: [SahneParcasi] = []
    if !h.on.isEmpty { parcalar.append(SahneParcasi(belirtec: h.bas - 1, metin: h.on, kelimeMi: false)) }
    for i in h.bas...h.son {
        let metin = if gorunurMu(b[i]) { b[i].metin }
            else if i == h.son, let kesim = h.kesim { kesimiBol(b[i], kesim).kapanan }
            else { duzle(boslukKosulari(b[i].metin)[...]) }
        parcalar.append(SahneParcasi(belirtec: i, metin: metin, kelimeMi: b[i].kelimeMi))
    }
    // Uçlardaki boşluk kırpılır, boşalan parçalar düşer.
    while let ilk = parcalar.first {
        let kalan = String(ilk.metin.drop(while: \.isWhitespace))
        if !kalan.isEmpty {
            parcalar[0] = SahneParcasi(belirtec: ilk.belirtec, metin: kalan, kelimeMi: ilk.kelimeMi)
            break
        }
        parcalar.removeFirst()
    }
    while let son = parcalar.last {
        var kalan = son.metin
        while kalan.last?.isWhitespace == true { kalan.removeLast() }
        if !kalan.isEmpty {
            parcalar[parcalar.count - 1] = SahneParcasi(belirtec: son.belirtec, metin: kalan, kelimeMi: son.kelimeMi)
            break
        }
        parcalar.removeLast()
    }
    guard let ilk = parcalar.first(where: { $0.belirtec >= h.bas })?.belirtec, let son = parcalar.last?.belirtec,
          ilk <= son else { return nil }
    let sayi = parcalar.reduce(0) { $0 + (gorunurMu(b[$1.belirtec]) ? 1 : 0) }
    return SahneCumlesi(aralik: ilk...son, parcalar: parcalar, kelimeSayisi: sayi)
}

// MARK: - Cümle seçimi

/// `belirtec`'i içeren sahne cümlesinin sırası (dinleme okunan sözcüğü böyle izler). Cümleler arasındaki bir
/// belirteç önceki cümleyi, ilk cümleden önceki (atlanan başlık) ilk cümleyi, sondan sonraki son cümleyi verir.
/// Cümle yoksa ya da `belirtec` eksiyse nil.
public func sahneCumleSirasi(belirtec: Int, cumleler: [SahneCumlesi]) -> Int? {
    guard belirtec >= 0, !cumleler.isEmpty else { return nil }
    // İkili arama: `belirtec`'ten sonra başlayan ilk cümle.
    var lo = 0
    var hi = cumleler.count
    while lo < hi {
        let orta = (lo + hi) / 2
        if cumleler[orta].aralik.lowerBound > belirtec { hi = orta } else { lo = orta + 1 }
    }
    return max(lo - 1, 0)
}

/// Cümlenin öne çıkan kelimesi: `oneCikanKelime` yalnız bu cümlenin parçalarıyla. `parcalar` bütün sayfanın
/// okuma parçalarıdır (`id` belirteç sırası), `oturum` eskiden yeniye. Cümlede resimli kelime yoksa nil:
/// dairede tipografik yer tutucu durur.
public func sahneOneCikan(cumle: SahneCumlesi, parcalar: [OkumaParcasi], oturum: [KelimeAnahtari],
                          ogrenilmis: (KelimeAnahtari) -> Bool) -> OkumaParcasi? {
    oneCikanKelime(parcalar: parcalar.filter { cumle.aralik.contains($0.id) }, oturum: oturum, ogrenilmis: ogrenilmis)
}
