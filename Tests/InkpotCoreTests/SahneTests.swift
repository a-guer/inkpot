#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Testing
@testable import InkpotCore

private func metinler(_ sayfa: String, baslik: String? = nil) -> [String] {
    sahneCumleleri(belirtecler: belirtecle(sayfa), baslik: baslik).map(\.metin)
}

private func gorunur(_ b: Belirtec) -> Bool { b.kelimeMi || b.metin.contains { $0.isLetter || $0.isNumber } }

/// Aralıklar sıralı ve ayrık; `bas`tan sonraki her sözcük ve sayı tam bir aralıkta; parçalar aralıkla tutarlı.
private func kapsamiDenetle(_ b: [Belirtec], baslik: String? = nil, _ aciklama: String) {
    let c = sahneCumleleri(belirtecler: b, baslik: baslik)
    for (x, y) in zip(c, c.dropFirst()) { #expect(x.aralik.upperBound < y.aralik.lowerBound, "\(aciklama)") }
    let kapsanan = c.flatMap { $0.aralik.filter { gorunur(b[$0]) } }
    let bas = govdeBaslangici(belirtecler: b, baslik: baslik)
    #expect(kapsanan == b.indices.filter { $0 >= bas && gorunur(b[$0]) }, "\(aciklama)")
    for s in c {
        #expect(s.kelimeSayisi <= sahneEnCokKelime, "\(aciklama)")
        #expect(s.kelimeSayisi > 0, "\(aciklama)")
        #expect(s.metin == s.parcalar.map(\.metin).joined())
        #expect(s.metin == s.metin.trimmingCharacters(in: .whitespacesAndNewlines) && !s.metin.isEmpty)
        #expect(!s.metin.contains("\n") && !s.metin.contains("  "))
        #expect(s.parcalar.filter { gorunur(b[$0.belirtec]) }.map(\.belirtec) == s.aralik.filter { gorunur(b[$0]) })
        #expect(s.parcalar.filter { gorunur(b[$0.belirtec]) }.allSatisfy { $0.metin == b[$0.belirtec].metin })
    }
}

/// `n` sözcüklü, noktalamasız cümle.
private func duz(_ n: Int) -> String { (0..<n).map { "word\($0)" }.joined(separator: " ") }

@Suite struct SahneCumleTests {
    @Test func taslakSayfasi() {
        let sayfa = "A Rainy Monday\n\nOn Monday morning Ayşe rides her bicycle. It is raining hard, but her yellow raincoat keeps her dry.\n\nIn the classroom there is a sentence on the board."
        let beklenen = ["On Monday morning Ayşe rides her bicycle.",
                        "It is raining hard, but her yellow raincoat keeps her dry.",
                        "In the classroom there is a sentence on the board."]
        #expect(metinler(sayfa, baslik: "A Rainy Monday") == beklenen)
        // Başlık verilmezse (ya da tutmazsa) kendi cümlesidir; sonrakine katılmaz.
        #expect(metinler(sayfa) == ["A Rainy Monday"] + beklenen)
        #expect(metinler(sayfa, baslik: "Başka") == ["A Rainy Monday"] + beklenen)
    }

    @Test func ceviriKuraliylaAyniCumleler() {
        let b = belirtecle("Unit 3\n\nShe looked up. “Is it raining?” he asked.\n\nYes! It is: hard\n\n- one line\nand more. End")
        for s in sahneCumleleri(belirtecler: b) {
            for i in s.aralik where b[i].kelimeMi {
                let c = paragrafCumlesi(iceren: i, belirtecler: b)!
                #expect(c.aralik.filter { gorunur(b[$0]) } == s.aralik.filter { gorunur(b[$0]) })
            }
        }
    }

    @Test func noktalamaDogruCumledeDurur() {
        #expect(metinler("She looked up. “Is it raining?” he asked.\n\n„Yes”, she said. (Really.) Fine")
                == ["She looked up.", "“Is it raining?”", "he asked.", "„Yes”, she said.", "(Really.)", "Fine"])
        #expect(metinler("He said. \"Go home.\" \"No!\"") == ["He said.", "\"Go home.\"", "\"No!\""])
        #expect(metinler("Stop. — Why?") == ["Stop.", "— Why?"])
        // Açılan tırnak önceki belirteçtedir: parça onun sırasını taşır, aralığa girmez.
        let b = belirtecle("Up. “Go.”")
        let s = sahneCumleleri(belirtecler: b)[1]
        #expect(s.parcalar.first == SahneParcasi(belirtec: 1, metin: "“", kelimeMi: false))
        #expect(s.aralik == 2...3)
    }

    @Test func bosVeSozcuksuzSayfalar() {
        #expect(metinler("") == [])
        #expect(metinler(" \n\n ") == [])
        #expect(metinler("* * *\n\n...") == [])
        #expect(metinler("One.\n\n* * *\n\nTwo.") == ["One.", "Two."])
        #expect(metinler("One") == ["One"])
        #expect(metinler("1984\n\nIt was cold.") == ["1984", "It was cold."])
        #expect(metinler("...and then he left.") == ["...and then he left."])
    }

    @Test func sayilarKaybolmaz() {
        #expect(metinler("1. Open the door. 2. Go in.") == ["1. Open the door.", "2. Go in."])
        #expect(metinler("It costs 3.50. He pays.") == ["It costs 3.50.", "He pays."])
        #expect(metinler("He was born in May. 1990") == ["He was born in May. 1990"])
    }

    @Test func kisaltmaVeAdresBolunmez() {
        let tek = [
            "Mr. Smith met Mrs. Brown and Dr. Jones.", "She moved to St. Louis in 1990.",
            "The U.S. Army came home.", "He lives in the U.S. with his dog.", "J. K. Rowling wrote it.",
            "George W. Bush was there.", "It is 3.5 km away.", "We meet at 10.30 a.m. on the bridge.",
            "Visit www.example.com for more.", "Go to https://example.com/a.html?b=1 now.",
            "Write to ali.can@example.com today.", "Bring food, e.g. bread, and drinks.",
            "Apples, pears, etc. are fruit.", "Apples, etc., are fruit.", "Open page no. 5 now.", "It was Dec. 25 again.",
            "Ali vs. Veli is tonight.",
        ]
        for s in tek { #expect(metinler(s) == [s], "\(s)") }
    }

    @Test func kisaltmadanSonraCumleBiter() {
        #expect(metinler("He lives in the U.S. They visit him.") == ["He lives in the U.S.", "They visit him."])
        #expect(metinler("We left at 5 p.m. Tom was tired.") == ["We left at 5 p.m.", "Tom was tired."])
        #expect(metinler("We need vitamin C. It is good.") == ["We need vitamin C.", "It is good."])
        #expect(metinler("She said no. He left.") == ["She said no.", "He left."])
        #expect(metinler("We buy bread, etc. Then we go.") == ["We buy bread, etc.", "Then we go."])
        #expect(metinler("You and I. Tom too.") == ["You and I.", "Tom too."])
        #expect(metinler("This is Mr. Smith. He is old.") == ["This is Mr. Smith.", "He is old."])
        #expect(metinler("I met the Dr.\n\nHe was kind.") == ["I met the Dr.", "He was kind."])
        #expect(metinler("It ended.The dog ran.") == ["It ended.", "The dog ran."])
        #expect(metinler("See www.example.com. It helps.") == ["See www.example.com.", "It helps."])
        #expect(metinler("Is it 3.5? Yes.") == ["Is it 3.5?", "Yes."])
    }

    @Test func uzunCumleKisaltmadanBolunmez() {
        let c = metinler("\(duz(14)) Mr. Smith \(duz(14)).")
        #expect(c.count == 2)
        #expect(c.allSatisfy { !$0.hasSuffix("Mr.") })
    }

    @Test func uzunCumleBolunur() {
        let on = "the old man walked slowly along the empty beach"
        #expect(metinler("\(on), \(on), but \(on) again.") == ["\(on), \(on),", "but \(on) again."]
                || metinler("\(on), \(on), but \(on) again.") == ["\(on),", "\(on), but \(on) again."])
        // Bağlaç, virgülsüz de sınırdır; bölünen parça bağlaçla başlar.
        let c = metinler("\(duz(16)) because \(duz(14)).")
        #expect(c == [duz(16), "because \(duz(14))."])
        // Noktalı virgül, aynı uzaklıktaki virgülden önce gelir.
        #expect(metinler("\(duz(14)), \(duz(2)); \(duz(14)).").first == "\(duz(14)), \(duz(2));")
        // 28 bölünmez, 29 bölünür.
        #expect(metinler(duz(28)).count == 1)
        #expect(metinler(duz(29)).count == 2)
        // Sayının içindeki virgül sınır değildir.
        #expect(metinler("\(duz(14)) 1,000 \(duz(14)).").allSatisfy { !$0.hasSuffix("1,") })
    }

    @Test func herSozcukBirKez() {
        kapsamiDenetle(belirtecle(duz(3000)), "noktalamasız")
        kapsamiDenetle(belirtecle((0..<200).map { "a\($0)/b" }.joined(separator: "/")), "boşluksuz")
        kapsamiDenetle(Array(repeating: Belirtec(metin: "a", kelimeMi: true), count: 100), "bitişik sözcükler")
        // Tohumlu üreteç: aynı girdi, aynı sınama.
        var t: UInt64 = 7
        func r(_ n: Int) -> Int { t = t &* 6364136223846793005 &+ 1442695040888963407; return Int((t >> 33) % UInt64(n)) }
        let ara = [" ", " ", " ", " ", ", ", ". ", ".\n\n", "\n\n", "\n", "; ", " — ", ". “", "!” ", "@", " Mr. ", " U.S. ", " (", ") ", "?", " and ", "\r\n\r\n", "...", ".\n\n„", ": ", ","]
        let soz = ["rain", "coat", "3", "1990", "it's", "well-known", "Ayşe", "but"]
        for tur in 0..<400 {
            let s = (0..<r(120)).map { _ in soz[r(soz.count)] + ara[r(ara.count)] }.joined()
            kapsamiDenetle(belirtecle((r(3) == 0 ? "“" : "") + s), "\(tur): \(s)")
        }
        kapsamiDenetle(belirtecle("What is rain?\n\n“It is water,” she said."), baslik: "What is rain?", "başlık")
        #expect(metinler("What is rain?\n\n“It is water,” she said.", baslik: "What is rain?") == ["“It is water,” she said."])
    }

    @Test func belirtectenCumle() {
        let b = belirtecle("Title\n\nOne two. Three four. Five")
        let c = sahneCumleleri(belirtecler: b, baslik: "Title")
        func sira(_ s: String) -> Int? { sahneCumleSirasi(belirtec: b.firstIndex { $0.metin == s }!, cumleler: c) }
        #expect(sira("Title") == 0)
        #expect(sira("One") == 0)
        #expect(sira("two") == 0)
        #expect(sira("Three") == 1)
        #expect(sira("Five") == 2)
        #expect(sahneCumleSirasi(belirtec: 9999, cumleler: c) == 2)
        #expect(sahneCumleSirasi(belirtec: -1, cumleler: c) == nil)
        #expect(sahneCumleSirasi(belirtec: 3, cumleler: []) == nil)
    }

    @Test func oneCikanCumledenSecilir() {
        func p(_ id: Int, _ l: String, _ resim: Bool) -> OkumaParcasi {
            OkumaParcasi(id: id, metin: l, kelimeMi: true, anahtar: KelimeAnahtari(lemma: l, anlamNo: 1), resim: resim ? "r/\(l).svg" : nil)
        }
        let b = belirtecle("Rain falls. Coat dries hat. End")
        let c = sahneCumleleri(belirtecler: b)
        let parcalar = b.enumerated().map { i, t in
            t.kelimeMi ? p(i, t.metin.lowercased(), ["Rain", "Coat", "hat"].contains(t.metin)) : OkumaParcasi(id: i, metin: t.metin, kelimeMi: false)
        }
        let a = { (l: String) in KelimeAnahtari(lemma: l, anlamNo: 1) }
        #expect(sahneOneCikan(cumle: c[1], parcalar: parcalar, oturum: [], ogrenilmis: { _ in false })?.metin == "coat")
        #expect(sahneOneCikan(cumle: c[1], parcalar: parcalar, oturum: [a("hat"), a("rain")], ogrenilmis: { _ in false })?.metin == "hat")
        #expect(sahneOneCikan(cumle: c[1], parcalar: parcalar, oturum: [], ogrenilmis: { $0 == a("coat") })?.metin == "hat")
        #expect(sahneOneCikan(cumle: c[2], parcalar: parcalar, oturum: [a("rain")], ogrenilmis: { _ in false }) == nil)
        #expect(sahneOneCikan(cumle: c[1], parcalar: [], oturum: [], ogrenilmis: { _ in false }) == nil)
    }
}

