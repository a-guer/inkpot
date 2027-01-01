import Foundation
import Testing
@testable import InkpotCore

@Suite struct VeriNotuTests {
    private let yedek = " Yedeğin varsa Ayarlar’daki Veri sekmesinden geri yükleyebilirsin."

    private func not(_ s: [(String, String)]) -> String? { veriNotu(s.map { OkunamayanVeri(yol: $0.0, ad: $0.1) }) }
    private func gecici() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }

    @Test func cumleler() {
        #expect(not([]) == nil)
        // Yeniden üretilebilenler söylenmez.
        #expect(not([("ceviriler.json", "x"), ("kuyruk.json", "x"), ("cozumler/a-1.json", "x")]) == nil)
        for (ad, bas) in [("kelimeler.json", "Kelime dosyan"), ("ogrenme.json", "Öğrenme kayıtların"), ("yol.json", "Yol kayıtların"),
                          ("ciftler.json", "Çift kayıtların"), ("hikaye.json", "Hikâye defterin")] {
            #expect(not([(ad, "\(ad).bozuk-1")]) == "\(bas) okunamadı; silinmedi, “\(ad).bozuk-1” olarak duruyor.\(yedek)")
        }
        #expect(not([("metinler/a.json", "metinler/a.json.bozuk-1")])
                == "Bir metnin dosyası okunamadı; silinmedi, “metinler/a.json.bozuk-1” olarak duruyor.\(yedek)")
        #expect(not([("metinler/a.json", "x"), ("metinler/b.json", "y")])
                == "2 metnin dosyası okunamadı; silinmedi, “metinler” klasöründe duruyor.\(yedek)")
        #expect(not([("metinler", "metinler")])
                == "Metinlerin klasörü okunamadı; metinlerin silinmedi, “metinler” klasöründe duruyor.\(yedek)")
        #expect(not([("yol.json", "a"), ("ciftler.json", "b")])
                == "Yol kayıtların okunamadı; silinmedi, “a” olarak duruyor. Çift kayıtların okunamadı; silinmedi, “b” olarak duruyor.\(yedek)")
    }

    @Test func depoYalnizBuAcilistakileriSayar() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        try Data("{".utf8).write(to: kok.appendingPathComponent("ogrenme.json"))
        try Data("{".utf8).write(to: kok.appendingPathComponent("metinler/a.json"))
        try Data("{".utf8).write(to: kok.appendingPathComponent("metinler/b.json.bozuk-1"))
        #expect(await depo.okunamayanlar().isEmpty)
        #expect(await depo.metinler().isEmpty)
        #expect(await depo.dosya(.ogrenme) == nil)
        let gelen = await depo.okunamayanlar()
        #expect(gelen.map(\.yol) == ["metinler/a.json", "ogrenme.json"])
        for v in gelen {
            #expect(v.ad.hasPrefix("\(v.yol).bozuk-"))
            #expect(FileManager.default.fileExists(atPath: kok.appendingPathComponent(v.ad).path))
        }
        // Yeni açılış eski `.bozuk-` dosyalarını söylemez.
        let yeni = try Depo(kok: kok)
        _ = await yeni.metinler()
        #expect(await yeni.dosya(.ogrenme) == nil)
        #expect(await yeni.okunamayanlar().isEmpty)
    }

    @Test func okunamayanKlasorSoylenir() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok), klasor = kok.appendingPathComponent("metinler")
        // Klasörün yerinde dosya var: listelenemez (root'ta izin kaldırmak etkisizdir).
        try FileManager.default.removeItem(at: klasor)
        try Data().write(to: klasor)
        #expect(await depo.metinler().isEmpty)
        #expect(await depo.okunamayanlar() == [OkunamayanVeri(yol: "metinler", ad: "metinler")])
    }

    @Test func okunamayanMetinYerindeKalir() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        // `a.json` bir klasördür: var ama okunamaz.
        try FileManager.default.createDirectory(at: kok.appendingPathComponent("metinler/a.json"), withIntermediateDirectories: true)
        #expect(await depo.metinler().isEmpty)
        #expect(await depo.okunamayanlar() == [OkunamayanVeri(yol: "metinler/a.json", ad: "metinler/a.json")])
    }

    @Test func okunamayanKelimelerYerindeKalir() async throws {
        let kok = gecici(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        try Data("{".utf8).write(to: kok.appendingPathComponent("kelimeler.json"))
        await #expect(throws: DepoHatasi.self) { try await depo.kelimelerAtar() }
        #expect(await depo.okunamayanlar() == [OkunamayanVeri(yol: "kelimeler.json", ad: "kelimeler.json")])
    }
}
