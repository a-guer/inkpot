import Foundation
import Testing
@testable import InkpotCore

/// Depodaki örnek hazır metin verisi (`veri/ikiz-ornek`): yalnız bu uygulama için yazılmış metinler.
let ikizOrnekKlasoru = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("veri/ikiz-ornek", isDirectory: true)

let ikizOrnek = IkizVerisi(klasor: ikizOrnekKlasoru)

/// Sınamalardaki küçük sözlük elle yazılmıştır; uygulamanın sözlüğünden satır alınmaz.
let ikizSinamaSozlugu = """
# düzey|tür|a yanı|b yanı|Türkçe a|Türkçe b
A1|a|hot,warm|cold,cool|sıcak|soğuk
A1|a|happy,glad|sad|mutlu|üzgün
A1|a|big,large|small,little|büyük|küçük
A2|v|give up|keep on|vazgeçmek|sürdürmek
A1|v|stop|go|durmak|gitmek
A1|n|friend|enemy|arkadaş|düşman
B1|a|kind|cruel|nazik|acımasız

"""

func ikizKaydi(_ id: String) async throws -> HazirKayit { try #require(try await ikizOrnek.metin(id)) }

/// Okunan dosya adlarını sayan kaynak; `dusen` listesindeki dosya okunamaz.
final class SayanKaynak: @unchecked Sendable {
    private let kilit = NSLock()
    private var _okunan: [String] = []
    private var _dusen: Set<String> = []
    private let klasor: URL

    init(_ klasor: URL = ikizOrnekKlasoru) { self.klasor = klasor }

    var okunan: [String] { kilit.withLock { _okunan } }
    func dusur(_ adlar: Set<String>) { kilit.withLock { _dusen = adlar } }

    func oku(_ ad: String) throws -> Data {
        let dusen = kilit.withLock { _okunan.append(ad); return _dusen.contains(ad) }
        if dusen { throw CocoaError(.fileReadUnknown) }
        return try Data(contentsOf: klasor.appendingPathComponent(ad))
    }

    var veri: IkizVerisi { IkizVerisi(oku: { [self] in try oku($0) }) }
}