@Suite struct SahneKonumuTests {
    private func c(_ s: String) -> [SahneCumlesi] { sahneCumleleri(belirtecler: belirtecle(s)) }

    @Test func sayfaSinirlariniGecer() {
        var k = SahneKonumu()
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: c("A b. C d. E f."))
        #expect(k.sira == 0 && k.onceki == nil && k.sonraki?.metin == "C d.")
        #expect(!k.geriVar && k.ileriVar)
        let s1 = k.geri()
        #expect(s1 == .kal)
        let s2 = k.ileri()
        #expect(s2 == .cumle(1))
        let s3 = k.ileri()
        #expect(s3 == .cumle(2))
        #expect(k.sonraki == nil && k.ileriVar)
        // Son cümlede sonraki sayfa istenir; sayfa gelene dek konum durur, yinelenen basış aynı isteği verir.
        let s4 = k.ileri()
        #expect(s4 == .sayfa(1))
        let s5 = k.ileri()
        #expect(s5 == .sayfa(1))
        #expect(k.sira == 2)
        k.goster(metin: "m", sayfa: 1, sayfaSayisi: 2, cumleler: c("G h. I j."))
        #expect(k.sayfa == 1 && k.sira == 0)
        // İlk cümlede geri: önceki sayfanın son cümlesi. Araya giren boş yükleme isteği düşürmez.
        let s6 = k.geri()
        #expect(s6 == .sayfa(0))
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: [])
        #expect(k.cumle == nil)
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: c("A b. C d. E f."))
        #expect(k.sira == 2 && k.cumle?.metin == "E f.")
        // Son sayfanın son cümlesi: gidecek yer yok.
        k.goster(metin: "m", sayfa: 1, sayfaSayisi: 2, cumleler: c("G h. I j."))
        let s7 = k.ileri()
        #expect(s7 == .cumle(1))
        let s8 = k.ileri()
        #expect(s8 == .kal)
        #expect(!k.ileriVar)
    }

    @Test func baskaSayfaVeMetinBastanBaslar() {
        var k = SahneKonumu()
        k.goster(metin: "m", sayfa: 1, sayfaSayisi: 5, cumleler: c("A b. C d."))
        let s9 = k.geri()
        #expect(s9 == .sayfa(0))
        // İstenenden başka bir sayfa açıldı: ilk cümle.
        k.goster(metin: "m", sayfa: 3, sayfaSayisi: 5, cumleler: c("A b. C d."))
        #expect(k.sira == 0)
        k.sirayaGit(1)
        k.goster(metin: "n", sayfa: 3, sayfaSayisi: 5, cumleler: c("A b. C d."))
        #expect(k.sira == 0)
        // Cümleye gitmek bekleyen sayfa isteğini düşürür.
        let s10 = k.geri()
        #expect(s10 == .sayfa(2))
        k.sirayaGit(1)
        k.goster(metin: "n", sayfa: 2, sayfaSayisi: 5, cumleler: c("A b. C d."))
        #expect(k.sira == 0)
    }

    @Test func kolayAsilDegisinceSigdirilir() {
        var k = SahneKonumu()
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 1, cumleler: c("A b. C d. E f. G h."))
        k.sirayaGit(3)
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 1, cumleler: c("A b. C d."))
        #expect(k.sira == 1)
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 1, cumleler: c("A b. C d. E f. G h."))
        #expect(k.sira == 1)
        k.sirayaGit(99)
        #expect(k.sira == 3)
        k.sirayaGit(-4)
        #expect(k.sira == 0)
    }

    @Test func geriGelinenSayfadaKolaySonradanGelirse() {
        var k = SahneKonumu()
        k.goster(metin: "m", sayfa: 1, sayfaSayisi: 2, cumleler: c("G h. I j."))
        let s1 = k.geri()
        #expect(s1 == .sayfa(0))
        // Önce asıl metin, sonra diskten daha çok cümleli kolay sürüm: yer hâlâ son cümledir.
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: c("A b. C d."))
        #expect(k.sira == 1)
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: c("Go. Sit. Run. Eat."))
        #expect(k.sira == 3)
        // Okur kıpırdayınca sıra artık onundur.
        let s2 = k.geri()
        #expect(s2 == .cumle(2))
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 2, cumleler: c("Go. Sit. Run. Eat. Cry. Nap."))
        #expect(k.sira == 2)
    }

    @Test func okunanSozcuguIzler() {
        let b = belirtecle("A b. C d. E f.")
        var k = SahneKonumu()
        k.goster(metin: "m", sayfa: 0, sayfaSayisi: 1, cumleler: sahneCumleleri(belirtecler: b))
        let s17 = k.belirteceGit(b.firstIndex { $0.metin == "E" }!)
        #expect(s17)
        #expect(k.sira == 2)
        // Aynı cümlede kalmak ve geçersiz belirteç değişiklik değildir.
        let s18 = k.belirteceGit(b.firstIndex { $0.metin == "f" }!)
        #expect(!s18)
        let s19 = k.belirteceGit(-1)
        #expect(!s19)
        #expect(k.sira == 2)
    }

    /// "Bütün sayfa"dan dönüş: cümle görünüyorsa yer değişmez, kaydırılıp gidildiyse görünen yere gelinir.
    @Test func butunSayfadanDonus() {
        let b = belirtecle((0..<20).map { "Sentence \($0) has five words." }.joined(separator: " "))
        let c = sahneCumleleri(belirtecler: b)
        var k = SahneKonumu()
        k.goster(metin: "a", sayfa: 0, sayfaSayisi: 1, cumleler: c)
        k.sirayaGit(1)
        let ilk = k
        let ayni = k.gorunenYereGit(bas: 0, son: 0.4, sayi: b.count)
        #expect(!ayni && k == ilk)
        let asagi = k.gorunenYereGit(bas: 0.6, son: 1, sayi: b.count)
        #expect(asagi && k.sira == 12)
        // Panel açılırken cümleye kaydırılır: yeri tam baştadır.
        let yer = OkumaYeri.oran(belirtec: k.cumle!.aralik.lowerBound, sayi: b.count)
        let acilis = k.gorunenYereGit(bas: yer, son: yer + 0.4, sayi: b.count)
        #expect(!acilis && k.sira == 12)
        let basa = k.gorunenYereGit(bas: 0, son: 0.4, sayi: b.count)
        #expect(basa && k.sira == 0)
        let bozuk = k.gorunenYereGit(bas: .nan, son: 1, sayi: b.count)
        #expect(!bozuk)
        var bos = SahneKonumu()
        let yok = bos.gorunenYereGit(bas: 0.5, son: 1, sayi: 0)
        #expect(!yok)
    }

    @Test func bosDurum() {
        var k = SahneKonumu()
        let s11 = k.ileri()
        #expect(s11 == .kal)
        let s12 = k.geri()
        #expect(s12 == .kal)
        let s20 = k.belirteceGit(0)
        #expect(!s20)
        #expect(k.cumle == nil)
        // Cümlesiz sayfa: ileri ve geri sayfayı geçer.
        k.goster(metin: "m", sayfa: 1, sayfaSayisi: 3, cumleler: [])
        let s13 = k.ileri()
        #expect(s13 == .sayfa(2))
        let s14 = k.geri()
        #expect(s14 == .sayfa(0))
        // Geçersiz sayfa bilgisi sığdırılır.
        k.goster(metin: "m", sayfa: -2, sayfaSayisi: -1, cumleler: [])
        let s15 = k.ileri()
        #expect(s15 == .kal)
        let s16 = k.geri()
        #expect(s16 == .kal)
    }
}

