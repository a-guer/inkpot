import Foundation
import Testing
@testable import InkpotCore

/// Limanın sahnedeki geometrisi (§5.5): su şeridi teknelerle bina sıraları arasında kalır; pazar iskelesi
/// limanın sonunda, tezgâhların altında.
@Suite struct KasabaLimaniTests {
    private static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func yakin(_ a: Double, _ b: Double, _ tol: Double = 1e-9) -> Bool { abs(a - b) <= tol }

    private static func kelime(_ lemma: String, _ yer: KasabaYeri, sira: Int, parcacik: String? = nil,
                               duzensiz: Bool = false) -> KasabaKelimesi {
        let s: Sayilabilirlik? = switch yer {
        case .sayilabilirSira: .c
        case .sayilamazSira: .u
        case .koseBasi: .cu
        case .liman, .pazar: nil
        }
        return KasabaKelimesi(anahtar: KelimeAnahtari(lemma: lemma, anlamNo: 1), lemma: lemma, sayilabilirlik: s,
                              duzensiz: duzensiz, parcacik: parcacik, yer: yer,
                              eklenme: t0.addingTimeInterval(-3600 * Double(sira)), resim: "\(lemma).svg", sonuk: false)
    }

    /// Her türden kalabalık kasaba: köşeler, iskeleli ve iskelesiz tekneler, tezgâhlar.
    private static var kalabalik: [KasabaKelimesi] {
        var l: [KasabaKelimesi] = []
        var s = 0
        func ekle(_ onEk: String, _ yer: KasabaYeri, _ n: Int, parcacik: (Int) -> String? = { _ in nil }) {
            for i in 0..<n {
                l.append(kelime("\(onEk)\(i)", yer, sira: s, parcacik: parcacik(i), duzensiz: i.isMultiple(of: 3)))
                s += 1
            }
        }
        ekle("e", .sayilabilirSira, 40)
        ekle("v", .sayilamazSira, 35)
        ekle("k", .koseBasi, 14)
        ekle("t", .liman, 30) { ["up", nil, "out", "off"][$0 % 4] }
        ekle("p", .pazar, 10)
        return l
    }

    /// İçerik alanı ölçüleri: en küçük pencere (900×600, kenar çubuğu 256), varsayılan ve geniş pencereler.
    private static let olculer: [(Double, Double)] = [(644, 600), (744, 600), (1184, 900), (1664, 1000), (2304, 1400)]

    @Test func limanOlculeri() {
        let l = KasabaDuzeni.liman(genislik: 1190, yukseklik: 900)
        // Tekne yarı eni 0,05·W + 0,75·0,114·H; köşe binasının iç kenarı 581·sx − 224·sy.
        let tekne = 59.5 + 76.95, kose = 581.0 - 224
        #expect(yakin(l.tekneYariGenisligi, tekne))
        #expect(yakin(l.yariGenislik, tekne + 0.4 * (kose - tekne)))
        #expect(yakin(l.ufuk, 470))
        #expect(yakin(l.taban(1), 850))
        #expect(yakin(l.olcek(y: 850), 1))
        #expect(yakin(l.olcek(y: 470), 0))
        #expect(yakin(l.kenar(0.5), l.yariGenislik / 2))
        #expect(yakin(KasabaLimani.agizOlcegi, pow(0.72, 9.8)))
    }

    @Test func teknelerSudaBinalarRihtimda() {
        let d = KasabaDuzeni(kelimeler: Self.kalabalik)
        for (W, H) in Self.olculer {
            let l = KasabaDuzeni.liman(genislik: W, yukseklik: H)
            var y = 0.0
            while y <= d.yuruyusSiniri {
                let ogeler = d.gorunenler(yuruyus: y, genislik: W, yukseklik: H)
                let tekneler = ogeler.filter { $0.tur == .tekne }
                let binalar = ogeler.filter { [.ev, .vitrin, .kose].contains($0.tur) }
                for t in tekneler {
                    let e = l.kenar(t.k)
                    #expect(t.x >= W / 2 - e - 1e-6 && t.x + t.genislik <= W / 2 + e + 1e-6, "\(W)×\(H) \(t.kelime.lemma)")
                }
                for b in binalar {
                    let e = l.kenar(b.k)
                    if b.sagSira {
                        #expect(b.x >= W / 2 + e - 1e-6, "\(W)×\(H) \(b.kelime.lemma)")
                    } else {
                        #expect(b.x + b.genislik <= W / 2 - e + 1e-6, "\(W)×\(H) \(b.kelime.lemma)")
                    }
                    for t in tekneler {
                        let kesisir = b.x < t.x + t.genislik && t.x < b.x + b.genislik
                            && b.y < t.y + t.yukseklik && t.y < b.y + b.yukseklik
                        #expect(!kesisir, "\(W)×\(H) \(b.kelime.lemma) ∩ \(t.kelime.lemma)")
                    }
                }
                y += 0.35
            }
        }
    }

    /// Dar ve çok yüksek pencerede köşe binası teknelere yer bırakmasa da tekneler suda kalır.
    @Test func yuksekPenceredeTeknelerSuda() {
        let l = KasabaDuzeni.liman(genislik: 644, yukseklik: 1400)
        #expect(l.yariGenislik >= l.tekneYariGenisligi)
    }

    @Test func pazarIskelesi() throws {
        #expect(KasabaDuzeni(kelimeler: Array(Self.kalabalik.filter { $0.yer != .pazar })).pazarIskelesi == nil)

        let d = KasabaDuzeni(kelimeler: Self.kalabalik)
        let iskele = try #require(d.pazarIskelesi)
        let p0 = d.pazarBaslangici
        #expect(yakin(iskele.lowerBound, p0 - 0.75))
        // 10 tezgâh: üç sıra (4 + 4 + 2).
        #expect(yakin(iskele.upperBound, p0 + 2 + 0.6))
        // Bütün tezgâhlar iskelede; tekneler ve binalar iskelenin önünde.
        var y = 0.0
        while y <= d.yuruyusSiniri {
            for o in d.gorunenler(yuruyus: y, genislik: 1184, yukseklik: 900) {
                let derinlik = log(o.k) / log(0.72) + y
                if o.tur == .tezgah {
                    #expect(iskele.contains(derinlik), "\(o.kelime.lemma)")
                } else {
                    #expect(derinlik < iskele.lowerBound, "\(o.kelime.lemma)")
                }
            }
            y += 0.5
        }
    }
}
