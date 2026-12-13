import Testing
import Foundation
@testable import InkpotCore

private let svgKlasoru = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/tasarim/ornek-svg")

private func geciciKok() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("ornek-\(UUID().uuidString)")
}

/// Ekran görüntülerinin ilk metni ("A Rainy Monday") için elle yazılmış çözüm: "i:lemma:tur[:ek[:bagli]]";
/// ek isimde c/u/cu, düzensiz fiilde d; lemmadaki "_" boşluktur (phrasal verb: pick_up).
private func elle(_ s: String) -> SayfaCozumu {
    SayfaCozumu(sozcukler: s.split(whereSeparator: \.isWhitespace).map { g in
        let p = g.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        let ek = p.count > 3 ? p[3] : ""
        return SozcukCozumu(i: Int(p[0])!, lemma: p[1].replacingOccurrences(of: "_", with: " "),
                            tur: SozcukTuru(rawValue: p[2])!, sayilabilirlik: Sayilabilirlik(rawValue: ek),
                            duzensiz: ek == "d", anlamNo: 1, bagli: p.count > 4 ? Int(p[4]) : nil)
    })
}

private let rainyMonday0 = elle("""
    0:a:islev 1:rainy:sifat 2:monday:ozelAd 3:on:islev 4:monday:ozelAd 5:morning:isim:c 6:ayşe:ozelAd
    7:ride:fiil:d 8:her:islev 9:bicycle:isim:c 10:to:islev 11:her:islev 12:english:ozelAd 13:class:isim:c
    14:it:islev 15:be:islev 16:rain:fiil 17:hard:zarf 18:but:islev 19:her:islev 20:yellow:sifat
    21:raincoat:isim:c 22:keep:fiil:d 23:her:islev 24:dry:sifat 25:in:islev 26:the:islev 27:classroom:isim:c
    28:there:islev 29:be:islev 30:a:islev 31:sentence:isim:c 32:on:islev 33:the:islev 34:board:isim:c
    35:the:islev 36:teacher:isim:c 37:hold_up:fiil:d:38 38:hold_up:fiil:d 39:a:islev 40:piece:isim:c
    41:of:islev 42:chalk:isim:u 43:who:islev 44:want:fiil 45:to:islev 46:try:fiil 47:he:islev 48:ask:fiil
    49:ayşe:ozelAd 50:stand_up:fiil:d:51 51:stand_up:fiil:d 52:pick_up:fiil::55 53:the:islev 54:chalk:isim:u
    55:pick_up:fiil 56:and:islev 57:find:fiil:d 58:the:islev 59:mistake:isim:c 60:in:islev 61:two:sayi
    62:step:isim:c 63:the:islev 64:school:isim:c 65:cat:isim:c 66:watch:fiil 67:her:islev 68:in:islev
    69:surprise:isim:u 70:after:islev 71:the:islev 72:lesson:isim:c 73:she:islev 74:ring_up:fiil:d:77
    75:her:islev 76:mother:isim:c 77:ring_up:fiil:d 78:i:islev 79:find:fiil:d 80:it:islev 81:she:islev
    82:say:fiil:d
    """)

private let rainyMonday1 = elle("""
    0:at:islev 1:home:isim:c 2:her:islev 3:mother:isim:c 4:put:fiil:d 5:bread:isim:u 6:and:islev
    7:tea:isim:cu 8:on:islev 9:the:islev 10:table:isim:c 11:ayşe:ozelAd 12:take_off:fiil:d:13
    13:take_off:fiil:d 14:her:islev 15:wet:sifat 16:raincoat:isim:c 17:and:islev 18:get_out:fiil:d:19
    19:get_out:fiil:d 20:a:islev 21:pencil:isim:c 22:and:islev 23:a:islev 24:book:isim:c 25:because:islev
    26:there:islev 27:be:islev 28:a:islev 29:test:isim:c 30:tomorrow:zarf 31:but:islev 32:in:islev
    33:the:islev 34:evening:isim:c 35:she:islev 36:feel:fiil:d 37:a:islev 38:little:zarf 39:ill:sifat
    40:she:islev 41:look:fiil 42:through:islev 43:the:islev 44:window:isim:c 45:at:islev 46:the:islev
    47:rain:isim:u 48:and:islev 49:think:fiil:d 50:about:islev 51:the:islev 52:school:isim:c 53:cat:isim:c
    """)

private let siklikYolu = svgKlasoru.deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("veri/siklik/en-siklik.txt")

private func svgAdlari() -> Set<String> {
    Set(((try? FileManager.default.contentsOfDirectory(atPath: svgKlasoru.path)) ?? [])
        .filter { $0.hasSuffix(".svg") }.map { String($0.dropLast(4)) })
}

/// Hollandaca örnek kitaplığın (Plaatje) lemmaları: İngilizce örnekte hiçbiri kalmamalı.
private let hollandacaLemmalar: Set<String> = [
    "huis", "regenjas", "fiets", "fietsen", "ziekenhuis", "opbellen", "oplossen", "krijt", "kat", "bord",
    "leraar", "ontbijt", "ontdekken", "vergelijking", "brood", "raam", "tafel", "boek", "brug", "potlood",
    "ziek", "durven", "een", "het", "de",
]

/// Örnek verideki bütün sayfa çözümleri (metinler, kolay sayfa, hikâye altyazısı) başlıklarıyla.
private func butunCozumler() throws -> [(String, SayfaCozumu)] {
    var c: [(String, SayfaCozumu)] = []
    for m in OrnekVeri.metinler {
        for s in m.sayfalar.indices { c.append(("\(m.baslik) s\(s)", try OrnekVeri.cozum(m, sayfa: s))) }
    }
    c.append(("kolay", try OrnekVeri.cozum(OrnekVeri.kolaySayfasi, sozluk: OrnekVeri.genelSozluk)))
    c.append(("hikâye", try OrnekVeri.hikayeCozumu()))
    return c
}

