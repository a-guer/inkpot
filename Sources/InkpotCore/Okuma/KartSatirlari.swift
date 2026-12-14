import Foundation

// Kelime kartının çekirdekteki saf kararları (KartSatirlariTests, Linux'ta sınanır): "Daha fazla"
// bölümünün satırları ve düğme başlığı (§5.3), resim halkasının rengi ve yanındaki yazılı işaret (§5.4).

// MARK: - Daha fazla

/// "Daha fazla" satırının türü; sıra da budur: çoğul, fiil biçimleri, phrasal kalıplar, örnek, yanlış dost.
public enum KartSatirTuru: String, Sendable {
    case cogul, bicimler, kaliplar, ornek, dikkat

    /// Düğme başlığında geçen kısa ad ("Daha fazla: çoğul, örnek cümle").
    var kisaAd: String {
        switch self {
        case .cogul: "çoğul"
        case .bicimler: "biçimler"
        case .kaliplar: "kalıplar"
        case .ornek: "örnek cümle"
        case .dikkat: "yanlış dost"
        }
    }
}

/// "Daha fazla" bölümünün bir satırı: başlık ve değerin öğeleri (kalıplar ve biçimler ayrı çip/öğe).
public struct KartSatiri: Equatable, Sendable {
    public let tur: KartSatirTuru
    public let baslik: String
    /// Değerin öğeleri, kırpılmış ve boşsuz. Örnek ve Dikkat'te tek öğe.
    public let ogeler: [String]
    /// Örnek cümlenin Türkçesi (yalnız `.ornek`, boşsa nil).
    public let ceviri: String?
    /// Düzensiz çoğul ya da düzensiz fiil biçimleri: kart mor vurgular ve "≠" işaretini yazar.
    public let duzensiz: Bool

    /// İngilizce mi (görünüm `en` dil etiketini verir); yanlış dost notu Türkçedir.
    public var ingilizce: Bool { tur != .dikkat }

    /// Tek satırlık metin: öğeler " · " ile, örnekte ardından " — Türkçesi".
    public var deger: String {
        ogeler.joined(separator: " · ") + (ceviri.map { " — \($0)" } ?? "")
    }
}

private func kirp(_ s: String?) -> String? {
    guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
    return t
}

/// Kartın "Daha fazla" satırları; boş alan satır üretmez. Çoğul düzensizse başlık "Çoğul (düzensiz)",
/// kalıplar ayrılabilirse "Kalıplar (ayrılabilir)".
public func kartSatirlari(_ kart: KartIcerigi) -> [KartSatiri] {
    var sonuc: [KartSatiri] = []
    if let cogul = kirp(kart.cogul) {
        sonuc.append(KartSatiri(tur: .cogul, baslik: kart.duzensiz ? "Çoğul (düzensiz)" : "Çoğul",
                                ogeler: [cogul], ceviri: nil, duzensiz: kart.duzensiz))
    }
    let bicimler = kart.fiilBicimleri.compactMap(kirp)
    if !bicimler.isEmpty {
        sonuc.append(KartSatiri(tur: .bicimler, baslik: "Biçimler", ogeler: bicimler, ceviri: nil,
                                duzensiz: kart.duzensiz))
    }
    if let phrasal = kart.phrasal {
        let kaliplar = phrasal.kaliplar.compactMap(kirp)
        if !kaliplar.isEmpty {
            sonuc.append(KartSatiri(tur: .kaliplar, baslik: phrasal.ayrilabilir ? "Kalıplar (ayrılabilir)" : "Kalıplar",
                                    ogeler: kaliplar, ceviri: nil, duzensiz: false))
        }
    }
    if let ornek = kart.ornek, let en = kirp(ornek.en) {
        sonuc.append(KartSatiri(tur: .ornek, baslik: "Örnek", ogeler: [en], ceviri: kirp(ornek.tr), duzensiz: false))
    }
    if let dost = kirp(kart.yanlisDost) {
        sonuc.append(KartSatiri(tur: .dikkat, baslik: "Dikkat", ogeler: [dost], ceviri: nil, duzensiz: false))
    }
    return sonuc
}

