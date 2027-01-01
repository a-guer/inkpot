import Foundation

public struct SozcukCozumu: Codable, Equatable, Sendable {
    public var i: Int
    public var lemma: String
    public var tur: SozcukTuru
    public var sayilabilirlik: Sayilabilirlik?
    public var duzensiz: Bool
    public var anlamNo: Int
    public var bagli: Int?

    public init(i: Int, lemma: String, tur: SozcukTuru, sayilabilirlik: Sayilabilirlik?, duzensiz: Bool = false,
                anlamNo: Int, bagli: Int?) {
        self.i = i
        self.lemma = lemma
        self.tur = tur
        self.sayilabilirlik = sayilabilirlik
        self.duzensiz = duzensiz
        self.anlamNo = anlamNo
        self.bagli = bagli
    }
}

public struct SayfaCozumu: Codable, Equatable, Sendable {
    public var sozcukler: [SozcukCozumu]

    public init(sozcukler: [SozcukCozumu]) { self.sozcukler = sozcukler }

    /// Sözcüğün anahtarı; ayrık parçacıkta, ona bağlanan fiilin anahtarı.
    public func anahtar(_ i: Int) -> KelimeAnahtari? {
        guard let s = sozcukler.first(where: { $0.i == i }) else { return nil }
        let kaynak = sozcukler.first(where: { $0.bagli == i }) ?? s
        return KelimeAnahtari(lemma: kaynak.lemma, anlamNo: kaynak.anlamNo)
    }
}

/// Önceki sürüm "man--met"i tek sözcük sayıyordu: öyle bir metnin o günden kalan çözümü kaymıştır, kullanılmaz; yoksa sözcüğe
/// yanlış kart ve resim bağlanır. Dosya silinmez, yenisi gelince üstüne yazılır. `sozcukSayisi`: çözümün sözcük sayısı.
public func kaymisCozum(metin: String, sozcukSayisi: Int) -> Bool {
    metin.contains("--") && sozcukSayisi != belirtecle(metin).count(where: \.kelimeMi)
}

public enum Cozumleme {
    /// Haiku çağrılarının duvar saati sınırı: Tailscale gibi tünellerde soket açık kalıp yanıt hiç gelmeyebilir.
    public static let zamanAsimi: Duration = .seconds(45)
    /// Bu kadar sözcükten kısa sayfa ikiye bölünmez.
    static let enKisaBolunen = 8

    static let sistem = """
    Sen bir İngilizce dil çözümleyicisisin. Kullanıcı, bir okuma sayfasındaki sözcükleri "numara:sözcük" biçiminde ve ardından özgün metni verir. Her numara için "s" dizisine, sırayla, tek bir kısa dize yaz; numara atlama, ekleme ya da yineleme.

    Dize biçimi: numara:lemma|kod  ve gerekirse ekler:  |#anlamNo  |>bağlı
    - lemma: sözcüğün sözlük biçimi, küçük harfle. Fiillerde mastar (went → go), isimlerde tekil (children → child), sıfatlarda yalın biçim. Çekimli ya da kısaltılmış biçimleri sözlük biçimine indir. Yazım varyantları tek lemmaya iner ve Amerikan yazımı kanoniktir (colour → color, travelling → travel).
    - kod, isimlerde: c sayılabilir, u sayılamaz, cu iki türlü kullanılan isim. Sayılabilirlik anlama bağlıdır: bu bağlamdaki anlam sayılabilirse c, sayılamazsa u yaz; cu yalnız gerçekten karar veremezsen. Aynı sözcüğün sayılabilirliğe göre ayrışan anlamlarını ayrı anlam say (paper: malzeme u, #1; gazete c, #2).
    - kod, diğerleri: f düzenli fiil, fd düzensiz fiil (lemma mastar), s sıfat, z zarf, w işlev sözcüğü (the, a, of, to, I, which …; be/have/do/will/can gibi yardımcı fiiller yardımcı kullanımda da w), o özel ad (kişi, yer, kurum), n sayı, x diğer.
    - Kısaltmalar (don't, I'm, she'd) tek sözcüktür: w yaz, lemma açık biçimdir (don't → do not). İyelik eki ('s) sözcüğe yapışık kalır, lemma kök isimdir (Ayşe's → ayşe).
    - Yardımcı kullanımdaki fiil w olur; asıl fiil kullanımı normal fiil kodunu ve aynı anlamı taşır.
    - |#anlamNo: yalnızca birbiriyle ilgisiz ya da sayılabilirliğe göre ayrışan anlamları olan sözcüklerde ve bağlama uyan anlam 1 değilse (örn. bank: 1 kıyı, 2 banka → |#2). Aynı anlamın yakın kullanımları için hiç yazma.
    - Phrasal verb: lemma iki kelimelik biçimdir (pick up). Fiil sözcüğünün dizesine |>N ile parçacığın numarasını ekle; parçacığın dizesinde lemma yine aynıdır (pick up), eki yoktur. Bitişik kullanımda da (pick up the kids) ikisi aynı lemmayı taşır. Fiilsiz edat/zarf kullanımı phrasal sayılmaz.
    Örnek: "She picked the kids up." → "0:she|w", "1:pick up|f|>4", "2:the|w", "3:kid|c", "4:pick up|f"
    Yalnızca şemaya uyan JSON döndür.
    """

