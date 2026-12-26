import Foundation

/// Cümlede/sayfada öne çıkarılan kelime: bu oturumda son bakılan resimli kelime; yoksa öğrenilmemiş ilk
/// resimli kelime; yoksa ilk resimli kelime; hiç resim yoksa `nil`. `oturum` eskiden yeniye sıralıdır.
/// Saf okuma: öne çıkarma öğrenme sinyali yazmaz.
public func oneCikanKelime(parcalar: [OkumaParcasi], oturum: [KelimeAnahtari],
                           ogrenilmis: (KelimeAnahtari) -> Bool) -> OkumaParcasi? {
    let resimliler = parcalar.filter { $0.resim != nil && $0.anahtar != nil }
    for a in oturum.reversed() {
        if let p = resimliler.first(where: { $0.anahtar == a }) { return p }
    }
    return resimliler.first { p in p.anahtar.map { !ogrenilmis($0) } ?? false } ?? resimliler.first
}
