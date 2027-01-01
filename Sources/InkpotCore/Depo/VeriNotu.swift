import Foundation

/// Bu açılışta okunamayan veri: asıl göreli yolu ve şimdi durduğu ad (kenara alındıysa `.bozuk-<zaman>`, okunamadıysa aynı yol).
public struct OkunamayanVeri: Equatable, Sendable {
    public let yol: String
    public let ad: String

    public init(yol: String, ad: String) { self.yol = yol; self.ad = ad }
}

private let bilinenDosyalar = [
    "kelimeler.json": "Kelime dosyan", "ogrenme.json": "Öğrenme kayıtların", "yol.json": "Yol kayıtların",
    "ciftler.json": "Çift kayıtların", "hikaye.json": "Hikâye defterin",
]

/// Okunamayan verinin açılış notu ya da nil. Yeniden üretilebilenler (çeviri, çözüm, kuyruk) söylenmez.
public func veriNotu(_ sorunlar: [OkunamayanVeri]) -> String? {
    var cumleler = sorunlar.compactMap { s in
        bilinenDosyalar[s.yol].map { "\($0) okunamadı; silinmedi, “\(s.ad)” olarak duruyor." }
    }
    if sorunlar.contains(where: { $0.yol == "metinler" }) {
        cumleler.append("Metinlerin klasörü okunamadı; metinlerin silinmedi, “metinler” klasöründe duruyor.")
    }
    let metinler = sorunlar.filter { $0.yol.hasPrefix("metinler/") }
    if metinler.count == 1 {
        cumleler.append("Bir metnin dosyası okunamadı; silinmedi, “\(metinler[0].ad)” olarak duruyor.")
    } else if !metinler.isEmpty {
        cumleler.append("\(metinler.count) metnin dosyası okunamadı; silinmedi, “metinler” klasöründe duruyor.")
    }
    return cumleler.isEmpty ? nil : cumleler.joined(separator: " ") + " Yedeğin varsa Ayarlar’daki Veri sekmesinden geri yükleyebilirsin."
}