    static let sema: JSONDegeri = .nesne([
        "type": .yazi("object"),
        "properties": .nesne(["s": .nesne(["type": .yazi("array"), "items": .nesne(["type": .yazi("string")])])]),
        "required": .dizi([.yazi("s")]),
        "additionalProperties": .mantik(false),
    ])

    public static func istek(belirtecler: [Belirtec]) -> MesajIstegi {
        let liste = belirtecler.filter(\.kelimeMi).enumerated()
            .map { "\($0.offset):\($0.element.metin)" }.joined(separator: " ")
        let metin = belirtecler.map(\.metin).joined()
        // Sıkı biçimde 264 sözcük ~3 200 token; 16 000, düşük eforlu düşünmeye de bol pay bırakır.
        return MesajIstegi(
            model: "claude-haiku-5-5", maxTokens: 16000, system: sistem,
            kullanici: "Sözcükler:\n\(liste)\n\nMetin:\n\(metin)",
            dusunme: true, efor: "low", jsonSema: sema, zamanAsimi: zamanAsimi)
    }

    // MARK: Sıkı biçim

    private static let kodlar: [String: (SozcukTuru, Sayilabilirlik?, Bool)] = [
        "c": (.isim, .c, false), "u": (.isim, .u, false), "cu": (.isim, .cu, false),
        "f": (.fiil, nil, false), "fd": (.fiil, nil, true), "s": (.sifat, nil, false),
        "z": (.zarf, nil, false), "w": (.islev, nil, false), "o": (.ozelAd, nil, false),
        "n": (.sayi, nil, false), "x": (.diger, nil, false),
    ]

    private static func kod(_ tur: SozcukTuru, _ sayilabilirlik: Sayilabilirlik?, _ duzensiz: Bool) -> String {
        switch tur {
        case .isim: (sayilabilirlik ?? .c).rawValue
        case .fiil: duzensiz ? "fd" : "f"
        case .sifat: "s"
        case .zarf: "z"
        case .islev: "w"
        case .ozelAd: "o"
        case .sayi: "n"
        case .diger: "x"
        }
    }

    /// Çözümün sıkı biçimdeki yanıt metni (sınamalar ve boy ölçümü için).
    static func yanitMetni(_ sozcukler: [SozcukCozumu]) -> String {
        let ogeler = sozcukler.map { s in
            var d = "\(s.i):\(s.lemma)|\(kod(s.tur, s.sayilabilirlik, s.duzensiz))"
            if s.anlamNo != 1 { d += "|#\(s.anlamNo)" }
            if let b = s.bagli { d += "|>\(b)" }
            return d
        }
        let e = JSONEncoder()
        e.outputFormatting = [.withoutEscapingSlashes]
        return String(decoding: (try? e.encode(["s": ogeler])) ?? Data(), as: UTF8.self)
    }

    private struct Yanit: Decodable { let s: [String] }

    /// `sira`: kaydın dizideki yeri; "numara:" öneki yoksa numara odur (canlıda model öneki sık atlıyor).
    private static func oge(_ d: String, sira: Int) -> SozcukCozumu? {
        let i: Int
        let govde: Substring
        if let iki = d.firstIndex(of: ":"), let n = Int(d[..<iki].trimmingCharacters(in: .whitespaces)) {
            i = n
            govde = d[d.index(after: iki)...]
        } else {
            i = sira
            govde = d[...]
        }
        let alanlar = govde.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard alanlar.count >= 2, !alanlar[0].isEmpty, let (tur, sayilabilirlik, duzensiz) = kodlar[alanlar[1]] else { return nil }
        var anlamNo = 1
        var bagli: Int?
        for ek in alanlar.dropFirst(2) {
            if ek.hasPrefix("#") {
                guard let n = Int(ek.dropFirst()), n >= 1 else { return nil }
                anlamNo = n
            } else if ek.hasPrefix(">") {
                // Okunamayan bağ sayfayı düşürmez.
                bagli = Int(ek.dropFirst())
            }
        }
        return SozcukCozumu(i: i, lemma: alanlar[0].lowercased(), tur: tur, sayilabilirlik: sayilabilirlik, duzensiz: duzensiz,
                            anlamNo: anlamNo, bagli: bagli)
    }