@Suite struct SahneCizgiTests {
    @Test func taslaktaki13Cizgi() {
        let d = sahneCizgileri(cumleSayisi: 13, simdiki: 4, yukseklik: 186)
        #expect(d.count == 13)
        var beklenen = [SahneCizgisi.Durum](repeating: .gelecek, count: 13)
        for n in 0..<4 { beklenen[n] = .gecmis }
        beklenen[4] = .simdi
        #expect(d.map(\.durum) == beklenen)
        #expect(d[0].cerceve == CGRect(x: 0, y: 0, width: 12, height: 6))
        #expect(d[4].cerceve == CGRect(x: 0, y: 60, width: 26, height: 6))
        #expect(d[4].saydamlik == 1 && d[0].saydamlik == 0.35 && d[12].saydamlik == 0.18)
        // Daha yüksek alanda aralık açılmaz, ortalanır.
        #expect(sahneCizgileri(cumleSayisi: 13, simdiki: 4, yukseklik: 286)[0].cerceve.minY == 50)
    }

    @Test func sigmayincaSikisir() {
        for n in [1, 2, 3, 13, 14, 40, 41, 200, 5000] {
            for h in [6.0, 7, 20, 186, 328, 590] as [CGFloat] {
                for s in Set([0, 1, n / 2, n - 1, n + 5, -3]) {
                    let d = sahneCizgileri(cumleSayisi: n, simdiki: s, yukseklik: h)
                    #expect(!d.isEmpty && d.count <= n)
                    #expect(d.flatMap { Array($0.cumleler) } == Array(0..<n))
                    let simdi = d.filter { $0.durum == .simdi }
                    #expect(simdi.count == 1 && simdi[0].cumleler.contains(min(max(s, 0), n - 1)))
                    #expect(d.map(\.durum.rawValue) == d.map(\.durum.rawValue).sorted())
                    #expect(d.map(\.id) == Array(0..<d.count))
                    for (a, b) in zip(d, d.dropFirst()) { #expect(b.cerceve.minY - a.cerceve.maxY >= 3.99) }
                    #expect(d.first!.cerceve.minY >= 0 && d.last!.cerceve.maxY <= h + 0.001)
                }
            }
        }
    }

    @Test func gecersizGirdi() {
        #expect(sahneCizgileri(cumleSayisi: 0, simdiki: 0, yukseklik: 200).isEmpty)
        #expect(sahneCizgileri(cumleSayisi: -1, simdiki: 0, yukseklik: 200).isEmpty)
        for h in [5, 0, -10, .nan, .infinity] as [CGFloat] {
            #expect(sahneCizgileri(cumleSayisi: 5, simdiki: 0, yukseklik: h).isEmpty)
        }
    }
}

private let pencereler: [CGSize] = {
    var p: [CGSize] = []
    for w in stride(from: 900.0, through: 3000, by: 150) {
        for h in stride(from: 600.0, through: 1800, by: 100) { p.append(CGSize(width: w, height: h)) }
    }
    return p + [CGSize(width: 1440, height: 900), CGSize(width: 901.5, height: 633.3), CGSize(width: 975, height: 640), CGSize(width: 1080, height: 750), CGSize(width: 5120, height: 2880)]
}()

private func sonlu(_ r: CGRect) -> Bool {
    [r.origin.x, r.origin.y, r.size.width, r.size.height].allSatisfy(\.isFinite) && r.size.width > 0 && r.size.height > 0
}
/// Yüzde bir noktadan çok kesişme.
private func carpisir(_ a: CGRect, _ b: CGRect) -> Bool {
    min(a.maxX, b.maxX) - max(a.minX, b.minX) > 0.01 && min(a.maxY, b.maxY) - max(a.minY, b.minY) > 0.01
}
private func icinde(_ r: CGRect, _ p: CGSize) -> Bool {
    r.minX >= -0.01 && r.minY >= -0.01 && r.maxX <= p.width + 0.01 && r.maxY <= p.height + 0.01
}

