#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Testing
import Foundation
@testable import InkpotCore

private func anahtar(_ lemma: String, _ no: Int = 1) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: no) }

private func oge(_ lemma: String, _ parca: Int, _ olcu: KitapKenarOlcusu = .yeni, boyut: CGFloat? = nil) -> KitapKenarOgesi {
    KitapKenarOgesi(id: anahtar(lemma), parca: parca, altyazi: lemma, resim: "resimler/\(lemma)-1-1.svg",
                    olcu: olcu, boyut: boyut)
}

/// Pencere boyları: 900×600 ile 3000×1800 arası, eşiklerin iki yanı ve kesirli boylar dahil.
private let pencereler: [CGSize] = {
    let g: [CGFloat] = [900, 901, 960.5, 1024, 1079, 1079.9, 1080, 1081, 1200, 1333.3, 1439, 1440, 1441, 1600, 1920, 2560, 3000]
    let y: [CGFloat] = [600, 601, 640.5, 700, 768, 899, 900, 901, 1080, 1250.7, 1440, 1800]
    return g.flatMap { a in y.map { CGSize(width: a, height: $0) } }
}()

private func sonlu(_ r: CGRect) -> Bool {
    [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite) && r.size.width > 0 && r.size.height > 0
}

/// Taslağın sütunu: 372 genişlik, ilk satırın ortası 22, satır 44, paragraf arası 26.
private let taslakAlani = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 580)

