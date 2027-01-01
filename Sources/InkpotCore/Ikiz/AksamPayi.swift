import Foundation

// Akşam yürüyüşündeki eş/zıt çiftler: kartları ve akşamın kelimelerle paylaşılması.

/// Yürüyüşün çift kartı. `on`: gösterilen söz; `arka`: sorulan sözler; `zit`: zıddı mı, eş anlamlısı mı soruluyor.
public struct YuruyusCifti: Identifiable, Equatable, Sendable {
    /// Çift defterindeki kimlik.
    public let k: String
    public let zit: Bool
    public let on: String
    public let onTr: String
    public let arka: String
    public let arkaTr: String
    /// Kısa kullanım notu.
    public let not: String?

    public var id: String { "cift:\(k):\(zit ? "zit" : "es")" }

    public init(k: String, zit: Bool, on: String, onTr: String, arka: String, arkaTr: String, not: String? = nil) {
        self.k = k; self.zit = zit; self.on = on; self.onTr = onTr; self.arka = arka; self.arkaTr = arkaTr; self.not = not
    }

    public var soru: String { zit ? "Zıddı ne?" : "Eş anlamlısı ne?" }
    public var ipucu: String { "Kelimeyi içinden söyle, sonra bak." }
}

/// Çiftin o günkü kartı; soru yönü gün içinde değişmez. Zıddı olan grupta beş günden dördünde zıddı, birinde (yanın ikinci sözü
/// varsa) eş anlamlısı sorulur; zıddı olmayan grupta hep eş anlamlısı.
public func kartYap(_ g: CiftGrubu, gun: String) -> YuruyusCifti {
    let h = kararliOzet("\(g.k)|\(gun)") % 10
    let yan: CiftYani = !g.b.isEmpty && h % 2 == 1 ? .b : .a
    let on = g.sozler(yan)
    let es = g.b.isEmpty || (h % 5 == 4 && on.count > 1)
    let arka = es ? Array(on.dropFirst()) : g.sozler(yan.karsi)
    return YuruyusCifti(k: g.k, zit: !es, on: on.first ?? "", onTr: g.turkce(yan), arka: arka.prefix(3).joined(separator: ", "),
                        arkaTr: g.turkce(es ? yan : yan.karsi), not: g.n)
}

/// Yürüyüşün bir kartı.
public enum YuruyusOgesi: Identifiable, Equatable, Sendable {
    case kelime(YuruyusKarti)
    case cift(YuruyusCifti)

    public var id: String {
        switch self {
        case .kelime(let k): k.id.description
        case .cift(let c): c.id
        }
    }
}

/// Bu akşam çiftlere ayrılan yer; ayarlarda durur, uygulama aynı akşam yeniden açılınca da sürer.
public struct CiftPayi: Codable, Equatable, Sendable {
    public let gun: String
    public let sayi: Int

    public init(gun: String, sayi: Int) { self.gun = gun; self.sayi = sayi }
}

/// Akşamda çiftlere açık yer: kelimelerden kalan, en az sınırın üçte biri. `secilen`: bugünün kelime seçimi, yakılanlar dahil.
public func aksamCiftYeri(secilen: Int, sinir: Int = OgrenmeDefteri.aksamSiniri) -> Int { max(sinir - secilen, (sinir + 2) / 3) }

/// Akşamı paylaştırır: toplam akşam sınırını aşmaz, çift payı gün içinde küçülmez (yakılan çift yerini kelimeye bırakmaz).
/// `secilenler`: bugünün bütün seçimi; `sonukler`: yakılmamışlar; `siradakiCift`: `aksamCiftYeri` sınırıyla alınan
/// `CiftAnligi.sirasiGelenler`'in sayısı; `oncekiPay`: bugün daha önce ayrılan. Dönen `sonukler` yürüyüşe giren kelimelerdir, `cift`
/// saklanacak paydır.
public func aksamiPaylastir(secilenler: [KelimeAnahtari], sonukler: [KelimeAnahtari], siradakiCift: Int, oncekiPay: Int,
                            sinir: Int = OgrenmeDefteri.aksamSiniri) -> (sonukler: [KelimeAnahtari], cift: Int) {
    let cift = min(aksamCiftYeri(secilen: secilenler.count, sinir: sinir), max(oncekiPay, siradakiCift))
    let girenler = Set(secilenler.prefix(sinir - cift))
    return (sonukler.filter(girenler.contains), cift)
}

/// Kelimelerin arasına çiftleri eşit aralıkla dağıtır; ikisinin de sırası korunur ve yürüyüş bir kelimeyle başlar. Toplam akşam
/// sınırını aşmaz: kelimeler önceliklidir.
public func yuruyuseCiftKat(_ kartlar: [YuruyusKarti], _ ciftler: [YuruyusCifti]) -> [YuruyusOgesi] {
    let kelimeler = kartlar.prefix(OgrenmeDefteri.aksamSiniri), ciftler = ciftler.prefix(OgrenmeDefteri.aksamSiniri - kelimeler.count)
    let toplam = kelimeler.count + ciftler.count
    var c = 0
    return (0..<toplam).map { i in
        // i. karta dek düşen çift payı: çiftler sona yığılmaz.
        if c < (i + 1) * ciftler.count / toplam {
            c += 1
            return .cift(ciftler[c - 1])
        }
        return .kelime(kelimeler[i - c])
    }
}
