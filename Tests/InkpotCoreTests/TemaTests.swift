import Testing
import Foundation
@testable import InkpotCore

private func anahtar(_ lemma: String) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: 1) }

/// Sayfa parçası; `resimli` ise üstünde resim vardır.
private func parca(_ id: Int, _ lemma: String, resimli: Bool = true) -> OkumaParcasi {
    OkumaParcasi(id: id, metin: lemma, kelimeMi: true, anahtar: anahtar(lemma),
                 resim: resimli ? "resimler/\(lemma)-1-1.svg" : nil)
}

@Suite struct TemaTests {
    @Test func bilinmeyenTemaVarsayilanaDoner() throws {
        #expect(TemaKimligi.varsayilan == .aksam)
        #expect(TemaKimligi(kayitli: nil) == .aksam)
        #expect(TemaKimligi(kayitli: "") == .aksam)
        #expect(TemaKimligi(kayitli: "gelecekteki") == .aksam)
        for t in TemaKimligi.allCases { #expect(TemaKimligi(kayitli: t.rawValue) == t) }
        let cozulen = try JSONDecoder().decode([TemaKimligi].self, from: Data(#"["pul","gelecekteki"]"#.utf8))
        #expect(cozulen == [.pul, .aksam])
    }

    @Test func kimlikler() {
        #expect(TemaKimligi.allCases.map(\.rawValue) == ["aksam", "pul", "kitap", "afis", "sahne"])
        #expect(TemaKimligi.allCases.map(\.ad) == ["Akşam", "Pul", "Açık kitap", "Afiş", "Sahne"])
        #expect(TemaKimligi.allCases.map(\.id) == TemaKimligi.allCases.map(\.rawValue))
        #expect(TemaKimligi.allCases.filter(\.hepKoyu) == [.aksam])
        let aciklamalar = TemaKimligi.allCases.map(\.aciklama)
        #expect(Set(aciklamalar).count == 5)
        #expect(aciklamalar.allSatisfy { !$0.isEmpty && $0.hasSuffix(".") })
    }

    @Test func kontrastBilinenDegerler() {
        #expect(abs(kontrast(0x000000, 0xFFFFFF) - 21) < 0.001)
        #expect(abs(kontrast(0xFFFFFF, 0x000000) - 21) < 0.001)
        #expect(abs(kontrast(0x123456, 0x123456) - 1) < 0.001)
        #expect(abs(kontrast(0x777777, 0xFFFFFF) - 4.478) < 0.001)
    }

    @Test func paletlerKontrastiTutar() {
        for t in TemaKimligi.allCases {
            let p = TemaPaleti.palet(t)
            let kurallar: [(String, RenkCifti, RenkCifti)] = [
                ("murekkep", p.murekkep, p.sayfa), ("ikincil", p.ikincil, p.sayfa), ("soluk", p.soluk, p.sayfa),
                ("sayilabilir", p.sayilabilir, p.sayfa), ("sayilamaz", p.sayilamaz, p.sayfa),
                ("duzensiz", p.duzensiz, p.sayfa), ("zeminYazi", p.zeminYazi, p.zemin),
                ("zeminIkincil", p.zeminIkincil, p.zemin), ("dugmeYazi", p.dugmeYazi, p.dugme),
            ]
            for (ad, yazi, arka) in kurallar {
                #expect(kontrast(yazi.acik, arka.acik) >= 4.5, "\(t) açık \(ad)")
                #expect(kontrast(yazi.koyu, arka.koyu) >= 4.5, "\(t) koyu \(ad)")
            }
        }
    }

    /// Çift izinin üstündeki yazı, iz sayfaya karışınca da rahat okunur.
    @Test func ciftIziUstundeMurekkepOkunur() {
        func karisim(_ ust: UInt32, _ alt: UInt32) -> UInt32 {
            [16, 8, 0].reduce(0) { sonuc, kaydirma in
                let u = Double((ust >> kaydirma) & 0xFF), a = Double((alt >> kaydirma) & 0xFF)
                return sonuc | UInt32((a + (u - a) * TemaPaleti.ciftIzi).rounded()) << kaydirma
            }
        }
        #expect(TemaPaleti.ciftIzi == 0.45)
        for t in TemaKimligi.allCases {
            let p = TemaPaleti.palet(t)
            for (yan, c) in [("a", p.ciftA), ("b", p.ciftB)] {
                #expect(kontrast(p.murekkep.acik, karisim(c.acik, p.sayfa.acik)) >= 7, "\(t) açık \(yan)")
                #expect(kontrast(p.murekkep.koyu, karisim(c.koyu, p.sayfa.koyu)) >= 7, "\(t) koyu \(yan)")
            }
        }
        #expect(TemaPaleti.palet(.pul).ciftA == RenkCifti(acik: 0xFFD84A, koyu: 0x937C05))
        #expect(TemaPaleti.palet(.sahne).ciftB == RenkCifti(acik: 0x58D9B4, koyu: 0x0D8B74))
    }

    @Test func aksamHepKoyuAyni() {
        let p = TemaPaleti.palet(.aksam)
        let hepsi = [p.zemin, p.zeminYazi, p.zeminIkincil, p.sayfa, p.murekkep, p.ikincil, p.soluk, p.dugme,
                     p.dugmeYazi, p.sayilabilir, p.sayilamaz, p.duzensiz, p.ciftA, p.ciftB]
        #expect(hepsi.allSatisfy { $0.acik == $0.koyu })
    }

    /// Spec tablosundan birkaç değer (belirteçlerin yeri karışmasın).
    @Test func tabloDegerleri() {
        #expect(TemaPaleti.palet(.aksam).zemin == RenkCifti(acik: 0x141B3C, koyu: 0x141B3C))
        #expect(TemaPaleti.palet(.pul).zemin == RenkCifti(acik: 0x1E4A40, koyu: 0x0E2A24))
        #expect(TemaPaleti.palet(.kitap).dugme == RenkCifti(acik: 0x5B1F2E, koyu: 0x8E3A50))
        #expect(TemaPaleti.palet(.afis).sayilabilir == RenkCifti(acik: 0x1B4FD0, koyu: 0x6E9BFF))
        #expect(TemaPaleti.palet(.sahne).duzensiz == RenkCifti(acik: 0x6A3FA0, koyu: 0xC7B8EA))
    }

    @Test func oneCikanOturumdaSonBakilan() {
        let sayfa = [parca(0, "rain"), parca(1, "coat"), parca(2, "umbrella"), parca(3, "coat")]
        // Sıra eskiden yeniye: sayfada olan en yeni kazanır, ilk geçtiği parça döner.
        let s = oneCikanKelime(parcalar: sayfa, oturum: [anahtar("umbrella"), anahtar("coat"), anahtar("başka")],
                               ogrenilmis: { _ in true })
        #expect(s?.id == 1)
    }

    @Test func oneCikanResimsizBakilaniGecer() {
        let sayfa = [parca(0, "rain"), parca(1, "the", resimli: false), parca(2, "coat")]
        let s = oneCikanKelime(parcalar: sayfa, oturum: [anahtar("coat"), anahtar("the")], ogrenilmis: { _ in false })
        #expect(s?.id == 2)
    }

    @Test func oneCikanOgrenilmemisIlkResimli() {
        let sayfa = [parca(0, "the", resimli: false), parca(1, "rain"), parca(2, "coat")]
        let s = oneCikanKelime(parcalar: sayfa, oturum: [anahtar("uzakta")], ogrenilmis: { $0 == anahtar("rain") })
        #expect(s?.id == 2)
    }

    @Test func oneCikanHepsiOgrenilmisseIlkResimli() {
        let sayfa = [parca(0, "the", resimli: false), parca(1, "rain"), parca(2, "coat")]
        #expect(oneCikanKelime(parcalar: sayfa, oturum: [], ogrenilmis: { _ in true })?.id == 1)
    }

    @Test func oneCikanResimYoksaNil() {
        let sayfa = [parca(0, "the", resimli: false), OkumaParcasi(id: 1, metin: " ", kelimeMi: false)]
        #expect(oneCikanKelime(parcalar: sayfa, oturum: [anahtar("the")], ogrenilmis: { _ in false }) == nil)
        #expect(oneCikanKelime(parcalar: [], oturum: [], ogrenilmis: { _ in false }) == nil)
    }
}
