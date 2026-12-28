#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

private func yakin(_ a: CGFloat, _ b: CGFloat, _ pay: CGFloat = 0.01) -> Bool { abs(a - b) <= pay }

private func yakin(_ a: CGRect, _ b: CGRect, _ pay: CGFloat = 0.01) -> Bool {
    yakin(a.minX, b.minX, pay) && yakin(a.minY, b.minY, pay)
        && yakin(a.width, b.width, pay) && yakin(a.height, b.height, pay)
}

private func yakin(_ a: CGSize, _ b: CGSize) -> Bool { yakin(a.width, b.width) && yakin(a.height, b.height) }

/// Sonlu ve eksi olmayan ölçü.
private func saglam(_ r: CGRect) -> Bool {
    [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite)
        && r.size.width >= 0 && r.size.height >= 0
}

/// `ic`, yuvarlama payıyla `dis`in içinde.
private func icinde(_ ic: CGRect, _ dis: CGRect) -> Bool {
    ic.minX >= dis.minX - 0.001 && ic.minY >= dis.minY - 0.001
        && ic.maxX <= dis.maxX + 0.001 && ic.maxY <= dis.maxY + 0.001
}

/// Yuvarlama payından büyük ortak alan.
private func cakisir(_ a: CGRect, _ b: CGRect) -> Bool {
    min(a.maxX, b.maxX) - max(a.minX, b.minX) > 0.001 && min(a.maxY, b.maxY) - max(a.minY, b.minY) > 0.001
}

/// Desteklenen pencereler: 900×600 … 3000×1800, her oranda.
private let pencereler: [CGSize] = stride(from: 900, through: 3000, by: 60).flatMap { g in
    stride(from: 600, through: 1800, by: 150).map { CGSize(width: CGFloat(g), height: CGFloat($0)) }
} + [CGSize(width: 1079, height: 600), CGSize(width: 1080, height: 600), CGSize(width: 1512, height: 982),
     CGSize(width: 1728, height: 1117)]

private let bozukOlculer: [CGSize] = [
    .zero, CGSize(width: -10, height: 20), CGSize(width: 20, height: -1), CGSize(width: CGFloat.nan, height: 100),
    CGSize(width: 100, height: CGFloat.infinity), CGSize(width: 0.5, height: 0.5), CGSize(width: 3, height: 900),
    CGSize(width: 900, height: 3), CGSize(width: 1e12, height: 1e12),
    CGSize(width: CGFloat.greatestFiniteMagnitude, height: 900), CGSize(width: 900, height: 1e300),
]

// MARK: Delikli kenar

@Suite struct PulKenariTests {
    /// Taslaktaki duvar pulu: 120×144, diş adımı 8 → 15 × 18 diş.
    @Test func taslakPulu() {
        let k = PulKenari(olcu: CGSize(width: 120, height: 144), hedefAdim: 8)
        #expect(k.disX == 15 && k.disY == 18)
        #expect(yakin(k.adimX, 8) && yakin(k.adimY, 8))
        #expect(yakin(k.yaricap, 2.72))
        #expect(yakin(k.yuzey, CGRect(x: 8, y: 8, width: 104, height: 128)))
        #expect(yakin(k.resim, CGRect(x: 9.5, y: 8, width: 101, height: 101), 0.5))
        #expect(k.etiket.map { yakin($0, CGRect(x: 15, y: 117, width: 90, height: 15)) } == true)
        #expect(k.yaziBoyu == 12)
        // Adım verilmezse kısa kenara 15 diş.
        #expect(PulKenari(olcu: CGSize(width: 120, height: 144)) == k)
    }

    /// Hedefe bölünmeyen ölçüde de her kenarda tam diş; adım hedefe yakın kalır.
    @Test func dislerIkiKenaraTamSigar() {
        for (g, y, h) in [(117.0, 143.0, 8.0), (101.3, 77.7, 6), (452, 310, 9.5), (62, 62, 5)] {
            let k = PulKenari(olcu: CGSize(width: g, height: y), hedefAdim: h)
            #expect(yakin(CGFloat(k.disX) * k.adimX, g))
            #expect(yakin(CGFloat(k.disY) * k.adimY, y))
            #expect(abs(k.adimX - h) < h * 0.1 && abs(k.adimY - h) < h * 0.1)
        }
    }