    /// Dar pencerede "Resimler için bağlantıyı kur · Ayarlar'ı aç" (290 pt) Dinle'nin kapsülüne 8 kalana dek sığar.
    @Test func durumSeridiDarPenceredeSigar() {
        let dar = sahneDuzeni(pencere: CGSize(width: 900, height: 666), karakter: 30)
        #expect(dar.durumEni(duruyor: true) == 302)
        #expect(dar.durumEni(duruyor: false) == dar.solEtiket.width)
        let genis = sahneDuzeni(pencere: CGSize(width: 1440, height: 900), karakter: 30)
        #expect(genis.solEtiket.minX + genis.durumEni(duruyor: true) <= genis.denetimler.midX - 124)
    }

@Suite struct SahneDuzeniTests {
    @Test func taslakOlculeri() {
        let d = sahneDuzeni(pencere: CGSize(width: 1440, height: 900), karakter: 57)
        #expect(d.sekmeler == CGRect(x: 430, y: 18, width: 580, height: 56))
        #expect(d.daire == CGRect(x: 561, y: 98, width: 318, height: 318))
        #expect(d.halka == CGRect(x: 551, y: 88, width: 338, height: 338))
        #expect(d.yazi.boy == 50 && d.yazi.satir == 2 && d.yazi.satirYuksekligi == 62)
        #expect(d.oncekiCumle == CGRect(x: 180, y: 444, width: 1080, height: 26))
        #expect(d.cumle == CGRect(x: 180, y: 480, width: 1080, height: 124))
        #expect(d.sonrakiCumle == CGRect(x: 180, y: 616, width: 1080, height: 26))
        #expect(d.cipler.minY == 696 && d.cipler.height == 88)
        #expect(d.denetimler.minY == 818 && d.denetimler.height == 64 && d.denetimler.midX == 720)
        #expect(d.solEtiket.minX == 24 && d.solEtiket.midY == 854)
        #expect(d.sagDugmeler.maxX == 1416 && !d.sagKisa)
        #expect(d.cizgiler.minX == 34 && d.cizgiler.midY == 393)
        #expect(!d.kayar)
    }

