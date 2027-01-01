import Foundation
import Testing
@testable import InkpotCore

private let gercekKlasor = ProcessInfo.processInfo.environment["IKIZ_VERI"].map { URL(fileURLWithPath: $0, isDirectory: true) }

/// Uygulamayla giden gerçek veri, yalnız yerelde (`IKIZ_VERI`): metni ne depoda ne günlükte geçer, hatada yalnız kimlik yazılır.
@Suite(.enabled(if: gercekKlasor != nil, "IKIZ_VERI yok")) struct GercekIkizTests {
    private let veri = IkizVerisi(klasor: gercekKlasor?.appendingPathComponent("inkpot-ikiz"))

    private func idler() async throws -> [String] {
        let (yol, hazir) = (try await veri.yolListesi(), try await veri.kitaplikListesi())
        return yol.map(\.id) + hazir.map(\.id)
    }

    @Test func listelerSayilarlaAyni() async throws {
        let sayi = try await veri.sayilar(), yol = try await veri.yolListesi(), hazir = try await veri.kitaplikListesi()
        #expect(!sayi.ornek)
        #expect(yol.count == 374 && sayi.yol.values.reduce(0, +) == 374)
        #expect(hazir.count == 1936 && sayi.kut == 1936)
        let (ciftler, baglantilar) = (try await veri.ciftler(), try await veri.baglantilar())
        #expect(ciftler.count == 1206 && sayi.kel == 1206)
        #expect(baglantilar.count == 398 && sayi.link == 398)
        #expect(yol.map(\.no) == Array(1...374))
        let id = yol.map(\.id) + hazir.map(\.id)
        #expect(Set(id).count == id.count && Set(id.map(ikizKimligi)).count == id.count)
        #expect(Set(ciftler.map(\.k)).count == ciftler.count && Set(baglantilar.map(\.url)).count == baglantilar.count)
        #expect(Set(try await veri.bantlar().metinler.keys) == Set(id))
    }

    /// Veriden ayrıca okunan her işaret, sırayla, kendi sözcüğünü içeren belirtece düşer.
    @Test func herIsaretKendiSozune() async throws {
        let desen = try Regex(#"\{([^{}|]+)\|(\d+[ab]|v\d+)\}"#, as: (Substring, Substring, Substring).self)
        var isaret = 0, ortak = 0
        for id in try await idler() {
            let k = try #require(try await veri.metin(id)), m = try #require(try await veri.metniYap(id, simdi: Date()))
            let beklenen = k.p.joined(separator: "\n").matches(of: desen).flatMap { e in
                belirtecle(String(e.output.1)).filter(\.kelimeMi).map { ($0.metin, String(e.output.2)) }
            }
            var gelen: [(soz: String, im: String)] = []
            for (sayfa, s) in m.sayfalar.enumerated() {
                #expect(!s.contains { "{}|".contains($0) }, "\(id)")
                let b = belirtecle(s)
                for (sira, im) in sayfaIsaretleri(k, metin: m, sayfa: sayfa, belirtecler: b).sorted(by: { $0.key < $1.key }) {
                    switch im {
                    case .cift(let n, let yan): gelen.append((b[sira].metin, "\(n)\(yan.rawValue)"))
                    case .not(let n): gelen.append((b[sira].metin, "v\(n)"))
                    }
                }
            }
            var j = 0
            for (soz, im) in beklenen {
                isaret += 1
                if j < gelen.count, gelen[j].soz.contains(soz), gelen[j].im == im { j += 1; continue }
                // Tireli tek belirteçteki ikinci işaret.
                ortak += 1
                #expect((j > 0 && gelen[j - 1].soz.contains(soz)) || (j < gelen.count && gelen[j].soz.contains(soz)), "\(id): \(isaret). işaret")
            }
            #expect(j == gelen.count, "\(id)")
        }
        #expect(isaret > 30_000 && ortak <= 5, "\(isaret) işaret, \(ortak) ortak")
    }

    @Test func metinlerVeSorularTam() async throws {
        for id in try await idler() {
            let k = try #require(try await veri.metin(id)), m = try #require(try await veri.metniYap(id, simdi: Date()))
            #expect(m.sayfalar[0].hasPrefix("\(k.t.trimmingCharacters(in: .whitespacesAndNewlines))\n\n"), "\(id)")
            #expect(m.baslik.count <= 61, "\(id)")
            #expect(k.q.allSatisfy { $0.secenekler.count == 3 && Set($0.secenekler).count == 3 }, "\(id)")
            #expect(k.g.allSatisfy { !$0.a.isEmpty }, "\(id)")
        }
    }

    /// Yolun her çifti ortak listede bulunur, kartında kendi grubu önce gelir ve akşam kartı doludur.
    @Test func yolunCiftleriOrtakListede() async throws {
        let dizin = CiftDizini(gruplar: try await veri.ciftler(), sozluk: try await veri.sozluk())
        var ortaksiz = 0, kartsiz = 0, bosKart = 0
        for r in try await veri.yolListesi() {
            let kayit = try #require(try await veri.metin(r.id))
            for g in kayit.g {
                guard let ortak = dizin.ortakGrup(g) else { ortaksiz += 1; continue }
                let c = kartCiftiBul(lemma: g.a[0], yuzey: nil, isaret: .grup(g, .a, obek: nil), kayit: kayit, dizin: dizin)
                if c?.gruplar.first?.grup.k != ortak.grup.k || Set(c?.gruplar.map(\.grup.k) ?? []).count != c?.gruplar.count { kartsiz += 1 }
                let kart = kartYap(ortak.grup, gun: "2027-01-01")
                if kart.on.isEmpty || kart.arka.isEmpty { bosKart += 1 }
            }
        }
        #expect(ortaksiz == 0 && kartsiz == 0 && bosKart == 0, "\(ortaksiz) \(kartsiz) \(bosKart)")
    }

    /// `mac-yol/betikler/isaret-altin.mjs`'in Linux kodundan çıkardığı özetler.
    @Test func otomatikIsaretAltinOzetleAyni() async throws {
        let altin = try JSONDecoder().decode([String: String].self, from: Data(contentsOf:
            try #require(gercekKlasor).appendingPathComponent("altin/inkpot-isaret.json")))
        let sozluk = try await veri.sozluk(), hepsi = try await idler()
        #expect(Set(altin.keys) == Set(hepsi))
        func yaz(_ m: [Int: CiftIsareti]) -> String {
            m.sorted { $0.key < $1.key }.map { i, im in
                switch im {
                case .cift(let n, let yan): "\(i):\(n)\(yan.rawValue)"
                case .not(let n): "\(i):v\(n)"
                }
            }.joined(separator: ",")
        }
        var farkli: [String] = []
        for id in hepsi {
            let k = try #require(try await veri.metin(id)), m = try #require(try await veri.metniYap(id, simdi: Date()))
            let satirlar = m.sayfalar.enumerated().map { sayfa, s in
                let b = belirtecle(s), o = otomatikIsaretle(b, sozluk: sozluk)
                let ciftler = o.ciftler.map { [$0.a.joined(separator: "~"), $0.b.joined(separator: "~"), $0.ta, $0.tb].joined(separator: "/") }
                return [String(b.count), yaz(o.isaretler), ciftler.joined(separator: ","),
                        yaz(sayfaIsaretleri(k, metin: m, sayfa: sayfa, belirtecler: b))].joined(separator: ";")
            }
            if ozetMetni(kararliOzet(satirlar.joined(separator: "\n"))) != altin[id] { farkli.append(id) }
        }
        #expect(farkli.count == 0, "\(farkli.count) metin: \(farkli.prefix(10))")
    }
}
