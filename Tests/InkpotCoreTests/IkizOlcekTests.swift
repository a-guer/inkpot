import Foundation
import Testing
@testable import InkpotCore

/// Örnek metinler ayrı kimlikle 3000'e çoğaltılır: gerçek verinin boyunda da hızlı ve tekil kalır.
@Suite struct IkizOlcekTests {
    private func sure(_ is_: () throws -> Void) rethrows -> Duration { try ContinuousClock().measure(is_) }

    @Test func uclubinMetin() async throws {
        let ornek = try await ikizOrnek.kitaplikListesi(), yol = try await ikizOrnek.yolListesi()
        let liste = (0..<3000).map { i in
            let r = ornek[i % ornek.count]
            return HazirSatir(id: "\(r.id)-\(i)", lvl: r.lvl, t: "\(r.t) \(i)", au: r.au, w: r.w + i % 7, src: r.src, f: r.f, k: r.k)
        }
        #expect(Set(liste.map { ikizKimligi($0.id) }).count == 3000)
        let yuzde = Dictionary(uniqueKeysWithValues: liste.enumerated().map { ($0.element.id, 60 + $0.offset % 41) })
        let s1 = sure {
            let d = HazirDizin(liste)
            for sira in HazirSira.allCases {
                let sonuc = d.suz(HazirSuzgec(sira: sira), yuzde: yuzde)
                #expect(sonuc.count == 3000 && Set(sonuc.map(\.id)).count == 3000)
            }
            #expect(d.onerilen(yuzde: yuzde, atla: []).count == 8)
        }
        let s2 = sure {
            let d = HazirDizin(liste)
            #expect(d.suz(HazirSuzgec(sorgu: "2999"), yuzde: yuzde).count == 1)
            let a = YolArama((0..<3000).map { let r = yol[$0 % yol.count]; return YolSatiri(id: "\($0)", no: $0, lvl: r.lvl, t: r.t, tt: r.tt, s: r.s, k: r.k) })
            #expect(a.ara("2999") == [2999])
        }
        #expect(s1 < .seconds(2) && s2 < .seconds(2), "\(s1) \(s2)")
    }

    @Test func acilistaKitaplikOkunmaz() async throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: kok) }
        let kaynak = SayanKaynak(), veri = kaynak.veri, d = CiftDefteri(depo: try Depo(kok: kok), veri: veri)
        #expect(await !d.okunanVarMi() && kaynak.okunan.isEmpty)
        _ = try await veri.yolListesi()
        try await d.yukle()
        _ = try await veri.sozluk()
        _ = try await veri.bantlar()
        #expect(kaynak.okunan.sorted() == ["bantlar.json", "kelimeler.json", "sozluk.txt", "yol.json"])
    }
}
