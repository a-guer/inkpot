#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

/// Akşam temasının yerleşimi ve sahnesi (`Sources/InkpotCore/Tema/Aksam*.swift`). Sayılar 1440×900 taslaktan.
/// (`AksamTests` akşam yürüyüşünündür.)
@Suite struct AksamTemaTests {
    /// 900×600 – 3000×1800, her en-boy oranı.
    static let boyutlar: [CGSize] = [900, 1000, 1079, 1080, 1200, 1440, 1728, 2200, 3000].flatMap { g in
        [600, 640, 700, 800, 900, 1100, 1400, 1800].map { CGSize(width: CGFloat(g), height: CGFloat($0)) }
    }
    static let taslak = CGSize(width: 1440, height: 900)

    private func gecerli(_ r: CGRect) -> Bool {
        [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite)
            && r.size.width > 0 && r.size.height > 0
    }

    private func icinde(_ r: CGRect, _ dis: CGRect, pay: CGFloat = 0.001) -> Bool {
        r.minX >= dis.minX - pay && r.maxX <= dis.maxX + pay && r.minY >= dis.minY - pay && r.maxY <= dis.maxY + pay
    }

    /// Alanları kesişiyor mu (kenar kenara değmek çakışma değildir).
    private func cakisir(_ a: CGRect, _ b: CGRect) -> Bool {
        min(a.maxX, b.maxX) - max(a.minX, b.minX) > 0.001 && min(a.maxY, b.maxY) - max(a.minY, b.minY) > 0.001
    }

    private func cakismaz(_ r: [CGRect]) -> Bool {
        for i in r.indices { for j in r.indices where j > i && cakisir(r[i], r[j]) { return false } }
        return true
    }

    private func yakin(_ a: CGFloat, _ b: CGFloat, _ pay: CGFloat = 0.01) -> Bool { abs(a - b) <= pay }

    private func yakin(_ r: CGRect, _ x: CGFloat, _ y: CGFloat, _ g: CGFloat, _ h: CGFloat, _ pay: CGFloat = 0.01) -> Bool {
        yakin(r.minX, x, pay) && yakin(r.minY, y, pay) && yakin(r.width, g, pay) && yakin(r.height, h, pay)
    }

    // MARK: Yanan pencere