    @Test func centiklerKenarUstundeVeAyrik() {
        let k = PulKenari(olcu: CGSize(width: 120, height: 144), hedefAdim: 8)
        #expect(k.centikler.count == 2 * (15 + 18))
        for c in k.centikler {
            #expect(c.x == 0 || c.x == 120 || c.y == 0 || c.y == 144)
        }
        for (i, a) in k.centikler.enumerated() {
            for b in k.centikler[(i + 1)...] {
                #expect(hypot(a.x - b.x, a.y - b.y) > 2 * k.yaricap)
            }
        }
        for kose in [CGPoint(x: 0, y: 0), CGPoint(x: 120, y: 0), CGPoint(x: 120, y: 144), CGPoint(x: 0, y: 144)] {
            #expect(k.centikler.filter { $0 == kose }.count == 1)
        }
    }

    /// Yolun alanı = dikdörtgen − kenarlarda yarım, köşelerde çeyrek daireler (yaylar içe dönük).
    @Test func yolunAlaniCentikleriDuser() {
        for olcu in [CGSize(width: 120, height: 144), CGSize(width: 97.3, height: 61), CGSize(width: 10, height: 12)] {
            let k = PulKenari(olcu: olcu, hedefAdim: 8)
            let noktalar = duzlestir(k.yol)
            var alan: CGFloat = 0
            for i in noktalar.indices {
                let a = noktalar[i], b = noktalar[(i + 1) % noktalar.count]
                alan += (a.x * b.y - b.x * a.y) / 2
            }
            let yarim = CGFloat(2 * (k.disX - 1) + 2 * (k.disY - 1)) / 2 + 1
            let beklenen = olcu.width * olcu.height - yarim * .pi * k.yaricap * k.yaricap
            // İşaret artı: y aşağıyken saat yönünde.
            #expect(abs(alan - beklenen) < beklenen * 0.002)
            #expect(noktalar.allSatisfy {
                $0.x >= -0.001 && $0.y >= -0.001 && $0.x <= olcu.width + 0.001 && $0.y <= olcu.height + 0.001
            })
            // Her çentik yayı kendi dairesinin üstünde.
            #expect(noktalar.allSatisfy { p in
                k.centikler.contains { abs(hypot($0.x - p.x, $0.y - p.y) - k.yaricap) < 0.01 }
            })
        }
    }

    private func duzlestir(_ yol: [PulYolu]) -> [CGPoint] {
        var sonuc: [CGPoint] = []
        for p in yol {
            switch p {
            case .tasi(let a), .cizgi(let a): sonuc.append(a)
            case .egri(let son, let k1, let k2):
                let bas = sonuc.last!
                for i in 1...16 {
                    let t = CGFloat(i) / 16, u = 1 - t
                    let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
                    sonuc.append(CGPoint(x: a * bas.x + b * k1.x + c * k2.x + d * son.x,
                                         y: a * bas.y + b * k1.y + c * k2.y + d * son.y))
                }
            case .kapat: break
            }
        }
        return sonuc
    }

    @Test func dikislerBeyazKenarda() {
        let k = PulKenari(olcu: CGSize(width: 120, height: 144), hedefAdim: 8)
        #expect(k.dikisler.count == 2 * (14 + 17))
        for d in k.dikisler {
            #expect(saglam(d) && icinde(d, CGRect(x: 0, y: 0, width: 120, height: 144)))
            #expect(!cakisir(d, k.yuzey))
        }
    }

    /// Resim ve etiket her ölçüde yüzeyin içinde ve ayrı; küçük pulda etiket yok.
    @Test func icAlanlarCakismaz() {
        for g in stride(from: 6.0, through: 400, by: 7.3) {
            for oran in [0.3, 0.7, 1, 1.22, 2.5] {
                let k = PulKenari(olcu: CGSize(width: g, height: g * oran))
                #expect(saglam(k.yuzey) && saglam(k.resim))
                #expect(k.resim.width > 0)
                #expect(icinde(k.resim, k.yuzey))
                #expect(yakin(k.resim.width, k.resim.height))
                if let e = k.etiket {
                    #expect(e.width > 0 && icinde(e, k.yuzey) && !cakisir(e, k.resim))
                }
                if g <= 60 { #expect(k.etiket == nil) }
            }
        }
        #expect(PulKenari(olcu: CGSize(width: 44, height: 44)).etiket == nil)
    }

    @Test func bozukOlcuBosKalir() {
        for o in bozukOlculer {
            for adim in [8, 0, -3, CGFloat.nan, .infinity] {
                let k = PulKenari(olcu: o, hedefAdim: adim)
                #expect(saglam(k.yuzey) && saglam(k.resim) && k.yaricap.isFinite && k.yaricap >= 0)
                #expect(k.centikler.allSatisfy { $0.x.isFinite && $0.y.isFinite })
            }
        }
        #expect(PulKenari(olcu: .zero).yol.isEmpty)
        #expect(PulKenari(olcu: CGSize(width: CGFloat.nan, height: 5)).centikler.isEmpty)
    }
}

// MARK: Damga