    @Test func hicbirPenceredeCarpismaz() {
        for p in pencereler {
            for n in [0, 1, 57, 120, 180, 240, 400, 1200, 50_000] {
                let d = sahneDuzeni(pencere: p, karakter: n)
                let hepsi: [(String, CGRect)] = [
                    ("marka", d.marka), ("sekmeler", d.sekmeler), ("sağ üst", d.sagUst), ("halka", d.halka),
                    ("cümle", d.cumle), ("çipler", d.cipler), ("denetimler", d.denetimler), ("sol", d.solEtiket),
                    ("sağ", d.sagDugmeler), ("çizgiler", d.cizgiler),
                ] + [("önceki", d.oncekiCumle), ("sonraki", d.sonrakiCumle)].compactMap { ad, r in r.map { (ad, $0) } }
                for (i, a) in hepsi.enumerated() {
                    #expect(sonlu(a.1) && icinde(a.1, p), "\(p) \(n) \(a)")
                    for b in hepsi[(i + 1)...] where carpisir(a.1, b.1) { Issue.record("çakışma: \(p) \(n) \(a) \(b)") }
                }
                #expect(d.daire.width >= 120 && d.daire.width <= 420 && d.daire.width == d.daire.height)
                #expect((26...50).contains(d.yazi.boy))
                #expect(d.kayar || d.cumle.height >= d.yazi.yukseklik - 0.01)
                #expect(sonlu(d.butunSayfa) && icinde(d.butunSayfa, p))
                for r in [d.sekmeler, d.denetimler, d.cizgiler] { #expect(!carpisir(d.butunSayfa, r)) }
                #expect(d.sagKisa ? d.sagDugmeler.width >= 106 : d.sagDugmeler.width >= 308)
                // Sahneye bölünmüş en uzun olağan cümle (28 sözcük) hiçbir pencerede kaymaz.
                if n <= 240 { #expect(!d.kayar, "\(p) \(n)") }
            }
        }
    }

    @Test func daireCumleyleOynamaz() {
        // Olağan cümlelerde daire yalnız pencereye bağlıdır: cümle değişince resim zıplamaz.
        for p in [CGSize(width: 1440, height: 900), CGSize(width: 1100, height: 700), CGSize(width: 2560, height: 1440)] {
            let bir = sahneDuzeni(pencere: p, karakter: 1)
            for n in [20, 57, 120, 170] {
                let d = sahneDuzeni(pencere: p, karakter: n)
                #expect(d.halka == bir.halka && d.cumle.minY == bir.cumle.minY)
            }
        }
        #expect(sahneDuzeni(pencere: CGSize(width: 900, height: 600), karakter: 50).daire.width == 120)
    }

    @Test func olculenYukseklikKullanilir() {
        let p = CGSize(width: 1440, height: 900)
        let d = sahneDuzeni(pencere: p, karakter: 57, olculenYukseklik: 62)
        #expect(d.cumle.height == 62 && d.sonrakiCumle?.minY == 554)
        let uzun = sahneDuzeni(pencere: p, karakter: 57, olculenYukseklik: 5000)
        #expect(uzun.kayar && !carpisir(uzun.cumle, uzun.cipler))
        #expect(sahneDuzeni(pencere: p, karakter: 57, olculenYukseklik: .nan) == sahneDuzeni(pencere: p, karakter: 57))
    }

    @Test func olculenTahminiAsincaYerAcilir() {
        // Büyük harfli metin tahminden uzun çıkar: kaymadan önce daire küçülür, sonra komşular gizlenir.
        for p in pencereler {
            for olculen in stride(from: 60, through: 900, by: 35) as StrideThrough<CGFloat> {
                let d = sahneDuzeni(pencere: p, karakter: 57, olculenYukseklik: olculen)
                #expect(d.yazi == sahneDuzeni(pencere: p, karakter: 57).yazi) // ölçüm puntoyu değiştirmez: döngü yok
                #expect(d.kayar || d.cumle.height == olculen)
                if d.kayar { #expect(d.daire.width == 120 && d.oncekiCumle == nil, "\(p) \(olculen)") }
                if d.oncekiCumle == nil { #expect(d.daire.width == 120, "\(p) \(olculen)") }
                #expect(!carpisir(d.sonrakiCumle ?? d.cumle, d.cipler) && !carpisir(d.halka, d.oncekiCumle ?? d.cumle))
            }
        }
    }

    @Test func gecersizPencereEnKucukGibi() {
        let k = sahneDuzeni(pencere: CGSize(width: 900, height: 600), karakter: 40)
        for p in [CGSize.zero, CGSize(width: -5, height: 10), CGSize(width: CGFloat.nan, height: .nan), CGSize(width: CGFloat.infinity, height: .infinity)] {
            #expect(sahneDuzeni(pencere: p, karakter: 40) == k)
        }
    }

    @Test func yaziBoyu() {
        #expect(sahneYazisi(karakter: 57, genislik: 1080, yukseklik: 162).boy == 50)
        #expect(sahneYazisi(karakter: 0, genislik: 1080, yukseklik: 162).satir == 1)
        var once: CGFloat = 50
        for n in stride(from: 0, through: 2000, by: 7) {
            let y = sahneYazisi(karakter: n, genislik: 720, yukseklik: 136)
            #expect((26...50).contains(y.boy) && y.boy <= once)
            #expect(y.sigar == (y.yukseklik <= 136))
            if !y.sigar { #expect(y.boy == 26) }
            once = y.boy
        }
        for g in [0, -4, .nan, .infinity] as [CGFloat] {
            let y = sahneYazisi(karakter: Int.max, genislik: g, yukseklik: g)
            #expect(y.boy == 26 && !y.sigar && y.yukseklik.isFinite && y.yukseklik > 0)
        }
    }

    @Test func dengeliGenislik() {
        // 100+10+100+10+100+10+30: 330'da iki satır; dengeli kırılım 100+100 | 100+30.
        #expect(abs(sahneDengeliGenislik(genislikler: [100, 100, 100, 30], bosluk: 10, enGenis: 330) - 210) < 0.6)
        // Tek satır: içeriğin kendisi.
        #expect(abs(sahneDengeliGenislik(genislikler: [100, 100], bosluk: 10, enGenis: 330) - 210) < 0.6)
        #expect(sahneDengeliGenislik(genislikler: [], bosluk: 10, enGenis: 330) == 0)
        #expect(sahneDengeliGenislik(genislikler: [500], bosluk: 10, enGenis: 330) == 330)
        #expect(sahneDengeliGenislik(genislikler: [.nan, -3], bosluk: .nan, enGenis: 330).isFinite)
        #expect(sahneDengeliGenislik(genislikler: [10], bosluk: 1, enGenis: .nan) == 0)
    }

    @Test func zeminDaireleri() {
        let oku = sahneDaireleri(pencere: CGSize(width: 1440, height: 900), kitaplik: false)
        #expect(oku == [CGRect(x: 340, y: -250, width: 760, height: 760), CGRect(x: -110, y: 660, width: 360, height: 360),
                        CGRect(x: 1210, y: 510, width: 300, height: 300)])
        let kitaplik = sahneDaireleri(pencere: CGSize(width: 1440, height: 900), kitaplik: true)
        #expect(kitaplik == [CGRect(x: 290, y: -60, width: 860, height: 860), CGRect(x: -60, y: 480, width: 380, height: 380),
                             CGRect(x: 1100, y: 120, width: 380, height: 380)])
        for p in pencereler + [.zero] { #expect(sahneDaireleri(pencere: p, kitaplik: true).allSatisfy(sonlu)) }
    }
}

@Suite struct SahneKaruselSirasiTests {
    @Test func listeDegisinceOrtadakiKart() {
        #expect(sahneKaruselSirasi(eski: ["a", "b", "c"], yeni: ["a", "b", "c"], orta: 2) == 2)
        // Yeni metin ortaya gelir; ilk yüklemede de ilk metin.
        #expect(sahneKaruselSirasi(eski: ["a", "b"], yeni: ["y", "a", "b"], orta: 1) == 0)
        #expect(sahneKaruselSirasi(eski: [], yeni: ["a", "b"], orta: 5) == 0)
        // Başkası silinince ortadaki yerinde kalır; ortadaki silinince yerine geçen gelir.
        #expect(sahneKaruselSirasi(eski: ["a", "b", "c"], yeni: ["b", "c"], orta: 2) == 1)
        #expect(sahneKaruselSirasi(eski: ["a", "b", "c"], yeni: ["a", "c"], orta: 1) == 1)
        #expect(sahneKaruselSirasi(eski: ["a", "b"], yeni: ["a"], orta: 1) == 0)
        #expect(sahneKaruselSirasi(eski: ["a"], yeni: [], orta: 0) == 0)
        #expect(sahneKaruselSirasi(eski: ["a"], yeni: ["b"], orta: -3) == 0)
    }
}

@Suite struct SahneKaruselTests {
    @Test func taslakOlculeri() {
        let k = sahneKaruseli(pencere: CGSize(width: 1440, height: 900), sayi: 6, konum: 3)
        #expect(k.kartlar.map(\.sira) == [1, 2, 3, 4, 5])
        #expect(k.kartlar.map(\.cerceve) == [
            CGRect(x: -206, y: 210, width: 320, height: 450), CGRect(x: 134, y: 210, width: 320, height: 450),
            CGRect(x: 474, y: 112, width: 492, height: 640), CGRect(x: 986, y: 210, width: 320, height: 450),
            CGRect(x: 1326, y: 210, width: 320, height: 450),
        ])
        #expect(k.kartlar.map(\.yakinlik) == [0, 0, 1, 0, 0])
        #expect(k.kartlar[2].kose == 60 && k.kartlar[1].kose == 44)
        #expect(k.eylemler.minY == 804 && k.eylemler.height == 66 && k.eylemler.midX == 720)
        #expect(k.olcek == 1 && k.adim == 426)
    }