/// Kenar yerlerinin değişmezleri: şeritte, alanda, çakışmasız, tek, en az 40, okuma sırasında.
private func denetle(_ yerler: [KitapKenarYeri], _ alan: KitapKenarAlani, _ not: Comment) {
    #expect(Set(yerler.map(\.id)).count == yerler.count, not)
    for y in yerler {
        let serit = y.taraf == .sol ? alan.solSerit : alan.sagSerit
        #expect(sonlu(y.resim) && sonlu(y.altyazi), not)
        #expect(y.resim.width == y.resim.height && y.resim.width >= 40, not)
        #expect(y.resim.minX >= serit.minX && y.resim.maxX <= serit.maxX, not)
        #expect(y.altyazi.minX >= serit.minX && y.altyazi.maxX <= serit.maxX, not)
        #expect(y.resim.minY >= 0 && y.altyazi.maxY <= alan.yukseklik, not)
        #expect(y.altyazi.minY >= y.resim.maxY, not)
    }
    for t in [KitapKenarTarafi.sol, .sag] {
        let s = yerler.filter { $0.taraf == t }
        for (a, b) in zip(s, s.dropFirst()) { #expect(b.resim.minY >= a.altyazi.maxY, not) }
    }
}

@Suite struct KitapTests {
    // MARK: Yayılım

    @Test func taslakOlculeri() {
        let d = KitapDuzeni(pencere: CGSize(width: 1440, height: 900), seciliSekme: 0)
        #expect(!d.tekSayfa)
        #expect(d.ustSatir == CGRect(x: 96, y: 4, width: 1320, height: 44))
        #expect(d.solSayfa == CGRect(x: 80, y: 64, width: 640, height: 796))
        #expect(d.sagSayfa == CGRect(x: 720, y: 64, width: 640, height: 796))
        #expect(d.yiginUst == CGRect(x: 77, y: 68, width: 1286, height: 796))
        #expect(d.yiginAlt == CGRect(x: 74, y: 72, width: 1292, height: 796))
        #expect(d.kivrim == CGRect(x: 660, y: 64, width: 120, height: 796))
        #expect(d.sekmeler.map(\.cizim) == [
            CGRect(x: 1360, y: 120, width: 72, height: 52), CGRect(x: 1360, y: 186, width: 58, height: 52),
            CGRect(x: 1360, y: 252, width: 58, height: 52), CGRect(x: 1360, y: 318, width: 58, height: 52),
        ])
        #expect(d.sekmeler[0].gorunen == CGRect(x: 1366, y: 120, width: 66, height: 52))
        #expect(d.olcek == 1)
        #expect(d.metinIci == KitapIcBosluk(ust: 54, yan: 134, alt: 72))
        #expect(d.baslikYani == 74)
        #expect(d.metinSutunu == 372)
        #expect(d.ayak == CGRect(x: 120, y: 798, width: 560, height: 44))
        #expect(d.kartIci == KitapIcBosluk(ust: 36, yan: 56, alt: 28))
        #expect(d.kartResmi == CGSize(width: 528, height: 330))
        #expect(d.kitaplikResmi == CGSize(width: 528, height: 352))
        let a = d.kenarAlani(yukseklik: 580)
        #expect(a == taslakAlani)
        #expect(a.solSerit == CGRect(x: -118, y: 0, width: 96, height: 580))
        #expect(a.sagSerit == CGRect(x: 394, y: 0, width: 96, height: 580))
    }

    @Test func herPenceredeIcerideVeCakismasiz() {
        for p in pencereler {
            for secili in [nil, 0, 3] as [Int?] {
                let d = KitapDuzeni(pencere: p, seciliSekme: secili)
                let not: Comment = "\(p.width)×\(p.height)"
                let pencere = CGRect(origin: .zero, size: p)
                #expect(d.tekSayfa == (p.width < 1080), not)
                #expect((d.sagSayfa == nil) == d.tekSayfa, not)
                let sayfalar = [d.solSayfa] + (d.sagSayfa.map { [$0] } ?? [])
                for r in sayfalar + [d.yiginUst, d.yiginAlt, d.kivrim, d.ustSatir, d.ayak] + d.sekmeler.flatMap({ [$0.cizim, $0.gorunen] }) {
                    #expect(sonlu(r) && pencere.contains(r), not)
                }
                // Sayfalar bitişik ve eş; yığın sayfaları sarar; üst satır kitaba değmez.
                if let sag = d.sagSayfa {
                    #expect(sag.minX == d.solSayfa.maxX && sag.size == d.solSayfa.size, not)
                    #expect(d.kivrim.midX == sag.minX, not)
                } else {
                    #expect(d.kivrim.minX == d.solSayfa.minX, not)
                }
                #expect(d.ustSatir.maxY <= d.solSayfa.minY, not)
                #expect(d.yiginAlt.minX < d.solSayfa.minX && d.yiginAlt.maxX > sayfalar.last!.maxX, not)
                #expect(d.yiginAlt.maxY > d.solSayfa.maxY, not)
                // Sekmeler yığının dışında görünür, üst üste binmez, tıklanacak kadar geniş.
                #expect(d.sekmeler.count == 4, not)
                for s in d.sekmeler {
                    #expect(s.gorunen.minX == d.yiginAlt.maxX && s.gorunen.maxX == s.cizim.maxX, not)
                    #expect(s.gorunen.width >= 44 && s.gorunen.height >= 44, not)
                    #expect(s.cizim.minY >= d.solSayfa.minY && s.cizim.maxY <= d.solSayfa.maxY, not)
                }
                for (a, b) in zip(d.sekmeler, d.sekmeler.dropFirst()) { #expect(b.cizim.minY > a.cizim.maxY, not) }
                // Okunur sütun; resimler sayfanın içinde kalır.
                #expect(d.metinSutunu >= 300 && d.metinSutunu <= 600, not)
                let alan = d.kenarAlani(yukseklik: 100)
                #expect(alan.solSerit.minX + d.metinIci.yan > 0, not)
                #expect(alan.sagSerit.maxX + d.metinIci.yan < d.solSayfa.width, not)
                #expect(d.metinIci.ust + d.metinIci.alt < d.solSayfa.height / 2, not)
                #expect(d.solSayfa.maxY - d.metinIci.alt <= d.ayak.minY, not)
                for r in [d.kartResmi, d.kitaplikResmi] {
                    #expect(r.width == d.solSayfa.width - 2 * d.kartIci.yan && r.height >= 120, not)
                    #expect(r.height < d.solSayfa.height / 2, not)
                }
            }
        }
    }

    @Test func buyukPenceredeKitapSinirliVeOrtada() {
        let d = KitapDuzeni(pencere: CGSize(width: 3000, height: 1800))
        #expect(d.solSayfa.size == CGSize(width: 800, height: 1000))
        #expect(d.sagSayfa?.minX == 1500)
        // Üst satırın altı ile alt boşluğun arasında dikeyde ortalı.
        #expect(abs((d.solSayfa.minY - 64) - (1800 - 40 - d.solSayfa.maxY)) <= 1)
        // Sekmeler pencerenin değil kitabın kenarında.
        #expect(d.sekmeler[0].cizim.minX == 2300)
        #expect(d.olcek == 1.25)
        // Dar ve çok yüksek pencerede sayfa şeride dönmez.
        let uzun = KitapDuzeni(pencere: CGSize(width: 1080, height: 1800))
        #expect(uzun.solSayfa.height <= uzun.solSayfa.width * 1.6)
    }

    @Test func gecersizPencereVeSekmeSayilari() {
        for p in [CGSize.zero, CGSize(width: -5, height: -5), CGSize(width: CGFloat.nan, height: 700),
                  CGSize(width: CGFloat.infinity, height: CGFloat.infinity), CGSize(width: 200, height: 100)] {
            let d = KitapDuzeni(pencere: p)
            #expect(sonlu(d.solSayfa) && sonlu(d.kivrim) && sonlu(d.ayak) && sonlu(d.yiginAlt) && sonlu(d.ustSatir))
            #expect(d.metinSutunu > 0 && d.kartResmi.width > 0 && d.kartResmi.height > 0)
            #expect(d.sekmeler.allSatisfy { sonlu($0.cizim) && sonlu($0.gorunen) })
        }
        let p = CGSize(width: 900, height: 600)
        #expect(KitapDuzeni(pencere: p, sekmeSayisi: 0).sekmeler.isEmpty)
        #expect(KitapDuzeni(pencere: p, sekmeSayisi: -2).sekmeler.isEmpty)
        #expect(KitapDuzeni(pencere: p, sekmeSayisi: 1).sekmeler.count == 1)
        let cok = KitapDuzeni(pencere: p, sekmeSayisi: 12, seciliSekme: 40)
        #expect(cok.sekmeler.count == 12)
        #expect(cok.sekmeler.last!.cizim.maxY <= cok.solSayfa.maxY)
        for (a, b) in zip(cok.sekmeler, cok.sekmeler.dropFirst()) { #expect(b.cizim.minY > a.cizim.maxY) }
    }

    @Test func kivrimDuraklari() {
        let iki = KitapDuzeni(pencere: CGSize(width: 1440, height: 900)).kivrimDuraklari
        #expect(iki.map(\.konum) == [0, 0.35, 0.5, 0.65, 1])
        #expect(iki.map(\.saydamlik) == [0, 0.05, 0.2, 0.05, 0])
        // Tek sayfada kıvrımın yalnız sağ yarısı.
        let tek = KitapDuzeni(pencere: CGSize(width: 900, height: 900)).kivrimDuraklari
        #expect(tek.map(\.konum) == [0, 0.3, 1])
        #expect(tek.map(\.saydamlik) == [0.2, 0.05, 0])
    }

    // MARK: Kenar ölçüsü

    @Test func kenarOlcusuOgrenmeDurumundan() {
        func o(_ d: ResimDestegi?, secili: Bool = false) -> KitapKenarOlcusu {
            KitapKenarOlcusu(resimBoyutu: d?.boyut, resimSaydamligi: d?.saydamlik ?? 1, secili: secili)
        }
        #expect(o(.yeni) == .yeni)
        #expect(o(.tanidik) == .tanidik)
        #expect(o(.oturdu) == .oturdu)
        #expect(o(nil) == .yeni)
        #expect(o(.oturdu, secili: true) == .secili)
        #expect(KitapKenarOlcusu(resimBoyutu: .nan, resimSaydamligi: .nan) == .yeni)
        #expect(KitapKenarOlcusu.allCases.map(\.boyut) == [50, 66, 78, 92])
        #expect(KitapKenarOlcusu.allCases.map(\.saydamlik) == [0.5, 1, 1, 1])
        #expect(KitapKenarOlcusu.allCases.sorted() == [.oturdu, .tanidik, .yeni, .secili])
    }

    // MARK: Parçalardan öğeler

    @Test func ayniKelimeBirKezIlkGectigiYer() {
        func p(_ id: Int, _ metin: String, _ a: KelimeAnahtari?, resim: String? = "r.svg", _ d: ResimDestegi = .yeni) -> OkumaParcasi {
            OkumaParcasi(id: id, metin: metin, kelimeMi: true, anahtar: a, resim: resim, resimBoyutu: d.boyut,
                         resimSaydamligi: d.saydamlik, sayilabilirlik: .c)
        }
        let parcalar = [
            p(0, "The", anahtar("the"), resim: nil), OkumaParcasi(id: 1, metin: " ", kelimeMi: false),
            p(2, "Cats", anahtar("cat"), .oturdu), p(4, "bank", anahtar("bank", 1)), p(6, "cat", anahtar("cat"), .oturdu),
            p(8, "bank", anahtar("bank", 2), .tanidik), p(10, "picked", anahtar("pick up")), p(12, "kayıp", nil),
        ]
        let o = kitapKenarOgeleri(parcalar: parcalar, secili: anahtar("bank", 2))
        #expect(o.map(\.id) == [anahtar("cat"), anahtar("bank", 1), anahtar("bank", 2), anahtar("pick up")])
        #expect(o.map(\.parca) == [2, 4, 8, 10])
        // Altyazı metindeki yazılıştır; iki sözcüklü fiilde bütün fiil.
        #expect(o.map(\.altyazi) == ["Cats", "bank", "bank", "pick up"])
        #expect(o.map(\.olcu) == [.oturdu, .yeni, .secili, .yeni])
        #expect(o.map(\.boyut) == [50, 78, 92, 78])
        #expect(o.map(\.saydamlik) == [0.5, 1, 1, 1])
        #expect(o[0].sayilabilirlik == .c && o[0].resim == "r.svg")
        #expect(kitapKenarOgeleri(parcalar: [], secili: nil).isEmpty)
    }

    // MARK: Kenar yerleşimi

    /// Taslaktaki yedi kelime, sütun içindeki yerleriyle.
    private static let taslak: ([KitapKenarOgesi], [Int: CGPoint]) = (
        [oge("bicycle", 1, .oturdu), oge("raincoat", 2, .secili), oge("board", 3, .tanidik), oge("teacher", 4, .tanidik),
         oge("chalk", 5), oge("mistake", 6), oge("cat", 7, .oturdu)],
        [1: CGPoint(x: 33, y: 66), 2: CGPoint(x: 235, y: 110), 3: CGPoint(x: 77, y: 268), 4: CGPoint(x: 184, y: 268),
         5: CGPoint(x: 104, y: 312), 6: CGPoint(x: 174, y: 382), 7: CGPoint(x: 126, y: 426)])

    @Test func taslaktakiTaraflar() {
        let (ogeler, konumlar) = Self.taslak
        let y = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: taslakAlani)
        denetle(y, taslakAlani, "taslak")
        #expect(y.map(\.oge.altyazi) == ["bicycle", "raincoat", "board", "teacher", "chalk", "mistake", "cat"])
        #expect(y.map(\.taraf) == [.sol, .sag, .sol, .sag, .sol, .sag, .sol])
        #expect(y.map(\.resim.width) == [50, 92, 66, 66, 78, 78, 50])
        // Yeri olan resim satırının tam hizasında; sıkışan aşağı itilir.
        #expect(y[0].resim.midY == 66 && y[1].resim.midY == 110 && y[2].resim.midY == 268 && y[3].resim.midY == 268)
        #expect(y[4].resim.minY == y[2].altyazi.maxY + 16)
        #expect(y[0].resim.midX == -70 && y[1].resim.midX == 442)
        #expect(y[0].altyazi == CGRect(x: -118, y: 94, width: 96, height: 20))
    }

    /// Aynı satırda resimler çaprazlanmaz: sağ kenardaki sözcük, ortaya yakın olan yüzünden sola gitmez.
    @Test func ayniSatirdaSoldakiSozcukSolda() {
        func taraflar(_ x: [CGFloat], y: [CGFloat]? = nil) -> [KitapKenarTarafi] {
            let konumlar = x.indices.map { ($0, CGPoint(x: x[$0], y: y?[$0] ?? 200)) }
            let yer = kitapKenarYerleri(ogeler: x.indices.map { oge("k\($0)", $0) },
                                        konumlar: Dictionary(uniqueKeysWithValues: konumlar), alan: taslakAlani)
            #expect(yer.map(\.oge.parca) == Array(x.indices))
            return yer.map(\.taraf)
        }
        #expect(taraflar([200, 360]) == [.sol, .sag])
        #expect(taraflar([10, 100]) == [.sol, .sag])
        #expect(taraflar([10, 60, 100]) == [.sol, .sol, .sag])
        // Ölçülen ortalar bir puandan az oynasa da sıra ve taraf aynı.
        #expect(taraflar([20, 100], y: [200.4, 200]) == [.sol, .sag])
        #expect(taraflar([20, 100], y: [200, 200.4]) == [.sol, .sag])

        var r = SabitUretec(tohum: 5)
        for tur in 0..<300 {
            let n = Int.random(in: 2...40, using: &r)
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: 0...372, using: &r), y: CGFloat(22 + 44 * Int.random(in: 0...12, using: &r))))
            })
            let yer = kitapKenarYerleri(ogeler: (0..<n).map { oge("k\($0)", $0) }, konumlar: konumlar, alan: taslakAlani)
            denetle(yer, taslakAlani, "\(tur)")
            for (a, b) in zip(yer, yer.dropFirst()) where konumlar[a.oge.parca]!.y == konumlar[b.oge.parca]!.y {
                #expect(!(a.taraf == .sag && b.taraf == .sol), "\(tur)")
            }
        }
    }

    /// Sıkışık alanda görünen bir kelime seçilince (önemi de artar) kalanlar ve kenarları aynı.
    @Test func sikisikAlandaGorunenKelimeSecilince() {
        var r = SabitUretec(tohum: 13)
        for tur in 0..<200 {
            let n = Int.random(in: 6...30, using: &r)
            var ogeler = (0..<n).map { oge("k\($0)", $0, [.oturdu, .tanidik, .yeni][Int.random(in: 0...2, using: &r)]) }
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: 0...372, using: &r), y: CGFloat.random(in: 0...500, using: &r)))
            })
            let alan = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 500)
            let once = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
            let hedef = once[Int.random(in: once.indices, using: &r)].oge.parca
            ogeler[hedef] = oge("k\(hedef)", hedef, .secili)
            let sonra = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
            #expect(sonra.map(\.id) == once.map(\.id) && sonra.map(\.taraf) == once.map(\.taraf), "\(tur)")
        }
    }

    @Test func bosTekVeOlculmemis() {
        #expect(kitapKenarYerleri(ogeler: [], konumlar: [:], alan: taslakAlani).isEmpty)
        let o = oge("cat", 3)
        // Ölçülmemiş ya da geçersiz konumlu kelime yerleşmez.
        #expect(kitapKenarYerleri(ogeler: [o], konumlar: [:], alan: taslakAlani).isEmpty)
        #expect(kitapKenarYerleri(ogeler: [o], konumlar: [3: CGPoint(x: 5, y: CGFloat.nan)], alan: taslakAlani).isEmpty)
        for (nokta, taraf) in [(CGPoint(x: 10, y: 300), KitapKenarTarafi.sol), (CGPoint(x: 370, y: 300), .sag),
                               (CGPoint(x: 186, y: 300), .sol), (CGPoint(x: CGFloat.nan, y: 300), .sol)] {
            let y = kitapKenarYerleri(ogeler: [o], konumlar: [3: nokta], alan: taslakAlani)
            #expect(y.count == 1 && y[0].taraf == taraf && y[0].resim.midY == 300)
        }
        // İlk ve son satırda, hatta alanın dışında: alanda kalır.
        for s in [-1e9, 0, 22, 570, 1e300] as [CGFloat] {
            let y = kitapKenarYerleri(ogeler: [o], konumlar: [3: CGPoint(x: 10, y: s)], alan: taslakAlani)
            #expect(y.count == 1)
            denetle(y, taslakAlani, "\(s)")
        }
    }

    @Test func alanYoksaBos() {
        let (ogeler, konumlar) = Self.taslak
        for a in [KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 62), KitapKenarAlani(serit: 39, ara: 22, sutun: 372, yukseklik: 600),
                  KitapKenarAlani(serit: .nan, ara: .nan, sutun: .nan, yukseklik: .nan), KitapKenarAlani(serit: -1, ara: -1, sutun: -1, yukseklik: -1)] {
            #expect(kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: a).isEmpty)
        }
        // Tam sığan en küçük alan: her kenarda bir resim.
        let enKucuk = KitapKenarAlani(serit: 40, ara: 0, sutun: 0, yukseklik: 63)
        let y = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: enKucuk)
        #expect(y.count == 2)
        denetle(y, enKucuk, "en küçük")
    }

    @Test func tekrarEdenKelimeBirKezYerlesir() {
        let y = kitapKenarYerleri(ogeler: [oge("cat", 1), oge("cat", 2)],
                                  konumlar: [1: CGPoint(x: 10, y: 50), 2: CGPoint(x: 300, y: 400)], alan: taslakAlani)
        #expect(y.count == 1 && y[0].oge.parca == 1)
    }

    @Test func sikisincaKuculurSonraOgrenilenDuser() {
        // Alan her kenarda dört en küçük resme (4·63 + 3·16 = 300), üç rahat resme (3·87 + 2·16 = 293) yeter.
        let alan = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 304)
        func yer(_ n: Int, _ olcu: (Int) -> KitapKenarOlcusu) -> [KitapKenarYeri] {
            kitapKenarYerleri(ogeler: (0..<n).map { oge("k\($0)", $0, olcu($0)) },
                              konumlar: Dictionary(uniqueKeysWithValues: (0..<n).map { ($0, CGPoint(x: CGFloat($0 * 97 % 372), y: CGFloat(20 + $0 * 240 / n))) }),
                              alan: alan)
        }
        // Sekiz kelime: hiçbiri düşmez, hepsi küçülür.
        let sekiz = yer(8) { _ in .yeni }
        denetle(sekiz, alan, "sekiz")
        #expect(sekiz.count == 8)
        #expect(sekiz.allSatisfy { $0.resim.width < 78 })
        // On bir kelime: üçü düşer; önce oturanlar, sonra tanıdıklar.
        let onBir = yer(11) { $0 == 1 || $0 == 4 ? .oturdu : $0 == 6 ? .tanidik : $0 == 10 ? .secili : .yeni }
        denetle(onBir, alan, "on bir")
        #expect(Set(onBir.map(\.oge.parca)) == [0, 2, 3, 5, 7, 8, 9, 10])
        // Tanıdık ve oturmuş kelimeler rahat boya yer kalmayacaksa düşer: sekizden altısı durur, oturan önce gider.
        let rahat = yer(8) { $0 == 2 ? .oturdu : .tanidik }
        denetle(rahat, alan, "rahat")
        #expect(rahat.map(\.oge.parca) == [0, 1, 3, 4, 5, 6])
        #expect(rahat.allSatisfy { $0.resim.width >= 64 })
        // Eşit önemde sayfada sonra gelen düşer.
        #expect(yer(10) { _ in .yeni }.map(\.oge.parca) == Array(0..<8))
    }

    @Test func biriDolarsaOburKenarKullanilir() {
        // Hepsi sütunun solunda; yine de sığdığı sürece hiçbiri düşmez.
        for n in 1...14 {
            let y = kitapKenarYerleri(ogeler: (0..<n).map { oge("k\($0)", $0) },
                                      konumlar: Dictionary(uniqueKeysWithValues: (0..<n).map { ($0, CGPoint(x: 5, y: CGFloat($0) * 35)) }),
                                      alan: taslakAlani)
            denetle(y, taslakAlani, "\(n)")
            #expect(y.count == n)
        }
    }

    @Test func darSeritteOrantiliKuculur() {
        let alan = KitapKenarAlani(serit: 72, ara: 10, sutun: 310, yukseklik: 900)
        let y = kitapKenarYerleri(ogeler: [oge("a", 0, .secili), oge("b", 1), oge("c", 2, .tanidik), oge("d", 3, .oturdu)],
                                  konumlar: [0: CGPoint(x: 0, y: 100), 1: CGPoint(x: 0, y: 300), 2: CGPoint(x: 0, y: 500), 3: CGPoint(x: 0, y: 700)],
                                  alan: alan)
        denetle(y, alan, "dar")
        // 72/96 oranı; en az 40.
        #expect(y.map(\.resim.width) == [69, 58, 49, 40])
    }

    /// Bir kelime seçilince (66 → 92) hiçbir kelime kenar değiştirmez, üstündekiler ve öbür kenar kıpırdamaz.
    @Test func tekBoyDegisinceKararli() {
        var r = SabitUretec(tohum: 7)
        for tur in 0..<200 {
            let n = Int.random(in: 1...9, using: &r)
            let ogeler = (0..<n).map { oge("k\($0)", $0, [.oturdu, .tanidik, .yeni][Int.random(in: 0...2, using: &r)]) }
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: 0...372, using: &r), y: CGFloat(22 + 44 * Int.random(in: 0...17, using: &r))))
            })
            let alan = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 1400)
            let once = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
            #expect(once == kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan))
            #expect(once == kitapKenarYerleri(ogeler: ogeler.reversed(), konumlar: konumlar, alan: alan))
            let hedef = Int.random(in: 0..<n, using: &r)
            var buyuk = ogeler
            buyuk[hedef] = oge("k\(hedef)", hedef, .secili)
            let sonra = kitapKenarYerleri(ogeler: buyuk, konumlar: konumlar, alan: alan)
            #expect(sonra.map(\.id) == once.map(\.id), "\(tur)")
            #expect(sonra.map(\.taraf) == once.map(\.taraf), "\(tur)")
            guard let sira = once.firstIndex(where: { $0.oge.parca == hedef }) else { continue }
            for i in once.indices where i < sira || once[i].taraf != once[sira].taraf {
                #expect(sonra[i] == once[i], "\(tur)")
            }
        }
    }

    /// Sıkışık alanda da: yalnız boy değişince ne kalan kelimeler ne kenarları değişir.
    @Test func sikisikAlandaBoyDegisinceKenarlarAyni() {
        var r = SabitUretec(tohum: 11)
        for tur in 0..<200 {
            let n = Int.random(in: 6...30, using: &r)
            let ogeler = (0..<n).map { oge("k\($0)", $0, [.oturdu, .tanidik, .yeni][Int.random(in: 0...2, using: &r)]) }
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: 0...372, using: &r), y: CGFloat.random(in: 0...500, using: &r)))
            })
            let alan = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: 500)
            var buyuk = ogeler
            let hedef = Int.random(in: 0..<n, using: &r)
            buyuk[hedef] = oge("k\(hedef)", hedef, ogeler[hedef].olcu, boyut: 92)
            let once = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
            let sonra = kitapKenarYerleri(ogeler: buyuk, konumlar: konumlar, alan: alan)
            denetle(sonra, alan, "\(tur)")
            #expect(sonra.map(\.id) == once.map(\.id) && sonra.map(\.taraf) == once.map(\.taraf), "\(tur)")
        }
    }

    @Test func rastgeleGirdideDegismezler() {
        var r = SabitUretec(tohum: 42)
        for tur in 0..<1500 {
            let n = [0, 1, 2, 5, 12, 40, 300][tur % 7]
            let alan = KitapKenarAlani(serit: CGFloat.random(in: 40...120, using: &r).rounded(), ara: CGFloat.random(in: 0...30, using: &r).rounded(),
                                       sutun: CGFloat.random(in: 0...700, using: &r), yukseklik: CGFloat.random(in: 0...1600, using: &r))
            let ogeler = (0..<n).map {
                oge("k\($0)", $0, KitapKenarOlcusu.allCases[Int.random(in: 0...3, using: &r)],
                    boyut: tur % 3 == 0 ? [CGFloat.nan, -5, 0, 1e9, 300, 63.7, .infinity][Int.random(in: 0...6, using: &r)] : nil)
            }
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: -50...800, using: &r), y: CGFloat.random(in: -100...1700, using: &r)))
            })
            let y = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan)
            denetle(y, alan, "\(tur)")
            // Sığan kadarı durur; düşenlerin hiçbiri kalanlardan önemli değildir.
            // En çok en küçük boyun, en az rahat boyun kapasitesi kadar resim.
            let h = alan.yukseklik.rounded(.down) + 16
            #expect(y.count <= min(n, 2 * max(0, Int(h / 79))) && y.count >= min(n, 2 * Int(h / 103)), "\(tur)")
            let duran = Set(y.map(\.oge.parca))
            if let enAz = y.map(\.oge.olcu).min() {
                #expect(ogeler.allSatisfy { duran.contains($0.parca) || $0.olcu <= enAz }, "\(tur)")
            }
        }
    }

    // MARK: Görünen alan

    @Test func sonButunSatir() {
        let s: [CGFloat] = [22, 66, 110, 180, 180, 224]
        func alt(_ g: CGFloat) -> CGFloat? { kitapGorunenAlt(satirlar: s, satirYuksekligi: 44, gorunen: g) }
        #expect(alt(1000) == nil && alt(.infinity) == nil)
        // Son satırın yalnız boş payı görünmüyor: yine bütün.
        #expect(alt(241) == nil)
        #expect(alt(239) == 202)
        #expect(alt(150) == 132)
        // Hiçbir satır sığmıyorsa sayfa boş görünmez.
        #expect(alt(20) == 20)
        #expect(kitapGorunenAlt(satirlar: [], satirYuksekligi: 44, gorunen: 10) == nil)
        #expect(kitapGorunenAlt(satirlar: [.nan], satirYuksekligi: 44, gorunen: 10) == nil)
    }

    /// Uzun sayfa: ilk ekranın resimleri bütün, kalanlar altında; hiçbir resim ilk ekranın sınırını kesmez.
    @Test func ilkEkrandaYarimResimYok() {
        var r = SabitUretec(tohum: 21)
        for tur in 0..<400 {
            let n = Int.random(in: 1...24, using: &r)
            let alan = KitapKenarAlani(serit: 96, ara: 22, sutun: 372, yukseklik: CGFloat.random(in: 300...1400, using: &r))
            let ekran = CGFloat.random(in: 250...700, using: &r)
            let ogeler = (0..<n).map { oge("k\($0)", $0, [.oturdu, .tanidik, .yeni][Int.random(in: 0...2, using: &r)]) }
            let konumlar = Dictionary(uniqueKeysWithValues: (0..<n).map {
                ($0, CGPoint(x: CGFloat.random(in: 0...372, using: &r), y: CGFloat.random(in: 0...alan.yukseklik, using: &r)))
            })
            let y = kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan, ilkEkran: ekran, satirYuksekligi: 44)
            denetle(y, alan, "\(tur)")
            guard ekran < alan.yukseklik else {
                #expect(y == kitapKenarYerleri(ogeler: ogeler, konumlar: konumlar, alan: alan), "\(tur)")
                continue
            }
            for yer in y {
                let satirGorunur = konumlar[yer.oge.parca]!.y + 16 <= ekran
                #expect(satirGorunur ? yer.altyazi.maxY <= ekran : yer.resim.minY >= ekran, "\(tur)")
            }
        }
    }

    // MARK: Alıntı

    @Test func alintiKelimeninCumlesi() {
        let b = belirtecle("A Title\n\nIt is raining hard, but her\nyellow raincoat keeps her dry. “Who wants?” Go!\n\nEnd")
        func a(_ k: String) -> KitapAlintisi? { kitapAlintisi(parca: b.firstIndex { $0.metin == k }!, belirtecler: b) }
        #expect(a("raincoat") == KitapAlintisi(once: "It is raining hard, but her yellow ", kelime: "raincoat", sonra: " keeps her dry."))
        #expect(a("It")?.once == "")
        #expect(a("Who") == KitapAlintisi(once: "“", kelime: "Who", sonra: " wants?”"))
        // Tek sözcük alıntı değildir; paragraf sınırı aşılmaz.
        #expect(a("End") == nil)
        #expect(a("Title")?.sonra == "")
        #expect(kitapAlintisi(parca: 9999, belirtecler: b) == nil)
        let uzun = belirtecle(String(repeating: "word ", count: 80) + "end.")
        #expect(kitapAlintisi(parca: 0, belirtecler: uzun) == nil)
    }

    // MARK: İçindekiler

    @Test func icindekilerOlculeri() {
        // Taslak: altı metin 796'lık sayfaya kaymadan sığar.
        let t = KitapIcindekiler(adet: 6, sayfaYuksekligi: 796, genislik: 528)
        #expect(t.satirYuksekligi == 104 && t.resimBoyu == 86)
        #expect(t.listeUstu == 107)
        #expect(t.icerikYuksekligi == 624)
        #expect(t.gorunenYukseklik == 653)
        #expect(!t.kayar && t.tamSatir == 6)
        #expect(t.satir(0) == CGRect(x: 0, y: 0, width: 528, height: 104))
        #expect(t.satir(5).maxY == t.icerikYuksekligi)
        #expect(t.resim == CGRect(x: 0, y: 9, width: 86, height: 86))
        #expect(t.metin == CGRect(x: 104, y: 0, width: 342, height: 104))
        // "%100" (32 pt EB Garamond) 66,9 pt'dir: kesilmeden sığar, satırın sağına dayanır.
        #expect(t.yuzde == CGRect(x: 456, y: 0, width: 72, height: 104))
        // Yedinci metin kaydırır.
        #expect(KitapIcindekiler(adet: 7, sayfaYuksekligi: 796, genislik: 528).kayar)
    }

    @Test func icindekilerSinirlar() {
        let bos = KitapIcindekiler(adet: 0, sayfaYuksekligi: 796, genislik: 528)
        #expect(bos.bos && bos.icerikYuksekligi == 0 && !bos.kayar)
        #expect(!KitapIcindekiler(adet: 1, sayfaYuksekligi: 796, genislik: 528).bos)
        #expect(KitapIcindekiler(adet: -3, sayfaYuksekligi: 796, genislik: 528).bos)
        for p in pencereler {
            let d = KitapDuzeni(pencere: p)
            for n in [0, 1, 6, 40, 5000] {
                let i = d.icindekiler(adet: n)
                #expect(i.gorunenYukseklik >= 3 * 104, "\(p)")
                #expect(i.listeUstu + i.gorunenYukseklik <= d.solSayfa.height, "\(p)")
                #expect(i.kayar == (i.icerikYuksekligi > i.gorunenYukseklik), "\(p)")
                #expect(i.resim.maxX < i.metin.minX && i.metin.maxX < i.yuzde.minX && i.metin.width >= 150, "\(p)")
            }
        }
        for g in [CGFloat.nan, -10, 0, 50, .infinity] {
            let i = KitapIcindekiler(adet: 3, sayfaYuksekligi: g, genislik: g)
            #expect([i.gorunenYukseklik, i.metin.width, i.metin.minX, i.yuzde.minX].allSatisfy { $0.isFinite && $0 >= 0 })
        }
    }

    @Test func icindekilerMetinleri() {
        #expect(KitapIcindekiler.baslik == "İçindekiler")
        #expect(KitapIcindekiler.yuzdeAciklamasi == "ne kadarını anlıyorsun")
        #expect(KitapIcindekiler.bosBaslik == "Bu sayfa şimdilik boş")
        #expect(KitapIcindekiler.bosAciklama == "Açtığın her metin burada bir satır olur: resmi, adı ve ne kadarını anladığın.")
    }
}
