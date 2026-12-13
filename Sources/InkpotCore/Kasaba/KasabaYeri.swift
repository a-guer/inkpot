import Foundation

/// Bir kelimenin kasabadaki yeri (§5.5): sayılabilir isimler sol sırada ev, sayılamaz isimler sağ sırada
/// vitrin, iki türlü isimler köşe başında bina, fiiller limanda tekne, sıfat/zarf/diğer pazarda tezgâh.
public enum KasabaYeri: String, Codable, Sendable { case sayilabilirSira, sayilamazSira, koseBasi, liman, pazar }

/// İsim c (ya da bilinmiyor) -> sayılabilir sıra, u -> sayılamaz sıra, cu -> köşe başı; fiil -> liman;
/// sıfat, zarf, diğer -> pazar; işlev, özel ad, sayı -> yok. Türü belli olmayan kayıt buraya gelmeden
/// süzülür (K14). Sayılabilirlik anlam kaydınındır: çağıran kartın değerini verir (§5.2).
public func kasabaYeri(tur: SozcukTuru, sayilabilirlik: Sayilabilirlik?) -> KasabaYeri? {
    switch tur {
    case .isim:
        switch sayilabilirlik {
        case .u: .sayilamazSira
        case .cu: .koseBasi
        case .c, nil: .sayilabilirSira
        }
    case .fiil: .liman
    case .sifat, .zarf, .diger: .pazar
    case .islev, .ozelAd, .sayi: nil
    }
}

// MARK: Kart satırı (R2-16)

/// Kelime kartındaki "kasabada nerede" satırı: `onEk`, vurgulu `vurgu` ("a/an", "some" ya da parçacık),
/// `sonEk`; SF Symbol `simge`.
public struct KartYeriSatiri: Equatable, Sendable {
    public let onEk: String
    public let vurgu: String?
    public let sonEk: String
    public let simge: String

    public init(onEk: String, vurgu: String?, sonEk: String, simge: String) {
        self.onEk = onEk; self.vurgu = vurgu; self.sonEk = sonEk; self.simge = simge
    }
}

/// Kasabada yeri olmayan kelimede satır yok; resmi henüz yoksa "yerleşecek". `parcacik` (phrasal verb'ün
/// iskelesi) ve `duzensiz` (mor yelken) yalnız limanda kullanılır.
public func kartYeriSatiri(_ yer: KasabaYeri?, cizimVar: Bool, parcacik: String?, duzensiz: Bool) -> KartYeriSatiri? {
    guard let yer else { return nil }
    guard cizimVar else {
        return KartYeriSatiri(onEk: "Resmi gelince kasabana yerleşecek", vurgu: nil, sonEk: "", simge: "house")
    }
    switch yer {
    case .sayilabilirSira:
        return KartYeriSatiri(onEk: "Kasabanda ", vurgu: "a/an", sonEk: " sırasına taşındı", simge: "house.fill")
    case .sayilamazSira:
        return KartYeriSatiri(onEk: "Kasabanda ", vurgu: "some", sonEk: " vitrinine yerleşti", simge: "storefront.fill")
    case .koseBasi:
        return KartYeriSatiri(onEk: "Kasabanda köşe başına yerleşti (a/an ve some)", vurgu: nil, sonEk: "",
                              simge: "building.2.fill")
    case .liman:
        let tekne = duzensiz ? "mor yelkenli tekne oldu (düzensiz)" : "tekne oldu"
        if let parcacik {
            return KartYeriSatiri(onEk: "Limanda ", vurgu: parcacik, sonEk: " iskelesine \(tekne)", simge: "sailboat.fill")
        }
        return KartYeriSatiri(onEk: "Limanda \(tekne)", vurgu: nil, sonEk: "", simge: "sailboat.fill")
    case .pazar:
        return KartYeriSatiri(onEk: "Kasabanda pazarda tezgâh açtı", vurgu: nil, sonEk: "", simge: "basket.fill")
    }
}

// MARK: Kasabadaki kelimeler (K9, K14)

/// Kasabada yeri olan bir kelime: yerleşimin tek girdisi. Ayrıca saklanmaz, kayıtlardan türetilir.
public struct KasabaKelimesi: Equatable, Sendable {
    public let anahtar: KelimeAnahtari
    public let lemma: String
    public let sayilabilirlik: Sayilabilirlik?
    /// Düzensiz fiil (kartın `duzensiz` alanı): teknesi mor yelkenli.
    public let duzensiz: Bool
    /// Phrasal verb'ün parçacığı (lemmanın son sözcüğü): teknenin iskelesi. Fiil dışında nil.
    public let parcacik: String?
    public let yer: KasabaYeri
    public let eklenme: Date
    /// Güncel çizimin dosya adı.
    public let resim: String
    /// Bu akşamın sönük lambalarından mı.
    public let sonuk: Bool

    public init(anahtar: KelimeAnahtari, lemma: String, sayilabilirlik: Sayilabilirlik?, duzensiz: Bool = false,
                parcacik: String? = nil, yer: KasabaYeri, eklenme: Date, resim: String, sonuk: Bool) {
        self.anahtar = anahtar; self.lemma = lemma; self.sayilabilirlik = sayilabilirlik
        self.duzensiz = duzensiz; self.parcacik = parcacik; self.yer = yer
        self.eklenme = eklenme; self.resim = resim; self.sonuk = sonuk
    }
}

/// Kartı ve resmi olan, türü belli her içerik kelimesi bir evdir ("hiçbir ev yıkılmaz"): öğrenme
/// durumu, silinen metin ya da zaman evi kaldırmaz. Yer kartın sayılabilirliğinden (§5.2). Sıra: en yeni
/// önce, eşitlikte anahtar.
public func kasabaKelimeleri(_ kelimeler: [KelimeAnahtari: KelimeKaydi],
                             sonukler: Set<KelimeAnahtari>) -> [KasabaKelimesi] {
    kelimeler.values.compactMap { k -> KasabaKelimesi? in
        guard let kart = k.kart, let cizim = k.guncelCizim, k.turBiliniyor,
              let yer = kasabaYeri(tur: k.tur, sayilabilirlik: kart.sayilabilirlik) else { return nil }
        let limanda = yer == .liman
        return KasabaKelimesi(anahtar: k.id, lemma: k.id.lemma, sayilabilirlik: kart.sayilabilirlik,
                              duzensiz: limanda && kart.duzensiz, parcacik: limanda ? k.id.parcacik : nil,
                              yer: yer, eklenme: k.eklenme, resim: cizim.dosya, sonuk: sonukler.contains(k.id))
    }
    .sorted(by: kasabaKelimesiSirasi)
}

/// En yeni önce; eşit eklenmede `description` artan.
func kasabaKelimesiSirasi(_ a: KasabaKelimesi, _ b: KasabaKelimesi) -> Bool {
    a.eklenme != b.eklenme ? a.eklenme > b.eklenme : a.anahtar.description < b.anahtar.description
}

/// Kasaba açılınca yay ile yerleşen yeni evler: son ziyaretten sonra eklenenler, en yeni önce, en çok
/// `enCok`. Hiç ziyaret yoksa en yeni `enCok` ev. `kasaba` en yeni önce sıralıdır (`kasabaKelimeleri`).
public func kasabaYeniEvleri(_ kasaba: [KasabaKelimesi], sonZiyaret: Date?, enCok: Int = 12) -> [KasabaKelimesi] {
    Array(kasaba.filter { k in sonZiyaret.map { k.eklenme > $0 } ?? true }.prefix(enCok))
}
