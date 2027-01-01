import Foundation

/// Kartın eş/zıt verisi. Gruplarda `yan`: sözcüğün grubundaki yanı.
public struct KartCifti: Equatable, Sendable {
    public let gruplar: [YanliGrup]
    /// Yapay zekâsız gösterilecek Türkçe; bilinmiyorsa nil.
    public let turkce: String?
    /// Türkçe tek sözcüğün değil bir öbeğinse o öbek ("get burnt").
    public let ifade: String?

    public init(gruplar: [YanliGrup], turkce: String?, ifade: String?) {
        self.gruplar = gruplar; self.turkce = turkce; self.ifade = ifade
    }

    /// Yapay zekâsız kartın Türkçesi; yalnız bir öbeğin anlamı biliniyorsa öbekle birlikte ("get burnt: yanmak").
    public var veriAnlami: String? { turkce.map { t in ifade.map { "\($0): \(t)" } ?? t } }
}

/// Kartın "Eş ve zıt" bölümünün bir grubu. `es`: sözcüğün kendi yanındaki öbür sözler, `zit`: karşı yan.
public struct KartCiftGrubu: Identifiable, Equatable, Sendable {
    public let k: String
    public let yan: CiftYani
    public let es: [String]
    public let zit: [String]
    public let esAnlam: String?
    public let zitAnlam: String?
    public let not: String?

    public var id: String { k }

    public init(k: String, yan: CiftYani, es: [String], zit: [String], esAnlam: String? = nil, zitAnlam: String? = nil, not: String? = nil) {
        self.k = k; self.yan = yan; self.es = es; self.zit = zit; self.esAnlam = esAnlam; self.zitAnlam = zitAnlam; self.not = not
    }
}

private func dolu(_ s: String) -> String? { s.isEmpty ? nil : s }

/// `soz`, `sozler`'den birinin tabanı mı ("cold" ile "colder").
private func bicimiMi(_ soz: String, _ sozler: [String], _ dil: any IsaretDili) -> Bool {
    [SozlukTuru.x, .a, .v, .n].contains { tur in
        let c = dil.cekimler(soz, tur: tur)
        return sozler.contains { c.contains($0) }
    }
}

