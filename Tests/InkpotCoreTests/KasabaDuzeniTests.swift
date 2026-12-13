import Foundation
import Testing
@testable import InkpotCore

/// Beklenen değerler K9 formüllerinden (R2-15); başvuru sahnesi W = 1190, H = 900.
@Suite struct KasabaDuzeniTests {
    private static let W = 1190.0
    private static let H = 900.0
    private static let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    private func yakin(_ a: Double, _ b: Double, _ tol: Double = 0.01) -> Bool { abs(a - b) <= tol }

    private static func k(_ lemma: String) -> KelimeAnahtari { KelimeAnahtari(lemma: lemma, anlamNo: 1) }

    /// `sira` 0 en yeni: eklenme `sira` saat geriye gider.
    private static func kelime(_ lemma: String, _ yer: KasabaYeri, sira: Int, sonuk: Bool = false,
                               parcacik: String? = nil, duzensiz: Bool = false) -> KasabaKelimesi {
        let s: Sayilabilirlik? = switch yer {
        case .sayilabilirSira: .c
        case .sayilamazSira: .u
        case .koseBasi: .cu
        case .liman, .pazar: nil
        }
        return KasabaKelimesi(anahtar: k(lemma), lemma: lemma, sayilabilirlik: s, duzensiz: duzensiz, parcacik: parcacik,
                              yer: yer, eklenme: t0.addingTimeInterval(-3600 * Double(sira)), resim: "\(lemma).svg",
                              sonuk: sonuk)
    }

    private static func kelimeler(_ onEk: String, _ yer: KasabaYeri, _ n: Int, ilkSira: Int = 0) -> [KasabaKelimesi] {
        (0..<n).map { kelime("\(onEk)\($0)", yer, sira: ilkSira + $0) }
    }

    private func gorunenler(_ d: KasabaDuzeni, _ yuruyus: Double = 0) -> [KasabaOgesi] {
        d.gorunenler(yuruyus: yuruyus, genislik: Self.W, yukseklik: Self.H)
    }

    private func oge(_ l: [KasabaOgesi], _ lemma: String) -> KasabaOgesi? { l.first { $0.id == Self.k(lemma) } }

    /// Öğenin görünür derinliği `d = log k / log 0,72`.
    private func derinlik(_ o: KasabaOgesi) -> Double { log(o.k) / log(0.72) }

    // MARK: Ölçüler