@Suite struct OrnekVeriTests {
    // MARK: Çözüm kurma

    @Test func sozluktenCozumKurulur() throws {
        let c = try OrnekVeri.cozum("The cat and the Cat.", sozluk: OrnekVeri.sozluk("the:islev cat:isim:c and:islev"))
        #expect(c == SayfaCozumu(sozcukler: [
            SozcukCozumu(i: 0, lemma: "the", tur: .islev, sayilabilirlik: nil, anlamNo: 1, bagli: nil),
            SozcukCozumu(i: 1, lemma: "cat", tur: .isim, sayilabilirlik: .c, anlamNo: 1, bagli: nil),
            SozcukCozumu(i: 2, lemma: "and", tur: .islev, sayilabilirlik: nil, anlamNo: 1, bagli: nil),
            SozcukCozumu(i: 3, lemma: "the", tur: .islev, sayilabilirlik: nil, anlamNo: 1, bagli: nil),
            SozcukCozumu(i: 4, lemma: "cat", tur: .isim, sayilabilirlik: .c, anlamNo: 1, bagli: nil),
        ]))
    }

    @Test func yuzeyBicimiLemmayaGider() throws {
        let c = try OrnekVeri.cozum("He cycles.", sozluk: OrnekVeri.sozluk("he:islev cycles>cycle:fiil"))
        #expect(c.sozcukler.map(\.lemma) == ["he", "cycle"])
        #expect(c.sozcukler[1].duzensiz == false)
    }

    /// Üçüncü alan: isimde sayılabilirlik, fiilde "d" düzensiz; lemmadaki "_" boşluktur (can't → can not).
    @Test func sozlukDuzensizVeBosluk() throws {
        let s = OrnekVeri.sozluk("she:islev rode>ride:fiil:d some:islev tea:isim:cu can’t>can_not:islev")
        let c = try OrnekVeri.cozum("She rode. Some tea? Can’t.", sozluk: s)
        #expect(c.sozcukler[1].lemma == "ride" && c.sozcukler[1].duzensiz && c.sozcukler[1].sayilabilirlik == nil)
        #expect(c.sozcukler[3].sayilabilirlik == .cu && !c.sozcukler[3].duzensiz)
        #expect(c.sozcukler[4].lemma == "can not" && c.sozcukler[4].tur == .islev)
    }

    @Test func sozlukteOlmayanSozcukHatadir() {
        #expect(throws: OrnekVeri.Hata.cozumsuz("dog")) {
            try OrnekVeri.cozum("The dog.", sozluk: OrnekVeri.sozluk("the:islev"))
        }
    }

    /// Phrasal verb: n'inci geçişteki fiil, ondan sonraki ilk parçacığa bağlanır; ikisi de phrasal lemmayı
    /// (ve düzensizliği) alır. Bitişik kullanımda da ("stands up") aynı.
    @Test func ayrilabilenFiilBaglanir() throws {
        let s = OrnekVeri.sozluk("i:islev stand>stand:fiil:d up:islev on:islev the:islev step:isim:c and:islev")
        let c = try OrnekVeri.cozum("I stand up on the step and I stand up.", sozluk: s,
                                    ayrik: [OrnekVeri.Ayrik(fiil: "stand", kacinci: 2, parcacik: "up", lemma: "stand up",
                                                            duzensiz: true)])
        #expect(c.sozcukler[1].lemma == "stand" && c.sozcukler[1].bagli == nil)
        #expect(c.sozcukler[2].lemma == "up" && c.sozcukler[2].tur == .islev)
        #expect(c.sozcukler[8].lemma == "stand up" && c.sozcukler[8].bagli == 9 && c.sozcukler[8].tur == .fiil)
        #expect(c.sozcukler[9].lemma == "stand up" && c.sozcukler[9].bagli == nil)
        #expect(c.sozcukler[8].duzensiz && c.sozcukler[9].duzensiz)
        let ayrik = try OrnekVeri.cozum("I pick the step up.", sozluk: OrnekVeri.sozluk("i:islev pick:fiil the:islev step:isim:c up:islev"),
                                        ayrik: [OrnekVeri.Ayrik(fiil: "pick", parcacik: "up", lemma: "pick up")])
        #expect(ayrik.sozcukler[1].bagli == 4 && ayrik.sozcukler[4].lemma == "pick up" && !ayrik.sozcukler[1].duzensiz)
    }

    @Test func bulunamayanAyrikFiilHatadir() {
        #expect(throws: OrnekVeri.Hata.ayrikYok("picks")) {
            try OrnekVeri.cozum("I stand up.", sozluk: OrnekVeri.sozluk("i:islev stand:fiil:d up:islev"),
                                ayrik: [OrnekVeri.Ayrik(fiil: "picks", parcacik: "up", lemma: "pick up")])
        }
    }

    // MARK: Tanımlar

    /// Her örnek sayfadaki her sözcük çözülür ve çözüm, gerçek çözümleyicinin denetiminden geçer.
    @Test func butunSayfalarCozulurVeGecerlidir() throws {
        for m in OrnekVeri.metinler {
            for (s, sayfa) in m.sayfalar.enumerated() {
                let c = try OrnekVeri.cozum(m, sayfa: s)
                let sayi = belirtecle(sayfa).filter(\.kelimeMi).count
                let json = Cozumleme.yanitMetni(c.sozcukler)
                #expect(throws: Never.self, "\(m.baslik) s\(s)") {
                    _ = try Cozumleme.ayristir(json, kelimeSayisi: sayi)
                }
            }
        }
    }

    @Test func ilkMetinEkranVerisiyleAynidir() throws {
        let ilk = try #require(OrnekVeri.metinler.first)
        #expect(ilk.baslik == "A Rainy Monday")
        #expect(ilk.sayfalar.count == 2)
        #expect(try OrnekVeri.cozum(ilk, sayfa: 0) == rainyMonday0)
        #expect(try OrnekVeri.cozum(ilk, sayfa: 1) == rainyMonday1)
    }

    /// Altı İngilizce metnin hiçbir lemması Hollandaca örnekten değil; taramada bilinmeyen (eşiğin üstündeki ya da
    /// listede olmayan) her içerik sözcüğü okumada resimli görünür, bu yüzden kartı ve çizimi vardır. Eşiğin
    /// altındaki sık sözcükler örnek taramada bilinen sayılır (resimsiz, kartsız olabilir).
    @Test func orneklerIngilizce() throws {
        let siklik = try SiklikListesi.yukle(siklikYolu)
        let kartlar = Dictionary(uniqueKeysWithValues: OrnekVeri.kelimeler.map { ($0.lemma, $0) })
        let svgler = svgAdlari()
        var resimliler = Set<String>()
        for m in OrnekVeri.metinler.prefix(6) {
            for s in m.sayfalar.indices {
                for z in try OrnekVeri.cozum(m, sayfa: s).sozcukler {
                    #expect(!hollandacaLemmalar.contains(z.lemma), "\(m.baslik): \(z.lemma)")
                    guard z.tur.cizilir, (siklik.sira(z.lemma) ?? Int.max) > OrnekVeri.taramaEsigi else { continue }
                    let k = try #require(kartlar[z.lemma], "\(m.baslik): \(z.lemma) kartsız")
                    #expect(svgler.contains(k.svg), "\(z.lemma) → \(k.svg)")
                    resimliler.insert(z.lemma)
                }
            }
        }
        #expect(resimliler.count >= 20)
        #expect(OrnekVeri.kelimeler.allSatisfy { !hollandacaLemmalar.contains($0.lemma) })
        #expect(try butunCozumler().allSatisfy { $0.1.sozcukler.allSatisfy { !hollandacaLemmalar.contains($0.lemma) } })
        #expect(!svgler.contains("ziekenhuis") && !svgler.contains("regenjas") && !svgler.contains("huis"))
    }

    /// Kartlar kasabanın ve kartın bütün İngilizce türlerini gösterir (§5.3–5.5).
    @Test func ornekTurCesitliligi() {
        let k = OrnekVeri.kelimeler
        func anahtar(_ o: OrnekVeri.OrnekKelime) -> KelimeAnahtari { KelimeAnahtari(lemma: o.lemma, anlamNo: 1) }
        #expect(k.contains { $0.tur == .isim && $0.kart.sayilabilirlik == .c })
        #expect(k.contains { $0.tur == .isim && $0.kart.sayilabilirlik == .u })
        #expect(k.contains { $0.tur == .isim && $0.kart.sayilabilirlik == .cu })
        #expect(k.contains { $0.tur == .isim && $0.kart.duzensiz && $0.kart.cogul == "children" })
        #expect(k.contains { $0.tur == .fiil && !$0.kart.duzensiz && !anahtar($0).phrasalMi })
        #expect(k.contains { $0.tur == .fiil && $0.kart.duzensiz && !anahtar($0).phrasalMi })
        #expect(k.contains { anahtar($0).phrasalMi && $0.kart.phrasal?.ayrilabilir == true && $0.kart.duzensiz })
        #expect(Set(k.compactMap { anahtar($0).parcacik }).isSuperset(of: ["up", "out", "off"]))
        #expect(k.contains { $0.tur == .sifat } && k.contains { $0.tur == .zarf })
        #expect(k.contains { $0.kart.yanlisDost != nil })
        #expect(k.contains { $0.kart.okunus2 != nil })
        #expect(k.contains { !$0.kart.parcalar.isEmpty })
    }

    /// Kart alanları §5.3'ün sınırlarında ve türle tutarlı.
    @Test func kartAlanlariTurleTutarli() {
        for o in OrnekVeri.kelimeler {
            let k = o.kart, a = KelimeAnahtari(lemma: o.lemma, anlamNo: 1)
            #expect(!k.anlam.isEmpty && k.anlam.count <= 40, "\(o.lemma) anlam")
            #expect(!k.aha.isEmpty && k.aha.count <= 40, "\(o.lemma) aha \(k.aha.count)")
            #expect((k.yanlisDost?.count ?? 0) <= 40, "\(o.lemma) yanlış dost")
            for ipa in [k.okunus] + (k.okunus2.map { [$0] } ?? []) {
                #expect(ipa.hasPrefix("/") && ipa.hasSuffix("/") && ipa.count > 2, "\(o.lemma) \(ipa)")
            }
            #expect(k.okunus2 != k.okunus, "\(o.lemma) okunus2 aynı")
            #expect((k.sayilabilirlik != nil) == (o.tur == .isim), "\(o.lemma)")
            #expect((k.cogul != nil) == (k.sayilabilirlik == .c), "\(o.lemma) çoğul")
            #expect((k.fiilBicimleri.count == 2) == (o.tur == .fiil) && (o.tur == .fiil || k.fiilBicimleri.isEmpty),
                    "\(o.lemma) biçimler")
            #expect(!k.duzensiz || o.tur == .fiil || k.cogul != nil, "\(o.lemma) düzensiz")
            #expect((k.phrasal != nil) == a.phrasalMi, "\(o.lemma) phrasal")
            if let p = k.phrasal { #expect(!p.kaliplar.isEmpty && p.kaliplar.count <= 2, "\(o.lemma)") }
            if !k.parcalar.isEmpty {
                #expect(k.parcalar.map(\.metin).joined() == o.lemma, "\(o.lemma) parçalar")
            }
            #expect(k.aile.count <= 4, "\(o.lemma) aile")
            #expect(k.ornek.map { !$0.en.isEmpty && !$0.tr.isEmpty } == true, "\(o.lemma) örnek")
            #expect(o.svg == o.lemma.replacingOccurrences(of: " ", with: "-"), "\(o.lemma) svg")
        }
    }

    /// Çözümdeki düzensizlik kartınkiyle aynı (kasabada mor yelken ve kartın ≠ işareti aynı kelimede).
    @Test func cozumDuzensizligiKartla() throws {
        let kartlar = Dictionary(uniqueKeysWithValues: OrnekVeri.kelimeler.map { ($0.lemma, $0.kart) })
        for (ad, c) in try butunCozumler() {
            for z in c.sozcukler where z.tur == .fiil {
                if let k = kartlar[z.lemma] { #expect(z.duzensiz == k.duzensiz, "\(ad): \(z.lemma)") }
            }
            #expect(c.sozcukler.allSatisfy { !$0.duzensiz || $0.tur == .fiil }, "\(ad)")
        }
    }

    @Test func tuvaldekiAltiMetinVeResimsizBirMetinVeBirKitap() {
        let basliklar = OrnekVeri.metinler.map(\.baslik)
        #expect(Array(basliklar.prefix(6)) == [
            "A Rainy Monday", "Unit 3 · Simple Equations", "Team meeting moved to Thursday",
            "New bridge makes the way to school safer", "At the doctor’s", "Chapter 1 · The Lighthouse",
        ])
        #expect(basliklar.count == 8)
        // Kitap Kitaplık'ta en sonda (en eski); `oku` çekimlerinin açtığı ilk metin değişmez.
        #expect(basliklar.last == "Ayşe’s Week")
        #expect(OrnekVeri.metinler.map(\.once) == OrnekVeri.metinler.map(\.once).sorted())
        // Her metnin ilk satırı başlığıdır (metinOlustur'un kurduğu gibi); kitabın başlığı OPF'den gelir.
        for m in OrnekVeri.metinler where m.kaynak != .epub {
            #expect(m.sayfalar[0].hasPrefix(m.baslik + "\n\n"), "\(m.baslik)")
        }
    }

    /// Örnek kitap (Plan 4): üç bölümlü e-kitap; her sayfası sözlükle çözülür, bölümleri `Metin`'e yazılır.
    @Test func ornekKitapBolumlu() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: Date(timeIntervalSince1970: 1_765_000_000))
        let kitaplar = await depo.metinler().filter { $0.kaynak == .epub }
        #expect(kitaplar.count == 1)
        let kitap = try #require(kitaplar.first)
        #expect(kitap.id == OrnekVeri.kitapKimligi)
        #expect(kitap.baslik == "Ayşe’s Week")
        #expect(kitap.bolumler?.map(\.baslik) == ["Monday", "At Home", "The Weekend"])
        #expect(kitap.bolumler?.map(\.ilkSayfa) == [0, 1, 2])
        #expect(kitap.sayfalar.count == 3)
        let natte = try #require(OrnekVeri.metinler.first { $0.baslik == "A Rainy Monday" })
        let weer = try #require(OrnekVeri.metinler.first { $0.baslik == "Weather for the weekend" })
        #expect(kitap.sayfalar == natte.sayfalar + weer.sayfalar)
        for s in kitap.sayfalar.indices {
            #expect(await depo.cozum(metin: kitap.id, sayfa: s) != nil, "s\(s)")
        }
        // Bölüm satırı ve çözülecek aralık örnek kitapla da çalışır.
        #expect(bolumKonumu(kitap, sayfa: 1) == "Bölüm 2 / 3 · At Home")
        #expect(cozulecekSayfalar(kitap, acikSayfa: 2) == 2..<3)
        // Bölümsüz örnek metinler bölümsüz kalır.
        #expect(await depo.metinler().filter { $0.kaynak != .epub }.allSatisfy { $0.bolumler == nil })
    }

    @Test func kartlarParcalariVeResimleriTutarli() {
        let svgler = svgAdlari()
        for k in OrnekVeri.kelimeler {
            #expect(svgler.contains(k.svg), "\(k.lemma) → \(k.svg)")
            #expect(k.kart.anlam.isEmpty == false && k.kart.aha.isEmpty == false, "\(k.lemma)")
            #expect((k.kart.sayilabilirlik != nil) == (k.tur == .isim), "\(k.lemma)")
            for p in k.kart.parcalar {
                #expect(OrnekVeri.parcaSimgeleri[p.anahtar].map(svgler.contains) == true, "\(k.lemma)/\(p.anahtar)")
            }
        }
        #expect(OrnekVeri.kelimeler.count >= 40)
        // Klasörde kullanılmayan çizim yok (Hollandaca dosyalar silindi).
        let kullanilan = Set(OrnekVeri.kelimeler.map(\.svg) + Array(OrnekVeri.parcaSimgeleri.values)
            + (1...HikayeKurali.kareSayisi).map { "panel\($0)" })
        #expect(svgler == kullanilan)
        #expect(Set(OrnekVeri.kelimeler.map(\.lemma)).count == OrnekVeri.kelimeler.count)
    }

    // MARK: Kurulum

    @Test func depoyaKurulur() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)

        let metinler = await depo.metinler()
        #expect(metinler.map(\.baslik) == OrnekVeri.metinler.map(\.baslik))
        #expect(metinler.allSatisfy { $0.eklenme <= simdi })
        for m in metinler {
            for s in m.sayfalar.indices {
                let veri = try #require(await depo.cozum(metin: m.id, sayfa: s), "\(m.baslik) s\(s)")
                #expect(try JSONDecoder().decode(SayfaCozumu.self, from: veri) == OrnekVeri.cozum(
                    try #require(OrnekVeri.metinler.first { $0.baslik == m.baslik }), sayfa: s))
            }
        }

        let kelimeler = await depo.kelimeler()
        #expect(kelimeler.count == OrnekVeri.kelimeler.count)
        for k in kelimeler.values {
            let cizim = try #require(k.guncelCizim, "\(k.id)")
            #expect(await depo.svgOku(cizim.dosya) != nil, "\(cizim.dosya)")
            for p in k.kart?.parcalar ?? [] {
                #expect(await depo.svgOku(parcaSimgesiYolu(p.anahtar)) != nil, "\(p.anahtar)")
            }
        }
        // Ekran görüntüsü hedeflerinin kelimeleri.
        let bisiklet = try #require(kelimeler[KelimeAnahtari(lemma: "bicycle", anlamNo: 1)]?.kart)
        #expect(bisiklet.parcalar.map(\.anahtar) == ["bi", "cycle"] && bisiklet.sayilabilirlik == .c)
        let tebesir = try #require(kelimeler[KelimeAnahtari(lemma: "chalk", anlamNo: 1)]?.kart)
        #expect(tebesir.parcalar.isEmpty && tebesir.sayilabilirlik == .u)
        let ara = try #require(kelimeler[KelimeAnahtari(lemma: "ring up", anlamNo: 1)])
        #expect(ara.tur == .fiil && ara.kart?.duzensiz == true && ara.kart?.fiilBicimleri == ["rang up", "rung up"])
        #expect(ara.kart?.phrasal?.ayrilabilir == true)
        // İskeletin dayandığı veri biçimi (`kurulusPaneliBeklenir`): hiçbir phrasal örnek kart parça taşımaz.
        for (a, k) in kelimeler where a.phrasalMi {
            #expect(k.kart?.parcalar.isEmpty == true, "\(a.lemma)")
        }
        #expect(kelimeler[KelimeAnahtari(lemma: "cycle", anlamNo: 1)]?.tur == .fiil)
        for l in ["bicycle", "raincoat", "chalk"] {
            #expect(kelimeler[KelimeAnahtari(lemma: l, anlamNo: 1)]?.guncelCizim != nil)
        }
    }

    // MARK: Öğrenme örneği (Görev 10)

    @Test func ogrenmeOrnegi() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        let takvim = Calendar.current
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)
        try await OrnekVeri.ogrenmeKur(depo: depo, simdi: simdi, takvim: takvim)

        let kelimeler = await depo.kelimeler()
        // Örnek kelimeler çözümlü sayfalardan gelir: türleri belli (K14).
        #expect(kelimeler.values.allSatisfy { $0.turBelli == true })

        let defter = OgrenmeDefteri(depo: depo, saat: { simdi }, takvim: takvim)
        try await defter.yukle(kelimeler: kelimeler)
        let anlik = await defter.anlik()
        func a(_ l: String) -> KelimeAnahtari { KelimeAnahtari(lemma: l, anlamNo: 1) }
        let beklenen: [String: OgrenmeDurumu] = [
            "bicycle": .tanidik, "raincoat": .tanidik, "teacher": .tanidik,
            "chalk": .oturdu, "bridge": .oturdu,
            "house": .bilinen, "book": .bilinen,
            "window": .yeni, "table": .yeni, "pencil": .yeni, "cat": .yeni, "bread": .yeni, "board": .yeni,
            "lighthouse": .yeni, "ring up": .yeni, "mistake": .yeni,
        ]
        // Kurulumun listeleri brief'teki kümelerle aynı.
        #expect(OrnekVeri.tanidiklar.allSatisfy { beklenen[$0] == .tanidik })
        #expect(OrnekVeri.oturanlar.allSatisfy { beklenen[$0] == .oturdu })
        #expect(OrnekVeri.bilinenler.allSatisfy { beklenen[$0] == .bilinen })
        for (l, d) in beklenen { #expect(anlik.kayitlar[a(l)]?.durum == d, "\(l)") }
        // Her örnek kelimenin kaydı var.
        for k in OrnekVeri.kelimeler { #expect(anlik.kayitlar[a(k.lemma)]?.fsrs != nil, "\(k.lemma)") }

        let sonuk: Set<KelimeAnahtari> = Set(["window", "table", "pencil", "cat", "bread", "board"].map(a))
        #expect(Set(OrnekVeri.sonukler.map(a)) == sonuk)
        let koy = kasabaKelimeleri(kelimeler, sonukler: [])
        let lambalar = try await defter.aksamLambalari(koydekiler: Set(koy.map(\.anahtar)))
        #expect(Set(lambalar) == sonuk)
        #expect(Set(anlik.sonukler) == sonuk)
        // Köyde sırası gelmiş evler tam olarak bu akşamın sönükleri (seçim yeniden kurulsa da aynı).
        let siradakiler = Set(anlik.kayitlar.values.filter { k in
            k.fsrs.map { Zamanlayici.siradaMi($0, simdi: simdi, takvim: takvim) } ?? false
        }.map(\.anahtar))
        #expect(siradakiler == sonuk)

        #expect(anlik.tarama?.tahmin == 3200)
        #expect(anlik.tarama?.esik == 2000)
        #expect(anlik.tarama?.atlandi == false)
    }

    // MARK: Okuma araçları örneği (Plan 3)

    /// Örnek ders kitabı sayfasının elle yazılmış kolay sürümü: önbellekte geçerli (asıl özeti ve istem
    /// sürümü tutar), başlık paragrafı aynen, çözümü metnin sözcükleriyle birebir; kolay yüzdesi var ve
    /// asıldan yüksek; metin kolay sürümde açılır.
    @Test func kolayOrnegi() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        let takvim = Calendar.current
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)
        try await OrnekVeri.ogrenmeKur(depo: depo, simdi: simdi, takvim: takvim)
        try await OrnekVeri.okumaAraclariKur(depo: depo)

        let metin = try #require(await depo.metinler().first { $0.id == OrnekVeri.kolayMetinKimligi })
        #expect(metin.baslik == "Unit 3 · Simple Equations")
        #expect(metin.kolayGorunum == true)
        // Öbür metinler asıl sürümde kalır.
        #expect(await depo.metinler().filter { $0.kolayGorunum == true }.map(\.id) == [OrnekVeri.kolayMetinKimligi])

        let servis = KolayServisi(depo: depo, gonderici: { nil },
                                  kelimeServisi: KelimeServisi(depo: depo, gonderici: { nil },
                                                               kuyruk: CizimKuyrugu(depo: depo, gonderici: { nil })))
        let kolay = try #require(await servis.onbellekte(metin: metin, sayfa: 0))
        #expect(kolay.metin.hasPrefix("Unit 3 · Simple Equations\n\n"))
        #expect(kolay.metin != metin.sayfalar[0])
        #expect(kolay.ayni == false)
        #expect(kolay.cozum.sozcukler.count == belirtecle(kolay.metin).filter(\.kelimeMi).count)
        // Paragraf düzeni asılınki gibi (K4).
        #expect(kolay.metin.components(separatedBy: "\n\n").count == metin.sayfalar[0].components(separatedBy: "\n\n").count)
        // Çözüm gerçek çözümleyicinin denetiminden de geçer.
        #expect(throws: Never.self) {
            _ = try Cozumleme.ayristir(Cozumleme.yanitMetni(kolay.cozum.sozcukler),
                                       kelimeSayisi: belirtecle(kolay.metin).filter(\.kelimeMi).count)
        }

        let siklik = try SiklikListesi.yukle(siklikYolu)
        let defter = OgrenmeDefteri(depo: depo, saat: { simdi }, takvim: takvim)
        try await defter.yukle(kelimeler: await depo.kelimeler())
        let anlik = await defter.anlik()
        let onbellek = AnlayisOnbellegi(depo: depo)
        let metinler = await depo.metinler()
        let kolaylar = await onbellek.kolayHesapla(metinler, anlik: anlik, siklik: siklik)
        let asillar = await onbellek.hesapla(metinler, anlik: anlik, siklik: siklik)
        #expect(Array(kolaylar.keys) == [OrnekVeri.kolayMetinKimligi])
        let kolayYuzde = try #require(kolaylar[OrnekVeri.kolayMetinKimligi]?.anlayis.yuzde)
        let asilYuzde = try #require(asillar[OrnekVeri.kolayMetinKimligi]?.anlayis.yuzde)
        #expect(kolayYuzde > asilYuzde)
    }

    /// Örnek kitaplıkta "Cümleyi çevir" ağsız çalışsın: ilk metnin "raincoat" cümlesinin çevirisi önbellekte.
    @Test func ceviriOrnegi() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let depo = try Depo(kok: kok)
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)
        try await OrnekVeri.ogrenmeKur(depo: depo, simdi: simdi, takvim: Calendar.current)
        try await OrnekVeri.okumaAraclariKur(depo: depo)

        let defter = CeviriDefteri(depo: depo, gonderici: { nil })
        #expect(await defter.onbellekte("It is raining hard, but her yellow raincoat keeps her dry.")
                == "Yağmur şiddetli yağıyor ama sarı yağmurluğu onu kuru tutuyor.")
        // Cümle örnek metnin kendisinden: sağ tıkla seçilen cümle bu anahtara düşer.
        let b = belirtecle(OrnekVeri.metinler[0].sayfalar[0])
        let regenjas = try #require(b.firstIndex { $0.metin == "raincoat" })
        #expect(cumle(iceren: regenjas, belirtecler: b) == OrnekVeri.ceviriOrnegiCumle)
        #expect(paragrafCumlesi(iceren: regenjas, belirtecler: b)?.metin == OrnekVeri.ceviriOrnegiCumle)
        #expect(await defter.onbellekte(OrnekVeri.ceviriOrnegiCumle) == OrnekVeri.ceviriOrnegi)
    }

    // MARK: Kalabalık kasaba (yalnız ekran görüntüsü)

    /// Örnek kasabanın üstüne 320 kelime, kasabanın bütün türleri sırayla: sayılabilir, sayılamaz ve iki türlü
    /// isim, düzenli fiil, düzensiz fiil (mor yelken), phrasal verb (up/out/off iskeleleri), sıfat, zarf.
    /// Tek sözcüklüler listenin 3001. sırasından; düzensiz fiiller ve phrasal verb'ler gerçek listelerden.
    /// Çizimler örnek çizimlerden. İki kurulum aynı lemmaları verir.
    @Test func kalabalikKasaba() async throws {
        let siklik = try SiklikListesi.yukle(siklikYolu)
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)

        func kur() async throws -> (ornek: [KasabaKelimesi], koy: [KasabaKelimesi], depo: Depo, kok: URL) {
            let kok = geciciKok()
            let depo = try Depo(kok: kok)
            try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)
            let ornek = kasabaKelimeleri(await depo.kelimeler(), sonukler: [])
            try await OrnekVeri.kalabalikKur(depo: depo, siklik: siklik, sayi: 320, simdi: simdi)
            return (ornek, kasabaKelimeleri(await depo.kelimeler(), sonukler: []), depo, kok)
        }
        let bir = try await kur(); defer { try? FileManager.default.removeItem(at: bir.kok) }
        let iki = try await kur(); defer { try? FileManager.default.removeItem(at: iki.kok) }

        #expect(bir.koy.count == bir.ornek.count + 320)
        #expect(Set(bir.koy.map(\.lemma)) == Set(iki.koy.map(\.lemma)))
        let ornekler = Set(bir.ornek.map(\.anahtar))
        let yeniKasaba = bir.koy.filter { !ornekler.contains($0.anahtar) }
        for yer in [KasabaYeri.sayilabilirSira, .sayilamazSira, .koseBasi, .pazar] {
            #expect(yeniKasaba.count(where: { $0.yer == yer }) >= 40, "\(yer)")
        }
        #expect(yeniKasaba.count(where: { $0.yer == .liman }) >= 120)
        #expect(yeniKasaba.count(where: { $0.duzensiz }) >= 40)
        #expect(yeniKasaba.count(where: { $0.parcacik != nil }) >= 40)
        #expect(Set(yeniKasaba.compactMap(\.parcacik)) == ["up", "out", "off"])
        #expect(yeniKasaba.count(where: { $0.yer == .liman && !$0.duzensiz && $0.parcacik == nil }) >= 40)

        // Kalabalık kelimeler: kartlı ("örnek"), türü belli, çizimi diskte; tek sözcüklüler listenin 3001.
        // sırasından sonra, düzensizler ve phrasal'lar kendi listelerinden.
        let kelimeler = await bir.depo.kelimeler()
        let yeniler = kelimeler.values.filter { !ornekler.contains($0.id) }
        #expect(yeniler.count == 320)
        for k in yeniler {
            if k.id.phrasalMi {
                #expect(OrnekVeri.kalabalikPhrasallar.contains(k.id.lemma) && k.tur == .fiil, "\(k.id)")
            } else if k.kart?.duzensiz == true {
                #expect(OrnekVeri.kalabalikDuzensizler.contains(k.id.lemma) && k.tur == .fiil, "\(k.id)")
            } else {
                #expect((siklik.sira(k.id.lemma) ?? 0) >= 3001, "\(k.id)")
            }
            #expect(k.kart?.anlam == "örnek" && k.turBelli == true, "\(k.id)")
            let cizim = try #require(k.guncelCizim, "\(k.id)")
            #expect(await bir.depo.svgOku(cizim.dosya) != nil, "\(cizim.dosya)")
        }
        // Gerçek listeler örnek kelimelerden ayrık; sınır en kısa listeye göre (her tür sırada bir kez).
        #expect(Set(OrnekVeri.kalabalikDuzensizler + OrnekVeri.kalabalikPhrasallar)
            .isDisjoint(with: OrnekVeri.kelimeler.map(\.lemma)))
        #expect(OrnekVeri.kalabalikEnCok == 8 * 48 && OrnekVeri.kalabalikEnCok >= 320)
        // Dakika arayla, hepsi örnek kelimelerden eski: örnek köy önde kalır.
        let tarihler = Set(yeniler.map(\.eklenme))
        #expect(tarihler.count == 320)
        #expect(yeniler.allSatisfy { $0.eklenme < simdi })
    }

    // MARK: Örnek hikâye (Plan 4)

    /// `kur` + `ogrenmeKur` + `hikayeKur` yapılmış bir depo.
    private func hikayeliDepo(_ kok: URL, simdi: Date, takvim: Calendar) async throws -> Depo {
        let depo = try Depo(kok: kok)
        try await OrnekVeri.kur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi)
        try await OrnekVeri.ogrenmeKur(depo: depo, simdi: simdi, takvim: takvim)
        try await OrnekVeri.hikayeKur(depo: depo, svgKlasoru: svgKlasoru, simdi: simdi, takvim: takvim)
        return depo
    }

    @Test func ornekHikayeKurulur() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        let takvim = Calendar.current
        let depo = try await hikayeliDepo(kok, simdi: simdi, takvim: takvim)

        let defter = HikayeDefteri(depo: depo, saat: { simdi }, takvim: takvim)
        #expect(await defter.yukle() == true)
        let h = try #require(await defter.dosya().gecerli)
        #expect(h.kareler.count == 4)
        #expect(await defter.hazirKareler().count == 4)
        #expect(h.altyaziCozumu != nil)
        // Tuvaldeki hikâye; gün ve oluşturma kurulumdan.
        #expect(h.id == OrnekVeri.ornekHikaye.id && h.baslik == "Ayşe Finds the Mistake")
        #expect(h.altyaziCozumu == (try OrnekVeri.hikayeCozumu()))
        // Altyazılar A2–B1, en çok 18 sözcük (§5.9).
        #expect(h.kareler.allSatisfy { belirtecle($0.en).filter(\.kelimeMi).count <= 18 })
        #expect(h.kareler == OrnekVeri.ornekHikaye.kareler && h.okundu == nil && h.pencere == 7)
        #expect(h.gun == Zamanlayici.gun(simdi, takvim: takvim) && h.olusturma == simdi)
        // Hikâyenin kelimelerinin hepsi örnek kelimelerden (çizimli, kartlı).
        let lemmalar = Set(OrnekVeri.kelimeler.map(\.lemma))
        #expect(h.kelimeler.allSatisfy { lemmalar.contains($0.lemma) && $0.anlamNo == 1 })
    }

    @Test func ornekAltyaziResimleri() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        let takvim = Calendar.current
        let depo = try await hikayeliDepo(kok, simdi: simdi, takvim: takvim)
        let kelimeler = await depo.kelimeler()
        let ogrenme = OgrenmeDefteri(depo: depo, saat: { simdi }, takvim: takvim)
        try await ogrenme.yukle(kelimeler: kelimeler)
        let anlik = await ogrenme.anlik()
        let defter = HikayeDefteri(depo: depo, saat: { simdi }, takvim: takvim)
        _ = await defter.yukle()
        let h = try #require(await defter.dosya().gecerli)

        let gruplar = altyaziParcalari(h, kelimeler: kelimeler,
                                       destek: { hikayeDestegi(anlik.durum($0.id, siklik: nil)) })
        let resimliler = gruplar.joined().filter { $0.resim != nil }
        #expect(Set(resimliler.compactMap { $0.anahtar?.lemma }) == Set(h.kelimeler.map(\.lemma)))
        #expect(Set(h.kelimeler.map(\.lemma)) == [
            "ride", "bicycle", "raincoat", "board", "teacher", "pick up", "chalk", "cat", "mistake", "ring up",
        ])
        #expect(resimliler.allSatisfy { $0.resimBoyutu == ResimDestegi.hikaye.boyut })
        // "rings … up": parçacık 4. karede, ayrık ve resimsiz; 3. karede "picks … up" da öyle.
        let up = try #require(gruplar[3].last { $0.kelimeMi && $0.metin == "up" })
        #expect(up.ayrikParcacik == true && up.resim == nil && up.anahtar?.lemma == "ring up")
        let up3 = try #require(gruplar[2].last { $0.kelimeMi && $0.metin == "up" })
        #expect(up3.ayrikParcacik == true && up3.resim == nil && up3.anahtar?.lemma == "pick up")
    }

    @Test func ornekHikayeBekliyor() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let simdi = Date(timeIntervalSince1970: 1_765_000_000)
        let depo = try await hikayeliDepo(kok, simdi: simdi, takvim: .current)
        let defter = HikayeDefteri(depo: depo, saat: { simdi })
        _ = await defter.yukle()
        #expect(hikayeBekliyor(dosya: await defter.dosya(), hazirKareler: [1, 2, 3, 4]) == true)
        #expect(Set(await defter.hazirKareler().keys) == [1, 2, 3, 4])
    }

    /// Paketle gelen dört örnek kare kuyruğun kare yolundan geçer (temizleyici + yatay oran) ve yalnız
    /// sabit tarzın paletini kullanır.
    @Test func ornekKareleriTarzda() throws {
        let palet: Set<String> = ["#F4EFE6", "#FFD166", "#EF8354", "#4F9D69", "#5DA9E9", "#C7B8EA", "#FFFFFF", "#23302A"]
        for no in 1...HikayeKurali.kareSayisi {
            let svg = try String(contentsOf: svgKlasoru.appendingPathComponent("panel\(no).svg"), encoding: .utf8)
            let c = try CizimIstemi.kareAyristir(svg)
            #expect(CizimIstemi.viewBoxOrani(c.svg) == 512.0 / 384.0, "panel\(no)")
            // Her fill/stroke değeri paletten ya da "none" (3 haneli onaltılık ve adlı renk de yakalanır).
            let renkler = svg.matches(of: /(?:fill|stroke)="([^"]*)"/).map { String($0.output.1).uppercased() }
            #expect(!renkler.isEmpty && Set(renkler).isSubset(of: palet.union(["NONE"])), "panel\(no)")
            #expect(!svg.contains("<text") && !svg.contains("Gradient"), "panel\(no)")
        }
    }

    /// Bütün örnek çizimler (kelime, parça simgesi, kare) uygulamanın SVG temizleyicisinden geçer, kelime ve
    /// parçalar kare (512×512), hikâye kareleri yatay; renkler yalnız sabit tarzın paletinden, yazı ve gradyan yok.
    @Test func ornekCizimlerTemizVeTarzda() throws {
        let palet: Set<String> = ["#F4EFE6", "#FFD166", "#EF8354", "#4F9D69", "#5DA9E9", "#C7B8EA", "#FFFFFF", "#23302A"]
        let adlar = svgAdlari()
        #expect(adlar.count >= 50)
        for ad in adlar {
            let svg = try String(contentsOf: svgKlasoru.appendingPathComponent("\(ad).svg"), encoding: .utf8)
            let temiz = try svgTemizle(svg)
            let oran = CizimIstemi.viewBoxOrani(temiz)
            #expect(oran == (ad.hasPrefix("panel") ? 512.0 / 384.0 : 1.0), "\(ad)")
            let renkler = svg.matches(of: /(?:fill|stroke)="([^"]*)"/).map { String($0.output.1).uppercased() }
            #expect(!renkler.isEmpty && Set(renkler).isSubset(of: palet.union(["NONE"])), "\(ad)")
            #expect(!svg.contains("<text") && !svg.contains("Gradient") && !svg.contains("style="), "\(ad)")
        }
    }

    @Test func eksikKareHatadir() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let bos = geciciKok(); try FileManager.default.createDirectory(at: bos, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: bos) }
        let depo = try Depo(kok: kok)
        await #expect(throws: OrnekVeri.Hata.svgYok("panel1")) {
            try await OrnekVeri.hikayeKur(depo: depo, svgKlasoru: bos)
        }
        #expect(try await depo.dosyaOkuAtar(.hikaye) == nil)
    }

    @Test func resimsizMetninKelimeleriCizimsiz() async throws {
        let son = try #require(OrnekVeri.metinler.last { $0.kaynak != .epub })
        #expect(son.baslik == "Weather for the weekend")
        let lemmalar = Set(OrnekVeri.kelimeler.map(\.lemma))
        let c = try OrnekVeri.cozum(son, sayfa: 0)
        #expect(c.sozcukler.allSatisfy { !lemmalar.contains($0.lemma) })
    }

    @Test func eksikSvgHatadir() async throws {
        let kok = geciciKok(); defer { try? FileManager.default.removeItem(at: kok) }
        let bos = geciciKok(); try FileManager.default.createDirectory(at: bos, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: bos) }
        await #expect(throws: OrnekVeri.Hata.self) {
            try await OrnekVeri.kur(depo: try Depo(kok: kok), svgKlasoru: bos)
        }
    }
}
