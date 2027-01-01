#if os(macOS)
import Foundation

/// Uygulamayla gelen hazır metinlerin ve eş/zıt verisinin yeri. Paketlenmiş uygulamada `Contents/Resources/Ikiz`
/// (`scripts/paketle.sh` `veri/ikiz-ornek/`'i oraya kopyalar); `swift run` ile geliştirirken kaynak ağacındaki
/// `veri/ikiz-ornek/`.
enum IkizKlasoru {
    static func adaylar(kaynaklar: URL?, kaynakDosyasi: String = #filePath) -> [URL] {
        // …/Sources/Inkpot/Ortak/<dosya>.swift → depo kökü
        let kok = URL(fileURLWithPath: kaynakDosyasi)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        return [kaynaklar?.appendingPathComponent("Ikiz", isDirectory: true),
                kok.appendingPathComponent("veri/ikiz-ornek", isDirectory: true)].compactMap { $0 }
    }

    /// `yol.json`'u olan ilk klasör; yoksa nil (Yol ve hazır kitaplık "okunamadı" der, okuma çiftsiz sürer).
    static func url() -> URL? {
        adaylar(kaynaklar: Bundle.main.resourceURL).first {
            FileManager.default.fileExists(atPath: $0.appendingPathComponent("yol.json").path)
        }
    }
}
#endif
