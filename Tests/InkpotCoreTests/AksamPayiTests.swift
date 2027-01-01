import Foundation
import Testing
@testable import InkpotCore

private func anahtar(_ i: Int) -> KelimeAnahtari { KelimeAnahtari(lemma: "k\(i)", anlamNo: 1) }
private func kart(_ i: Int) -> YuruyusKarti {
    YuruyusKarti(id: anahtar(i), lemma: "k\(i)", sayilabilirlik: .c, anlam: "", resim: "", yer: .sayilabilirSira, yon: .resimden)
}
private func cift(_ i: Int) -> YuruyusCifti { YuruyusCifti(k: "c\(i)|", zit: true, on: "a", onTr: "", arka: "b", arkaTr: "") }

@Suite struct AksamPayiTests {
    private let buyuk = CiftGrubu(k: "big|small", a: ["big", "large", "huge", "giant"], b: ["small", "little", "tiny", "mini"], ta: "büyük", tb: "küçük", lvl: "A1", n: "not")

    @Test(arguments: [(20, 20, 8, 4), (20, 2, 10, 2), (20, 0, 12, 0), (3, 20, 3, 9), (0, 20, 0, 12), (6, 6, 6, 6)])
    func pay(kelime: Int, siradaki: Int, kalanKelime: Int, kalanCift: Int) {
        // Günün seçimi en çok 12 kelimedir.
        let secilen = (0..<min(kelime, 12)).map(anahtar)
        let yer = aksamCiftYeri(secilen: secilen.count)
        let p = aksamiPaylastir(secilenler: secilen, sonukler: secilen, siradakiCift: min(siradaki, yer), oncekiPay: 0)
        #expect(p.sonukler == Array(secilen.prefix(kalanKelime)) && p.cift == kalanCift)
    }

    @Test func payGunIcindeKuculmez() {
        let secilen = (0..<12).map(anahtar)
        #expect([12, 3, 0].map { aksamCiftYeri(secilen: $0) } == [4, 9, 12])
        // Dört çiftin ikisi yandı, ilk kelime de: yerleri dolmaz.
        let p = aksamiPaylastir(secilenler: secilen, sonukler: Array(secilen.dropFirst()), siradakiCift: 2, oncekiPay: 4)
        #expect(p.cift == 4 && p.sonukler == Array(secilen[1..<8]))
    }