    @Test func yananPencereSayisi() {
        // Taslaktaki altı metin.
        #expect([93, 88, 84, 90, 79, 91].map { yananPencere(yuzde: $0) } == [11, 11, 10, 11, 9, 11])
        #expect(yananPencere(yuzde: nil) == 0)
        #expect(yananPencere(yuzde: 0) == 0)
        #expect(yananPencere(yuzde: 100) == 12)
        // Yarım yukarı: 37,5'in altı ve üstü.
        #expect(yananPencere(yuzde: 37) == 4)
        #expect(yananPencere(yuzde: 38) == 5)
        #expect(yananPencere(yuzde: 50, toplam: 5) == 3)
        // Yarım, ondalık hatasıyla aşağı inmez (29/100 × 50 = 14,5); büyük toplam taşmaz.
        #expect(yananPencere(yuzde: 29, toplam: 50) == 15)
        #expect(yananPencere(yuzde: 100, toplam: .max) == .max)
        for toplam in 1...60 {
            for y in 0...100 { #expect(yananPencere(yuzde: y, toplam: toplam) == (2 * y * toplam + 100) / 200) }
        }
        // Sınır dışı kırpılır.
        #expect(yananPencere(yuzde: -20) == 0)
        #expect(yananPencere(yuzde: .max) == 12)
        #expect(yananPencere(yuzde: 50, toplam: 0) == 0)
        #expect(yananPencere(yuzde: 50, toplam: -3) == 0)
    }

    @Test func pencerelerAlttanYukariYanar() {
        func yananlar(_ n: Int) -> [[Bool]] {
            let ev = AksamEvi(govde: CGRect(x: 0, y: 0, width: 206, height: 330), cati: .uc, yanan: n)
            return (0..<4).map { s in ev.pencereler.filter { $0.satir == s }.sorted { $0.sutun < $1.sutun }.map(\.yanik) }
        }
        let k = [false, false, false], d = [true, true, true]
        #expect(yananlar(0) == [k, k, k, k])
        #expect(yananlar(2) == [k, k, k, [true, true, false]])
        #expect(yananlar(4) == [k, k, [true, false, false], d])
        #expect(yananlar(11) == [[true, true, false], d, d, d])
        #expect(yananlar(12) == [d, d, d, d])
        #expect(yananlar(99) == [d, d, d, d])
        #expect(yananlar(-1) == [k, k, k, k])
    }

    // MARK: Ev

    @Test func evTaslakOlculerinde() {
        // Kitaplık'ın ilk evi: x 66, gövde 206×330, taban 700.
        let ev = AksamEvi(govde: CGRect(x: 66, y: 370, width: 206, height: 330), cati: .uc, yanan: 11)
        #expect(ev.olcek == 1)
        #expect(ev.pencereler.count == 12)
        // g = (206 − 3·34)/4 = 26; satır (330 − 106)/4 = 56.
        #expect(yakin(ev.pencereler[0].cerceve, 92, 388, 34, 40))
        #expect(yakin(ev.pencereler[0].isilti, 85, 381, 48, 54))
        #expect(yakin(ev.kapi, 150, 638, 38, 62))
        #expect(yakin(ev.sacakBandi, 66, 370, 206, 4))
        #expect(ev.vitrinler.count == 2)
        #expect(yakin(ev.vitrinler[0], 82, 638, 40, 42))
        #expect(yakin(ev.vitrinler[1], 216, 638, 40, 42))
        #expect(ev.tente.count == 9)
        #expect(ev.tente.map(\.kirmizi) == [true, false, true, false, true, false, true, false, true])
        let serit: CGFloat = 194 / 9
        #expect(yakin(ev.tente[0].duz, 72, 608, serit, 18))
        #expect(yakin(ev.tente[0].sarkma, serit / 2))
        // Üçgen çatı: 5 saçak, 78 tepe; baca.
        let bacaX: CGFloat = 66 + 206 * 0.7
        let uc = AksamEvi.Cati.uc(sol: CGPoint(x: 61, y: 370), tepe: CGPoint(x: 169, y: 292), sag: CGPoint(x: 277, y: 370),
                                  baca: CGRect(x: bacaX, y: 296, width: 16, height: 50))
        #expect(ev.cati == uc)
        // Düz (tenteli dükkân) çatısı.
        let duz = AksamEvi(govde: CGRect(x: 286, y: 410, width: 206, height: 290), cati: .duz, yanan: 0)
        let duzCati = AksamEvi.Cati.duz(kornis: CGRect(x: 282, y: 384, width: 214, height: 26),
                                        ustKat: CGRect(x: 296, y: 366, width: 186, height: 18))
        #expect(duz.cati == duzCati)
    }

    @Test func evHerOlcudeGecerliVeCakismaz() {
        for g in [1, 20, 65, 104, 119, 150, 206, 309, 900] as [CGFloat] {
            for h in [1, 30, 120, 173, 190, 280, 350, 525, 1500] as [CGFloat] {
                for cati in AksamCatiTuru.allCases {
                    for (kat, sutun) in [(4, 3), (3, 2), (1, 1), (0, 0), (9, 7)] {
                        let govde = CGRect(x: 10, y: 500, width: g, height: h)
                        let ev = AksamEvi(govde: govde, cati: cati, kat: kat, sutun: sutun, yanan: 3)
                        #expect(ev.pencereler.count == max(1, kat) * max(1, sutun))
                        let kutular = ev.pencereler.map(\.cerceve) + ev.vitrinler + [ev.kapi]
                        #expect(kutular.allSatisfy { gecerli($0) && icinde($0, govde) }, "\(g)x\(h) \(kat)x\(sutun)")
                        #expect(cakismaz(kutular), "\(g)x\(h) \(kat)x\(sutun)")
                        #expect(cakismaz(ev.pencereler.map(\.isilti)), "\(g)x\(h) \(kat)x\(sutun)")
                        #expect(cakismaz(ev.tente.map(\.cerceve)))
                        // Tente pencerelere, vitrinlere ve kapının düz kısmına binmez.
                        for s in ev.tente {
                            #expect(gecerli(s.cerceve) && icinde(s.cerceve, govde))
                            #expect(!kutular.contains { cakisir($0, s.cerceve) }, "\(g)x\(h) \(kat)x\(sutun)")
                        }
                        #expect(ev.tokmak.y > ev.kapi.minY && ev.tokmak.y < ev.kapi.maxY)
                        #expect(icinde(govde, ev.cerceve))
                    }
                }
            }
        }
    }

    @Test func gecersizEvGirdisiGuvenli() {
        for r in [CGRect.zero, CGRect(x: CGFloat.nan, y: 0, width: 100, height: 200),
                  CGRect(x: 0, y: 0, width: CGFloat.infinity, height: -5)] {
            let ev = AksamEvi(govde: r, cati: .uc, yanan: nil)
            #expect((ev.pencereler.map(\.cerceve) + ev.vitrinler + [ev.kapi, ev.govde, ev.cerceve]).allSatisfy(gecerli))
        }
    }

    @Test func evTohumlaKararli() {
        let g = CGRect(x: 0, y: 0, width: 140, height: 250)
        #expect(AksamEvi(govde: g, cati: .duz, yanan: nil, tohum: 5) == AksamEvi(govde: g, cati: .duz, yanan: nil, tohum: 5))
        #expect(AksamEvi(govde: g, cati: .duz, yanan: nil, tohum: 5) != AksamEvi(govde: g, cati: .duz, yanan: nil, tohum: 6))
        // Bir pencere daha yanınca öbür pencerelerin tonu değişmez.
        let a = AksamEvi(govde: g, cati: .duz, yanan: 4, tohum: 5).pencereler
        let b = AksamEvi(govde: g, cati: .duz, yanan: 5, tohum: 5).pencereler
        #expect(a.map(\.acikTon) == b.map(\.acikTon))
        #expect(zip(a, b).filter { $0.yanik != $1.yanik }.count == 1)
    }

    // MARK: Sahne

    @Test func okuSahnesiTaslaktakiGibi() {
        let s = AksamSahnesi.oku(boyut: Self.taslak)
        #expect(yakin(s.ufuk, 760))
        #expect(s.olcek == 1)
        #expect(s.gokDuraklari.map(\.renk) == [0x12203F, 0x22476F, 0x5F7FA0, 0xF2B48A])
        #expect(s.gokDuraklari.map(\.konum) == [0, 0.45, 0.8, 1])
        #expect(yakin(s.gok, 0, 0, 1440, 764))
        #expect(yakin(s.su, 0, 760, 1440, 140))
        #expect(yakin(s.rihtim, 0, 760, 1440, 14))
        #expect(s.yildizlar.count == 70)
        #expect(s.dalgalar.count == 26)
        // Fener: x 1200–1260, lamba ufuk−274.
        #expect(yakin(s.fener.lamba, 1210, 486, 40, 34))
        #expect(yakin(s.fener.cerceve, 1200, 460, 60, 230))
        #expect(s.fener.isikHuzmeleri.count == 2)
        #expect(yakin(s.fener.isikHuzmeleri[0].cerceve, 880, 442, 330, 96))
        #expect(yakin(s.fener.isikHuzmeleri[1].cerceve, 1250, 450, 190, 90))
        // Dükkânlar soldan taşarak başlar, sağdaki tepeyi ve feneri açık bırakır.
        #expect(s.dukkanlar.first.map { yakin($0.ev.govde.minX, -30) } == true)
        #expect(s.dukkanlar.last.map { $0.ev.govde.maxX > 900 && $0.ev.govde.maxX < 1112 } == true)
        #expect(s.dukkanlar.allSatisfy { yakin($0.ev.govde.maxY, 760) })
        // Taslakta soldaki iki dükkân: üçgen çatılı, sonra tenteli.
        #expect(s.dukkanlar.prefix(2).map(\.ev.cati.tur) == [.uc, .duz])
    }

    @Test func kitaplikSahnesiSokaklaHizali() {
        let sokak = AksamSokagi(metinSayisi: 6, boyut: Self.taslak)
        let s = AksamSahnesi.kitaplik(sokak: sokak)
        #expect(yakin(s.ufuk, 700))
        // Fener evlerin üstünde kalsın diye tepe 190 yukarıda.
        #expect(yakin(s.fener.lamba, 1210, 236, 40, 34))
        #expect(s.dukkanlar.isEmpty)
        #expect(s.yansit(CGRect(x: 66, y: 370, width: 206, height: 330)) == CGRect(x: 66, y: 714, width: 206, height: 330))
    }

    /// Dar pencerede fenerin lambası ve hüzmesi başlığın arkasına düşüyordu (905×817); yazı okunmaz olurdu.
    @Test func fenerBasligaBinmez() {
        for g in stride(from: 900, through: 3000, by: 35) {
            for y in stride(from: 600, through: 1800, by: 31) {
                let sokak = AksamSokagi(metinSayisi: 6, boyut: CGSize(width: g, height: y))
                let s = AksamSahnesi.kitaplik(sokak: sokak)
                let ust = min(s.fener.cerceve.minY, s.fener.isikHuzmeleri.map(\.cerceve.minY).min() ?? 0)
                #expect(ust >= sokak.altBaslik.maxY - 0.001, "\(g)x\(y)")
                #expect(s.olcek > 0.5, "\(g)x\(y)")
            }
        }
    }

    @Test func cokYuksekPenceredeUfukTabanda() {
        for y in [4100, 6000, 20_000] as [CGFloat] {
            let sokak = AksamSokagi(metinSayisi: 3, boyut: CGSize(width: 1000, height: y))
            #expect(AksamSahnesi.kitaplik(sokak: sokak).ufuk == sokak.taban)
        }
    }

    /// Az metinde ya da çok geniş pencerede tepenin solunu örten ev yoktur: kenarı duvar gibi inmez, yamaçtır.
    @Test func yukseltilmisTepeYamaclaIner() throws {
        let s = AksamSahnesi.kitaplik(sokak: AksamSokagi(metinSayisi: 1, boyut: Self.taslak))
        guard case .basla(let dip) = s.tepe.parcalar[0], case .egri(let kontrol, let ust) = s.tepe.parcalar[1] else {
            Issue.record("tepe bir yamaçla başlamalı")
            return
        }
        #expect(yakin(dip.y, s.ufuk) && yakin(ust.y, s.ufuk - 190) && yakin(ust.x, 1010))
        #expect(ust.x - dip.x >= 190)
        #expect(kontrol.x > dip.x && kontrol.x < ust.x && kontrol.y < dip.y && kontrol.y > ust.y)
    }

    @Test(arguments: boyutlar) func sahneHerBoyuttaGecerli(_ b: CGSize) {
        let pencere = CGRect(origin: .zero, size: b)
        let sokak = AksamSokagi(metinSayisi: 6, boyut: b)
        for s in [AksamSahnesi.oku(boyut: b), AksamSahnesi.kitaplik(sokak: sokak)] {
            #expect(s.ufuk > b.height * 0.6 && s.ufuk < b.height * 0.9)
            #expect([s.gok, s.su, s.rihtim].allSatisfy { gecerli($0) && icinde($0, pencere) })
            #expect(yakin(s.su.maxY, b.height))
            #expect((40...280).contains(s.yildizlar.count))
            for y in s.yildizlar {
                #expect(y.yaricap > 0)
                #expect((0...b.width).contains(y.merkez.x) && (0...s.ufuk * 0.55).contains(y.merkez.y))
                // Üst satırın yazılarının arasına yıldız düşmez.
                #expect(y.merkez.y <= 18 || y.merkez.y >= 62)
            }
            #expect(!s.dalgalar.isEmpty)
            let dalgalar = s.dalgalar.map(\.cerceve)
            #expect(dalgalar.allSatisfy { gecerli($0) && icinde($0, s.su) })
            #expect(dalgalar.allSatisfy { $0.minY > s.rihtim.maxY })
            // Fener bütünüyle pencerede, üst satırın altında.
            #expect(gecerli(s.fener.cerceve) && icinde(s.fener.cerceve, pencere))
            #expect(s.fener.cerceve.minY >= AksamKabuk(boyut: b).ustSatir.maxY)
            #expect(s.fener.isikHuzmeleri.allSatisfy { gecerli($0.cerceve) && icinde($0.cerceve, pencere) })
            #expect(s.tepe.cerceve.maxX >= b.width && s.tepe.cerceve.maxY >= s.ufuk - 0.001)
        }
        let oku = AksamSahnesi.oku(boyut: b)
        #expect(!oku.dukkanlar.isEmpty)
        #expect(cakismaz(oku.dukkanlar.map(\.ev.cerceve)))
        for d in oku.dukkanlar {
            #expect(d.ev.cerceve.minY > 0)
            #expect(!cakisir(d.ev.cerceve, oku.fener.cerceve))
        }
        #expect(oku == AksamSahnesi.oku(boyut: b))
    }

    @Test func sahneTohumaBagli() {
        let a = AksamSahnesi(boyut: Self.taslak, tohum: 1), b = AksamSahnesi(boyut: Self.taslak, tohum: 2)
        #expect(a.yildizlar != b.yildizlar)
        #expect(a.dukkanlar != b.dukkanlar)
        #expect(a.fener == b.fener)
    }

    @Test func olculmemisPencereEnKucukGibi() {
        let enAz = CGSize(width: 900, height: 600)
        for b in [CGSize.zero, CGSize(width: -4, height: CGFloat.nan), CGSize(width: CGFloat.infinity, height: 10)] {
            #expect(AksamKabuk(boyut: b) == AksamKabuk(boyut: enAz))
            #expect(AksamSahnesi.oku(boyut: b) == AksamSahnesi.oku(boyut: enAz))
            #expect(AksamSokagi(metinSayisi: 3, boyut: b) == AksamSokagi(metinSayisi: 3, boyut: enAz))
            #expect(AksamOkuYerlesimi(boyut: b, kartAcik: true) == AksamOkuYerlesimi(boyut: enAz, kartAcik: true))
        }
    }

    // MARK: Kitaplık sokağı

    @Test func sokakTaslaktakiGibi() {
        let s = AksamSokagi(metinSayisi: 6, boyut: Self.taslak)
        #expect(s.olcek == 1 && s.dikeyOlcek == 1)
        #expect(yakin(s.taban, 700))
        #expect(!s.kayar && s.icerikGenisligi == 1440)
        // Taslak 66'dan başlar; tam ortalamak 67 verir.
        #expect(s.evler.map(\.govde.minX) == [67, 287, 507, 727, 947, 1167] as [CGFloat])
        #expect(s.evler.map(\.govde.height) == [330, 290, 350, 300, 320, 280])
        #expect(s.evler.allSatisfy { $0.govde.width == 206 && $0.levha.height == 134 && $0.madalyon.width == 74 })
        #expect(yakin(s.evler[0].levha, 67, 678, 206, 134))
        #expect(yakin(s.evler[0].madalyon, 67 + 66, 304, 74, 74))
        #expect(s.evler.map(\.cati) == [.uc, .duz, .uc, .duz, .uc, .duz])
        #expect(s.evler.map(\.renk) == Array(AksamBoya.duvarlar.prefix(6)))
        #expect(s.baslikPunto == 44 && s.altBaslikPunto == 18)
        #expect(yakin(s.baslik.minX, 67) && yakin(s.baslik.minY, 88))
        let ev = s.evler[0].ev(yuzde: 93)
        #expect(ev.pencereler.filter(\.yanik).count == 11)
        #expect(ev.govde == s.evler[0].govde)
    }

    @Test func bosTekVePekCokMetin() {
        let bos = AksamSokagi(metinSayisi: 0, boyut: Self.taslak)
        #expect(bos.evler.isEmpty && !bos.kayar && bos.icerikGenisligi == 1440)
        #expect(bos.gorunenler(kayma: 0) == 0..<0)
        #expect(AksamSokagi(metinSayisi: -2, boyut: Self.taslak) == bos)
        let tek = AksamSokagi(metinSayisi: 1, boyut: Self.taslak)
        #expect(yakin(tek.evler[0].govde.midX, 720))
        // Başlık metin sayısıyla yer değiştirmez.
        #expect(tek.baslik == bos.baslik)
        for g in stride(from: 900, through: 3000, by: 10) {
            let x = Set((0...6).map { AksamSokagi(metinSayisi: $0, boyut: CGSize(width: g, height: 900)).baslik.minX })
            #expect(x.count == 1, "\(g): \(x)")
        }
        let cok = AksamSokagi(metinSayisi: 5000, boyut: Self.taslak)
        #expect(cok.evler.count == 5000 && cok.kayar)
        #expect(cok.evler[0].govde.minX == cok.baslik.minX)
        #expect(yakin(cok.icerikGenisligi - cok.evler[4999].govde.maxX, cok.evler[0].govde.minX))
        // Ortadaki bir kaymada yalnız penceredekiler.
        let r = cok.gorunenler(kayma: 22000)
        #expect(r.count <= 9 && r.contains(100) && r.contains(105))
        #expect(cok.gorunenler(kayma: -500).lowerBound == 0)
        #expect(cok.gorunenler(kayma: 1e12).isEmpty)
        #expect(cok.gorunenler(kayma: .nan).lowerBound == 0)
    }

    @Test func altidanCokMetinKayar() {
        #expect(!AksamSokagi(metinSayisi: 6, boyut: Self.taslak).kayar)
        #expect(AksamSokagi(metinSayisi: 7, boyut: Self.taslak).kayar)
        #expect(AksamSokagi(metinSayisi: 4, boyut: CGSize(width: 900, height: 600)).kayar)
        #expect(!AksamSokagi(metinSayisi: 3, boyut: CGSize(width: 900, height: 600)).kayar)
    }

    /// Kayan sokakta sağda kesilen ev hep belli belirsiz bir şeritten geniş, tamdan dardır: yanlışlıkla kesilmiş durmaz.
    @Test func kesilenEvHerGenislikteYanlisDurmaz() {
        for g in stride(from: 900, through: 3000, by: 7) {
            for h in [600, 900, 1500] {
                let s = AksamSokagi(metinSayisi: 60, boyut: CGSize(width: g, height: h))
                #expect(s.kayar)
                #expect(s.evler[0].govde.minX >= 24 && s.evler[0].govde.minX <= 150)
                let kesilen = s.evler.first { $0.govde.minX < CGFloat(g) && $0.govde.maxX > CGFloat(g) }
                let pay = kesilen.map { (CGFloat(g) - $0.govde.minX) / $0.govde.width } ?? 0
                #expect(pay >= 0.19 && pay <= 0.91, "\(g)x\(h): \(pay)")
            }
        }
        // Taslağın penceresinde kenar taslaktaki yerinde.
        #expect(AksamSokagi(metinSayisi: 7, boyut: Self.taslak).evler[0].govde.minX == 66)
    }

    /// Kasaba'nın sonunda en yakın tezgâh, alttaki kartın üstünde durur.
    @Test(arguments: boyutlar) func kasabaninSonuKartinUstunde(_ b: CGSize) {
        let kabuk = AksamKabuk(boyut: b)
        let d = kabuk.kasabaYolSonu
        #expect(d >= 0 && d < 4)
        let taban = Double(b.height) / 900 * (470 + 380 * pow(0.72, d))
        #expect(taban <= Double(kabuk.dock.minY) - 100)
    }

    @Test(arguments: boyutlar) func sokakHerBoyuttaCakismaz(_ b: CGSize) {
        let kabuk = AksamKabuk(boyut: b)
        for n in [1, 3, 6, 7, 40] {
            let s = AksamSokagi(metinSayisi: n, boyut: b)
            #expect(s.evler.count == n)
            #expect(gecerli(s.baslik) && gecerli(s.altBaslik))
            #expect(s.baslik.minY >= kabuk.ustSatir.maxY && s.altBaslik.minY >= s.baslik.maxY)
            #expect(s.baslik.maxX <= b.width && s.altBaslik.maxX <= b.width)
            #expect(s.icerikGenisligi >= b.width && s.kayar == (s.icerikGenisligi > b.width))
            #expect(cakismaz(s.evler.map(\.cerceve)))
            #expect(AksamSahnesi.kitaplik(sokak: s).yildizlar.allSatisfy { !s.yaziYeri.contains($0.merkez) })
            for e in s.evler {
                #expect([e.govde, e.madalyon, e.levha, e.cerceve].allSatisfy(gecerli))
                // Çatının tepesi ve madalyon alt başlığın altında; levha rıhtım çubuğunun üstünde.
                #expect(e.cerceve.minY >= s.altBaslik.maxY + 8)
                #expect(e.madalyon.minY >= e.cerceve.minY)
                #expect(e.levha.maxY <= kabuk.dock.minY - 4 + 0.001)
                #expect(!cakisir(e.madalyon, e.levha))
                #expect(e.cerceve.minX >= 0 && e.cerceve.maxX <= s.icerikGenisligi)
                #expect(e.levha.height >= 104)
                let ev = e.ev(yuzde: 100)
                #expect(icinde(ev.cerceve, e.cerceve))
                // Pencereler okunur boyda, madalyonun ve levhanın dışında.
                for p in ev.pencereler {
                    #expect(p.cerceve.height >= 12 && p.cerceve.width >= 12)
                    #expect(!cakisir(p.cerceve, e.madalyon) && !cakisir(p.cerceve, e.levha))
                }
            }
            if !s.kayar, let ilk = s.evler.first, let son = s.evler.last {
                #expect(yakin((ilk.govde.minX + son.govde.maxX) / 2, b.width / 2))
            }
        }
    }

    @Test func alcakPenceredeEvlerKisalir() {
        let alcak = AksamSokagi(metinSayisi: 6, boyut: CGSize(width: 1440, height: 600))
        let tam = AksamSokagi(metinSayisi: 6, boyut: Self.taslak)
        #expect(zip(alcak.evler, tam.evler).allSatisfy { $0.govde.height < $1.govde.height && $0.govde.width == $1.govde.width })
        // Kısa levhaya başlığın üç satırı sığmaz.
        #expect(alcak.levhaBaslikSatiri == 2 && tam.levhaBaslikSatiri == 3)
        // Boy sıralaması korunur.
        #expect(alcak.evler[2].govde.height > alcak.evler[5].govde.height)
        let buyuk = AksamSokagi(metinSayisi: 6, boyut: CGSize(width: 3000, height: 1800))
        #expect(buyuk.olcek == 1.5 && !buyuk.kayar)
    }

    // MARK: Oku

    @Test func okuTaslaktakiGibi() {
        let kabuk = AksamKabuk(boyut: Self.taslak)
        #expect(yakin(kabuk.ustSatir, 24, 18, 1392, 44))
        #expect(yakin(kabuk.dock, 478, 816, 484, 64))
        let acik = AksamOkuYerlesimi(boyut: Self.taslak, kartAcik: true)
        #expect(acik.genis)
        #expect(yakin(acik.panel, 96, 84, 700, 718))
        #expect(acik.kart.map { yakin($0, 828, 84, 516, 718) } == true)
        #expect(yakin(acik.kartResimCapi, 256))
        #expect(yakin(acik.panelYanBoslugu, 56))
        // Kart kapalı: panel aynı boyda, ortada tek başına.
        let kapali = AksamOkuYerlesimi(boyut: Self.taslak, kartAcik: false)
        #expect(yakin(kapali.panel, 370, 84, 700, 718))
        #expect(kapali.kart == nil)
        // Kartın açılış yeri kapalıyken de bilinir (geçiş için).
        #expect(kapali.kartYeri == acik.kart)
    }

    @Test(arguments: boyutlar) func okuHerBoyuttaCakismaz(_ b: CGSize) throws {
        let kabuk = AksamKabuk(boyut: b)
        let pencere = CGRect(origin: .zero, size: b)
        #expect(gecerli(kabuk.ustSatir) && gecerli(kabuk.dock) && gecerli(kabuk.icerik))
        #expect(icinde(kabuk.ustSatir, pencere) && icinde(kabuk.dock, pencere))
        #expect(cakismaz([kabuk.ustSatir, kabuk.icerik, kabuk.dock]))
        let kapali = AksamOkuYerlesimi(boyut: b, kartAcik: false)
        let acik = AksamOkuYerlesimi(boyut: b, kartAcik: true)
        let kart = try #require(acik.kart)
        #expect(acik.genis == (b.width >= 1080))
        for r in [kapali.panel, acik.panel, kart] {
            #expect(gecerli(r) && icinde(r, kabuk.icerik))
            #expect(r.minX >= 24 - 0.001 && r.maxX <= b.width - 24 + 0.001)
            #expect(r.height >= 400)
        }
        #expect(yakin(kapali.panel.midX, b.width / 2))
        // Kart açılıp kapanınca metin yeniden dizilmez.
        #expect(kapali.panel.size == acik.panel.size)
        if acik.genis {
            #expect(!cakisir(acik.panel, kart) && kart.minX - acik.panel.maxX >= 20 - 0.001)
            #expect(yakin((acik.panel.minX + kart.maxX) / 2, b.width / 2))
            #expect(acik.panel.width >= 580 && kart.width >= 420)
            #expect(!acik.kartKatman)
        } else {
            #expect(acik.panel == kapali.panel && yakin(acik.panel.width, b.width - 48))
            #expect(icinde(kart, acik.panel) && yakin(kart.midX, b.width / 2))
            #expect(acik.kartKatman)
        }
        #expect(acik.kartResimCapi >= 120 && acik.kartResimCapi <= kart.width - 68 && acik.kartResimCapi < kart.height / 2)
    }
}
