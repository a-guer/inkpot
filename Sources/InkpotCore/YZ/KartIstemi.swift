import Foundation

public enum KartIstemi {
    static let sistem = """
    Sen bir İngilizce öğretmenisin; Türkçe konuşan bir öğrenci için tek bir sözcüğün kart içeriğini hazırlarsın. Kullanıcı lemmayı, sözcük türünü, ölçünü (İngiliz ya da Amerikan) ve sözcüğün geçtiği cümleyi verir.

    Kurallar:
    - anlam: en çok 40 karakter, tek satır Türkçe anlam; bu cümledeki anlam.
    - aha: en çok 40 karakter; sözcüğün literal anlamı, kökeni ya da parçalarının hikâyesi (örn. unbelievable: "inanılmaz değil"; port: "taşımak"). Yoksa boş dize.
    - okunus: verilen ölçünün IPA okunuşu; eğik çizgiler içinde, vurgulu hece işaretli (örn. /ˈhɒspɪtl/). okunus2: öbür ölçünün IPA'sı yalnızca birincisinden farklıysa; aynıysa ya da emin değilsen null.
    - sayilabilirlik: yalnızca isimlerde "c" (sayılabilir), "u" (sayılamaz) ya da "cu" (iki türlü); diğer türlerde null. cogul: yalnızca sayılabilir isimlerde çoğul biçim (düzensizse de yaz: child → children); diğerlerinde null.
    - fiilBicimleri: yalnızca fiillerde [past, past participle] (go → ["went", "gone"]; düzenli fiilde de yaz: walk → ["walked", "walked"]); diğer türlerde boş dizi. duzensiz: fiilde geçmiş zaman biçimleri düzensizse true (go → went); isimde çoğul düzensizse (düzensiz çoğul: child → children, mouse → mice, sheep → sheep) true; diğer durumlarda false.
    - phrasal: yalnızca phrasal verb lemmalarında (pick up, give in) {ayrilabilir (nesne araya girebiliyor mu: pick it up), kaliplar (en çok 2 örnek kalıp, örn. "pick it up", "pick up the kids")}; diğerlerinde null.
    - parcalar: sözcük birleşik ya da ekli değilse boş dizi. Parçalar biçimbirim tuğlalarıdır: ön ekler, son ekler ve kökler (un-, -able, -ness); Latin ya da Yunan kökleri de olur (port "taşı", spect "bak"). Her parçada anahtar (biçimbirimin küçük harfli kök biçimi), metin (sözcükteki hâli) ve anlam (Türkçe). Phrasal verb'lerde parcalar her zaman boş dizi (pick up iki sözcüktür, tuğla değil).
    - aile: en çok 4 yaygın İngilizce kelime; her biri parçalardan birini taşır. Parça yoksa aynı kökten kelimeler.
    - ornek: kısa, B1 düzeyinde bir İngilizce cümle (en) ve Türkçe çevirisi (tr); gereksizse null.
    - yanlisDost: yalnızca Türkçe konuşanı gerçekten yanıltan bir tuzak varsa, en çok 40 karakter Türkçe (örn. actually: "aslında", "aktüel" değil); yoksa null. Zorlama.
    Yalnızca şemaya uyan JSON döndür.
    """