    @Test func ciftYakilincaAksamUzamaz() async throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: kok) }
        let d = CiftDefteri(depo: try Depo(kok: kok), veri: ikizOrnek, takvim: hikayeTakvimi)
        let dun = hikayeAni(2026, 12, 30), bugun = hikayeAni(2026, 12, 31, 20), secilen = (0..<12).map(anahtar)
        var (a, _) = try await d.ekle((0..<20).map { MetinGrubu(a: ["w\($0)"], b: ["z\($0)"], ta: "", tb: "") }, lvl: nil, simdi: dun)
        var pay = 0, kalan: [Int] = []
        for _ in 0..<4 {
            let yer = aksamCiftYeri(secilen: secilen.count)
            let sira = a.sirasiGelenler(simdi: bugun, takvim: hikayeTakvimi, sinir: yer)
            pay = aksamiPaylastir(secilenler: secilen, sonukler: secilen, siradakiCift: sira.count, oncekiPay: pay).cift
            #expect(pay == 4)
            a = try await d.cevap(sira[0].k, hatirladi: true, simdi: bugun)
            kalan.append(a.sirasiGelenler(simdi: bugun, takvim: hikayeTakvimi, sinir: yer).count)
        }
        #expect(kalan == [3, 2, 1, 0])
    }

    @Test func kartinYonu() {
        #expect(kartYap(buyuk, gun: "2027-01-01") == YuruyusCifti(k: "big|small", zit: true, on: "small", onTr: "küçük", arka: "big, large, huge", arkaTr: "büyük", not: "not"))
        #expect(kartYap(buyuk, gun: "2027-01-02") == YuruyusCifti(k: "big|small", zit: true, on: "big", onTr: "büyük", arka: "small, little, tiny", arkaTr: "küçük", not: "not"))
        let gunler = (1...60).map { kartYap(buyuk, gun: "g\($0)") }
        #expect(Set(gunler.map(\.id)) == ["cift:big|small:zit", "cift:big|small:es"])
        for k in gunler where !k.zit { #expect(k.onTr == k.arkaTr && ["large, huge, giant", "little, tiny, mini"].contains(k.arka)) }
        let es = kartYap(CiftGrubu(k: "kapot~stuk", a: ["stuk", "kapot"], b: [], ta: "bozuk", tb: "", lvl: "A1"), gun: "2027-01-01")
        #expect(es == YuruyusCifti(k: "kapot~stuk", zit: false, on: "stuk", onTr: "bozuk", arka: "kapot", arkaTr: "bozuk"))
        #expect(es.soru == "Eş anlamlısı ne?" && gunler.first(where: \.zit)?.soru == "Zıddı ne?")
    }

    @Test func ciftlerEsitAraliklaKarisir() {
        func ozet(_ k: Int, _ c: Int) -> String {
            yuruyuseCiftKat((0..<k).map(kart), (0..<c).map(cift)).map { if case .kelime = $0 { "k" } else { "c" } }.joined()
        }
        #expect(ozet(8, 4) == "kkckkckkckkc" && ozet(3, 1) == "kkkc" && ozet(0, 2) == "cc" && ozet(2, 0) == "kk" && ozet(0, 0) == "" && ozet(12, 4) == "kkkkkkkkkkkk")
        #expect(yuruyuseCiftKat((0..<2).map(kart), (0..<2).map(cift)).map(\.id) == ["\(anahtar(0))", "cift:c0|:zit", "\(anahtar(1))", "cift:c1|:zit"])
    }

    // MARK: Yürüyüş

    @Test func ondekiCiftAcilirVeCevaplanir() {
        var y = AksamYuruyusu(ogeler: [.cift(cift(0)), .kelime(kart(1))])
        #expect(y.simdiki == nil && y.simdikiOge == .cift(cift(0)) && !y.bitti && !y.cevaplanabilir)
        #expect(y.cevapla(hatirladi: true) == nil)
        y.goster()
        #expect(y.cevaplanabilir)
        #expect(y.cevapla(hatirladi: true) == YuruyusCevabi(anahtar: nil, ciftKimligi: "c0|", hatirladi: true, ilkCevap: true))
        #expect(y.simdiki == kart(1) && y.lambalar == [true, false])
    }

    @Test func ciftAzSonraUcKartSonraEnCokIkiKez() {
        var y = AksamYuruyusu(ogeler: [.cift(cift(0))] + (1...5).map { .kelime(kart($0)) })
        #expect(y.azSonra() == YuruyusCevabi(anahtar: nil, ciftKimligi: "c0|", hatirladi: false, ilkCevap: true))
        for tekrar in 0..<2 {
            #expect(y.simdiki != nil)
            y.hatirladim()
            y.hatirladim()
            #expect(y.simdikiOge == .cift(cift(0)))
            if tekrar == 0 { #expect(y.azSonra() == nil) }
        }
        #expect(y.azSonra() == nil)
        #expect(y.simdiki == kart(5))
        y.hatirladim()
        #expect(y.bitti && y.kalanMetni == "Kalanlar yarına kalır, sorun değil.")
        y.goster()
        #expect(!y.gosterildi && y.hatirladim().anahtar == KelimeAnahtari(lemma: "", anlamNo: 0))
    }

    @Test func secimYakilanlariTutarCiftCevabiYazilmaz() async throws {
        let kok = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        try await depo.dosyaKaydet(try Depo.kodlayici().encode(AksamOzeti(gun: "2026-12-31", secilenler: [anahtar(0), anahtar(1)], yakilanlar: [anahtar(0)])), .aksam)
        func defter(_ gun: Int) async throws -> OgrenmeDefteri {
            let d = OgrenmeDefteri(depo: depo, saat: { hikayeAni(2026, 12, gun, 20) }, takvim: hikayeTakvimi)
            try await d.yukle(kelimeler: [:])
            return d
        }
        let d = try await defter(31)
        #expect(await d.aksamSecimi() == [anahtar(0), anahtar(1)])
        let once = try await depo.dosyaOkuAtar(.aksam)
        try await d.yuruyusCevabi(YuruyusCevabi(anahtar: nil, ciftKimligi: "big|small", hatirladi: true, ilkCevap: true))
        #expect(try await depo.dosyaOkuAtar(.aksam) == once)
        #expect(try await defter(30).aksamSecimi().isEmpty)
    }

    // MARK: Kasabanın alt kartı

    @Test func altKart() {
        func k(_ baslik: String, _ aciklama: String, _ dugme: KasabaAltDugmesi) -> KasabaAltKarti { KasabaAltKarti(baslik: baslik, aciklama: aciklama, dugme: dugme) }
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 0, tekrarda: 5, yarin: 3)
            == k("Yarın akşam 3 çift seni bekliyor.", "Eş ve zıt anlamlarını yürürken hatırlayacaksın.", .okumayaGit))
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 0, tekrarda: 5)
            == k("Bu akşam sorulacak çift yok.", "5 eş ve zıt çift tekrarda; sırası gelince akşam sorulur.", .okumayaGit))
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 0, cizilebilir: false)
            == k("Kasaban seni bekliyor.", "Yoldan bir metin okuyup “Okudum” dersen eş ve zıtları yarın akşam burada sorulur. Evler için Ayarlar’dan bağlantıyı kur.", .okumayaGit))
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 0)
            == k("Kasaban seni bekliyor.", "Bir metinde bir kelimeye tıkladığında ilk ev buraya yerleşir.", .okumayaGit))
        for ev in [0, 9] {
            #expect(kasabaAltKarti(sonuk: 0, evSayisi: ev, cift: 5, tekrarda: 5, yarin: 3)
                == k("Bu akşam 5 çift seni bekliyor.", "Eş ve zıt anlamlarını yürürken hatırla. Yaklaşık 2 dakika.", .yuruyus))
        }
        #expect(kasabaAltKarti(sonuk: 6, evSayisi: 9, cift: 4)
            == k("Bu akşam 6 evin ışığı söndü.", "Yolda 4 eş ve zıt çift de var. Yaklaşık 3 dakika.", .yuruyus))
    }
}
