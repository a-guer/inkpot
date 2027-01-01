#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Testing
import Foundation
@testable import InkpotCore

private func yakin(_ a: CGFloat, _ b: CGFloat, _ pay: CGFloat = 1) -> Bool { abs(a - b) <= pay }

private func yakin(_ a: CGRect, _ x: CGFloat, _ y: CGFloat, _ g: CGFloat, _ h: CGFloat, _ pay: CGFloat = 1) -> Bool {
    yakin(a.minX, x, pay) && yakin(a.minY, y, pay) && yakin(a.width, g, pay) && yakin(a.height, h, pay)
}

/// Sonlu, artı ölçülü ve `alan`ın içinde.
private func icinde(_ r: CGRect, _ alan: CGRect) -> Bool {
    [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite)
        && r.size.width > 0 && r.size.height > 0
        && r.minX >= alan.minX - 0.01 && r.minY >= alan.minY - 0.01
        && r.maxX <= alan.maxX + 0.01 && r.maxY <= alan.maxY + 0.01
}

/// Kenar değmesi çakışma sayılmaz.
private func cakisir(_ a: CGRect, _ b: CGRect) -> Bool {
    min(a.maxX, b.maxX) - max(a.minX, b.minX) > 0.01 && min(a.maxY, b.maxY) - max(a.minY, b.minY) > 0.01
}

/// Dikdörtgenin çembere en yakın noktasının merkeze uzaklığı.
private func uzaklik(_ r: CGRect, _ x: CGFloat, _ y: CGFloat) -> CGFloat {
    let dx = max(r.minX - x, 0, x - r.maxX), dy = max(r.minY - y, 0, y - r.maxY)
    return (dx * dx + dy * dy).squareRoot()
}

private let genislikler: [CGFloat] = [900, 1079, 1080, 1280, 1440, 1728, 2200, 3000]
private let yukseklikler: [CGFloat] = [600, 720, 900, 1117, 1800]
private let bozukOlculer: [CGSize] = [
    .zero, CGSize(width: -10, height: -10), CGSize(width: CGFloat.nan, height: 900),
    CGSize(width: CGFloat.infinity, height: CGFloat.infinity), CGSize(width: 1, height: 5000),
]

// MARK: - Pencere

@Suite struct AfisPencereTests {
    @Test func taslakPenceresi() {
        let y = afisPencereYerlesimi(boyut: CGSize(width: 1440, height: 900))
        #expect(y.genis)
        #expect(y.ray == CGRect(x: 0, y: 0, width: 92, height: 900))
        #expect(y.afis == CGRect(x: 92, y: 0, width: 676, height: 900))
        #expect(y.metin == CGRect(x: 768, y: 0, width: 672, height: 900))
        #expect(yakin(y.sutun, 824, 86, 560, 724))
        #expect(yakin(y.ustDugmeler, 824, 28, 578, 44))
        #expect(yakin(y.altCubuk, 824, 826, 560, 44))
    }

    @Test func darPenceredeAfisUstKatmandir() {
        let y = afisPencereYerlesimi(boyut: CGSize(width: 1079, height: 700))
        #expect(!y.genis)
        #expect(y.metin == CGRect(x: 92, y: 0, width: 987, height: 700))
        #expect(yakin(y.afis.midX, y.metin.midX) && yakin(y.afis.midY, 350))
        #expect(afisPencereYerlesimi(boyut: CGSize(width: 1080, height: 700)).genis)
    }