    @Test func tuvalOlculeri() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 5))
        let l = gorunenler(d)
        let ilk = try #require(oge(l, "e0"))
        #expect(ilk.tur == .ev && !ilk.sagSira)
        #expect(yakin(ilk.k, 1))
        #expect(yakin(ilk.x, 14))
        #expect(yakin(ilk.y, 570))
        #expect(yakin(ilk.yukseklik, 280))
        #expect(yakin(ilk.genislik, 162.4))
        #expect(yakin(ilk.resimCapi, 81.2))
        #expect(yakin(ilk.resimMerkezX, 95.2))
        #expect(yakin(ilk.resimMerkezY, 672.2))
        #expect(ilk.etiketHepGorunur)
        #expect(yakin(ilk.saydamlik, 1))
        #expect(ilk.iskele == nil && !ilk.morYelken)

        let ikinci = try #require(oge(l, "e1"))
        #expect(yakin(ikinci.k, 0.72))
        #expect(yakin(ikinci.yukseklik, 201.6))
        #expect(yakin(ikinci.x, 176.68))

        let dorduncu = try #require(oge(l, "e3"))
        #expect(yakin(dorduncu.k, 0.373248, 0.0001))
        #expect(dorduncu.etiketHepGorunur)
        let besinci = try #require(oge(l, "e4"))
        #expect(yakin(besinci.k, 0.268739, 0.0001))
        #expect(!besinci.etiketHepGorunur)
    }

    /// Sayılamaz isimler sağ sırada vitrindir (aynalı ev geometrisi).
    @Test func vitrinSagSirada() throws {
        let d = KasabaDuzeni(kelimeler: [Self.kelime("water", .sayilamazSira, sira: 0)])
        let o = try #require(oge(gorunenler(d), "water"))
        #expect(o.sagSira && o.tur == .vitrin)
        #expect(yakin(o.x + o.genislik, 1176))
        #expect(yakin(o.y, 570))
        #expect(yakin(o.resimMerkezX, 1094.8))
        #expect(yakin(o.resimMerkezY, 672.2))
    }

    @Test func olcekPencereyeGore() throws {
        // sx = 2, sy = 0,5: kenar ve tekne x'i W'ye, yükseklik ve taban H'ye göre ölçeklenir.
        let d = KasabaDuzeni(kelimeler: [Self.kelime("table", .sayilabilirSira, sira: 0)])
        let o = try #require(d.gorunenler(yuruyus: 0, genislik: 2380, yukseklik: 450).first)
        #expect(yakin(o.x, 28))
        #expect(yakin(o.yukseklik, 140))
        #expect(yakin(o.y, 285))
    }

    @Test func tekneOlculeri() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("f", .liman, 2))
        // Liman bir tekne adımı geriden başlar: bir adım yürüyünce en yeni tekne en önde (d = 0).
        let l = gorunenler(d, 1.4)
        // En yeni tekne (j = 0) iki teknenin eskiden 1. sırasında: sağda (s = +1).
        let ilk = try #require(oge(l, "f0"))
        #expect(ilk.tur == .tekne)
        #expect(yakin(ilk.resimCapi, 102.6))
        #expect(yakin(ilk.resimMerkezX, 654.5))
        #expect(yakin(ilk.resimMerkezY, 766.894))
        // Çerçeve = resim dairesi ∪ gövde (1,5c × 0,31c, tabanı 850'de).
        #expect(yakin(ilk.genislik, 153.9))
        #expect(yakin(ilk.x, 654.5 - 76.95))
        #expect(yakin(ilk.y + ilk.yukseklik, 850))
        #expect(yakin(ilk.y, 766.894 - 51.3))

        // En eski tekne (j = 1, eskiden 0. sıra): solda.
        let ikinci = try #require(oge(l, "f1"))
        #expect(yakin(ikinci.k, pow(0.72, 1.4), 0.0001))
        #expect(ikinci.resimMerkezX < 595)

        // Tek tekne en eskidir: solda (595 − 0,05·1190).
        let tek = try #require(oge(gorunenler(KasabaDuzeni(kelimeler: Self.kelimeler("f", .liman, 1)), 1.4), "f0"))
        #expect(yakin(tek.resimMerkezX, 535.5))
    }

    /// Kasabanın alt kartı (yürüyüş çağrısı) ekranın altında ortadadır: yürümeden en yakın tekne bile
    /// tabanı kartın üstünde kalacak kadar geride durur (etiketi kartın altında kalmaz).
    @Test func enYakinTekneAltKartinUstunde() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("f", .liman, 3))
        let ilk = try #require(oge(gorunenler(d), "f0"))
        #expect(yakin(ilk.k, pow(0.72, 1.4), 0.0001))
        // 900 yüksek sahnede kart üstü ≈ 900 − 24 − 92 = 784; taban + etiket (~24) bunun üstünde.
        #expect(ilk.y + ilk.yukseklik + 24 < 784)
    }

    @Test func tekneYeniFiilGelinceYakaDegistirmez() {
        // f0 en eski, f7 en yeni. Fiiller birer birer gelir: her teknenin yanı ilk göründüğü gibi kalır,
        // yanlar en eskiden başlayarak sol, sağ, sol… sırasını izler.
        let hepsi = (0..<8).map { Self.kelime("f\($0)", .liman, sira: 100 - $0) }
        var yan: [String: Bool] = [:]
        for n in 1...hepsi.count {
            let d = KasabaDuzeni(kelimeler: Array(hepsi.prefix(n)))
            for yuruyus in stride(from: 0.0, through: 10, by: 1.4) {
                for o in gorunenler(d, yuruyus) {
                    let sagda = o.resimMerkezX > Self.W / 2
                    if let onceki = yan[o.kelime.lemma] {
                        #expect(onceki == sagda, "\(o.kelime.lemma) \(n) tekneyle yan değiştirdi")
                    } else {
                        yan[o.kelime.lemma] = sagda
                    }
                }
            }
        }
        #expect(yan.count == hepsi.count)
        for i in 0..<hepsi.count { #expect(yan["f\(i)"] == !i.isMultiple(of: 2)) }
    }

    /// İskeleli limanda da yeni fiil var olan teknenin yanını değiştirmez; yan iskele içinde, en eskiden
    /// sayılır.
    @Test func iskeledeYanKararli() {
        let parcaciklar: [String?] = [nil, "up", "out"]
        let hepsi = (0..<9).map { Self.kelime("f\($0)", .liman, sira: 100 - $0, parcacik: parcaciklar[$0 % 3]) }
        var yan: [String: Bool] = [:]
        for n in 1...hepsi.count {
            let d = KasabaDuzeni(kelimeler: Array(hepsi.prefix(n)))
            for yuruyus in stride(from: 0.0, through: d.yuruyusSiniri, by: 0.7) {
                for o in gorunenler(d, yuruyus) {
                    let sagda = o.resimMerkezX > Self.W / 2
                    if let onceki = yan[o.kelime.lemma] {
                        #expect(onceki == sagda, "\(o.kelime.lemma) \(n) tekneyle yan değiştirdi")
                    } else {
                        yan[o.kelime.lemma] = sagda
                    }
                }
            }
        }
        #expect(yan.count == hepsi.count)
        // Her iskelede en eski solda, sonraki sağda, sonraki solda.
        for i in 0..<hepsi.count { #expect(yan["f\(i)"] == !(i / 3).isMultiple(of: 2), "f\(i)") }
    }

    @Test func enYeniEnYakin() {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 3).reversed())
        let l = gorunenler(d)
        let enYeni = l.first { $0.k == 1 }
        #expect(enYeni?.id == Self.k("e0"))
        #expect(oge(l, "e1")!.z > oge(l, "e2")!.z)
        #expect(oge(l, "e0")!.z > oge(l, "e1")!.z)
    }

    @Test func esitEklenmedeAciklamaSirasi() {
        let a = KasabaKelimesi(anahtar: Self.k("b"), lemma: "b", sayilabilirlik: .c, yer: .sayilabilirSira,
                               eklenme: Self.t0, resim: "b.svg", sonuk: false)
        let b = KasabaKelimesi(anahtar: Self.k("a"), lemma: "a", sayilabilirlik: .c, yer: .sayilabilirSira,
                               eklenme: Self.t0, resim: "a.svg", sonuk: false)
        let l = gorunenler(KasabaDuzeni(kelimeler: [a, b]))
        #expect(oge(l, "a")?.k == 1)
    }

    @Test func yurumeKaydirir() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 3))
        let bir = gorunenler(d, 1)
        #expect(oge(bir, "e0") == nil)
        #expect(oge(bir, "e1")?.k == 1)
        let yarim = gorunenler(d, 0.35)
        let enYeni = try #require(oge(yarim, "e0"))
        #expect(yakin(enYeni.saydamlik, 0.5, 0.000001))
        #expect(enYeni.k > 1)
        #expect(yakin(try #require(oge(yarim, "e1")).saydamlik, 1))
    }

    // MARK: Köşe başı

    /// Köşe binaları iki sıranın arasında, `x` ortada; sıralar sürerken her 6. derinlik bir cadde
    /// kesişimidir (o derinlikte sıra evi yok). Köşe yoksa sıra boşluk bırakmaz; sıralar bitince kalan
    /// köşeler ardışık derinliklere dizilir.
    @Test func koseBasiOrtada() throws {
        // 10 sayılabilir + 6 sayılamaz + 2 köşe: köşe 6'da, sıralar 0…5 ve 7…10; ikinci köşe 11'de.
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("c", .sayilabilirSira, 10) + Self.kelimeler("u", .sayilamazSira, 6)
                             + Self.kelimeler("k", .koseBasi, 2))
        let l = gorunenler(d)
        let kose = try #require(oge(l, "k0"))
        #expect(kose.tur == .kose && !kose.sagSira)
        #expect(yakin(derinlik(kose), 6, 1e-9))
        #expect(yakin(kose.x + kose.genislik / 2, Self.W / 2))
        #expect(yakin(kose.resimMerkezX, Self.W / 2))
        // İki sıranın arasında: önündeki sıra evlerinin iç kenarlarından içeride.
        let sol = try #require(oge(l, "c5")), sag = try #require(oge(l, "u5"))
        #expect(yakin(derinlik(sol), 5, 1e-9) && yakin(derinlik(sag), 5, 1e-9))
        #expect(sol.x + sol.genislik < kose.x && kose.x + kose.genislik < sag.x)
        // Kesişimde sıra evi yok: c6 7'de.
        #expect(yakin(derinlik(try #require(oge(l, "c6"))), 7, 1e-9))
        #expect(!l.contains { $0.tur != .kose && yakin(derinlik($0), 6, 1e-9) })
        // Sıralar 10'da biter; ikinci köşe boşluksuz 11'de.
        let ikinci = try #require(oge(gorunenler(d, 5), "k1"))
        #expect(yakin(derinlik(ikinci), 6, 1e-9))

        // Sıralar uzunsa köşeler 6 ve 12'de.
        let uzun = KasabaDuzeni(kelimeler: Self.kelimeler("c", .sayilabilirSira, 13) + Self.kelimeler("k", .koseBasi, 2))
        #expect(yakin(derinlik(try #require(oge(gorunenler(uzun, 6), "k1"))), 6, 1e-9))
        #expect(yakin(derinlik(try #require(oge(gorunenler(uzun, 6), "c11"))), 7, 1e-9))

        // Köşe yoksa sahne boşluk bırakmaz: c6 6'da.
        let kosesiz = KasabaDuzeni(kelimeler: Self.kelimeler("c", .sayilabilirSira, 10))
        #expect(yakin(derinlik(try #require(oge(gorunenler(kosesiz), "c6"))), 6, 1e-9))
        #expect(kosesiz.yuruyusSiniri == 9)
    }

    /// Yalnız köşeler: en öndeki derinlik boş kalır (alt kart ortada), köşeler 1, 2, 3'te.
    @Test func yalnizKoseler() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("k", .koseBasi, 3))
        let l = gorunenler(d)
        for i in 0..<3 { #expect(yakin(derinlik(try #require(oge(l, "k\(i)"))), Double(i + 1), 1e-9)) }
        let ilk = try #require(oge(l, "k0"))
        #expect(ilk.y + ilk.yukseklik + 24 < 784)
        #expect(d.yuruyusSiniri == 3)

        // d = 0'da köşe binası evle aynı yükseklikte, iki cepheli (0,8·h geniş), resmi evinki kadar.
        let on = try #require(oge(gorunenler(d, 1), "k0"))
        #expect(yakin(on.k, 1))
        #expect(yakin(on.yukseklik, 280))
        #expect(yakin(on.genislik, 224))
        #expect(yakin(on.x, 483))
        #expect(yakin(on.y, 570))
        #expect(yakin(on.resimCapi, 81.2))
        #expect(yakin(on.resimMerkezX, 595))
        #expect(yakin(on.resimMerkezY, 672.2))
    }

    // MARK: Liman

    /// Aynı parçacıklı fiiller aynı iskelede ardışık derinlikte; iskeleler ilk (en yeni) teknelerinin
    /// sırasıyla, aralarında yarım tekne adımı boşluk.
    @Test func limanIskeleleri() throws {
        let d = KasabaDuzeni(kelimeler: [
            Self.kelime("pick up", .liman, sira: 0, parcacik: "up"),
            Self.kelime("walk", .liman, sira: 1),
            Self.kelime("give up", .liman, sira: 2, parcacik: "up"),
            Self.kelime("go out", .liman, sira: 3, parcacik: "out"),
        ])
        let l = gorunenler(d)
        let tekneler = l.filter { $0.tur == .tekne }
        #expect(tekneler.count == 4)
        #expect(tekneler.count(where: { $0.iskele == "up" }) == 2)
        #expect(tekneler.count(where: { $0.iskele == "out" }) == 1)
        #expect(tekneler.count(where: { $0.iskele == nil }) == 1)

        let pick = try #require(oge(l, "pick up")), give = try #require(oge(l, "give up"))
        let walk = try #require(oge(l, "walk")), out = try #require(oge(l, "go out"))
        #expect(yakin(derinlik(pick), 1.4, 1e-9))
        #expect(yakin(derinlik(give), 2.8, 1e-9))
        #expect(yakin(derinlik(walk), 4.9, 1e-9))
        #expect(yakin(derinlik(out), 7.0, 1e-9))
        #expect(yakin(d.yuruyusSiniri, 7.0, 1e-9))
        #expect(d.sayilar == KasabaSayilari(sayilabilir: 0, sayilamaz: 0, kose: 0, tekne: 4, tezgah: 0))
    }

    @Test func morYelken() throws {
        let d = KasabaDuzeni(kelimeler: [
            Self.kelime("go", .liman, sira: 0, duzensiz: true),
            Self.kelime("walk", .liman, sira: 1),
            Self.kelime("give up", .liman, sira: 2, parcacik: "up", duzensiz: true),
        ])
        let l = gorunenler(d)
        #expect(try #require(oge(l, "go")).morYelken)
        #expect(try #require(oge(l, "give up")).morYelken)
        #expect(try !#require(oge(l, "walk")).morYelken)
    }

    /// Liman caddenin sonundadır: ilk tekne son cadde derinliğinden bir tekne adımı sonra.
    @Test func limanCaddeninSonunda() throws {
        // 3 sayılabilir + 2 köşe: sıralar 0…2, köşeler 3 ve 4 (cadde 5 derinlik).
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("c", .sayilabilirSira, 3) + Self.kelimeler("k", .koseBasi, 2)
                             + [Self.kelime("pick up", .liman, sira: 0, parcacik: "up"),
                                Self.kelime("give up", .liman, sira: 1, parcacik: "up"),
                                Self.kelime("walk", .liman, sira: 2)])
        #expect(yakin(derinlik(try #require(oge(gorunenler(d), "k1"))), 4, 1e-9))
        #expect(yakin(derinlik(try #require(oge(gorunenler(d), "pick up"))), 6.4, 1e-9))
        #expect(yakin(derinlik(try #require(oge(gorunenler(d), "give up"))), 7.8, 1e-9))
        #expect(yakin(derinlik(try #require(oge(gorunenler(d, 2), "walk"))), 9.9 - 2, 1e-9))
        #expect(yakin(d.yuruyusSiniri, 9.9, 1e-9))
        #expect(yakin(d.pazarBaslangici, 11.4, 1e-9))

        let pazarli = KasabaDuzeni(kelimeler: Self.kelimeler("c", .sayilabilirSira, 3)
                                   + Self.kelimeler("k", .koseBasi, 2) + Self.kelimeler("s", .pazar, 5)
                                   + [Self.kelime("pick up", .liman, sira: 0, parcacik: "up"),
                                      Self.kelime("give up", .liman, sira: 1, parcacik: "up"),
                                      Self.kelime("walk", .liman, sira: 2)])
        #expect(yakin(pazarli.yuruyusSiniri, 12.4, 1e-9))
    }

    // MARK: Pazar

    @Test func pazarSonda() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 2) + Self.kelimeler("s", .pazar, 7))
        let l = gorunenler(d)
        let ilkSira = try (0..<4).map { try #require(oge(l, "s\($0)")) }
        for (o, x) in zip(ilkSira, [506.809, 565.603, 624.397, 683.191]) {
            #expect(o.tur == .tezgah)
            #expect(yakin(o.k, 0.31671, 0.0001))
            #expect(yakin(o.genislik, 45.226))
            #expect(yakin(o.yukseklik, 0.9 * 45.226))
            #expect(yakin(o.resimMerkezX, x))
            #expect(yakin(o.x + o.genislik / 2, x))
            #expect(yakin(o.y + o.yukseklik, 590.350))
            #expect(yakin(o.resimCapi, 22.613))
            #expect(yakin(o.resimMerkezY, 567.963))
        }
        let ikinciSira = try (4..<7).map { try #require(oge(l, "s\($0)")) }
        for (o, x) in zip(ikinciSira, [552.668, 595.0, 637.332]) {
            #expect(yakin(o.k, 0.22803, 0.0001))
            #expect(yakin(o.genislik, 32.563))
            #expect(yakin(o.resimMerkezX, x))
            #expect(yakin(o.resimMerkezY, 540.534))
        }
        #expect(yakin(d.yuruyusSiniri, 4.5))
    }

    @Test func tezgahPenceresiAltiyaKadar() {
        // p0 = 1 + 1,5 = 2,5; sıralar d = 2,5 … 9,5. d ≤ 6 olan ilk dört sıra görünür.
        let d = KasabaDuzeni(kelimeler: [Self.kelime("e", .sayilabilirSira, sira: 0)] + Self.kelimeler("s", .pazar, 32))
        let tezgahlar = gorunenler(d).filter { $0.tur == .tezgah }
        #expect(tezgahlar.count == 16)
        #expect(tezgahlar.allSatisfy { $0.k >= pow(0.72, 6) - 1e-9 })
    }

    // MARK: Yürüme sınırı ve sayılar

    @Test func yuruyusSiniriVeSayilar() {
        #expect(KasabaDuzeni(kelimeler: []).yuruyusSiniri == 0)
        #expect(KasabaDuzeni(kelimeler: []).sayilar
            == KasabaSayilari(sayilabilir: 0, sayilamaz: 0, kose: 0, tekne: 0, tezgah: 0))
        #expect(KasabaDuzeni(kelimeler: [Self.kelime("e", .sayilabilirSira, sira: 0)]).yuruyusSiniri == 0)
        // Cadde 3 derinlik; liman ondan bir tekne adımı sonra başlar: tekneler 4,4 ve 5,8'de.
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 3)
                             + Self.kelimeler("h", .sayilamazSira, 1) + Self.kelimeler("f", .liman, 2))
        #expect(yakin(d.yuruyusSiniri, 5.8))
        #expect(d.sayilar == KasabaSayilari(sayilabilir: 3, sayilamaz: 1, kose: 0, tekne: 2, tezgah: 0))
        let teknece = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 2) + Self.kelimeler("f", .liman, 4))
        #expect(yakin(teknece.yuruyusSiniri, 7.6))
        #expect(KasabaDuzeni.adimYuksekligi == 140)
    }

    @Test func binlerceEvdeGorunenSinirli() {
        let parcaciklar: [String?] = [nil, "up", "out"]
        let tekneler = (0..<300).map { Self.kelime("f\($0)", .liman, sira: $0, parcacik: parcaciklar[$0 % 3]) }
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("d", .sayilabilirSira, 1000)
                             + Self.kelimeler("h", .sayilamazSira, 1000) + Self.kelimeler("k", .koseBasi, 50)
                             + tekneler + Self.kelimeler("s", .pazar, 400))
        #expect(d.sayilar == KasabaSayilari(sayilabilir: 1000, sayilamaz: 1000, kose: 50, tekne: 300, tezgah: 400))
        // Cadde 1000 sıra + 50 kesişim; liman 300 tekne, 3 iskele; pazar 100 sıra.
        #expect(yakin(d.pazarBaslangici, 1050 + 1.4 * 300 + 0.7 * 2 + 1.5, 1e-9))
        #expect(yakin(d.yuruyusSiniri, d.pazarBaslangici + 99, 1e-9))
        for y in [0, 500, 999.5, 1049, 1300, d.yuruyusSiniri] {
            let l = gorunenler(d, y)
            #expect(l.count <= 70, "yürüyüş \(y): \(l.count)")
            #expect(!l.isEmpty, "yürüyüş \(y)")
        }
        var y = 0.0
        while y <= d.yuruyusSiniri {
            #expect(gorunenler(d, y).count <= 70, "yürüyüş \(y)")
            y += 3.7
        }
        // Yürüme sınırında son tezgâh sırası en önde ve tam ölçekte.
        let son = gorunenler(d, d.yuruyusSiniri).filter { $0.tur == .tezgah }
        #expect(son.count == 4)
        #expect(son.allSatisfy { yakin($0.k, 1) })
    }

    // MARK: İsabet

    @Test func isabetEnOndeki() throws {
        // 2 sayılabilir + 7 sıfat: ilk sıranın 3. tezgâhı (x 601,78…647,01, y 549,65…590,35) ile
        // ikinci sıranın 3. tezgâhı (x 621,05…653,61, y 527,35…556,65) (630, 553)'te üst üste biner.
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("e", .sayilabilirSira, 2) + Self.kelimeler("s", .pazar, 7))
        let l = gorunenler(d)
        let on = try #require(oge(l, "s2"))
        let arka = try #require(oge(l, "s6"))
        for o in [on, arka] {
            #expect(o.x <= 630 && 630 <= o.x + o.genislik && o.y <= 553 && 553 <= o.y + o.yukseklik)
        }
        #expect(on.z > arka.z)
        #expect(d.oge(x: 630, y: 553, yuruyus: 0, genislik: Self.W, yukseklik: Self.H)?.id == Self.k("s2"))
        #expect(d.oge(x: 595, y: 100, yuruyus: 0, genislik: Self.W, yukseklik: Self.H) == nil)
        #expect(d.oge(x: 95, y: 700, yuruyus: 0, genislik: Self.W, yukseklik: Self.H)?.id == Self.k("e0"))
    }

    @Test func isabetKoseBasinda() throws {
        let d = KasabaDuzeni(kelimeler: Self.kelimeler("k", .koseBasi, 2))
        // k0 d = 0'da (x 483…707, y 570…850), k1 d = 1'de arkasında (x 514,36…675,64, y 542…743,6);
        // ikisinin de içerdiği noktada önde olan kazanır.
        #expect(d.oge(x: 595, y: 700, yuruyus: 1, genislik: Self.W, yukseklik: Self.H)?.id == Self.k("k0"))
        #expect(d.oge(x: 595, y: 560, yuruyus: 1, genislik: Self.W, yukseklik: Self.H)?.id == Self.k("k1"))
    }

    @Test func catiRenkKararli() {
        let kelimeler = Self.kelimeler("d", .sayilabilirSira, 6) + Self.kelimeler("h", .sayilamazSira, 6)
        let d = KasabaDuzeni(kelimeler: kelimeler)
        let a = gorunenler(d)
        let b = gorunenler(KasabaDuzeni(kelimeler: kelimeler.reversed()))
        #expect(a.count == 12)
        for o in a {
            let ozet = kararliOzet(o.id.description)
            #expect(o.cati == Int(ozet % 4))
            #expect(o.renk == Int((ozet >> 8) % 9))
            #expect((0...3).contains(o.cati) && (0...8).contains(o.renk))
            let diger = b.first { $0.id == o.id }
            #expect(diger?.cati == o.cati && diger?.renk == o.renk)
        }
        #expect(Set(a.map(\.cati)).count > 1)
    }

    // MARK: Metinler

    @Test func kasabaMetinleri() {
        #expect(kasabaAltKarti(sonuk: 6, evSayisi: 20) == KasabaAltKarti(
            baslik: "Bu akşam 6 evin ışığı söndü.",
            aciklama: "Kısa bir yürüyüşle yakarsın. Yaklaşık 2 dakika.", dugme: .yuruyus))
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 20) == KasabaAltKarti(
            baslik: "Bu akşam bütün ışıklar yanıyor.", aciklama: "Cadde boyunca yürümek için kaydır.", dugme: nil))
        #expect(kasabaAltKarti(sonuk: 0, evSayisi: 0) == KasabaAltKarti(
            baslik: "Kasaban seni bekliyor.",
            aciklama: "Bir metinde bir kelimeye tıkladığında ilk ev buraya yerleşir.", dugme: .okumayaGit))

        #expect(kasabaCipleri(KasabaSayilari(sayilabilir: 96, sayilamaz: 81, kose: 0, tekne: 37, tezgah: 0))
            == ["a/an sırası · 96 ev", "limanda 37 tekne · fiiller", "some sırası · 81 vitrin"])
        #expect(kasabaCipleri(KasabaSayilari(sayilabilir: 1, sayilamaz: 2, kose: 5, tekne: 3, tezgah: 4))
            == ["a/an sırası · 1 ev", "limanda 3 tekne · fiiller", "some sırası · 2 vitrin",
                "köşe başında 5 bina", "pazarda 4 tezgâh"])

        let d = KasabaDuzeni(kelimeler: [
            Self.kelime("table", .sayilabilirSira, sira: 0), Self.kelime("water", .sayilamazSira, sira: 0, sonuk: true),
            Self.kelime("coffee", .koseBasi, sira: 0),
            Self.kelime("walk", .liman, sira: 0), Self.kelime("give up", .liman, sira: 1, parcacik: "up", duzensiz: true),
            Self.kelime("quick", .pazar, sira: 0, sonuk: true),
        ])
        let l = (0...4).flatMap { gorunenler(d, Double($0)) }
        #expect(ogeErisimMetni(oge(l, "table")!) == "table, a/an sırasında ev, ışığı yanıyor")
        #expect(ogeErisimMetni(oge(l, "water")!) == "water, some sırasında vitrin, ışığı sönük")
        #expect(ogeErisimMetni(oge(l, "coffee")!) == "coffee, köşe başında bina, ışığı yanıyor")
        #expect(ogeErisimMetni(oge(l, "walk")!) == "walk, limanda tekne, ışığı yanıyor")
        #expect(ogeErisimMetni(oge(l, "give up")!) == "give up, limanda up iskelesinde mor yelkenli tekne, ışığı yanıyor")
        #expect(ogeErisimMetni(oge(l, "quick")!) == "quick, pazarda tezgâh, ışığı sönük")
    }

    // MARK: Uzak şehir

    @Test func sehirPencereleri() {
        #expect(Sehir.pencereSayisi == 288)
        #expect(Sehir.yananSayi(bilinen: 0) == 0)
        #expect(Sehir.yananSayi(bilinen: 1) == 1)
        #expect(Sehir.yananSayi(bilinen: 3200) == 267)
        #expect(Sehir.yananSayi(bilinen: 10_000) == 288)
        let p = Sehir.pencereler()
        #expect(p == Sehir.pencereler())
        #expect(p.count == 288)
        #expect(Set(p.map { "\($0.x),\($0.y)" }).count == 288)
        #expect(p.allSatisfy { $0.y >= 352.0 / 900 && $0.y <= 472.0 / 900 && $0.x > 0 && $0.x < 1 })
    }

    private let takvim: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        return c
    }()

    private func an(_ g: Int, _ sa: Int = 12) -> Date {
        takvim.date(from: DateComponents(year: 2026, month: 12, day: g, hour: sa))!
    }

    private func fsrs(siradaki: Date) -> FSRSDurumu {
        FSRSDurumu(stabilite: 3, zorluk: 5, sonTekrar: an(1), siradaki: siradaki)
    }

    @Test func sirasiGecmisOrani() {
        let kasaba = ["a", "b", "c", "d"].map { Self.kelime($0, .sayilabilirSira, sira: 0) }
        let anlik = OgrenmeAnligi(kayitlar: [
            Self.k("a"): OgrenmeKaydi(anahtar: Self.k("a"), fsrs: fsrs(siradaki: an(10, 4))),
            Self.k("b"): OgrenmeKaydi(anahtar: Self.k("b"), fsrs: fsrs(siradaki: an(14, 4))),
            Self.k("c"): OgrenmeKaydi(anahtar: Self.k("c"), bilinen: .okuma),
            // Kasabada olmayan, sırası gelmiş kayıt sayılmaz.
            Self.k("z"): OgrenmeKaydi(anahtar: Self.k("z"), fsrs: fsrs(siradaki: an(10, 4))),
        ], tarama: nil, bugun: "2026-12-11", sonukler: [])
        #expect(InkpotCore.sirasiGecmisOrani(anlik: anlik, kasaba: kasaba, simdi: an(11), takvim: takvim) == 0.25)
        #expect(InkpotCore.sirasiGecmisOrani(anlik: anlik, kasaba: [], simdi: an(11), takvim: takvim) == 0)
        #expect(kasabaKaranligi(sirasiGecmisOrani: 1) == 0.25)
        #expect(yakin(kasabaKaranligi(sirasiGecmisOrani: 0.2), 0.05, 1e-12))
        #expect(kasabaKaranligi(sirasiGecmisOrani: 0) == 0)
    }

    @Test func toplamCiftSaymaz() {
        // Liste: 140 filler kelimesi, sonra house (141.).
        let liste = SiklikListesi(metin: ((1...140).map { "filler\($0)" } + ["house", "rare"]).joined(separator: "\n"))
        #expect(liste.sira("house") == 141)
        let tarama = TaramaSonucu(tarih: an(1), tahmin: 3000, esik: 2000, bilinenler: [], atlandi: false)
        let kasaba = [Self.kelime("house", .sayilamazSira, sira: 0)]
        var kayitlar: [KelimeAnahtari: OgrenmeKaydi] = [
            Self.k("house"): OgrenmeKaydi(anahtar: Self.k("house"), fsrs: fsrs(siradaki: an(14))),
            Self.k("walk"): OgrenmeKaydi(anahtar: Self.k("walk"), bilinen: .okuma),
        ]
        let anlik = OgrenmeAnligi(kayitlar: kayitlar, tarama: tarama, bugun: "2026-12-11", sonukler: [])
        let sehir = sehirSayisi(anlik: anlik, siklik: liste, kasaba: kasaba)
        #expect(sehir == 3000 + 1 - 1)
        #expect(kasabaToplami(kasaba: kasaba, sehir: sehir) == 3001)

        // Tarama kaynaklı bilinen: eşiğin altındaki zaten tahminde, üstündeki ya da listede olmayan eklenir.
        kayitlar[Self.k("filler5")] = OgrenmeKaydi(anahtar: Self.k("filler5"), bilinen: .tarama)
        kayitlar[Self.k("unknown")] = OgrenmeKaydi(anahtar: Self.k("unknown"), bilinen: .tarama)
        let ikinci = OgrenmeAnligi(kayitlar: kayitlar, tarama: TaramaSonucu(
            tarih: an(1), tahmin: 3000, esik: 100, bilinenler: [], atlandi: false), bugun: "2026-12-11", sonukler: [])
        // house eşiğin (100) üstünde: düşülmez. filler5 ≤ 100: eklenmez. unknown listede yok: eklenir.
        #expect(sehirSayisi(anlik: ikinci, siklik: liste, kasaba: kasaba) == 3000 + 1 + 1)

        #expect(sehirSayisi(anlik: .bos, siklik: nil, kasaba: kasaba) == 0)
    }
}