/// `kartSatirlari`'nın başlık–değer çiftleri.
public func dahaFazlaSatirlari(_ kart: KartIcerigi) -> [(baslik: String, deger: String)] {
    kartSatirlari(kart).map { ($0.baslik, $0.deger) }
}

/// Açılır bölümün düğme başlığı; gösterilecek satır yoksa nil (düğme görünmez).
public func dahaFazlaBasligi(_ kart: KartIcerigi) -> String? {
    let satirlar = kartSatirlari(kart)
    guard !satirlar.isEmpty else { return nil }
    return "Daha fazla: " + satirlar.map(\.tur.kisaAd).joined(separator: ", ")
}

// MARK: - Okunuşlar

/// Ölçünüyle bilinen bir IPA: kartta küçük "GB"/"US" çipiyle gösterilir.
public struct OlcunluOkunus: Equatable, Sendable {
    public let ipa: String
    public let olcun: Olcun

    public init(ipa: String, olcun: Olcun) { self.ipa = ipa; self.olcun = olcun }
}

/// Kartın okunuş satırı: `ana` seçili ölçünün IPA'sı (çipsiz), `diger` öbür ölçünün IPA'sı (çipli).
public struct KartOkunuslari: Equatable, Sendable {
    public let ana: String?
    public let diger: OlcunluOkunus?

    public init(ana: String?, diger: OlcunluOkunus?) { self.ana = ana; self.diger = diger }
}

/// Kartın iki IPA'sını seçili ölçüne göre dizer. `okunus` kartın kaydettiği ölçündedir (`okunusOlcun`; eski
/// kartta İngiliz), `okunus2` öbür ölçündedir ve yalnız `okunus`'tan farklıysa sayılır. Seçili ölçünün IPA'sı varsa
/// çipsiz öne geçer; öbürü kendi ölçününün çipini taşır. Seçili ölçünün IPA'sı yoksa saklı IPA kendi çipiyle
/// gelir: bir ölçünün IPA'sı hiçbir zaman çipsiz, öbürününmüş gibi gösterilmez.
public func okunuslar(_ kart: KartIcerigi, olcun: Olcun) -> KartOkunuslari {
    let kayitli = kart.okunusOlcun
    let birinci = kirp(kart.okunus)
    let ikinci = kirp(kart.okunus2).flatMap { $0 == birinci ? nil : $0 }
    let (secili, obur) = olcun == kayitli ? (birinci, ikinci) : (ikinci, birinci)
    return KartOkunuslari(ana: secili, diger: obur.map { OlcunluOkunus(ipa: $0, olcun: olcun.diger) })
}

// MARK: - Aile parçası

/// Aile kelimesinde geçen en uzun parça (metni ya da anahtarı eşleşir); çipin simgesi bunun simgesidir.
/// İngilizce biçimbirim kuralı: en az 3 harfli parça kelimenin her yerinde eşleşir; 2 harfli parça önek
/// (un-, re-, bi-) ya da sonek (-ly, -er) olabildiğinden yalnız başta ya da sonda, ortada asla ("bunch" un-
/// taşımaz); tek harfli parça yalnız başta ("-s", "-y" rastgele eşleşmesin). Model anahtarı kısa çizgiyle
/// verebilir: çizgi atılır ve yönü söyler ("un-" yalnız başta, "-ly" yalnız sonda).
public func aileParcasi(_ kelime: String, parcalar: [Parca]) -> Parca? {
    let k = kelime.lowercased()
    var enIyi: (uzunluk: Int, parca: Parca)?
    for p in parcalar {
        for ham in [p.metin.lowercased(), p.anahtar.lowercased()] {
            let onek = ham.hasSuffix("-"), sonek = ham.hasPrefix("-")
            let aday = ham.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
            guard !aday.isEmpty, aday.count > (enIyi?.uzunluk ?? 0) else { continue }
            let eslesir: Bool
            if onek && !sonek {
                eslesir = k.hasPrefix(aday)
            } else if sonek && !onek {
                eslesir = aday.count >= 2 && k.hasSuffix(aday)
            } else {
                switch aday.count {
                case 1: eslesir = k.hasPrefix(aday)
                case 2: eslesir = k.hasPrefix(aday) || k.hasSuffix(aday)
                default: eslesir = k.contains(aday)
                }
            }
            if eslesir { enIyi = (aday.count, p) }
        }
    }
    return enIyi?.parca
}