    /// Sıkı biçimi çözer. Sayı, numara ya da tür tutmazsa `.bicim`; geçersiz bağ (aralık dışı ya da
    /// kendine) yalnız atılır.
    public static func ayristir(_ metin: String, kelimeSayisi: Int) throws(YZHatasi) -> SayfaCozumu {
        let yanit: Yanit
        do {
            yanit = try JSONDecoder().decode(Yanit.self, from: Data(metin.utf8))
        } catch {
            throw .bicim
        }
        var sozcukler: [SozcukCozumu] = []
        for (sira, d) in yanit.s.enumerated() {
            guard let s = oge(d, sira: sira) else { throw .bicim }
            sozcukler.append(s)
        }
        guard sozcukler.count == kelimeSayisi, Set(sozcukler.map(\.i)) == Set(0..<kelimeSayisi) else { throw .bicim }
        sozcukler.sort { $0.i < $1.i }
        for k in sozcukler.indices {
            if let b = sozcukler[k].bagli, !(0..<kelimeSayisi).contains(b) || b == sozcukler[k].i {
                sozcukler[k].bagli = nil
            }
        }
        return SayfaCozumu(sozcukler: sozcukler)
    }

    // MARK: Çağrı

    /// Sayfayı çözer. `.bicim` ya da `.kesildi` bir kez yeniden denenir; yine olmazsa sayfa (yeterince
    /// uzunsa) cümle sınırında ikiye bölünüp yarılar ayrı çözülür. Yarılar arası ayrılabilen fiil bağı yitebilir.
    public static func coz(belirtecler: [Belirtec], gonderici: MesajGonderici) async throws -> SayfaCozumu {
        do {
            return try await tekParca(belirtecler, gonderici: gonderici)
        } catch let h as YZHatasi where h == .kesildi || h == .bicim {
            guard belirtecler.filter(\.kelimeMi).count >= enKisaBolunen else { throw h }
            let (a, b) = yariyaBol(belirtecler)
            let ilk = try await tekParca(a, gonderici: gonderici)
            let ikinci = try await tekParca(b, gonderici: gonderici)
            let kayma = a.filter(\.kelimeMi).count
            let kaydirilmis = ikinci.sozcukler.map { s in
                SozcukCozumu(i: s.i + kayma, lemma: s.lemma, tur: s.tur, sayilabilirlik: s.sayilabilirlik, duzensiz: s.duzensiz,
                             anlamNo: s.anlamNo, bagli: s.bagli.map { $0 + kayma })
            }
            return SayfaCozumu(sozcukler: ilk.sozcukler + kaydirilmis)
        }
    }

    private static func tekParca(_ belirtecler: [Belirtec], gonderici: MesajGonderici) async throws -> SayfaCozumu {
        let sayi = belirtecler.filter(\.kelimeMi).count
        return try await bicimdeBirKezDene(gonderici: gonderici, istek: istek(belirtecler: belirtecler), kesildiDe: true) {
            (m: String) throws(YZHatasi) in try ayristir(m, kelimeSayisi: sayi)
        }
    }

    /// Belirteçleri, sözcük sayısının yarısına en yakın cümle sonunda böler; cümle sonu yoksa tam ortada.
    /// İki yarı art arda eklenince özgün belirteçler çıkar.
    static func yariyaBol(_ belirtecler: [Belirtec]) -> ([Belirtec], [Belirtec]) {
        let toplam = belirtecler.filter(\.kelimeMi).count
        let hedef = toplam / 2
        var enIyi: (kesim: Int, uzaklik: Int)?
        var ortaKesim = belirtecler.count
        var sayac = 0
        for (t, b) in belirtecler.enumerated() {
            if b.kelimeMi {
                if sayac == hedef, ortaKesim == belirtecler.count { ortaKesim = t }
                sayac += 1
            } else if b.metin.contains(where: { ".!?…".contains($0) }), sayac > 0, sayac < toplam {
                let uzaklik = abs(sayac - hedef)
                if enIyi.map({ uzaklik < $0.uzaklik }) ?? true { enIyi = (t + 1, uzaklik) }
            }
        }
        // Cümle sonu, yarılardan biri dörtte birin altına düşmüyorsa yeğlenir.
        let kesim = enIyi.flatMap { $0.uzaklik <= toplam / 4 ? $0.kesim : nil } ?? ortaKesim
        return (Array(belirtecler[..<kesim]), Array(belirtecler[kesim...]))
    }
}