@Suite struct PulDamgasiTests {
    /// Taslak: 120 pt pulda merkez (70; 33,6), yarıçaplar 24 ve 15,2, üç dalga 97,2'den başlar.
    @Test func taslakDamgasi() {
        let d = PulDamgasi(pul: CGSize(width: 120, height: 144))
        #expect(yakin(d.merkez.x, 70) && yakin(d.merkez.y, 33.6))
        #expect(yakin(d.disYaricap, 24) && yakin(d.icYaricap, 15.2))
        #expect(yakin(d.cizgiKalinligi, 2))
        #expect(d.dalgalar.count == 3)
        #expect(zip(d.dalgalar, [19.2, 30.4, 41.6]).allSatisfy { yakin($0.baslangic.y, $1) && yakin($0.baslangic.x, 97.2) })
        for w in d.dalgalar {
            #expect(w.egriler.count == 3)
            #expect(w.egriler.allSatisfy { yakin($0.bitis.y, w.baslangic.y) })
            // Tepe, çukur, tepe.
            #expect(w.egriler[0].kontrol.y < w.baslangic.y && w.egriler[1].kontrol.y > w.baslangic.y)
            #expect(w.egriler[2].kontrol.y < w.baslangic.y)
            #expect(yakin(w.egriler[2].bitis.x, 154.8))
        }
    }

    @Test func herOlcudeSaglam() {
        for g in stride(from: 10.0, through: 400, by: 13) {
            for oran in [0.3, 1, 1.22, 3] {
                let o = CGSize(width: g, height: g * oran)
                let d = PulDamgasi(pul: o)
                let daire = CGRect(x: d.merkez.x - d.disYaricap, y: d.merkez.y - d.disYaricap,
                                   width: 2 * d.disYaricap, height: 2 * d.disYaricap)
                #expect(icinde(daire, CGRect(origin: .zero, size: o)))
                #expect(d.icYaricap < d.disYaricap && d.icYaricap > 0)
                // Dalgalar pulun içinde ve daireden sonra başlar.
                #expect(d.dalgalar.allSatisfy { $0.baslangic.x < g && $0.baslangic.x > daire.maxX })
            }
        }
        for o in bozukOlculer {
            let d = PulDamgasi(pul: o)
            #expect(d.merkez.x.isFinite && d.merkez.y.isFinite && d.disYaricap >= 0 && d.disYaricap.isFinite)
        }
        #expect(PulDamgasi(pul: .zero).dalgalar.isEmpty)
    }
}

// MARK: Duvar

@Suite struct PulDuvariTests {
    /// 1440×900 taslağı: 700×800 alanda 5 sütun, 120×144 pul, yatay 11, dikey 14 ara.
    @Test func taslakDuvari() {
        let d = PulDuvari(alan: CGSize(width: 700, height: 800), adet: 25)
        #expect(d.sutun == 5 && d.satir == 5)
        #expect(yakin(d.pul.width, 120) && yakin(d.pul.height, 144))
        #expect(yakin(d.aralikX, 11) && yakin(d.aralikY, 14))
        #expect(yakin(d.cerceve(0), CGRect(x: 22, y: 8, width: 120, height: 144)))
        #expect(yakin(d.cerceve(24), CGRect(x: 546, y: 640, width: 120, height: 144)))
        #expect(yakin(d.toplamYukseklik, 800))
        #expect(d.gorunenYuva == 25)
    }

    @Test func bosTekVeCokPul() {
        let alan = CGSize(width: 700, height: 800)
        let bos = PulDuvari(alan: alan, adet: 0)
        #expect(bos.satir == 0 && bos.sutun == 5 && yakin(bos.toplamYukseklik, 24))
        #expect(bos.ortusen(CGRect(origin: .zero, size: alan)).isEmpty)
        #expect(PulDuvari(alan: alan, adet: -4) == bos)
        let tek = PulDuvari(alan: alan, adet: 1)
        #expect(tek.satir == 1 && yakin(tek.toplamYukseklik, 8 + 144 + 16))
        let cok = PulDuvari(alan: alan, adet: 100_001)
        #expect(cok.satir == 20_001)
        #expect(yakin(cok.toplamYukseklik, cok.cerceve(100_000).maxY + 16))
        #expect(PulDuvari(alan: alan, adet: .max).toplamYukseklik.isFinite)
    }

