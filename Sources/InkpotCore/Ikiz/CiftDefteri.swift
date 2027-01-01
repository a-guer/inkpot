import Foundation

// MARK: Dosyalar

/// Çözülemeyen öğesi atlanan dizi. `kayipli`: atlanan oldu; dosya yeniden yazılınca kaybolacağı için önce kopyası alınır.
struct EsnekDizi<Oge: Codable & Sendable>: Codable, Sendable {
    var ogeler: [Oge]
    var kayipli = false

    init(_ ogeler: [Oge]) { self.ogeler = ogeler }

    init(from decoder: any Decoder) throws {
        var c = try decoder.unkeyedContainer()
        ogeler = []
        while !c.isAtEnd {
            if let x = try? Oge(from: try c.superDecoder()) { ogeler.append(x) } else { kayipli = true }
        }
    }

    func encode(to encoder: any Encoder) throws { try ogeler.encode(to: encoder) }
}

/// `yol.json`'un girdisi: okunan hazır metin.
struct OkunanMetin: Codable, Sendable {
    let ikizId: String
    let tarih: Date
    let dogru: Int
    let cevaplanan: Int
}

extension OkunanMetin {
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(ikizId: try c.decode(String.self, forKey: .ikizId), tarih: try c.decode(Date.self, forKey: .tarih),
                  dogru: try c.decodeIfPresent(Int.self, forKey: .dogru) ?? 0, cevaplanan: try c.decodeIfPresent(Int.self, forKey: .cevaplanan) ?? 0)
    }
}

/// `ciftler.json`'un girdisi: bir çiftin zamanlaması, kelimelerle aynı zamanlayıcı.
struct CiftKaydi: Codable, Equatable, Sendable {
    let kimlik: String
    var fsrs: FSRSDurumu
    var ardisikBasari: Int
    var gecmis: [Tekrar]
    /// Yürüyüşte yakıldığı son gün (`Zamanlayici.gun`).
    var yandi: String?
    /// Ortak listede (`kelimeler.json`) olmayan grubun içeriği.
    var cift: CiftGrubu?
}

extension CiftKaydi {
    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(kimlik: try c.decode(String.self, forKey: .kimlik), fsrs: try c.decode(FSRSDurumu.self, forKey: .fsrs),
                  ardisikBasari: try c.decodeIfPresent(Int.self, forKey: .ardisikBasari) ?? 0,
                  gecmis: try c.decodeIfPresent([Tekrar].self, forKey: .gecmis) ?? [], yandi: try c.decodeIfPresent(String.self, forKey: .yandi),
                  cift: try c.decodeIfPresent(CiftGrubu.self, forKey: .cift))
    }
}

protocol CiftDefteriDosyasi: Codable, Sendable {
    associatedtype Oge: Codable & Sendable
    static var dosya: DepoDosyasi { get }
    var dizi: EsnekDizi<Oge> { get }
}

struct YolDosyasi: CiftDefteriDosyasi {
    static let dosya = DepoDosyasi.yol
    var surum: Int?
    var okunanlar: EsnekDizi<OkunanMetin>
    var dizi: EsnekDizi<OkunanMetin> { okunanlar }
}

struct CiftDosyasi: CiftDefteriDosyasi {
    static let dosya = DepoDosyasi.ciftler
    var surum: Int?
    var kayitlar: EsnekDizi<CiftKaydi>
    var dizi: EsnekDizi<CiftKaydi> { kayitlar }
}

// MARK: Defter