    @Test func herPencereVeKonumdaCarpismaz() {
        for p in pencereler {
            for n in [0, 1, 2, 3, 1000] {
                for q in [0, 0.25, 0.5, 0.99, 1, 1.5, CGFloat(n) - 1.3, CGFloat(n) - 1, 500.7] as [CGFloat] {
                    let k = sahneKaruseli(pencere: p, sayi: n, konum: q)
                    let c = k.kartlar
                    #expect(n == 0 ? c.isEmpty : !c.isEmpty)
                    #expect(c.count <= 24)
                    #expect(c.map(\.sira) == c.map(\.sira).sorted() && c.allSatisfy { (0..<n).contains($0.sira) })
                    for (a, b) in zip(c, c.dropFirst()) {
                        #expect(b.sira == a.sira + 1)
                        #expect(abs(b.cerceve.minX - a.cerceve.maxX - 20 * k.olcek) < 0.01, "\(p) \(n) \(q)")
                    }
                    for kart in c {
                        let r = kart.cerceve
                        #expect(sonlu(r) && r.maxX > 0 && r.minX < p.width)
                        #expect(r.minY >= 74 && r.maxY <= k.eylemler.minY, "\(p) \(r)")
                        #expect((0...1).contains(kart.yakinlik))
                    }
                    #expect(sonlu(k.merkez) && icinde(k.merkez, p) && icinde(k.eylemler, p) && !carpisir(k.merkez, k.eylemler))
                    // En yakın kart görünür ve ortadadır; iki komşusu da pencerede görünür.
                    if n > 2, q == 1 {
                        #expect(c.first { $0.sira == 1 }?.cerceve == k.merkez)
                        #expect(c.contains { $0.sira == 0 } && c.contains { $0.sira == 2 })
                    }
                }
            }
        }
    }

