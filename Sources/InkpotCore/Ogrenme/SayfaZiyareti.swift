import Foundation

/// Sayfadan gelen bir örtük sinyalin sözcüğü: türü çözümden gelir (R2-7).
public struct SinyalSozcugu: Equatable, Hashable, Sendable {
    public let anahtar: KelimeAnahtari
    public let tur: SozcukTuru

    public init(anahtar: KelimeAnahtari, tur: SozcukTuru) {
        self.anahtar = anahtar; self.tur = tur
    }

    /// Özel ad, sayı ve işlev sözcüğü sinyal üretmez (R2-7).
    public static func sinyalAlir(_ tur: SozcukTuru) -> Bool {
        tur != .ozelAd && tur != .sayi && tur != .islev
    }
}

/// Bir sayfanın açık kaldığı süre boyunca neyin görüldüğü ve bakıldığı. Sayfa geçilince
/// `gecilenler` hangi sözcüklerin "geçti" sinyali alacağını söyler.
public struct SayfaZiyareti: Equatable, Sendable {
    public static let enAzSure: TimeInterval = 4
    public static let sozcukBasinaSure: TimeInterval = 0.2

    public let baslangic: Date
    public private(set) var bakilanlar: Set<KelimeAnahtari> = []
    /// 0…1: ziyaret boyunca görülen en büyük oran. Başlangıçta 0; görünüm ilk ölçümde bildirir
    /// (kaydırmasız sayfada `gorundu(1)`).
    public private(set) var gorunurOran: Double
    /// Sayfayı parça parça ya da ortasından gösteren düzenin (Sahne) gösterdiği belirteçler; oranın dışında kalsalar da görülmüştür.
    public private(set) var gosterilenler: Set<Int> = []

    public init(baslangic: Date) {
        self.baslangic = baslangic
        self.gorunurOran = 0
    }

    public mutating func bakildi(_ a: KelimeAnahtari) { bakilanlar.insert(a) }

    /// Yalnız büyütür; 0…1'e kırpılır.
    public mutating func gorundu(_ oran: Double) {
        guard oran.isFinite else { return }
        gorunurOran = max(gorunurOran, min(1, max(0, oran)))
    }

    /// Ekrana gelen belirteçler (Sahne'nin cümlesi, "Bütün sayfa"da görünen sözcükler). Orandan ayrıdır: sayfanın son
    /// cümlesini görmek ondan öncekileri görülmüş yapmaz.
    public mutating func gosterildi(_ belirtecler: some Sequence<Int>) { gosterilenler.formUnion(belirtecler) }

    /// Süre `max(4, 0.2 × sözcük sayısı)` saniyenin altındaysa (hızlı çevirme) boş. Değilse
    /// görülen kısımdaki, türü sinyal alan, çözümlü, ayrık olmayan, bakılmamış sözcükler;
    /// sıra korunur, aynı anahtar bir kez.
    public func gecilenler(_ parcalar: [OkumaParcasi], bitis: Date) -> [SinyalSozcugu] {
        let sozcukSayisi = parcalar.filter(\.kelimeMi).count
        let gerekli = max(Self.enAzSure, Self.sozcukBasinaSure * Double(sozcukSayisi))
        guard bitis.timeIntervalSince(baslangic) + 1e-9 >= gerekli else { return [] }
        let sinir = Int((gorunurOran * Double(parcalar.count) - 1e-9).rounded(.up))
        var goruldu = Set<KelimeAnahtari>()
        var sonuc: [SinyalSozcugu] = []
        for (sira, p) in parcalar.enumerated() where sira < sinir || gosterilenler.contains(sira) {
            guard p.kelimeMi, let a = p.anahtar, let tur = p.tur, SinyalSozcugu.sinyalAlir(tur),
                  !p.ayrikParcacik, !bakilanlar.contains(a), goruldu.insert(a).inserted else { continue }
            sonuc.append(SinyalSozcugu(anahtar: a, tur: tur))
        }
        return sonuc
    }
}
