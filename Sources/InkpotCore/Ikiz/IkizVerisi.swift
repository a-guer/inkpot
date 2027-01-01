import Foundation

public enum IkizHatasi: Error, Equatable, Sendable {
    case dosyaYok(String)
    /// Dosya okundu ama biçimi beklenen değil.
    case bicim(String)
}

/// İki uygulamada da aynıdır ve değişmez: değişirse açılmış metinlerin konum, çözüm ve kolay sayfa kayıtları sahipsiz kalır.
private let kimlikTohumu = "inkpot-ikiz"

/// Hazır metnin `Metin.id`'si: `ikizId`'den türer, her kurulumda aynıdır (UUID 8. sürüm).
public func ikizKimligi(_ ikizId: String) -> UUID {
    var b = [kararliOzet("\(kimlikTohumu):\(ikizId)"), kararliOzet("\(ikizId):\(kimlikTohumu)")]
        .flatMap { ozet in (0..<8).map { UInt8(truncatingIfNeeded: ozet >> (56 - 8 * UInt64($0))) } }
    b[6] = b[6] & 0x0F | 0x80
    b[8] = b[8] & 0x3F | 0x80
    return UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]))
}

/// Uygulamayla gelen hazır metin ve eş/zıt verisi. Dosya ilk istenince bir kez okunur; aynı anda gelen istekler aynı okumayı
/// bekler. Başarısız okuma önbellekte kalmaz: yeniden denenebilir.
public actor IkizVerisi {
    private let getir: @Sendable (String) throws -> Data
    /// Dosya adı → okuması. Her dosyanın tek türü vardır.
    private var dosyalar: [String: Task<any Sendable, any Error>] = [:]

    public init(klasor: URL?) {
        getir = { ad in
            guard let url = klasor?.appendingPathComponent(ad), let veri = try? Data(contentsOf: url) else { throw IkizHatasi.dosyaYok(ad) }
            return veri
        }
    }

    public init(oku: @escaping @Sendable (String) throws -> Data) { getir = oku }

    private func oku<T: Sendable>(_ ad: String, _ coz: @escaping @Sendable (Data) throws -> T) async throws -> T {
        let okuma: Task<any Sendable, any Error>
        if let suren = dosyalar[ad] { okuma = suren } else {
            let getir = getir
            okuma = Task.detached(priority: .userInitiated) {
                let veri = try getir(ad)
                do { return try coz(veri) } catch { throw IkizHatasi.bicim(ad) }
            }
            dosyalar[ad] = okuma
        }
        do {
            guard let sonuc = try await okuma.value as? T else { throw IkizHatasi.bicim(ad) }
            return sonuc
        } catch {
            if dosyalar[ad] == okuma { dosyalar[ad] = nil }
            throw error
        }
    }

    private func json<T: Decodable & Sendable>(_ ad: String) async throws -> T {
        try await oku(ad) { try JSONDecoder().decode(T.self, from: $0) }
    }

    /// Yolun metinleri, A1'den C1'e okuma sırasıyla.
    public func yolListesi() async throws -> [YolSatiri] { try await json("yol.json") }
    public func kitaplikListesi() async throws -> [HazirSatir] { try await json("kutuphane.json") }
    public func ciftler() async throws -> [CiftGrubu] { try await json("kelimeler.json") }
    public func baglantilar() async throws -> [DisBaglanti] { try await json("baglantilar.json") }
    public func sayilar() async throws -> IkizSayilari { try await json("sayi.json") }
    /// Sıklık bantları (`YuzdeTahmini`).
    public func bantlar() async throws -> BantTablosu { try await json("bantlar.json") }
    /// Otomatik işaretleyicinin sözlüğü.
    public func sozluk() async throws -> IsaretSozlugu {
        try await oku("sozluk.txt") { IsaretSozlugu(String(decoding: $0, as: UTF8.self), dil: uygulamaDili) }
    }

    private func yeri(_ ikizId: String) async throws -> (kaynak: MetinKaynagi, dosya: String)? {
        if let y = try await yolListesi().first(where: { $0.id == ikizId }) { return (.yol, "\(y.lvl.lowercased()).json") }
        guard let f = try await kitaplikListesi().first(where: { $0.id == ikizId })?.f else { return nil }
        return (.hazir, "\(f).json")
    }

    private func kayit(_ ikizId: String, _ dosya: String) async throws -> HazirKayit? {
        let hepsi: [HazirKayit] = try await json(dosya)
        return hepsi.first { $0.id == ikizId }
    }

    /// Metnin bütün kaydı; veride yoksa nil.
    public func metin(_ ikizId: String) async throws -> HazirKayit? {
        guard let yer = try await yeri(ikizId) else { return nil }
        return try await kayit(ikizId, yer.dosya)
    }

    /// Hazır metinden sıradan bir `Metin`; veride yoksa nil. İlk sayfa başlık satırıyla başlar: okuyucu onu gövdeden atıp başlıkta
    /// gösterir. Satır sayfalara bölündükten sonra eklenir ki uzun ilk paragraf onu tek başına bırakmasın.
    public func metniYap(_ ikizId: String, simdi: Date) async throws -> Metin? {
        guard let yer = try await yeri(ikizId), let kayit = try await kayit(ikizId, yer.dosya) else { return nil }
        var sayfalar = sayfalaraBol(duzGovde(kayit).joined(separator: "\n\n"))
        let baslik = kayit.t.trimmingCharacters(in: .whitespacesAndNewlines)
        if sayfalar.isEmpty { sayfalar = [baslik] } else { sayfalar[0] = "\(baslik)\n\n\(sayfalar[0])" }
        return Metin(id: ikizKimligi(ikizId), baslik: metinBasligi(kayit.t), kaynak: yer.kaynak, sayfalar: sayfalar, eklenme: simdi,
                     adres: kayit.kunye.adres == nil ? nil : kayit.url, ikizId: ikizId)
    }
}