// MARK: - İskeletteki kuruluş paneli

/// İçerik gelmeden kartta "Nasıl kurulmuş?" panelinin yeri tutulur mu. Yalnız çizilen ve parça
/// alabilecek kelimede: phrasal verb (çok sözcüklü lemma) biçimbirim tuğlası almaz (kart istemi parçayı
/// birleşik ya da ekli tek sözcüğe verir). Yer boşuna tutulursa içerik gelince panel kalkar, kart
/// yarıya yakın kısalır ve kartın ölçü seçimi (sıkışık → normal) değişir: bütün kart yeni bir dalda
/// yeniden kurulur, kelime yerinden kayar (Görev 12b, `kart-fiil`).
public func kurulusPaneliBeklenir(_ anahtar: KelimeAnahtari, cizilir: Bool) -> Bool {
    cizilir && !anahtar.phrasalMi
}

// MARK: - Kartın ölçü seçimi

/// Kartın iki ölçüsü: tuvaldeki normal (280 pt resim) ya da kısa pencerede orantılı küçültülmüş sıkışık.
public enum KartOlcuSecimi: String, Sendable, Equatable {
    case normal, sikisik
}

/// Kartın ölçüsü yalnız açıldığı alanın yüksekliğinden ve içerikten bağımsız bir tahminden (normal ölçüde
/// parça panelli kartın yüksekliği) seçilir; içerik, "Daha fazla" ya da resim değişince seçim değişmez,
/// kart dal değiştirip yeniden kurulmaz. Sığmayan içerik seçilen ölçüde kaydırılır. Alan bilinmiyorsa
/// (0, negatif, sayı değil) sıkışık.
public func kartOlcusuSec(alan: Double, normalYukseklik: Double, disPay: Double) -> KartOlcuSecimi {
    guard alan.isFinite, alan > 0 else { return .sikisik }
    return alan - 2 * disPay >= normalYukseklik ? .normal : .sikisik
}

// MARK: - Halka rengi

/// Resim halkasının renk dili (§5.4): sayılabilir mavi, sayılamaz kehribar, iki türlü iki renkli,
/// düzensiz fiil mor; ötekiler nötr.
public enum HalkaRengi: String, Sendable {
    case sayilabilir, sayilamaz, ikili, duzensiz, notr

    /// Rengin yanında yazılan işaret (renk körlüğü): nötrde yok.
    public var isaret: String? {
        switch self {
        case .sayilabilir: "a/an"
        case .sayilamaz: "some"
        case .ikili: "a/an · some"
        case .duzensiz: "≠"
        case .notr: nil
        }
    }

    /// VoiceOver'ın işaret yerine okuduğu Türkçe ad.
    public var erisimEtiketi: String? {
        switch self {
        case .sayilabilir: "sayılabilir"
        case .sayilamaz: "sayılamaz"
        case .ikili: "hem sayılabilir hem sayılamaz"
        case .duzensiz: "düzensiz"
        case .notr: nil
        }
    }
}

/// İsim sayılabilirliğinden, fiil düzensizliğinden renk alır; düzensiz çoğul ismin halkası yine
/// sayılabilirliğindendir. Tür bilinmiyorsa (çözüm yok) eldeki bilgiye bakılır.
public func halkaRengi(sayilabilirlik: Sayilabilirlik?, duzensiz: Bool, tur: SozcukTuru?) -> HalkaRengi {
    switch tur {
    case .fiil:
        return duzensiz ? .duzensiz : .notr
    case .isim, nil:
        switch sayilabilirlik {
        case .c: return .sayilabilir
        case .u: return .sayilamaz
        case .cu: return .ikili
        case nil: return tur == nil && duzensiz ? .duzensiz : .notr
        }
    case .sifat, .zarf, .islev, .ozelAd, .sayi, .diger:
        return .notr
    }
}