    @Test func hicbirOlcudeCakismaz() {
        for g in genislikler {
            for h in yukseklikler {
                let y = afisPencereYerlesimi(boyut: CGSize(width: g, height: h))
                let pencere = CGRect(x: 0, y: 0, width: g, height: h)
                let etiket: Comment = "\(g)x\(h)"
                #expect(y.genis == (g >= 1080), etiket)
                for r in [y.ray, y.afis, y.metin] { #expect(icinde(r, pencere), etiket) }
                for r in [y.sutun, y.ustDugmeler, y.altCubuk] { #expect(icinde(r, y.metin), etiket) }
                #expect(!cakisir(y.ray, y.metin) && !cakisir(y.ray, y.afis), etiket)
                #expect(!cakisir(y.ustDugmeler, y.sutun) && !cakisir(y.sutun, y.altCubuk), etiket)
                #expect(y.metin.maxX == g, etiket)
                #expect(y.sutun.width >= 340 && y.sutun.width <= 760, etiket)
                if y.genis {
                    #expect(y.afis.minX == y.ray.maxX && y.afis.maxX == y.metin.minX, etiket)
                    #expect(y.afis.width >= 490, etiket)
                }
            }
        }
    }

    @Test func gecersizPencereEnKucukSayilir() {
        let enKucuk = afisPencereYerlesimi(boyut: CGSize(width: 900, height: 600))
        for b in bozukOlculer.prefix(2) { #expect(afisPencereYerlesimi(boyut: b) == enKucuk) }
        #expect(afisPencereYerlesimi(boyut: bozukOlculer[2]).ray.height == 900)
        #expect(afisPencereYerlesimi(boyut: bozukOlculer[3]) == enKucuk)
    }

    @Test func rayOgeleri() {
        let r = afisRayYerlesimi(yukseklik: 900, ogeSayisi: 4)
        #expect(r.ogeler.map(\.minY) == [68, 144, 220, 296])
        #expect(r.ogeler.allSatisfy { $0.minX == 10 && $0.width == 72 && $0.height == 68 })
        #expect(r.ad?.maxY == 874)
        for h in yukseklikler {
            for n in 0...12 {
                let r = afisRayYerlesimi(yukseklik: h, ogeSayisi: n)
                let hepsi = r.ogeler + (r.ad.map { [$0] } ?? [])
                #expect(r.ogeler.count == n)
                for (i, a) in hepsi.enumerated() {
                    #expect(icinde(a, CGRect(x: 0, y: 0, width: 92, height: h)), "\(h) \(n)")
                    for b in hepsi[(i + 1)...] { #expect(!cakisir(a, b), "\(h) \(n)") }
                }
            }
        }
        #expect(afisRayYerlesimi(yukseklik: 600, ogeSayisi: 5).ad != nil)
        #expect(afisRayYerlesimi(yukseklik: 600, ogeSayisi: 7).ad == nil)
        #expect(afisRayYerlesimi(yukseklik: .nan, ogeSayisi: -3).ogeler.isEmpty)
    }
}

// MARK: - Afişin içi

@Suite struct AfisIcTests {
    /// "a", "an", "some", "a/an · some" ve ön eksiz.
    private let onEkler: [CGFloat] = [0, 0.77, 1.5, 2.65, 6.5]

    @Test func taslakAfisi() throws {
        let boyut = CGSize(width: 676, height: 900)
        let y = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 106 * 0.95, onEkEni: 0.767)
        #expect(yakin(y.resim, 176, 30, 500, 500))
        #expect(yakin(y.kelime, 34, 562, 606, 101))
        #expect(yakin(y.anlamSatiri, 40, 676, 600, 44))
        #expect(yakin(y.sesDugmesi, 509, 676, 131, 44))
        #expect(yakin(y.serit, 0, 760, 676, 140))
        #expect(yakin(y.onEkPuntosu, 150))
        let onEk = try #require(y.onEk)
        #expect(yakin(onEk.minX, 36) && yakin(onEk.minY, 30))
        // Daire taslaktaki yerinde: kelimenin üst 44 pt'sine iner.
        #expect(yakin(y.daire, 130, -34, 640, 640))
        // Küçük punto ve iki satırda pay ilk satırla küçülür; artırılmış kontrastta daire kelimeye değmez.
        let kucuk = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 40)
        #expect(yakin(kucuk.daire.maxY - kucuk.kelime.minY, 17.6 - (kucuk.kelime.minY - 562) / 2, 0.5))
        let iki = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 80, kelimeSatiri: 2)
        #expect(iki.daire.maxY <= iki.kelime.minY + 17.6)
        let ayri = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 101, bindir: false)
        #expect(ayri.daire.maxY <= ayri.kelime.minY + 0.01)
        // İki türlü kelimenin sağ yarısı.
        #expect(y.sagYari == CGRect(x: 338, y: 0, width: 338, height: 760))
    }