/// İki Türkçe karşılığın ortak bir sözü var mı ("aydınlık, açık" ile "açık").
private func yakinAnlam(_ x: String, _ y: String) -> Bool {
    func karsiliklar(_ s: String) -> Set<String> {
        Set(s.replacingOccurrences(of: #"\(.*?\)"#, with: "", options: .regularExpression).split { ",;/".contains($0) }
            .map { aramaBicimi($0.trimmingCharacters(in: .whitespacesAndNewlines)) }.filter { !$0.isEmpty })
    }
    return !karsiliklar(x).isDisjoint(with: karsiliklar(y))
}

/// Kartın eş/zıt bölümü; yoksa nil. `yuzey`: tıklanan biçim. `isaret`: sözcük metinde işaretliyse anlam oradan gelir ve ortak
/// listedeki öbür anlamlar arkasında kalır; aynı yazılışlı sözcüğün hangi anlamda kullanıldığını (light: hafif, aydınlık) yalnız
/// işaret bilir. `kayit`: okunan hazır metnin kaydı; onun grupları da ortak listeden önce gelir.
public func kartCiftiBul(lemma: String, yuzey: String?, isaret: SozcukIsareti?, kayit: HazirKayit?, dizin: CiftDizini) -> KartCifti? {
    var sozler: [String] = []
    for s in [yuzey, lemma].compactMap({ $0 }).map(ciftSozu) where !s.isEmpty && !sozler.contains(s) { sozler.append(s) }
    let ortak = sozler.flatMap(dizin.bul)
    var gruplar: [YanliGrup] = []
    func ekle(_ g: YanliGrup) { if !gruplar.contains(where: { $0.grup.k == g.grup.k }) { gruplar.append(g) } }

    /// Metnin grubu, metindeki yanlarıyla (kartın rengi sayfadaki izle aynıdır). Ortak listedeki karşılığıyla anlamı yakınsa onun
    /// kimliğini alır ve sözleri de katılır; değilse ayrı bir gruptur, ortaktakini gizlemez.
    func metninGrubu(_ g: MetinGrubu, _ yan: CiftYani, lvl: String? = nil, m: [String]? = nil) {
        let ortakta = dizin.ortakGrup(g), kimlik = dizin.kimlik(g)
        func ortakYani(_ y: CiftYani) -> CiftYani { ortakta?.yan == .b ? y.karsi : y }
        let es = ortak.first {
            $0.grup.k == kimlik && $0.yan == ortakYani(yan) && yakinAnlam($0.grup.turkce($0.yan), g.turkce(yan))
        }?.grup
        func birlesik(_ metinde: [String], _ listede: [String]) -> [String] {
            var sonuc: [String] = [], yerler: [String: Int] = [:]
            for w in metinde + listede {
                if let i = yerler[ciftSozu(w)] { sonuc[i] = w } else { yerler[ciftSozu(w)] = sonuc.count; sonuc.append(w) }
            }
            return sonuc
        }
        ekle(YanliGrup(grup: CiftGrubu(k: es?.k ?? turetilenKimlik(g.a, g.b), a: birlesik(g.a, es?.sozler(ortakYani(.a)) ?? []),
                                       b: birlesik(g.b, es?.sozler(ortakYani(.b)) ?? []), ta: g.ta, tb: g.tb,
                                       lvl: lvl ?? es?.lvl ?? "", m: m ?? es?.m ?? [], n: g.n ?? es?.n), yan: yan))
    }

    var not: SozNotu?, metindeki: String?
    switch isaret {
    case .grup(let g, let yan, let obek)?:
        metninGrubu(g, yan)
        metindeki = obek
    case .not(let n, let obek)?:
        not = n
        metindeki = obek
    case nil: break
    }
    for g in kayit?.g ?? [] {
        if let yan = [CiftYani.a, .b].first(where: { g.sozler($0).contains { sozler.contains(ciftSozu($0)) } }) {
            metninGrubu(g, yan, lvl: kayit?.lvl, m: kayit.map { [$0.id] })
        }
    }
    ortak.forEach(ekle)
    if case .grup? = isaret {} else if not == nil { not = kayit?.v.first { sozler.contains(ciftSozu($0.soz)) } }

    /// Sözcük listede tek başına yoksa ama bir öbeğin ("look for") parçasıysa o öbek; hiçbirinde geçmiyorsa metindeki.
    func ifade(_ liste: [String]) -> String? {
        let hepsi = liste.map(ciftSozu)
        if hepsi.contains(where: { bicimiMi($0, sozler, uygulamaDili) }) { return nil }
        let i = hepsi.firstIndex { w in
            let parcalar = w.split(whereSeparator: \.isWhitespace)
            return parcalar.count > 1 && parcalar.contains { bicimiMi(String($0), sozler, uygulamaDili) }
        }
        return i.map { liste[$0].trimmingCharacters(in: .whitespacesAndNewlines) } ?? metindeki
    }
    if let not { return KartCifti(gruplar: gruplar, turkce: dolu(not.turkce), ifade: ifade([not.soz])) }
    guard let ilk = gruplar.first else { return nil }
    return KartCifti(gruplar: gruplar, turkce: dolu(ilk.grup.turkce(ilk.yan)), ifade: ifade(ilk.grup.sozler(ilk.yan)))
}

public enum KartCiftleri {
    /// Kart açılınca bu kadar grup görünür, gerisi "daha fazla"nın arkasındadır.
    public static let acikGrup = 2

    /// `sozler`: kartın kelimesi ve metindeki biçimi. Gösterecek sözü ve notu olmayan ya da önceki gruplara yeni söz katmayan grup
    /// atılır. Kartın kelimesi çekimliyse ("colder") tabanı da kendisidir.
    public static func gruplar(_ c: KartCifti?, sozler: [String], dil: any IsaretDili) -> [KartCiftGrubu] {
        let kendi = sozler.map(ciftSozu).filter { !$0.isEmpty }
        var gorulen = Set<String>()
        return (c?.gruplar ?? []).compactMap { x in
            let g = x.grup, karsi = x.yan.karsi
            let es = g.sozler(x.yan).filter { !bicimiMi(ciftSozu($0), kendi, dil) }, zit = g.sozler(karsi), not = g.n.flatMap(dolu)
            let izler = es.map { "≈" + ciftSozu($0) } + zit.map { "↔" + ciftSozu($0) }
            let yeni = izler.filter { gorulen.insert($0).inserted }
            guard !yeni.isEmpty || (izler.isEmpty && not != nil) else { return nil }
            return KartCiftGrubu(k: g.k, yan: x.yan, es: es, zit: zit, esAnlam: dolu(g.turkce(x.yan)), zitAnlam: dolu(g.turkce(karsi)), not: not)
        }
    }

    /// Bölümün adı, içinde ne varsa o.
    public static func baslik(_ g: [KartCiftGrubu]) -> String {
        switch (g.contains { !$0.es.isEmpty }, g.contains { !$0.zit.isEmpty }) {
        case (true, true): "Eş ve zıt"
        case (true, false): "Eş anlamlısı"
        case (false, true): "Zıddı"
        case (false, false): "Kullanımı"
        }
    }

    /// Çift sözcüğünün kartı istenirken verilen bağlam: anlamı grubundan belli olsun.
    public static func cumle(_ sozcuk: String, _ g: KartCiftGrubu, dil: any IsaretDili) -> String {
        let (anlam, zitlari, yakinlari) = g.zit.contains(sozcuk) ? (g.zitAnlam, g.es, g.zit) : (g.esAnlam, g.zit, g.es)
        let yakin = yakinlari.first { $0 != sozcuk }
        return [sozcuk + (anlam.map { " (\($0))" } ?? ""), zitlari.first.map { "\(dil.karsitSozu) \($0)" }, yakin.map { "\(dil.yakinSozu) \($0)" }]
            .compactMap { $0 }.joined(separator: ", ")
    }
}