    /// Halka: yeterince metin varken ilk metnin solunda sonuncular durur, uçlar başa sarar.
    @Test func halkaBasaSarar() {
        let p = CGSize(width: 1440, height: 900)
        let k = sahneKaruseli(pencere: p, sayi: 8, konum: 0, halka: true)
        #expect(k.doner)
        #expect(k.kartlar.map(\.sira) == [6, 7, 0, 1, 2])
        #expect(k.kartlar[2].cerceve == k.merkez && k.kartlar[1].cerceve.minX == 134)
        #expect(sahneKaruseli(pencere: p, sayi: 8, konum: 8, halka: true) == k)
        #expect(sahneKaruseli(pencere: p, sayi: 8, konum: .nan, halka: true) == k)
        // Az metinde ve istenmeyince dönmez.
        #expect(!sahneKaruseli(pencere: p, sayi: 5, konum: 0, halka: true).doner)
        #expect(sahneKaruseli(pencere: p, sayi: 6, konum: 0, halka: true).doner)
        #expect(!sahneKaruseli(pencere: p, sayi: 0, konum: 0, halka: true).doner)
        #expect(!sahneKaruseli(pencere: p, sayi: 8, konum: 0).doner)
        #expect(sahneKaruselKonumu(baslangic: 0, kayma: 213, adim: 426, sayi: 8, doner: true) == 7.5)
        #expect(sahneKaruselHedefi(baslangic: 7, kayma: -200, adim: 426, sayi: 8, doner: true) == 0)
        #expect(sahneKaruselHedefi(baslangic: 0, kayma: 200, adim: 426, sayi: 8, doner: true) == 7)
        #expect(sahneKaruselHedefi(baslangic: 3, kayma: .nan, adim: 426, sayi: 8, doner: true) == 3)
    }