    static let sema: JSONDegeri = {
        func nesne(_ o: [String: JSONDegeri]) -> JSONDegeri { .nesne(o) }
        func yazi(_ s: String) -> JSONDegeri { .yazi(s) }
        let metin = nesne(["type": yazi("string")])
        func gerekli(_ a: [String]) -> JSONDegeri { .dizi(a.map(yazi)) }
        let parca = nesne([
            "type": yazi("object"),
            "properties": nesne(["anahtar": metin, "metin": metin, "anlam": metin]),
            "required": gerekli(["anahtar", "metin", "anlam"]),
            "additionalProperties": .mantik(false),
        ])
        // Null olabilen alanlar anyOf ile: API tür dizisini ("type": ["string", "null"]) enum ile birlikte
        // reddeder (400); hepsi aynı biçimde yazılır.
        func yaDaNull(_ d: JSONDegeri) -> JSONDegeri { nesne(["anyOf": .dizi([d, nesne(["type": yazi("null")])])]) }
        let ornek = yaDaNull(nesne([
            "type": yazi("object"),
            "properties": nesne(["en": metin, "tr": metin]),
            "required": gerekli(["en", "tr"]),
            "additionalProperties": .mantik(false),
        ]))
        let phrasal = yaDaNull(nesne([
            "type": yazi("object"),
            "properties": nesne(["ayrilabilir": nesne(["type": yazi("boolean")]),
                                 "kaliplar": nesne(["type": yazi("array"), "items": metin])]),
            "required": gerekli(["ayrilabilir", "kaliplar"]),
            "additionalProperties": .mantik(false),
        ]))
        return nesne([
            "type": yazi("object"),
            "properties": nesne([
                "anlam": metin,
                "aha": metin,
                "sayilabilirlik": yaDaNull(nesne([
                    "type": yazi("string"), "enum": .dizi([yazi("c"), yazi("u"), yazi("cu")]),
                ])),
                "okunus": metin,
                "okunus2": yaDaNull(metin),
                "cogul": yaDaNull(metin),
                "fiilBicimleri": nesne(["type": yazi("array"), "items": metin]),
                "duzensiz": nesne(["type": yazi("boolean")]),
                "parcalar": nesne(["type": yazi("array"), "items": parca]),
                "aile": nesne(["type": yazi("array"), "items": metin]),
                "ornek": ornek,
                "phrasal": phrasal,
                "yanlisDost": yaDaNull(metin),
            ]),
            "required": gerekli(["anlam", "aha", "okunus", "okunus2", "sayilabilirlik", "cogul", "fiilBicimleri",
                                  "duzensiz", "phrasal", "parcalar", "aile", "ornek", "yanlisDost"]),
            "additionalProperties": .mantik(false),
        ])
    }()

    public static func istek(anahtar: KelimeAnahtari, tur: SozcukTuru, cumle: String,
                             olcun: Olcun) -> MesajIstegi {
        MesajIstegi(
            model: "claude-haiku-5-5", maxTokens: 8000, system: sistem,
            kullanici: "Lemma: \(anahtar.lemma)\nTür: \(tur.rawValue)\nÖlçün: \(olcun.ad)\nCümle: \(cumle)",
            dusunme: true, efor: "low", jsonSema: sema, zamanAsimi: Cozumleme.zamanAsimi)
    }

    private static func kirp(_ s: String, _ sinir: Int = 40) -> String {
        s.count <= sinir ? s : String(s.prefix(sinir - 1)) + "…"
    }

    public static func ayristir(_ metin: String, tur: SozcukTuru) throws(YZHatasi) -> KartIcerigi {
        var kart: KartIcerigi
        do {
            kart = try JSONDecoder().decode(KartIcerigi.self, from: Data(metin.utf8))
        } catch {
            throw .bicim
        }
        kart.anlam = kirp(kart.anlam)
        kart.aha = kirp(kart.aha)
        kart.yanlisDost = kart.yanlisDost.map { kirp($0) }
        kart.aile = Array(kart.aile.prefix(4))
        kart.fiilBicimleri = Array(kart.fiilBicimleri.prefix(2))
        if var f = kart.phrasal { f.kaliplar = Array(f.kaliplar.prefix(2)); kart.phrasal = f }
        // Türe uymayan alanlar atılır.
        if tur != .isim { kart.sayilabilirlik = nil; kart.cogul = nil }
        if kart.sayilabilirlik == .u { kart.cogul = nil }
        if tur != .fiil { kart.fiilBicimleri = []; kart.phrasal = nil }
        // Düzensiz: fiilde biçimler, isimde çoğul içindir; çoğulsuz isimde ve öteki türlerde anlamsız.
        if tur != .fiil && !(tur == .isim && kart.cogul != nil) { kart.duzensiz = false }
        kart.parcalar = kart.parcalar.map {
            Parca(anahtar: $0.anahtar.lowercased(), metin: $0.metin, anlam: $0.anlam)
        }
        return kart
    }

    public static func getir(anahtar: KelimeAnahtari, tur: SozcukTuru, cumle: String,
                             olcun: Olcun, gonderici: MesajGonderici) async throws -> KartIcerigi {
        var kart = try await bicimdeBirKezDene(gonderici: gonderici,
                                               istek: istek(anahtar: anahtar, tur: tur, cumle: cumle, olcun: olcun),
                                               ayristir: { (m: String) throws(YZHatasi) in try ayristir(m, tur: tur) })
        // Phrasal verb biçimbirim tuğlası almaz (istem de söyler); model yine de verirse atılır: kartın
        // iskeleti phrasal'da parça paneline yer ayırmaz (`kurulusPaneliBeklenir`).
        if anahtar.phrasalMi { kart.parcalar = [] }
        return kart
    }
}