    /// Boş yuvalar pulların bittiği yerden başlar, alana sığar; duvar doluysa ya da taşıyorsa aralık boştur.
    @Test func bosYuvalar() {
        let alan = CGSize(width: 700, height: 800)
        #expect(PulDuvari(alan: alan, adet: 0).bosYuvalar == 0..<25)
        #expect(PulDuvari(alan: alan, adet: 7).bosYuvalar == 7..<25)
        for adet in [25, 26, 40, 300] { #expect(PulDuvari(alan: alan, adet: adet).bosYuvalar.isEmpty) }
        #expect(PulDuvari(alan: .zero, adet: 3).bosYuvalar.isEmpty)
        let d = PulDuvari(alan: alan, adet: 7)
        #expect(d.bosYuvalar.allSatisfy { icinde(d.cerceve($0), CGRect(origin: .zero, size: alan)) })
    }

    @Test func sutunGenisligeUyar() {
        var onceki = 0
        for g in stride(from: 60.0, through: 2400, by: 20) {
            let d = PulDuvari(alan: CGSize(width: g, height: 800), adet: 60)
            #expect(d.sutun >= onceki)
            onceki = d.sutun
            let icSag = d.cerceve(d.sutun - 1).maxX
            #expect(icSag <= g + 0.001 && d.cerceve(0).minX > 0)
            #expect(yakin(d.pul.height, d.pul.width * 1.2, d.pul.width * 0.05))
            if g >= 500 { #expect(d.pul.width >= 100 && d.pul.width <= 190) }
            for i in 0..<24 {
                #expect(saglam(d.cerceve(i)))
                for j in (i + 1)..<25 { #expect(!cakisir(d.cerceve(i), d.cerceve(j))) }
            }
        }
        #expect(onceki >= 10)
    }

    /// Taşan duvar tam sıranın altında biter, sonraki sıranın dişi görünmez; kaydırma hep bir sıranın başında durur.
    @Test func duvarTamSiraylaBiter() {
        let taslak = PulDuvari(alan: CGSize(width: 700, height: 800), adet: 43)
        #expect(yakin(taslak.aralikY, 14) && yakin(taslak.gorunenYukseklik, 792))
        #expect(taslak.cerceve(25).minY > taslak.gorunenYukseklik)
        #expect(yakin(taslak.icerikYuksekligi, 792 + 4 * 158))
        #expect(yakin(taslak.kaydirmaYeri(100), 158) && taslak.kaydirmaYeri(60) == 0 && taslak.kaydirmaYeri(-9) == 0)
        #expect(yakin(taslak.kaydirmaYeri(5000), 4 * 158) && taslak.kaydirmaYeri(.nan) == 0)
        for boy in stride(from: 300.0, through: 1700, by: 13) {
            for g in [540.0, 700, 1000, 1500] {
                let d = PulDuvari(alan: CGSize(width: g, height: boy), adet: 400)
                #expect(d.aralikY >= 14 && d.aralikY <= 14 + PulDuvari.enCokEkAra)
                #expect(d.gorunenYukseklik <= boy && d.cerceve(d.gorunenYuva - 1).maxY <= d.gorunenYukseklik)
                #expect(d.cerceve(d.gorunenYuva).minY > d.gorunenYukseklik)
                // En altta son sıra bütünüyle, üstte bir sıranın başı.
                let son = d.kaydirmaYeri(.greatestFiniteMagnitude)
                #expect(yakin(son, d.icerikYuksekligi - d.gorunenYukseklik))
                #expect(d.cerceve(399).maxY <= son + d.gorunenYukseklik)
                #expect(yakin(d.cerceve(d.adet - 1 - (d.gorunenYuva / d.sutun - 1) * d.sutun).minY, son + 8))
            }
        }
    }

    /// Sığan duvar kaymaz; alçak alanda (tek sıra sığmaz) kesmeden kayar.
    @Test func siganVeAlcakDuvar() {
        let az = PulDuvari(alan: CGSize(width: 700, height: 800), adet: 25)
        #expect(az.gorunenYukseklik == 800 && yakin(az.icerikYuksekligi, 800) && az.kaydirmaYeri(300) == 0)
        let alcak = PulDuvari(alan: CGSize(width: 700, height: 100), adet: 12)
        #expect(alcak.gorunenYuva == 0 && alcak.gorunenYukseklik == 100)
        #expect(yakin(alcak.icerikYuksekligi, alcak.toplamYukseklik))
        // Artan yükseklik araya dağılır: son sıra sayfanın altıyla hizalı kalır.
        let uzun = PulDuvari(alan: CGSize(width: 700, height: 832), adet: 3)
        #expect(yakin(uzun.aralikY, 22) && yakin(uzun.cerceve(24).maxY, 832 - 16))
    }

    /// Duvar pulunun dişleri iki kenarda aynı adımla sığar.
    @Test func pulOlcusuDiseOturur() {
        for g in stride(from: 520.0, through: 2100, by: 37) {
            let k = PulKenari(olcu: PulDuvari(alan: CGSize(width: g, height: 800), adet: 1).pul)
            #expect(yakin(k.adimX, k.adimY))
            #expect(k.disX == 15 && k.disY == 18)
        }
    }

    /// `ortusen` tek tek denemeyle aynı sonucu verir (görünen pullar, kartın arkasındakiler).
    @Test func ortusenDenemeyleAyni() {
        let d = PulDuvari(alan: CGSize(width: 700, height: 800), adet: 43)
        for r in [CGRect(x: 0, y: 0, width: 700, height: 800), CGRect(x: 143, y: 158, width: 402, height: 476),
                  CGRect(x: 0, y: 900, width: 700, height: 300), CGRect(x: 145, y: 0, width: 5, height: 9000),
                  CGRect(x: -50, y: -50, width: 20, height: 20), CGRect(x: 0, y: 5000, width: 700, height: 10),
                  CGRect(x: 300, y: 300, width: 0, height: 0)] {
            #expect(d.ortusen(r) == (0..<43).filter { cakisir(d.cerceve($0), r) })
        }
        #expect(d.ortusen(CGRect(x: CGFloat.nan, y: 0, width: 5, height: 5)).isEmpty)
        #expect(d.ortusen(.infinite) == Array(0..<43))
    }

    /// Taslaktaki kart (402×476, duvarın ortası): ortadaki dokuz pul gizlenir, kenarı görünenler gizlenmez.
    @Test func kartinAltindakiPullar() {
        let d = PulDuvari(alan: CGSize(width: 700, height: 800), adet: 43)
        let kart = CGRect(x: 149, y: 162, width: 402, height: 476)
        let gizli = d.gizlenen(kart)
        #expect(gizli == [6, 7, 8, 11, 12, 13, 16, 17, 18])
        // Bir sıra kaymış duvar.
        let adim = d.cerceve(5).minY - d.cerceve(0).minY
        #expect(d.gizlenen(kart.offsetBy(dx: 0, dy: adim)) == gizli.map { $0 + 5 })
        #expect(d.gizlenen(.zero).isEmpty)
        #expect(d.gizlenen(CGRect(x: 0, y: 0, width: d.cerceve(0).midX - 5, height: 160)).isEmpty)
    }

    @Test func bozukAlan() {
        for o in bozukOlculer {
            let d = PulDuvari(alan: o, adet: 7)
            #expect(d.sutun >= 1 && saglam(d.cerceve(6)) && d.toplamYukseklik.isFinite && d.toplamYukseklik >= 0)
            #expect(d.gorunenYuva >= 0)
        }
        #expect(saglam(PulDuvari(alan: CGSize(width: 700, height: 800), adet: 7).cerceve(-1)))
    }
}

// MARK: Oku yerleşimi

@Suite struct PulOkuDuzeniTests {
    @Test func taslakYerlesimi() {
        let o = PulOkuDuzeni(pencere: CGSize(width: 1440, height: 900))
        #expect(o.genis)
        #expect(yakin(o.sayfa, CGRect(x: 24, y: 76, width: 716, height: 800)))
        #expect(yakin(o.sayfaIci, CGRect(x: 86, y: 110, width: 592, height: 740)))
        #expect(o.duvar.map { yakin($0, CGRect(x: 740, y: 76, width: 700, height: 800)) } == true)
        // Kart ortadaki 3×3 pulun yerinde; kenardaki sütun ve satırlar açık kalır.
        let kart = o.kart()
        #expect(yakin(kart, CGRect(x: 883, y: 234, width: 402, height: 476)))
        let d = PulDuvari(alan: o.duvar!.size, adet: 25)
        #expect(d.ortusen(kart.offsetBy(dx: -740, dy: -76)) == [6, 7, 8, 11, 12, 13, 16, 17, 18])
    }

    @Test func darYerlesim() {
        let o = PulOkuDuzeni(pencere: CGSize(width: 900, height: 600))
        #expect(!o.genis && o.duvar == nil)
        #expect(yakin(o.sayfa, CGRect(x: 24, y: 76, width: 852, height: 500)))
        #expect(yakin(o.kart(), CGRect(x: 249, y: 88, width: 402, height: 476)))
        #expect(!PulOkuDuzeni(pencere: CGSize(width: 1079.9, height: 900)).genis)
        #expect(PulOkuDuzeni(pencere: CGSize(width: 1080, height: 900)).genis)
    }

    @Test func herPenceredeSaglam() {
        for p in pencereler {
            for ust in [CGFloat(0), 76, 110] {
                let o = PulOkuDuzeni(pencere: p, ustPay: ust)
                let pencere = CGRect(x: 0, y: ust, width: p.width, height: p.height - ust)
                #expect(icinde(o.sayfa, pencere) && icinde(o.sayfaIci, o.sayfa))
                #expect(o.sayfa.width >= 530 && o.sayfa.width <= 1080)
                #expect(o.sayfaIci.width >= 440 && o.sayfaIci.width <= 760)
                #expect(o.genis == (o.duvar != nil))
                if let d = o.duvar {
                    #expect(icinde(d, pencere) && !cakisir(d, o.sayfa) && d.width >= 500)
                }
                for icerik in [CGFloat(0), 476, 700, 5000, .nan] {
                    let k = o.kart(icerikYuksekligi: icerik)
                    #expect(saglam(k) && icinde(k, o.duvar ?? o.sayfa))
                    #expect(k.width == 402 && k.height >= PulOkuDuzeni.kartEnAz.height)
                }
            }
        }
    }

    /// Kart içerikle uzar, taslak boyunun altına inmez, duvarın ortasında kalır.
    @Test func kartIcerikleUzar() {
        let o = PulOkuDuzeni(pencere: CGSize(width: 1440, height: 900))
        #expect(yakin(o.kart(icerikYuksekligi: 100).height, 476))
        #expect(yakin(o.kart(icerikYuksekligi: 600).height, 600))
        #expect(yakin(o.kart(icerikYuksekligi: 600).midY, o.kart().midY))
        #expect(yakin(o.kart(icerikYuksekligi: 9000).height, 776))
    }

    /// Alan daralırken kart hiç büyümez: en az ölçüde kenar payı azar azar bırakılır, kart birden sıçramaz.
    @Test func kartAlanlaBirlikteKuculur() {
        var onceki = CGSize(width: CGFloat.infinity, height: .infinity)
        for boy in stride(from: 900.0, through: 120, by: -1) {
            let o = PulOkuDuzeni(pencere: CGSize(width: 1440, height: boy)), k = o.kart()
            #expect(k.height <= onceki.height + 0.001 && icinde(k, o.duvar!))
            #expect(k.height >= min(PulOkuDuzeni.kartEnAz.height, o.duvar!.height) - 0.001)
            onceki = k.size
        }
        onceki = CGSize(width: CGFloat.infinity, height: .infinity)
        for en in stride(from: 900.0, through: 120, by: -1) {
            let o = PulOkuDuzeni(pencere: CGSize(width: en, height: 900)), k = o.kart()
            #expect(k.width <= onceki.width + 0.001 && icinde(k, o.sayfa))
            #expect(k.width >= min(PulOkuDuzeni.kartEnAz.width, o.sayfa.width) - 0.001)
            onceki = k.size
        }
    }

    @Test func bozukPencere() {
        for b in bozukOlculer {
            let o = PulOkuDuzeni(pencere: b)
            #expect(saglam(o.sayfa) && saglam(o.sayfaIci) && saglam(o.kart()))
            #expect(o.duvar.map(saglam) ?? true)
        }
        #expect(saglam(PulOkuDuzeni(pencere: CGSize(width: 1440, height: 900), ustPay: .nan).sayfa))
        #expect(saglam(PulOkuDuzeni(pencere: CGSize(width: 1440, height: 900), ustPay: 5000).kart()))
    }
}

// MARK: Kitaplık

@Suite struct PulKitaplikDuzeniTests {
    @Test func taslakIzgarasi() {
        let k = PulKitaplikDuzeni(genislik: 1440, adet: 6)
        #expect(k.sutun == 3)
        #expect(yakin(k.kart, CGSize(width: 452, height: 310)))
        #expect(yakin(k.cerceve(0), CGRect(x: 24, y: 0, width: 452, height: 310)))
        #expect(yakin(k.cerceve(5), CGRect(x: 964, y: 330, width: 452, height: 310)))
        #expect(yakin(k.toplamYukseklik, 640))
        #expect(yakin(k.pul, CGSize(width: 120, height: 152)))
        let pullar = k.pulCerceveleri(adet: 3)
        #expect(pullar.count == 3 && yakin(pullar[0], CGRect(x: 32, y: 19, width: 120, height: 152)))
        #expect(yakin(pullar[2].maxX, 420))
        #expect(yakin(k.yaziAlani, CGRect(x: 20, y: 186, width: 412, height: 106)))
    }

    @Test func herGenislikteSaglam() {
        for g in stride(from: 900.0, through: 3000, by: 11) {
            let k = PulKitaplikDuzeni(genislik: g, adet: 13)
            #expect(k.kart.width >= 340 && k.kart.width <= 600)
            #expect(k.sutun >= 2)
            for i in 0..<13 {
                #expect(k.cerceve(i).minX >= 24 - 0.001 && k.cerceve(i).maxX <= g - 24 + 0.001)
                #expect(k.cerceve(i).size == k.kart)
                for j in (i + 1)..<14 { #expect(!cakisir(k.cerceve(i), k.cerceve(j))) }
            }
            let kart = CGRect(origin: .zero, size: k.kart)
            #expect(icinde(k.yaziAlani, kart) && k.yaziAlani.height >= 100)
            for n in 0...3 {
                let p = k.pulCerceveleri(adet: n)
                #expect(p.count == n)
                #expect(p.allSatisfy { icinde($0, kart) && !cakisir($0, k.yaziAlani) })
                #expect(zip(p, p.dropFirst()).allSatisfy { $0.maxX < $1.minX })
                if let ilk = p.first, let son = p.last { #expect(yakin(ilk.minX + son.maxX, k.kart.width)) }
            }
            let kenar = PulKenari(olcu: k.pul)
            #expect(yakin(kenar.adimX, kenar.adimY))
        }
    }

    @Test func bosTekCokVeFazlaPul() {
        #expect(PulKitaplikDuzeni(genislik: 1440, adet: 0).toplamYukseklik == 0)
        #expect(PulKitaplikDuzeni(genislik: 1440, adet: -1).satir == 0)
        #expect(yakin(PulKitaplikDuzeni(genislik: 1440, adet: 1).toplamYukseklik, 310))
        #expect(PulKitaplikDuzeni(genislik: 1440, adet: 10_000).satir == 3334)
        // Kart en çok üç pul taşır.
        let k = PulKitaplikDuzeni(genislik: 1440, adet: 1)
        #expect(k.pulCerceveleri(adet: 9) == k.pulCerceveleri(adet: 3))
        #expect(k.pulCerceveleri(adet: -2).isEmpty)
    }

    /// Asıl / Kolay seçimi kartı uzatmaz: tek satır başlığın (30 pt) altında, kaynak satırının (36 pt'ye dek) üstünde.
    @Test func secimYaziAlaninaSigar() {
        #expect(yakin(PulKitaplikDuzeni(genislik: 1440, adet: 6).secimAlani, CGRect(x: 20, y: 219, width: 264, height: 36)))
        for g in stride(from: 900.0, through: 3000, by: 11) {
            let k = PulKitaplikDuzeni(genislik: g, adet: 1), y = k.yaziAlani, s = k.secimAlani
            #expect(icinde(s, y) && s.minY >= y.minY + 30 && s.maxY <= y.maxY - 36)
        }
    }

    @Test func bozukGenislik() {
        for g in [0, -5, CGFloat.nan, .infinity, 10, 60, 1e300, .greatestFiniteMagnitude] {
            let k = PulKitaplikDuzeni(genislik: g, adet: 4)
            #expect(k.sutun >= 1 && saglam(k.cerceve(3)) && saglam(k.yaziAlani) && k.toplamYukseklik.isFinite)
            #expect(k.pulCerceveleri(adet: 3).allSatisfy(saglam))
        }
    }
}

// MARK: Albüm

@Suite struct PulAlbumuTests {
    private func kayit(_ lemma: String, _ gun: Double, anlam: Int = 1, tur: SozcukTuru = .isim,
                       cizimler: [String] = ["a.svg"], sayilabilirlik: Sayilabilirlik? = nil,
                       duzensiz: Bool = false, turBelli: Bool? = nil) -> KelimeKaydi {
        KelimeKaydi(id: KelimeAnahtari(lemma: lemma, anlamNo: anlam), tur: tur,
                    kart: KartIcerigi(anlam: "", aha: "", okunus: "", sayilabilirlik: sayilabilirlik, duzensiz: duzensiz),
                    cizimler: cizimler.map { CizimKaydi(dosya: $0, teknik: "", sahne: "", tarih: Date(timeIntervalSince1970: 0)) },
                    eklenme: Date(timeIntervalSince1970: gun * 86_400), turBelli: turBelli)
    }

    @Test func enYeniOnceYalnizResimliler() {
        let d = pulDizisi([kayit("cat", 1), kayit("ghost", 9, cizimler: []), kayit("lie down", 3, tur: .fiil),
                           kayit("the", 8, tur: .islev), kayit("bread", 2, cizimler: ["eski.svg", "yeni.svg"])]) { _ in false }
        #expect(d.map(\.id.lemma) == ["lie down", "bread", "cat"])
        #expect(d[1].resim == "yeni.svg")
    }

    /// Türü belli olmayan kayıt yüzey biçimi olabilir (K14): kasabadaki gibi duvara da girmez, "rides" ile "ride"
    /// iki pul olmaz. Çözümlemeden gelen gerçek `diger` girer.
    @Test func turuBelirsizKayitPulOlmaz() {
        let d = pulDizisi([kayit("rides", 3, tur: .diger), kayit("ride", 2, tur: .fiil),
                           kayit("ouch", 1, tur: .diger, turBelli: true),
                           kayit("cats", 4, tur: .diger, turBelli: false)]) { _ in true }
        #expect(d.map(\.id.lemma) == ["ride", "ouch"])
    }

    @Test func esitlikteSiraGirdidenBagimsiz() {
        let hepsi = [kayit("bank", 1, anlam: 2), kayit("tea", 1), kayit("bank", 1), kayit("ant", 1), kayit("zoo", 2)]
        let beklenen = ["zoo#1", "ant#1", "bank#1", "bank#2", "tea#1"]
        var uretec = SabitUretec(tohum: 7)
        for _ in 0..<20 {
            #expect(pulDizisi(hepsi.shuffled(using: &uretec)) { _ in false }.map(\.id.description) == beklenen)
        }
        // Uygulamanın sözlüğüyle de aynı.
        let sozluk = Dictionary(uniqueKeysWithValues: hepsi.map { ($0.id, $0) })
        #expect(pulDizisi(sozluk.values) { _ in false }.map(\.id.description) == beklenen)
    }

    /// Aynı anahtar bir kez: en yeni resimli kaydı kalır, sırası girdiye bağlı değildir.
    @Test func yinelenenTekPul() {
        let k = [kayit("cat", 1, cizimler: ["b.svg"]), kayit("Cat", 5, cizimler: ["c.svg"]),
                 kayit("cat", 7, cizimler: []), kayit("cat", 5, cizimler: ["a.svg"]), kayit("dog", 3)]
        for dizi in [k, k.reversed()] {
            let d = pulDizisi(dizi) { _ in false }
            #expect(d.map(\.id.lemma) == ["cat", "dog"])
            #expect(d[0].resim == "a.svg")
        }
    }

    @Test func damgaVeRenkBilgisi() {
        let d = pulDizisi([kayit("chalk", 3, sayilabilirlik: .u), kayit("cat", 2, sayilabilirlik: .c),
                           kayit("ride", 1, tur: .fiil, duzensiz: true)]) { $0.lemma != "cat" }
        #expect(d.map(\.damgali) == [true, false, true])
        #expect(d.map(\.sayilabilirlik) == [.u, .c, nil])
        #expect(d.map(\.duzensiz) == [false, false, true])
        #expect(birikenPul(d) == 2)
        #expect(birikenPul([]) == 0)
        #expect(pulDizisi([KelimeKaydi]()) { _ in true }.isEmpty)
    }

    @Test func damgaEsigi() {
        #expect([nil, .yeni, .tanidik, .oturdu, .bilinen].map(pulDamgali) == [false, false, false, true, true])
    }

    @Test func baslikMetni() {
        #expect(pulBasligi(214) == "214 pul birikti")
        #expect(pulBasligi(2) == "2 pul birikti")
        #expect(pulBasligi(1250) == "1.250 pul birikti")
        #expect(pulBasligi(1) == "İlk pulun albümde")
        #expect(pulBasligi(0) == "Albümün ilk puluna hazır")
        #expect(pulBasligi(-3) == pulBasligi(0))
    }

    /// Başlık dolu duvarla çelişmez: damga yokken sayı duvarınkidir.
    @Test func baslikDuvarlaCelismez() {
        #expect(pulBasligi(birikmis: 0, toplam: 0) == "Albümün ilk puluna hazır")
        #expect(pulBasligi(birikmis: 0, toplam: 1) == "İlk pulun albümde")
        #expect(pulBasligi(birikmis: 0, toplam: 2) == "Albümünde 2 pul var")
        #expect(pulBasligi(birikmis: 0, toplam: 1234) == "Albümünde 1.234 pul var")
        #expect(pulBasligi(birikmis: 1, toplam: 1) == "İlk pulun albümde")
        #expect(pulBasligi(birikmis: 1, toplam: 25) == "İlk pulun damgalandı")
        #expect(pulBasligi(birikmis: 214, toplam: 300) == "214 pul birikti")
        #expect(pulBasligi(birikmis: -3, toplam: -1) == "Albümün ilk puluna hazır")
        #expect(pulBasligi(birikmis: 5, toplam: 0) == "5 pul birikti")
    }

    @Test func altBaslik() {
        #expect(pulAltBasligi(birikmis: 0, toplam: 12) == "Öğrendiğin kelimenin puluna damga vurulur.")
        for (b, t) in [(0, 0), (1, 1), (214, 300)] {
            #expect(pulAltBasligi(birikmis: b, toplam: t) == "Öğrendiğin kelime damgasını yer, albümüne yapışır.")
        }
    }
}