/// Yolun ve çiftlerin defteri: `yol.json` (okunan metinler), `ciftler.json` (tekrar zamanlaması). Yalnız yazar; okuyan işlevler her
/// yazıştan sonra dönen `CiftAnligi`'ndedir. Yazanlar tek sıradan geçer, gerekirse kendileri yükler; bellek hep diskte yazılmış
/// olanı yansıtır.
public actor CiftDefteri {
    private static let surum = 1

    private let depo: Depo
    private let veri: IkizVerisi
    private let takvim: Calendar
    private var anlik: CiftAnligi?
    private var okunanlar: [String: OkunanMetin] = [:]

    private var mesgul = false
    private var bekleyenler: [CheckedContinuation<Void, Never>] = []

    public init(depo: Depo, veri: IkizVerisi, takvim: Calendar = .current) {
        self.depo = depo
        self.veri = veri
        self.takvim = takvim
    }

    private func kilitAl() async {
        guard mesgul else {
            mesgul = true
            return
        }
        await withCheckedContinuation { bekleyenler.append($0) }
    }

    private func kilitBirak() {
        if bekleyenler.isEmpty { mesgul = false } else { bekleyenler.removeFirst().resume() }
    }

    // MARK: Yükleme

    /// Açılış kararı: okunmuş hazır metin var mı. Yalnız depodaki `yol.json`'a bakar; taşımaz, yazmaz, hatada false.
    public func okunanVarMi() async -> Bool {
        guard let ham = await depo.dosyayaBak(.yol), let d = try? Depo.cozucu().decode(YolDosyasi.self, from: ham),
              d.surum ?? Self.surum <= Self.surum else { return false }
        return !d.okunanlar.ogeler.isEmpty
    }

    /// Bir kez okur. Başarısız yükleme (okunamayan ya da daha yeni sürümlü dosya, `yeniSurum`) fırlatır; yeniden denenebilir, hiçbir
    /// şey yazılmaz.
    @discardableResult
    public func yukle() async throws -> CiftAnligi {
        await kilitAl()
        defer { kilitBirak() }
        return try await yuklu()
    }

    /// Kilit altında çağrılır.
    private func yuklu() async throws -> CiftAnligi {
        if let anlik { return anlik }
        async let ciftler = veri.ciftler(), sozluk = veri.sozluk()
        let dizin = CiftDizini(gruplar: try await ciftler, sozluk: try await sozluk)
        let okunan = try await oku(YolDosyasi.self), kayitlar = try await oku(CiftDosyasi.self)
        okunanlar = Dictionary(okunan.map { ($0.ikizId, $0) }, uniquingKeysWith: { _, son in son })
        let yeni = CiftAnligi(dizin: dizin, okunanlar: okunanlar.mapValues(\.tarih),
                              kayitlar: Dictionary(kayitlar.map { ($0.kimlik, $0) }, uniquingKeysWith: { _, son in son }))
        anlik = yeni
        return yeni
    }

    /// Biçimi yanlış dosya kenara alınır; çözülemeyen girdi atlanır, atlanan varsa önce dosyanın kopyası alınır.
    private func oku<D: CiftDefteriDosyasi>(_ tur: D.Type) async throws -> [D.Oge] {
        guard let ham = try await depo.dosyaOkuAtar(D.dosya) else { return [] }
        if let surum = (try? Depo.cozucu().decode(SurumBasligi.self, from: ham))?.surum, surum > Self.surum {
            try await depo.yedekle(D.dosya)
            throw OgrenmeDefteriHatasi.yeniSurum(surum)
        }
        guard let d = try? Depo.cozucu().decode(D.self, from: ham) else {
            try await depo.kenaraAl(D.dosya)
            return []
        }
        if d.dizi.kayipli { try await depo.yedekle(D.dosya) }
        return d.dizi.ogeler
    }

    // MARK: Yazma

    /// Depo'nun biçimi; `/` kaçışsız yazılır, dosya Linux sürümününkiyle bayt bayt aynıdır.
    static func kodla(_ d: some Encodable) throws -> Data {
        let e = Depo.kodlayici()
        e.outputFormatting.insert(.withoutEscapingSlashes)
        return try e.encode(d)
    }

    private func yaz<D: CiftDefteriDosyasi>(_ d: D) async throws {
        let ham: Data
        do { ham = try Self.kodla(d) } catch { throw DepoHatasi.yazilamadi(D.dosya.rawValue) }
        try await depo.dosyaKaydet(ham, D.dosya)
    }

    private func kayitlariYaz(_ yeni: CiftAnligi) async throws {
        try await yaz(CiftDosyasi(surum: Self.surum, kayitlar: EsnekDizi(yeni.kayitlar.values.sorted { utf16Once($0.kimlik, $1.kimlik) })))
        anlik = yeni
    }

    /// Zamanlaması olmayan gruplar ilk bakışla girer (yarın sırası gelir); olanlar değişmez.
    private func ekli(_ a: CiftAnligi, _ gruplar: [MetinGrubu], lvl: String?, simdi: Date) -> CiftAnligi {
        var yeni = a
        for g in gruplar {
            let kimlik = a.dizin.kimlik(g)
            guard !g.a.isEmpty, yeni.kayitlar[kimlik] == nil else { continue }
            yeni.kayitlar[kimlik] = CiftKaydi(kimlik: kimlik, fsrs: Zamanlayici.ilk(.unuttu, simdi: simdi, takvim: takvim), ardisikBasari: 0,
                                              gecmis: [Tekrar(tarih: simdi, not: .unuttu, kaynak: .ilkBakis)], cift: a.dizin.saklanan(g, lvl: lvl))
        }
        return yeni
    }

    /// "Okudum": metin okunmuş sayılır, çiftleri tekrara girer.
    @discardableResult
    public func okundu(_ ikizId: String, sonuc: AlistirmaSonucu, simdi: Date) async throws -> CiftAnligi {
        await kilitAl()
        defer { kilitBirak() }
        let once = try await yuklu(), kayit = try await veri.metin(ikizId)
        var yeni = ekli(once, kayit?.g ?? [], lvl: kayit?.lvl, simdi: simdi)
        // Önce çiftler: arada kesilirse metin okunmamış görünür ve "Okudum" yinelenebilir; tersi çiftleri yitirirdi.
        if yeni.kayitlar.count != once.kayitlar.count { try await kayitlariYaz(yeni) }
        var okunan = okunanlar
        okunan[ikizId] = OkunanMetin(ikizId: ikizId, tarih: simdi, dogru: sonuc.dogru, cevaplanan: sonuc.cevaplanan)
        try await yaz(YolDosyasi(surum: Self.surum, okunanlar: EsnekDizi(okunan.values.sorted { utf16Once($0.ikizId, $1.ikizId) })))
        okunanlar = okunan
        yeni.okunanlar[ikizId] = simdi
        anlik = yeni
        return yeni
    }

    /// Kullanıcının kendi metnindeki çiftler tekrara girer; yol değişmez. `lvl` bilinmiyorsa sözlükteki düzey yazılır.
    @discardableResult
    public func ekle(_ gruplar: [MetinGrubu], lvl: String?, simdi: Date) async throws -> (CiftAnligi, eklenen: Int) {
        await kilitAl()
        defer { kilitBirak() }
        let once = try await yuklu(), yeni = ekli(once, gruplar, lvl: lvl, simdi: simdi)
        let sayi = yeni.kayitlar.count - once.kayitlar.count
        if sayi > 0 { try await kayitlariYaz(yeni) }
        return (yeni, sayi)
    }

    /// Yürüyüş yanıtı: günde bir kez not olur; hatırlanan çiftin lambası bugün zaten notlanmış olsa da yanar.
    @discardableResult
    public func cevap(_ kimlik: String, hatirladi: Bool, simdi: Date) async throws -> CiftAnligi {
        await kilitAl()
        defer { kilitBirak() }
        var yeni = try await yuklu()
        guard var kayit = yeni.kayitlar[kimlik] else { return yeni }
        if !kayit.gecmis.bugunNotlandi(simdi: simdi, takvim: takvim) {
            let not: Not = hatirladi ? .iyi : .unuttu
            kayit.fsrs = Zamanlayici.sonraki(kayit.fsrs, not: not, simdi: simdi, takvim: takvim)
            kayit.ardisikBasari = hatirladi ? kayit.ardisikBasari + 1 : 0
            kayit.gecmis.tekrarEkle(Tekrar(tarih: simdi, not: not, kaynak: .yuruyus))
        }
        if hatirladi { kayit.yandi = Zamanlayici.gun(simdi, takvim: takvim) }
        guard kayit != yeni.kayitlar[kimlik] else { return yeni }
        yeni.kayitlar[kimlik] = kayit
        try await kayitlariYaz(yeni)
        return yeni
    }
}
