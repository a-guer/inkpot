import Foundation

public struct KelimeAnahtari: Hashable, Codable, Sendable, CustomStringConvertible {
    public let lemma: String
    public let anlamNo: Int

    public init(lemma: String, anlamNo: Int) {
        self.lemma = lemma.lowercased()
        self.anlamNo = anlamNo
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(lemma: try c.decode(String.self, forKey: .lemma),
                  anlamNo: try c.decode(Int.self, forKey: .anlamNo))
    }

    public var description: String { "\(lemma)#\(anlamNo)" }

    /// Phrasal verb gibi çok sözcüklü lemma (`pick up`).
    public var phrasalMi: Bool { lemma.contains(" ") }

    /// Phrasal lemmanın parçacığı (son sözcük: `pick up` → `up`); tek sözcüklü lemmada nil.
    public var parcacik: String? { phrasalMi ? lemma.split(separator: " ").last.map(String.init) : nil }
}

/// İsmin sayılabilirliği: c sayılabilir, u sayılamaz, cu ikisi de.
public enum Sayilabilirlik: String, Codable, Sendable { case c, u, cu }

public enum SozcukTuru: String, Codable, Sendable {
    case isim, fiil, sifat, zarf, islev, ozelAd, sayi, diger

    /// Bu tür resim alır mı: işlev sözcüğü, özel ad ve sayı çizilmez. Çizim isteyen (`KelimeServisi`),
    /// okumada resim gösteren (`resimliMetin`), kartın resim alanı ve "Resmi yeniden çiz" hep bu tek
    /// kuralı sorar; kopyalar birbirinden kaymasın.
    public var cizilir: Bool {
        switch self {
        case .islev, .ozelAd, .sayi: false
        case .isim, .fiil, .sifat, .zarf, .diger: true
        }
    }
}

public struct Parca: Codable, Equatable, Sendable {
    public var anahtar: String
    public var metin: String
    public var anlam: String

    public init(anahtar: String, metin: String, anlam: String) {
        self.anahtar = anahtar; self.metin = metin; self.anlam = anlam
    }
}

public struct Ornek: Codable, Equatable, Sendable {
    public var en: String
    public var tr: String

    public init(en: String, tr: String) { self.en = en; self.tr = tr }
}

public struct PhrasalBilgisi: Codable, Equatable, Sendable {
    public var ayrilabilir: Bool
    public var kaliplar: [String]

    public init(ayrilabilir: Bool, kaliplar: [String] = []) {
        self.ayrilabilir = ayrilabilir; self.kaliplar = kaliplar
    }
}

public struct KartIcerigi: Codable, Equatable, Sendable {
    public var anlam: String
    public var aha: String
    public var okunus: String
    public var okunus2: String?
    /// `okunus`'un ölçünü: kart yapılırken seçili olan ölçün (`okunus2` öbürününkidir). Eski kayıtta alan
    /// yoktur ve İngiliz çözülür (ölçün ayarı gelmeden önce kartlar hep İngiliz istenirdi). İsteğe bağlı değil:
    /// "yok" ile "İngiliz" ayrı iki hâl olsaydı kaydet–oku gidiş-dönüşü nil'i İngiliz'e çevirirdi.
    public var okunusOlcun: Olcun
    public var sayilabilirlik: Sayilabilirlik?
    public var cogul: String?
    public var fiilBicimleri: [String]
    public var duzensiz: Bool
    public var phrasal: PhrasalBilgisi?
    public var parcalar: [Parca]
    public var aile: [String]
    public var ornek: Ornek?
    public var yanlisDost: String?

    public init(anlam: String, aha: String, okunus: String, okunus2: String? = nil,
                okunusOlcun: Olcun = .gb, sayilabilirlik: Sayilabilirlik? = nil, cogul: String? = nil,
                fiilBicimleri: [String] = [], duzensiz: Bool = false, phrasal: PhrasalBilgisi? = nil,
                parcalar: [Parca] = [], aile: [String] = [], ornek: Ornek? = nil, yanlisDost: String? = nil) {
        self.anlam = anlam; self.aha = aha; self.okunus = okunus; self.okunus2 = okunus2
        self.okunusOlcun = okunusOlcun; self.sayilabilirlik = sayilabilirlik; self.cogul = cogul
        self.fiilBicimleri = fiilBicimleri; self.duzensiz = duzensiz; self.phrasal = phrasal
        self.parcalar = parcalar; self.aile = aile; self.ornek = ornek; self.yanlisDost = yanlisDost
    }

    private enum CodingKeys: String, CodingKey {
        case anlam, aha, okunus, okunus2, okunusOlcun, sayilabilirlik, cogul, fiilBicimleri, duzensiz, phrasal
        case parcalar, aile, ornek, yanlisDost
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        anlam = try c.decode(String.self, forKey: .anlam)
        aha = try c.decode(String.self, forKey: .aha)
        okunus = try c.decode(String.self, forKey: .okunus)
        okunus2 = try c.decodeIfPresent(String.self, forKey: .okunus2)
        okunusOlcun = try c.decodeIfPresent(Olcun.self, forKey: .okunusOlcun) ?? .gb
        sayilabilirlik = try c.decodeIfPresent(Sayilabilirlik.self, forKey: .sayilabilirlik)
        cogul = try c.decodeIfPresent(String.self, forKey: .cogul)
        fiilBicimleri = try c.decodeIfPresent([String].self, forKey: .fiilBicimleri) ?? []
        duzensiz = try c.decodeIfPresent(Bool.self, forKey: .duzensiz) ?? false
        phrasal = try c.decodeIfPresent(PhrasalBilgisi.self, forKey: .phrasal)
        parcalar = try c.decodeIfPresent([Parca].self, forKey: .parcalar) ?? []
        aile = try c.decodeIfPresent([String].self, forKey: .aile) ?? []
        ornek = try c.decodeIfPresent(Ornek.self, forKey: .ornek)
        yanlisDost = try c.decodeIfPresent(String.self, forKey: .yanlisDost)
    }
}

public struct CizimKaydi: Codable, Equatable, Sendable {
    public var dosya: String
    public var teknik: String
    public var sahne: String
    public var kopru: String?
    public var tarih: Date

    public init(dosya: String, teknik: String, sahne: String, kopru: String? = nil, tarih: Date) {
        self.dosya = dosya; self.teknik = teknik; self.sahne = sahne
        self.kopru = kopru; self.tarih = tarih
    }
}

public struct KelimeKaydi: Codable, Equatable, Identifiable, Sendable {
    public var id: KelimeAnahtari
    public var tur: SozcukTuru
    public var kart: KartIcerigi?
    public var cizimler: [CizimKaydi]
    public var eklenme: Date
    /// `true`: tür çözümlemeden geldi (gerçek `diger` dahil). `nil` (Plan 1 dosyası) ya da `false`:
    /// `diger` yüzey biçiminin yer tutucusu olabilir (K14).
    public var turBelli: Bool?

    public init(id: KelimeAnahtari, tur: SozcukTuru, kart: KartIcerigi? = nil,
                cizimler: [CizimKaydi] = [], eklenme: Date, turBelli: Bool? = nil) {
        self.id = id; self.tur = tur; self.kart = kart
        self.cizimler = cizimler; self.eklenme = eklenme; self.turBelli = turBelli
    }

    public var turBiliniyor: Bool { tur != .diger || turBelli == true }

    public var guncelCizim: CizimKaydi? { cizimler.last }
}
