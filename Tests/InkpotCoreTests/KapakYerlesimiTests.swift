#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

@Suite struct KapakYerlesimiTests {
    /// Pul'un dar kapağından Açık kitap'ın genişine.
    static let boyutlar = [173.0, 184, 197, 216].map { CGSize(width: $0, height: 104) }
    /// Kalın ve geniş bir yazı (Bricolage 750 dolayı).
    private func en(_ s: String) -> Double { Double(s.count) * 0.56 }

    @Test(arguments: boyutlar)
    func yanYanaSozcuklerYapismaz(boyut: CGSize) {
        let alan = CGRect(origin: .zero, size: boyut)
        for yuz in KapakYuzu.allCases {
            let y = yuz.yerler(alan)
            #expect(y.allSatisfy { alan.contains($0) && $0.width > 0 && $0.height > 0 })
            if yuz.yanda { #expect(y[1].minX - y[0].maxX >= 10) }
        }
    }

    /// Ortak punto iki sözcüğü de kendi yerinde tutar, 14'ün altına inmez.
    @Test(arguments: boyutlar, 0..<4)
    func ortakPuntoIkisineDeSigar(boyut: CGSize, desen: Int) {
        for cift in [["big", "small"], ["garrulous", "taciturn"], ["advantage", "disadvantage"], ["homogeneous", "heterogeneous"]] {
            let k = KapakYerlesimi(desen: desen, sozcukler: cift, boyut: boyut, en: en)
            #expect(k.yerler.count == 2)
            #expect(k.punto >= 14)
            for (s, yer) in zip(cift, k.yerler) { #expect(en(s) * k.punto <= Double(yer.width)) }
        }
    }

    @Test func uzunCiftAltAltaKisaCiftYerinde() {
        let b = Self.boyutlar[0]
        #expect(KapakYerlesimi(desen: 3, sozcukler: ["advantage", "disadvantage"], boyut: b, en: en).yuz == .ufuk)
        #expect(KapakYerlesimi(desen: 0, sozcukler: ["advantage", "disadvantage"], boyut: b, en: en).yuz == .capraz)
        let kisa = KapakYerlesimi(desen: 3, sozcukler: ["big", "small"], boyut: b, en: en)
        #expect(kisa.yuz == .ikiDaire && kisa.punto == 25)
    }

    /// Öbek iki satıra bölünür; tek sözcük dairededir. Ölçülmemiş kapak çökmez.
    @Test func obekTekSozcukVeBosKapak() {
        let b = Self.boyutlar[0]
        let obek = KapakYerlesimi(desen: 0, sozcukler: ["switch off", "turn on"], boyut: b, en: en)
        #expect(obek.punto > Double(obek.yerler[0].width) / en("switch off"))
        #expect(KapakYerlesimi(desen: 2, sozcukler: ["bicycle"], boyut: b, en: en).yuz == .tek)
        #expect(KapakYerlesimi(desen: 0, sozcukler: ["a", "b"], boyut: .zero, en: en).punto == 0)
        #expect(KapakYerlesimi(desen: 0, sozcukler: [], boyut: b, en: en).yerler.isEmpty)
    }

    /// Her sözcük kendi dairesinin görünen kısmında kalır: soldaki, üstüne binen ikinci daireye değmez.
    @Test(arguments: boyutlar)
    func ikiDairedeSozcukOburRengeBinmez(boyut: CGSize) {
        let alan = CGRect(origin: .zero, size: boyut), d = KapakYuzu.daireler(alan), y = KapakYuzu.ikiDaire.yerler(alan)
        #expect(y[0].maxX <= d[1].minX - 5.999 && y[1].minX >= d[1].minX + 5.999)
        // Görünen kısımların ortasında.
        #expect(abs(y[0].midX - (alan.minX + d[1].minX) / 2) < 0.001)
        #expect(abs(y[1].midX - (d[1].minX + alan.maxX) / 2) < 0.001)
        for cift in [["departure", "arrival"], ["expensive", "cheap"], ["succeed", "fail"]] {
            let k = KapakYerlesimi(desen: 3, sozcukler: cift, boyut: boyut, en: en)
            guard k.yuz == .ikiDaire else { continue }
            #expect(k.yerler[0].midX + en(cift[0]) * k.punto / 2 < d[1].minX)
        }
    }

    /// Çiftin iki yanı aynı sayıda satırdadır; ikisi de sığıyorsa bölünmez, tek sözcük hiç bölünmez.
    @Test(arguments: boyutlar, 0..<4)
    func obekCiftiAyniSatirda(boyut: CGSize, desen: Int) {
        let k = KapakYerlesimi(desen: desen, sozcukler: ["get stronger", "get weaker"], boyut: boyut, en: en)
        let satirlar = k.yazilar.map { $0.split(separator: "\n").count }
        #expect(satirlar[0] == satirlar[1])
        for (s, yer) in zip(k.yazilar, k.yerler) {
            for satir in s.split(separator: "\n") { #expect(en(String(satir)) * k.punto <= Double(yer.width)) }
            #expect(s.replacingOccurrences(of: "\n", with: " ").hasPrefix("get "))
        }
        if desen == 0 { #expect(k.yazilar == ["get\nstronger", "get\nweaker"]) }
        #expect(KapakYerlesimi(desen: desen, sozcukler: ["get stronger", "ill"], boyut: boyut, en: en).yazilar[1] == "ill")
        #expect(KapakYerlesimi(desen: desen, sozcukler: ["on", "go off"], boyut: CGSize(width: 400, height: 104), en: en).yazilar == ["on", "go off"])
    }

    /// Çizgi her yazıda en az 64 pt: Newsreader'ın boşluğu 5, Garamond'unki 10 pt.
    @Test(arguments: [5.0, 9.5, 10.03, 11.06])
    func alistirmaBosluguYeterinceGenis(birim: Double) {
        let n = boslukSayisi(enAz: 64, birim: birim)
        #expect(Double(n) * birim >= 64 && Double(n - 1) * birim < 64)
        #expect(boslukSayisi(enAz: 64, birim: 0) == 8)
    }
}