    @Test func halkadaHicbirMetinIkiKezGorunmez() {
        for p in pencereler {
            for n in 1...14 {
                for adim in 0...(4 * n) {
                    let k = sahneKaruseli(pencere: p, sayi: n, konum: CGFloat(adim) / 4, halka: true)
                    let siralar = k.kartlar.map(\.sira)
                    #expect(Set(siralar).count == siralar.count, "\(p) \(n) \(adim)")
                    #expect(siralar.allSatisfy { (0..<n).contains($0) })
                    for (a, b) in zip(k.kartlar, k.kartlar.dropFirst()) {
                        #expect(abs(b.cerceve.minX - a.cerceve.maxX - 20 * k.olcek) < 0.01)
                    }
                    // Halkada ortadakinin iki yanı da pencerenin kenarına dek doludur.
                    if k.doner, let ilk = k.kartlar.first, let son = k.kartlar.last {
                        #expect(ilk.cerceve.minX <= 20 * k.olcek + 0.01 && son.cerceve.maxX >= p.width - 20 * k.olcek - 0.01)
                    }
                }
            }
        }
    }

    @Test func gecersizKonumSigdirilir() {
        let p = CGSize(width: 1440, height: 900)
        #expect(sahneKaruseli(pencere: p, sayi: 3, konum: .nan) == sahneKaruseli(pencere: p, sayi: 3, konum: 0))
        #expect(sahneKaruseli(pencere: p, sayi: 3, konum: -4) == sahneKaruseli(pencere: p, sayi: 3, konum: 0))
        #expect(sahneKaruseli(pencere: p, sayi: 3, konum: 9) == sahneKaruseli(pencere: p, sayi: 3, konum: 2))
        #expect(sahneKaruseli(pencere: p, sayi: -3, konum: 1).kartlar.isEmpty)
        #expect(sahneKaruseli(pencere: .zero, sayi: 3, konum: 1)
                == sahneKaruseli(pencere: CGSize(width: 900, height: 600), sayi: 3, konum: 1))
    }

    @Test func surukleyinceHedef() {
        func h(_ bas: Int, _ kayma: CGFloat, _ n: Int = 5) -> Int { sahneKaruselHedefi(baslangic: bas, kayma: kayma, adim: 426, sayi: n) }
        #expect(h(2, 0) == 2)
        #expect(h(2, -40) == 2)
        #expect(h(2, -100) == 3) // sola sürüklemek sonrakini getirir
        #expect(h(2, 100) == 1)
        #expect(h(2, -900) == 4)
        #expect(h(0, 900) == 0)
        #expect(h(4, -900) == 4)
        #expect(h(3, .nan) == 3)
        #expect(h(3, -.infinity) == 3)
        #expect(h(3, 10, 0) == 0)
        #expect(sahneKaruselHedefi(baslangic: 1, kayma: 50, adim: 0, sayi: 5) == 1)
        #expect(sahneKaruselKonumu(baslangic: 2, kayma: -213, adim: 426, sayi: 5) == 2.5)
        #expect(sahneKaruselKonumu(baslangic: 0, kayma: 213, adim: 426, sayi: 5) == 0)
        #expect(sahneKaruselKonumu(baslangic: 2, kayma: .nan, adim: 426, sayi: 5) == 2)
    }
}
