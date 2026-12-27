import Foundation

/// Çizim tarzının zemin rengi (`CizimTarzi`): resmin kendi kâğıdı.
private let kagitRengi = "#f4efe6"

/// Temizlenmiş bir SVG'nin (`svgTemizle` çıktısı) kâğıdını kaldırır: çizimin en altında duran, viewBox'ı bütünüyle
/// örten, düz `#F4EFE6` dikdörtgen. Kendi zeminini veren temalarda (afişin rengi, pulun kâğıdı) çizim krem bir kare
/// içinde durmasın diye. Kâğıt başka türlü çizilmişse (kısmi, saydam, kenarlı, başvurulan) SVG olduğu gibi döner.
public func svgKagitsiz(_ svg: String) -> String {
    guard let kokBasi = svg.range(of: "<svg"),
          let kokSonu = svg.range(of: ">", range: kokBasi.upperBound..<svg.endIndex),
          let kutu = oznitelikler(svg[kokBasi.upperBound..<kokSonu.lowerBound])["viewBox"].flatMap(gorunumKutusu)
    else { return svg }

    var bas = kokSonu.upperBound
    // Tanımlar çizilmez: kâğıt onlardan sonra da gelebilir.
    while svg[bas...].hasPrefix("<defs") {
        guard let ac = svg.range(of: ">", range: bas..<svg.endIndex) else { return svg }
        if svg[..<ac.lowerBound].hasSuffix("/") { bas = ac.upperBound; continue }
        guard let kapa = svg.range(of: "</defs>", range: ac.upperBound..<svg.endIndex) else { return svg }
        bas = kapa.upperBound
    }

    guard svg[bas...].hasPrefix("<rect "), let son = svg.range(of: ">", range: bas..<svg.endIndex) else { return svg }
    let govde = svg[svg.index(bas, offsetBy: 5)..<son.lowerBound]
    guard govde.hasSuffix("/") else { return svg }
    let o = oznitelikler(govde.dropLast())
    guard Set(o.keys).isSubset(of: ["x", "y", "width", "height", "fill"]),
          o["fill"]?.trimmingCharacters(in: .whitespaces).lowercased() == kagitRengi,
          let en = uzunluk(o["width"], tam: kutu.en), let boy = uzunluk(o["height"], tam: kutu.boy),
          let x = uzunluk(o["x"] ?? "0", tam: kutu.en), let y = uzunluk(o["y"] ?? "0", tam: kutu.boy),
          x <= kutu.x, y <= kutu.y, x + en >= kutu.x + kutu.en, y + boy >= kutu.y + kutu.boy
    else { return svg }
    return String(svg[..<bas]) + String(svg[son.upperBound...])
}

/// `ad="değer"` çiftleri (temizleyicinin yazdığı biçim: çift tırnak, kaçışlı değer).
private func oznitelikler(_ metin: Substring) -> [String: String] {
    var sonuc: [String: String] = [:]
    var kalan = metin
    while let esit = kalan.range(of: "=\""), let kapa = kalan[esit.upperBound...].firstIndex(of: "\"") {
        let ad = kalan[..<esit.lowerBound].trimmingCharacters(in: .whitespaces)
        sonuc[ad] = String(kalan[esit.upperBound..<kapa])
        kalan = kalan[kalan.index(after: kapa)...]
    }
    return sonuc
}

private func gorunumKutusu(_ d: String) -> (x: Double, y: Double, en: Double, boy: Double)? {
    let s = d.split(whereSeparator: { $0 == " " || $0 == "," }).compactMap { Double($0) }
    guard s.count == 4, s[2] > 0, s[3] > 0 else { return nil }
    return (s[0], s[1], s[2], s[3])
}

/// Birimsiz sayı ya da yüzde ("100%").
private func uzunluk(_ d: String?, tam: Double) -> Double? {
    guard let d = d?.trimmingCharacters(in: .whitespaces) else { return nil }
    if d.hasSuffix("%") { return Double(d.dropLast()).map { $0 / 100 * tam } }
    return Double(d)
}
