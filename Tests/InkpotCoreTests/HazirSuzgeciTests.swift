import Testing
@testable import InkpotCore

private func satir(_ id: String, _ t: String = "", lvl: String = "A1", au: String = "", w: Int = 100, src: String = "X", k: [String] = [],
                   eski: Bool = false) -> HazirSatir {
    HazirSatir(id: id, lvl: lvl, t: t.isEmpty ? id : t, au: au, w: w, src: src, k: k, eski: eski)
}

@Suite struct HazirSuzgeciTests {
    private func idler(_ d: HazirDizin, _ f: HazirSuzgec, _ yuzde: [String: Int]? = nil) -> [String] { d.suz(f, yuzde: yuzde).map(\.id) }

    @Test func aramaBicimiHarfVeAksanAyirmaz() {
        #expect(aramaBicimi("SICAK") == aramaBicimi("sıcak") && aramaBicimi("café") == "cafe" && aramaBicimi("İyi") == "iyi")
        #expect(aramaBicimi("It’s") == "it's" && aramaBicimi("Ağrı") == "agri")
        let d = HazirDizin([satir("1", "Çay sıcak"), satir("2", "At the café", au: "Ann Lee"), satir("3", "Rain", k: ["wet/dry"])])
        #expect(idler(d, HazirSuzgec(sorgu: "SICAK")) == ["1"] && idler(d, HazirSuzgec(sorgu: " cafe  lee ")) == ["2"])
        #expect(idler(d, HazirSuzgec(sorgu: "dry")) == ["3"] && idler(d, HazirSuzgec(sorgu: "cafe dry")).isEmpty && idler(d, HazirSuzgec(sorgu: "  ")).count == 3)
        #expect(d.satir("2")?.au == "Ann Lee" && d.satir("yok") == nil)
    }

    @Test func suzgecler() {
        let d = HazirDizin((0..<12).map { satir("a\($0)", src: "Büyük") } + [satir("b", lvl: "B1", src: "Küçük", eski: true), satir("c", src: "Ufak"), satir("d", src: "Ufak")])
        #expect(d.kaynaklar == [KaynakSecenegi(deger: "Büyük", ad: "Büyük", sayi: 12), KaynakSecenegi(deger: "*", ad: "Öbür kaynaklar", sayi: 3)])
        #expect(idler(d, HazirSuzgec(kaynak: "*")) == ["b", "c", "d"] && idler(d, HazirSuzgec(kaynak: "Büyük")).count == 12)
        #expect(idler(d, HazirSuzgec(seviye: "B1")) == ["b"])
        #expect(idler(d, HazirSuzgec(donem: .eski)) == ["b"] && idler(d, HazirSuzgec(donem: .yeni)).count == 14)
    }

    @Test func siralama() {
        let d = HazirDizin([satir("84", "Part 10", w: 50), satir("90", "“Apple”", w: 70), satir("99", "Part 9", w: 50), satir("yok", "apple pie", w: 40)])
        #expect(idler(d, HazirSuzgec(), ["84": 84, "90": 90, "99": 99]) == ["90", "84", "99", "yok"])
        #expect(idler(d, HazirSuzgec()) == ["84", "90", "99", "yok"])
        #expect(idler(d, HazirSuzgec(sira: .kisa)) == ["yok", "84", "99", "90"])
        #expect(idler(d, HazirSuzgec(sira: .ad)) == ["90", "yok", "99", "84"])
        #expect([nil, 84, 85, 97, 98].map(uygunlukUzakligi) == [.infinity, 1.5, 0, 0, 1])
    }

    @Test func oneriler() {
        let d = HazirDizin([satir("a", src: "X"), satir("b", src: "X"), satir("c", src: "Y"), satir("d", w: 39, src: "Z"), satir("e", src: "Z"), satir("f", src: "Z")])
        let y = ["a": 95, "b": 92, "c": 88, "d": 92, "e": 93, "f": 70]
        #expect(d.onerilen(yuzde: y, atla: []).map(\.id) == ["b", "e", "c", "a"])
        #expect(d.onerilen(yuzde: y, atla: ["b"], enFazla: 2).map(\.id) == ["e", "a"])
        #expect(d.onerilen(yuzde: nil, atla: [], enFazla: 4).map(\.id) == ["a", "c", "e", "b"])
        #expect(HazirDizin((0..<30).map { satir("\($0)", src: "\($0 % 3)") }).onerilen(yuzde: nil, atla: []).map(\.id) == ["0", "1", "2", "3", "4", "5", "6", "7"])
    }

    @Test func kapakVeCiftYanlari() {
        #expect(kapakDeseni("e57a9bb") == KapakDeseni(desen: 0, renk: 2, oteki: 1))
        #expect(kapakDeseni("own-a1-1") == KapakDeseni(desen: 0, renk: 0, oteki: 4))
        #expect(kapakDeseni("own-a1-03") == KapakDeseni(desen: 2, renk: 4, oteki: 0))
        #expect(ciftYanlari("hot/cold") == ("hot", "cold") && ciftYanlari("beautiful") == ("beautiful", nil) && ciftYanlari("kapot~stuk") == ("kapot, stuk", nil))
    }

    @Test func baglantilar() {
        let l = [DisBaglanti(t: "Cold café", lvl: "A1", src: "S", url: "https://example.com/1", k: ["hot/cold"]),
                 DisBaglanti(t: "Rain", lvl: "A2", src: "S", url: "https://example.com/2")]
        #expect(baglantiListesi(l, sorgu: "CAFE", seviye: nil) == [l[0]] && baglantiListesi(l, sorgu: "", seviye: "A2") == [l[1]])
        #expect(baglantiListesi(l, sorgu: " ", seviye: nil) == l && baglantiListesi(l, sorgu: "hot", seviye: "A2").isEmpty)
    }

    @Test func ciftAramasi() {
        func g(_ a: [String], _ b: [String], _ ta: String, _ tb: String, _ lvl: String = "A1") -> CiftGrubu { CiftGrubu(k: a[0], a: a, b: b, ta: ta, tb: tb, lvl: lvl) }
        let hepsi = [g(["whole"], ["part"], "bütün", "parça"), g(["hotly"], [], "kızgınca", ""), g(["hot", "warm"], ["cold"], "sıcak, ılık", "soğuk (hava)", "A2")]
        let a = CiftArama(hepsi)
        func bul(_ f: CiftSuzgeci) -> [String] { a.suz(f) { $0.k == "hot" }.map(\.k) }
        #expect(bul(CiftSuzgeci(sorgu: "HOT ")) == ["hot", "hotly"] && bul(CiftSuzgeci(sorgu: "ho")) == ["hotly", "hot", "whole"])
        #expect(bul(CiftSuzgeci(sorgu: "ilik")) == ["hot"] && bul(CiftSuzgeci(sorgu: "soğuk")) == ["hot"] && bul(CiftSuzgeci(sorgu: "yok")).isEmpty)
        #expect(bul(CiftSuzgeci()) == ["whole", "hotly", "hot"] && bul(CiftSuzgeci(tekrarda: true)) == ["hot"] && bul(CiftSuzgeci(seviye: "A1")) == ["whole", "hotly"])
    }
}
