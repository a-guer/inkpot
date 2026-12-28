#if os(macOS)
import Foundation
import InkpotCore
import Observation

/// Seçili tema: tek kaynak. `Tema.Renk`, `Tema.Yazi` ve `Tema.Kose` hep `TemaDeposu.ortak.secili`'yi okur; gövdesinde
/// bir tema belirteci okuyan her görünüm tema değişince kendiliğinden yenilenir (Observation).
///
/// Ana aktöre bağlı değildir: belirteçler `Shape.path` gibi aktörsüz yerlerden de okunur. Yazma yalnız ana aktörde
/// (`sec`, `yenile`, `gecici`); okunan değer tek baytlık bir sıralamadır.
@Observable
final class TemaDeposu: @unchecked Sendable {
    static let ortak = TemaDeposu()

    private(set) var secili: TemaKimligi
    @ObservationIgnored private let ayarlar: UserDefaults
    /// Seçim saklanır mı: örnek kitaplıkta ve ekran görüntüsünde gerçek ayarlara dokunulmaz.
    @ObservationIgnored private var kalici = true

    init(_ ayarlar: UserDefaults = .standard) {
        self.ayarlar = ayarlar
        secili = TemaKimligi(kayitli: ayarlar.string(forKey: Ayarlar.temaAnahtari))
    }

    /// Kullanıcının seçimi: hemen uygulanır ve saklanır.
    @MainActor
    func sec(_ tema: TemaKimligi) {
        if kalici { ayarlar.set(tema.rawValue, forKey: Ayarlar.temaAnahtari) }
        if tema != secili { secili = tema }
    }

    /// Ayarlar dışarıdan değişti (yedekten geri yükleme): kayıtlı değer yeniden okunur; bilinmeyen değer Akşam'dır.
    @MainActor
    func yenile() {
        let yeni = TemaKimligi(kayitli: ayarlar.string(forKey: Ayarlar.temaAnahtari))
        if yeni != secili { secili = yeni }
    }

    /// Yalnız bellekte (`--tema`, örnek kitaplık, ekran görüntüsü): bundan sonraki seçimler de ayara yazılmaz.
    @MainActor
    func gecici(_ tema: TemaKimligi) {
        kalici = false
        if tema != secili { secili = tema }
    }
}
#endif