    @Test func icindekilerHicCakismaz() {
        var afisler = genislikler.flatMap { g in
            yukseklikler.map { afisPencereYerlesimi(boyut: CGSize(width: g, height: $0)).afis.size }
        }
        afisler += [CGSize(width: 360, height: 480), CGSize(width: 1458, height: 600), CGSize(width: 495, height: 1800)]
        for boyut in afisler {
            let alan = CGRect(origin: .zero, size: boyut)
            let kelimeAlani = afisKelimeAlani(boyut: boyut)
            for h: CGFloat in [34 * 0.95, 101, kelimeAlani.height, 5000] {
                for ek in onEkler {
                    let y = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: h, onEkEni: ek)
                    let e: Comment = "\(boyut) kelime \(h) ek \(ek)"
                    for r in [y.resim, y.kelime, y.anlamSatiri, y.anlam, y.sesDugmesi, y.serit, y.sagYari] {
                        #expect(icinde(r, alan), e)
                    }
                    #expect(yakin(y.kelime.width, kelimeAlani.width, 0.01) && y.kelime.height <= kelimeAlani.height + 0.01, e)
                    let sira = [y.resim, y.kelime, y.anlamSatiri, y.serit]
                    for (i, a) in sira.enumerated() { for b in sira[(i + 1)...] { #expect(!cakisir(a, b), e) } }
                    #expect(!cakisir(y.anlam, y.sesDugmesi), e)
                    #expect(y.daire.width > 0 && y.daire.width == y.daire.height, e)
                    #expect(y.daire.maxY <= y.kelime.minY + 0.44 * y.kelime.height + 0.01, e)
                    #expect(y.resim.width == y.resim.height && y.resim.width >= 100, e)
                    #expect((y.onEk == nil) == (ek == 0), e)
                    if let onEk = y.onEk {
                        #expect(icinde(onEk, alan) && !cakisir(onEk, y.resim) && !cakisir(onEk, y.kelime), e)
                        #expect(y.onEkPuntosu >= 14 && y.onEkPuntosu <= 240, e)
                    }
                }
            }
        }
    }

    /// Belge yorumlarının söz verdiği uç değerler.
    @Test func ucDegerler() {
        let boyut = CGSize(width: 676, height: 900)
        for h: CGFloat in [.nan, .infinity, -1, 0, 5] {
            #expect(afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: h).kelime.height == 24)
        }
        #expect(afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 5000).kelime.height == afisKelimeAlani(boyut: boyut).height)
        // İki türlünün bölünme çizgisi dairenin ortası değildir.
        let y = afisIcYerlesimi(boyut: boyut, kelimeYuksekligi: 101)
        #expect(y.sagYari.minX > y.daire.minX && y.daire.midX - y.sagYari.minX > 100)
        // En kısa yazı payı şeritle orantılı küçülür.
        #expect(yakin(afisSeridi(boyut: CGSize(width: 676, height: 140), metinEnleri: [5]).parcalar[0].width, 84 + 12 + 48, 0.01))
        let alcak = afisSeridi(boyut: CGSize(width: 360, height: 105), metinEnleri: [400, 400, 400])
        #expect(alcak.kayar && yakin(alcak.parcalar[0].width, 63 + 12 + 36, 0.01))
    }

    /// Pencereden dev kelimeye bütün zincir: uzun sözcük ve öbeklerde de afiş taşmaz.
    @Test func uzunKelimelerZincirdeSigar() {
        for g in genislikler {
            for h in yukseklikler {
                let afis = afisPencereYerlesimi(boyut: CGSize(width: g, height: h)).afis.size
                let alan = afisKelimeAlani(boyut: afis)
                for em: [CGFloat] in [[2], [4.87], [30], [200], [4.8, 4.6], [26, 25], Array(repeating: 3, count: 40)] {
                    let b = afisKelimeBoyu(sozcukEnleri: em, boslukEni: 0.25, olcuPuntosu: 1, genislik: alan.width, yukseklik: alan.height)
                    let y = afisIcYerlesimi(boyut: afis, kelimeYuksekligi: b.yukseklik, onEkEni: 2.65)
                    let e: Comment = "\(g)x\(h) \(em.prefix(3))"
                    #expect(y.kelime.height >= b.yukseklik - 0.01, e)
                    let hepsi = [y.resim, y.kelime, y.anlam, y.sesDugmesi, y.serit] + [y.onEk].compactMap { $0 }
                    for (i, r) in hepsi.enumerated() {
                        #expect(icinde(r, CGRect(origin: .zero, size: afis)), e)
                        for q in hepsi[(i + 1)...] { #expect(!cakisir(r, q), e) }
                    }
                }
            }
        }
    }

    @Test func gecersizAfisOlcusu() {
        for b in bozukOlculer {
            let y = afisIcYerlesimi(boyut: b, kelimeYuksekligi: .nan, onEkEni: .nan)
            #expect(y.onEk == nil)
            for r in [y.resim, y.kelime, y.anlamSatiri, y.anlam, y.sesDugmesi, y.serit] {
                #expect(r.width.isFinite && r.width > 0 && r.height > 0 && r.minX >= 0 && r.minY >= 0)
            }
        }
    }

    @Test func seritTaslaktaki() {
        let s = afisSeridi(boyut: CGSize(width: 676, height: 140), metinEnleri: [55, 55])
        #expect(yakin(s.resim, 84) && yakin(s.kenar, 36) && s.parcalar.count == 2 && s.artilar.count == 1)
        #expect(yakin(s.sozcukPuntosu, 22))
        #expect(yakin(s.parcalar[0], 36, 28, 151, 84) && yakin(s.parcalar[1].minX, 269) && yakin(s.artilar[0].midX, 228))
        #expect(!s.kayar)
        // Sağında düğme olan şerit: daralan alanda sol pay afişinki olarak kalır.
        #expect(yakin(afisSeridi(boyut: CGSize(width: 524, height: 140), metinEnleri: [55, 55], afisEni: 676).kenar, 36))
    }

    @Test func seritHerSayidaCakismaz() {
        for g: CGFloat in [360, 495, 676, 1458] {
            for h: CGFloat in [104, 120, 140] {
                for n in [0, 1, 2, 3, 4, 5, 12] {
                    let enler = (0..<n).map { CGFloat(30 + ($0 * 47) % 260) }
                    let s = afisSeridi(boyut: CGSize(width: g, height: h), metinEnleri: enler)
                    let alan = CGRect(x: 0, y: 0, width: s.icerikEni, height: h)
                    #expect(s.parcalar.count == n && s.artilar.count == max(0, n - 1))
                    let hepsi = s.parcalar + s.artilar
                    for (i, a) in hepsi.enumerated() {
                        #expect(icinde(a, alan), "\(g) \(h) \(n)")
                        for b in hepsi[(i + 1)...] { #expect(!cakisir(a, b), "\(g) \(h) \(n)") }
                    }
                    #expect(s.kayar == (s.icerikEni > g + 0.01))
                    #expect(s.parcalar.allSatisfy { $0.width >= s.resim + 40 })
                    if n <= 2, g >= 495 { #expect(!s.kayar, "\(g) \(h) \(n)") }
                }
            }
        }
        #expect(afisSeridi(boyut: .zero, metinEnleri: []).parcalar.isEmpty)
        #expect(afisSeridi(boyut: .zero, metinEnleri: [.nan, -5, .infinity]).parcalar.allSatisfy { $0.width.isFinite && $0.width > 0 })
    }
}

// MARK: - Dev kelime

@Suite struct AfisKelimeTests {
    private func boy(_ em: CGFloat..., g: CGFloat = 606, h: CGFloat = 202) -> AfisKelimeBoyu {
        afisKelimeBoyu(sozcukEnleri: em.map { $0 * 100 }, boslukEni: 25, olcuPuntosu: 100, genislik: g, yukseklik: h)
    }

    @Test func sigarKuculurKirilirSikisir() {
        // "raincoat": 516 / 106 em.
        #expect(boy(4.87) == AfisKelimeBoyu(punto: 106, satir: 1, sikisma: 1, kirilma: nil, karar: .sigar))
        let hastane = boy(6.5)
        #expect(hastane.karar == .kucult && hastane.satir == 1 && yakin(hastane.punto, 93))
        // "washing machine": tek satırda 63, iki satırda 106.
        let iki = boy(4.8, 4.6)
        #expect(iki.karar == .kir && iki.satir == 2 && iki.kirilma == 1 && iki.punto == 106)
        // Kısa öbek bölünmez.
        #expect(boy(2, 1).satir == 1)
        // Alçak alanda bölmek kazandırmaz.
        #expect(boy(4.8, 4.6, h: 101).satir == 1)
        // 40 harflik tek sözcük: en küçükte de sığmaz, sıkışır.
        let uzun = boy(26, g: 425)
        #expect(uzun.karar == .sikistir && uzun.punto == 34 && uzun.sikisma < 1)
        // Sıkışan öbek iki satırda kalır.
        let uzunObek = boy(26, 25)
        #expect(uzunObek.karar == .sikistir && uzunObek.satir == 2 && uzunObek.kirilma == 1 && uzunObek.sikisma < 1)
    }

    @Test func enIyiYerdenKirilir() {
        // "in | front of": en geniş satır en dar olan bölme.
        #expect(boy(1, 3, 1, 3).kirilma == 2)
        #expect(boy(6, 1, 1, 1).kirilma == 1)
    }

    @Test func sonucHepSigar() {
        for g: CGFloat in [250, 425, 606, 1400] {
            for h: CGFloat in [40, 101, 124, 202] {
                for sozcukler: [CGFloat] in [[0.5], [3], [9], [40], [2, 2], [8, 9], [1, 5, 2, 7, 3]] {
                    let b = afisKelimeBoyu(sozcukEnleri: sozcukler.map { $0 * 50 }, boslukEni: 12, olcuPuntosu: 50,
                                           genislik: g, yukseklik: h)
                    #expect(b.punto >= 34 && b.punto <= 106 && b.sikisma > 0 && b.sikisma <= 1)
                    #expect(b.yukseklik <= h + 0.01)
                    let satirlar: [ArraySlice<CGFloat>] = b.kirilma.map { [sozcukler[..<$0], sozcukler[$0...]] } ?? [sozcukler[...]]
                    #expect(satirlar.count == b.satir)
                    for s in satirlar {
                        let em = s.reduce(0, +) + CGFloat(s.count - 1) * 0.24
                        #expect(em * b.punto * b.sikisma <= g + 0.01, "\(sozcukler) \(g)x\(h)")
                    }
                }
            }
        }
    }

    @Test func gecersizOlcu() {
        #expect(afisKelimeBoyu(olculenEn: 0, olcuPuntosu: 100, genislik: 600, yukseklik: 101).punto == 106)
        for b in [afisKelimeBoyu(olculenEn: .nan, olcuPuntosu: 0, genislik: 600, yukseklik: 101),
                  afisKelimeBoyu(olculenEn: 300, olcuPuntosu: 100, genislik: 0, yukseklik: 0),
                  afisKelimeBoyu(olculenEn: 300, olcuPuntosu: 100, genislik: .nan, yukseklik: -4)] {
            #expect(b.punto.isFinite && b.punto >= 34 && b.punto <= 106 && b.sikisma == 1 && b.satir == 1)
        }
    }
}

// MARK: - Renkler

@Suite struct AfisRenkTests {
    private let halkalar: [HalkaRengi] = [.sayilabilir, .sayilamaz, .ikili, .duzensiz, .notr]
    private func ikisi(_ a: RenkCifti, _ b: RenkCifti) -> Double {
        min(kontrast(a.acik, b.acik), kontrast(a.koyu, b.koyu))
    }

    @Test func taslakRenkleri() {
        let mavi = AfisRenkleri.renkler(.sayilabilir), turuncu = AfisRenkleri.renkler(.sayilamaz)
        #expect(mavi.zemin.acik == 0x2B6BFF && mavi.yazi.acik == 0xFFFFFF && mavi.daire.acik == 0x9CC3FF)
        #expect(mavi.dugme.acik == 0xFFFFFF && mavi.dugmeYazi.acik == 0x1B4FD0 && mavi.onEk.acik == 0x0E1116)
        #expect(turuncu.zemin.acik == 0xFF7A2E && turuncu.yazi.acik == 0x0E1116 && turuncu.daire.acik == 0xFFCB2E)
        #expect(turuncu.dugme.acik == 0x0E1116 && turuncu.dugmeYazi.acik == 0xFFFFFF)
        #expect(Set(halkalar.map { AfisRenkleri.renkler($0).zemin.acik }).count == 5)
        #expect(halkalar.filter { AfisRenkleri.renkler($0).ikinciZemin != nil } == [.ikili])
        #expect(halkalar.filter { AfisRenkleri.renkler($0).ikinciDaire != nil } == [.ikili])
    }

    @Test func kontrastlar() {
        for h in halkalar {
            let r = AfisRenkleri.renkler(h)
            for z in [r.zemin, r.ikinciZemin].compactMap({ $0 }) {
                #expect(ikisi(r.yazi, z) >= 4.5, "\(h) yazı")
                #expect(ikisi(r.onEk, z) >= 3, "\(h) ön ek")
            }
            // Dev kelimenin üstü daireye biner. Taslağın mavisi (ve onun gibi mor) bilerek düşük karşıtlıdır.
            for d in [r.daire, r.ikinciDaire].compactMap({ $0 }) where h != .sayilabilir && h != .duzensiz {
                #expect(ikisi(r.yazi, d) >= 3, "\(h) yazı daire")
            }
            // Ön ek dairenin kenarına binebilir.
            for d in [r.daire, r.ikinciDaire].compactMap({ $0 }) { #expect(ikisi(r.onEk, d) >= 3, "\(h) ön ek daire") }
            #expect(ikisi(r.dugmeYazi, r.dugme) >= 4.5, "\(h) düğme")
            #expect(ikisi(r.seritYazi, r.serit) >= 4.5, "\(h) şerit")
        }
    }

    @Test func kutuRenkleri() {
        let r = AfisRenkleri.kutular
        #expect(r.count == 6)
        #expect(r.map(\.zemin.acik) == [0x2B6BFF, 0xFFCB2E, 0xFFB3CF, 0xFF7A2E, 0x19A463, 0xC9B8F5])
        #expect(r.map(\.daire.acik) == [0x9CC3FF, 0xFFFFFF, 0xFFFFFF, 0xFFCB2E, 0x9BE8BF, 0xFFFFFF])
        for (i, k) in r.enumerated() {
            #expect(ikisi(k.yazi, k.zemin) >= 4.5, "kutu \(i)")
            #expect(k.yaziDairedeOkunur == (ikisi(k.yazi, k.daire) >= 4.5), "kutu \(i)")
        }
        #expect(r.map(\.yaziDairedeOkunur) == [false, true, true, true, true, true])
        #expect(AfisRenkleri.kutu(7) == r[1] && AfisRenkleri.kutu(-1) == r[5])
    }
}

// MARK: - Afiş duvarı

@Suite struct AfisDuvariTests {
    private let sayilar = [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 17, 40, 300]

    @Test func altiMetinTaslaktaki() {
        let d = afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: 6)
        #expect(d.kutular.map(\.cerceve) == [
            CGRect(x: 0, y: 0, width: 560, height: 560), CGRect(x: 560, y: 0, width: 394, height: 340),
            CGRect(x: 954, y: 0, width: 394, height: 340), CGRect(x: 560, y: 340, width: 394, height: 560),
            CGRect(x: 954, y: 340, width: 394, height: 280), CGRect(x: 954, y: 620, width: 394, height: 280),
        ])
        #expect(d.getir == CGRect(x: 0, y: 560, width: 560, height: 340))
        #expect(d.yukseklik == 900)
        #expect(d.kutular.map(\.renkSirasi) == [0, 1, 2, 3, 4, 5])
        #expect(d.kutular.map(\.sira) == [0, 1, 2, 3, 4, 5])
    }

    /// Metin çoğalınca ilk ekran taslaktaki gibi kalır, artanlar alta iner: ilk metin daralmaz.
    @Test func cokMetindeIlkKutuDaralmaz() {
        for n in [5, 6, 7, 8, 9, 12, 40] {
            let d = afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: n)
            #expect(d.kutular[0].cerceve == CGRect(x: 0, y: 0, width: 560, height: 560), "n=\(n)")
            #expect(d.getir == CGRect(x: 0, y: 560, width: 560, height: 340), "n=\(n)")
        }
        let sekiz = afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: 8)
        let alti = afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: 6)
        #expect(sekiz.kutular.prefix(6).map(\.cerceve) == alti.kutular.map(\.cerceve))
    }

    /// Küçük kutuda yüzde (ve altındaki sürüm seçimi) resimden de daireden de ayrı durur.
    @Test func kucukKutudaYuzdeAyriDurur() {
        for g: CGFloat in [300, 305, 334, 394, 477] {
            for h: CGFloat in [240, 251, 280, 340, 415, 479, 560] {
                for em: CGFloat in [1.9, 2.65] {
                    for surumlu in [false, true] {
                        let i = afisKutuIci(boyut: CGSize(width: g, height: h), yuzdeEni: em, surumlu: surumlu)
                        guard !i.buyuk else { continue }
                        let e: Comment = "\(g)x\(h) \(em) \(surumlu)"
                        var alan = i.yuzde
                        if surumlu { alan.size = CGSize(width: max(alan.width, 94), height: alan.height + 34) }
                        #expect(uzaklik(alan, i.resim.midX, i.resim.midY) >= i.resim.width / 2 + 9.9, e)
                        #expect(uzaklik(alan, i.daire.midX, i.daire.midY) >= i.daire.width / 2 + 9.9, e)
                        #expect(i.resim.width >= 96 && i.daire.maxY <= i.baslik.minY + 0.01, e)
                    }
                }
            }
        }
    }

    /// Boş Kitaplık'ın afişi: "seni bekliyor" 7,24 em'dir; 1280 pt pencerede 523 pt'lik kutudan taşıp kesiliyordu.
    @Test func bosAfisinYazisiKutuyaSigar() {
        let enler: [CGFloat] = [4.55, 7.24]
        #expect(afisBosPuntosu(genislik: 523, satirEnleri: enler) == 63)
        #expect(afisBosPuntosu(genislik: 593, satirEnleri: enler) == 72)
        for g in stride(from: CGFloat(300), through: 1400, by: 7) {
            let p = afisBosPuntosu(genislik: g, satirEnleri: enler)
            #expect(p <= 72 && p * 7.24 <= g - 60, "\(g)")
        }
        #expect(afisBosPuntosu(genislik: 0, satirEnleri: enler) > 0)
        #expect(afisBosPuntosu(genislik: .nan, satirEnleri: []) > 0)
    }

    @Test func bosDuvarYalnizGetirKutusudur() {
        let d = afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: 0)
        #expect(d.kutular.isEmpty && d.getir == CGRect(x: 0, y: 0, width: 1348, height: 900) && d.yukseklik == 900)
        #expect(afisDuvari(genislik: 1348, ekranYuksekligi: 900, metinSayisi: -4) == d)
    }

    @Test func herSayidaHerGenislikteBosluksuz() {
        for g in genislikler.map({ $0 - 92 }) + [300, 500, 660, 726, 1347.5] {
            for h in yukseklikler {
                for n in sayilar {
                    let d = afisDuvari(genislik: g, ekranYuksekligi: h, metinSayisi: n)
                    let e: Comment = "\(g)x\(h) n=\(n)"
                    let duvar = CGRect(x: 0, y: 0, width: g, height: d.yukseklik)
                    let hepsi = d.kutular.map(\.cerceve) + [d.getir]
                    #expect(d.kutular.map(\.sira) == Array(0..<n), e)
                    #expect(d.yukseklik >= h, e)
                    #expect(hepsi.allSatisfy { icinde($0, duvar) && $0.width >= 299.99 && $0.height >= 239.99 }, e)
                    // Çakışmayan kutuların alanı duvarınkine eşitse boşluk yoktur.
                    var cakisan = 0
                    for (i, a) in hepsi.enumerated() { for b in hepsi[(i + 1)...] where cakisir(a, b) { cakisan += 1 } }
                    #expect(cakisan == 0, e)
                    let toplam = hepsi.reduce(CGFloat(0)) { $0 + $1.width * $1.height }
                    #expect(abs(toplam - g * d.yukseklik) < 1, e)
                    // Getirme kutusu ilk ekranda ve içeriği sığacak kadar büyük.
                    #expect(d.getir.maxY <= h + 0.01 && d.getir.height >= 280 && d.getir.width >= min(g, 360) - 0.01, e)
                }
            }
        }
    }

    @Test func boylarDegisirVeAsiriIncelmez() {
        for g in genislikler.map({ $0 - 92 }) {
            for h in yukseklikler {
                for n in sayilar where n >= 3 {
                    let d = afisDuvari(genislik: g, ekranYuksekligi: h, metinSayisi: n)
                    let e: Comment = "\(g)x\(h) n=\(n)"
                    #expect(Set(d.kutular.map { "\($0.cerceve.width)x\($0.cerceve.height)" }).count >= 2, e)
                    #expect(d.kutular.filter { $0.cerceve.width == g }.count <= 1, e)
                    for k in d.kutular {
                        let oran = k.cerceve.width / k.cerceve.height
                        #expect(oran > 0.35 && oran < 3.7, "\(g)x\(h) n=\(n) \(k.cerceve)")
                    }
                }
            }
        }
    }

    @Test func komsuKutularAyniRenkteDegildir() {
        for g in genislikler.map({ $0 - 92 }) {
            for n in sayilar {
                let k = afisDuvari(genislik: g, ekranYuksekligi: 900, metinSayisi: n).kutular
                for (i, a) in k.enumerated() {
                    #expect((0..<6).contains(a.renkSirasi))
                    for b in k[(i + 1)...] where a.renkSirasi == b.renkSirasi {
                        #expect(!cakisir(a.cerceve.insetBy(dx: -1, dy: 0), b.cerceve)
                                && !cakisir(a.cerceve.insetBy(dx: 0, dy: -1), b.cerceve), "\(g) n=\(n) \(i)")
                    }
                }
            }
        }
    }

    @Test func gecersizGirdi() {
        for b in bozukOlculer {
            let d = afisDuvari(genislik: b.width, ekranYuksekligi: b.height, metinSayisi: 5)
            #expect(d.kutular.count == 5 && d.yukseklik.isFinite && d.yukseklik >= 520)
            let kutular: [CGRect] = d.kutular.map(\.cerceve) + [d.getir]
            let saglam = kutular.allSatisfy { (k: CGRect) -> Bool in k.width >= 299 && k.height >= 239 && k.minX >= 0 }
            #expect(saglam)
        }
        let a = afisDuvari(genislik: 1500, ekranYuksekligi: 800, metinSayisi: 23)
        #expect(a == afisDuvari(genislik: 1500, ekranYuksekligi: 800, metinSayisi: 23))
    }

    @Test func kutununIciTaslaktaki() {
        let buyuk = afisKutuIci(boyut: CGSize(width: 560, height: 560), yaziDairedeOkunur: false)
        #expect(buyuk.yuzdePuntosu == 64 && yakin(buyuk.baslikPuntosu, 50) && yakin(buyuk.kenar, 26))
        #expect(yakin(buyuk.resim, 146, 14, 400, 400, 12))
        #expect(yakin(buyuk.daire, 168, -64, 456, 456, 18))
        let uzun = afisKutuIci(boyut: CGSize(width: 394, height: 560))
        #expect(yakin(uzun.baslikPuntosu, 33) && yakin(uzun.resim, 50, 96, 330, 330, 14))
        let orta = afisKutuIci(boyut: CGSize(width: 394, height: 340))
        #expect(orta.yuzdePuntosu == 40 && yakin(orta.baslikPuntosu, 25) && yakin(orta.resim, 190, 2, 206, 206, 4))
        let kucuk = afisKutuIci(boyut: CGSize(width: 394, height: 280))
        #expect(yakin(kucuk.baslikPuntosu, 23) && yakin(kucuk.resim, 206, 2, 190, 190, 6))
    }

    /// Archivo'nun 1 puntodaki sözcük enleri (dev yazı, başlığın harf aralığı); kutunun başlık yeri 348 pt.
    @Test func baslikSatirlariTaslaktaki() {
        func bol(_ enler: [CGFloat], _ punto: CGFloat, _ satir: Int) -> [Range<Int>]? {
            afisBasligi(sozcukEnleri: enler, boslukEni: 0.262, genislik: 347 / punto, enCokSatir: satir)?.satirlar
        }
        // New bridge / makes the way / to school safer. Küçülen yazıda ilk satıra "makes" de sığar ve "safer" son satırda
        // tek kalırdı: satırlar yine aynıdır.
        let kopru: [CGFloat] = [2.81, 3.754, 4.039, 1.986, 2.532, 1.248, 4, 3.133]
        for punto: CGFloat in [33, 31] { #expect(bol(kopru, punto, 3) == [0..<2, 2..<5, 5..<8]) }
        // Unit 3 · Simple / Equations ve Team meeting moved / to Thursday olduğu gibi.
        #expect(bol([2.463, 0.766, 0.383, 4.083, 6.038], 25, 2) == [0..<4, 4..<5])
        #expect(bol([3.495, 4.937, 4.108, 1.248, 5.653], 25, 2) == [0..<3, 3..<5])
        #expect(bol([1, 2, 3], 33, 3) == [0..<3])
    }

    @Test func baslikSatirlariHepSigar() throws {
        var uretec: UInt64 = 7
        func rastgele(_ n: Int) -> Int {
            uretec = uretec &* 6364136223846793005 &+ 1442695040888963407
            return Int((uretec >> 33) % UInt64(n))
        }
        var bolunen = 0
        for _ in 0..<600 {
            let enler = (0..<(1 + rastgele(9))).map { _ in CGFloat(5 + rastgele(60)) / 10 }
            let genislik = CGFloat(60 + rastgele(90)) / 10, satir = 2 + rastgele(2)
            guard let b = afisBasligi(sozcukEnleri: enler, boslukEni: 0.26, genislik: genislik, enCokSatir: satir) else { continue }
            bolunen += 1
            #expect(b.satirlar.count <= satir && b.satirlar.allSatisfy { !$0.isEmpty })
            #expect(b.satirlar.flatMap { Array($0) } == Array(enler.indices))
            #expect(b.olcek >= 0.749 && b.olcek <= 1)
            for r in b.satirlar {
                #expect((enler[r].reduce(0, +) + CGFloat(r.count - 1) * 0.26) * b.olcek <= genislik + 0.001)
            }
        }
        #expect(bolunen > 200)
        // Sığmak için küçülür; hiç sığmayan başlık çağırana kalır.
        #expect(try #require(afisBasligi(sozcukEnleri: [11], boslukEni: 0.26, genislik: 10, enCokSatir: 2)).olcek < 1)
        #expect(afisBasligi(sozcukEnleri: [20], boslukEni: 0.26, genislik: 10, enCokSatir: 2) == nil)
        #expect(afisBasligi(sozcukEnleri: [], boslukEni: 0.26, genislik: 10, enCokSatir: 2) == nil)
        #expect(afisBasligi(sozcukEnleri: [1], boslukEni: 0.26, genislik: .nan, enCokSatir: 2) == nil)
    }

    @Test func kutununIciHicCakismaz() {
        for g: CGFloat in [300, 338, 394, 470, 560, 808, 1348, 1500, 2908] {
            for h: CGFloat in [240, 280, 340, 479, 480, 560, 900, 1800] {
                for okunur in [true, false] {
                    for em: CGFloat in [1.9, 2.65, 3.5] {
                        let i = afisKutuIci(boyut: CGSize(width: g, height: h), yuzdeEni: em, yaziDairedeOkunur: okunur)
                        let e: Comment = "\(g)x\(h) \(okunur) \(em)"
                        let alan = CGRect(x: 0, y: 0, width: g, height: h)
                        for r in [i.yuzde, i.baslik, i.resim] { #expect(icinde(r, alan), e) }
                        #expect(!cakisir(i.yuzde, i.baslik) && !cakisir(i.resim, i.baslik), e)
                        #expect(i.resim.width >= 96, e)
                        // Resmin iç çemberi (çizimin kendisi) yüzdeye değmez.
                        #expect(uzaklik(i.yuzde, i.resim.midX, i.resim.midY) >= i.resim.width / 2 - 0.01, e)
                        #expect(i.daire.maxY <= i.baslik.minY + 0.01 && i.daire.width > 0, e)
                        if !okunur {
                            #expect(uzaklik(i.yuzde, i.daire.midX, i.daire.midY) >= i.daire.width / 2 - 0.01, e)
                        }
                    }
                }
            }
        }
        for b in bozukOlculer {
            let i = afisKutuIci(boyut: b, yuzdeEni: .nan)
            #expect(i.resim.width > 0 && i.resim.width.isFinite && i.baslik.width > 0)
        }
    }
}
