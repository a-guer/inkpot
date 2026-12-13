import Foundation

/// `--ornek` için örnek kitaplık (§5.10): tuvaldeki altı özgün İngilizce metin ("A Rainy Monday" başta),
/// resimsiz bir metin, üç bölümlü bir e-kitap ("Ayşe’s Week"), sayfa çözümleri, kartlı kelime kayıtları ve
/// `docs/tasarim/ornek-svg/` çizimleri (`scripts/ornek-ciz.py` ile uygulamanın çizim istemiyle bir kez çizildi).
/// Ağ kullanılmaz: çözümler aşağıdaki sözlükten kurulur, çizimler verilen klasörden kopyalanır.
public enum OrnekVeri {
    public enum Hata: Error, Equatable, Sendable {
        /// Sözlükte olmayan sözcük (küçük harfle).
        case cozumsuz(String)
        /// Phrasal verb'ün fiili ya da parçacığı sayfada bulunamadı.
        case ayrikYok(String)
        /// Çizim klasöründe olmayan SVG (uzantısız ad).
        case svgYok(String)
        /// Kurulumun beklediği örnek metin depoda yok (başlığıyla).
        case metinYok(String)
    }

    /// Sözlük girdisi: bir yüzey biçiminin lemması, türü, (isimse) sayılabilirliği ve (fiilse) düzensizliği.
    public struct Giris: Equatable, Sendable {
        public var lemma: String
        public var tur: SozcukTuru
        public var sayilabilirlik: Sayilabilirlik?
        public var duzensiz: Bool = false
        public var bagli: Int?
    }

    /// Phrasal verb: sayfada `fiil` yüzeyinin `kacinci` geçişi, ondan sonraki ilk `parcacik` ile bağlanır;
    /// ikisi de `lemma`yı ve düzensizliği alır ("picks the chalk up" → pick up; bitişik "stands up" da öyle).
    public struct Ayrik: Equatable, Sendable {
        public var fiil: String
        public var kacinci: Int
        public var parcacik: String
        public var lemma: String
        public var duzensiz: Bool

        public init(fiil: String, kacinci: Int = 1, parcacik: String, lemma: String, duzensiz: Bool = false) {
            self.fiil = fiil; self.kacinci = kacinci; self.parcacik = parcacik; self.lemma = lemma
            self.duzensiz = duzensiz
        }
    }

    public struct OrnekMetin: Sendable {
        public let id: UUID
        public let baslik: String
        public let kaynak: MetinKaynagi
        /// Eklenme: kurulum anından bu kadar saniye önce.
        public let once: TimeInterval
        public let sayfalar: [String]
        /// Sayfa başına phrasal verb'ler.
        public let ayrik: [[Ayrik]]
        /// E-kitabın bölümleri (`Metin.bolumler`); bölümsüz metinlerde nil.
        public var bolumler: [MetinBolumu]? = nil
    }

    public struct OrnekKelime: Sendable {
        public let lemma: String
        public let tur: SozcukTuru
        /// `ornek-svg` klasöründeki çizimin uzantısız adı.
        public let svg: String
        public let kart: KartIcerigi
    }

    // MARK: Çözüm

    /// "yüzey>lemma:tür[:ek]" ya da yüzey lemmayla aynıysa "lemma:tür[:ek]"; boşlukla ayrılır. Ek isimde
    /// sayılabilirlik (c, u, cu), fiilde "d" (düzensiz). Lemmadaki "_" boşluktur (can’t → can not).
    public static func sozluk(_ tanim: String) -> [String: Giris] {
        var s: [String: Giris] = [:]
        for g in tanim.split(whereSeparator: \.isWhitespace) {
            let ok = g.split(separator: ">", maxSplits: 1).map(String.init)
            let geri = ok.count == 2 ? ok[1] : ok[0]
            let p = geri.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard p.count >= 2, let tur = SozcukTuru(rawValue: p[1]) else { continue }
            let yuzey = ok.count == 2 ? ok[0] : p[0]
            let ek = p.count > 2 ? p[2] : ""
            s[yuzey] = Giris(lemma: p[0].replacingOccurrences(of: "_", with: " "), tur: tur,
                             sayilabilirlik: tur == .isim ? Sayilabilirlik(rawValue: ek) : nil,
                             duzensiz: tur == .fiil && ek == "d", bagli: nil)
        }
        return s
    }

    /// Sayfayı belirteçlere böler ve her sözcüğü (önce phrasal verb'ler, sonra sözlük) çözer.
    /// `i`, gerçek çözümleyicideki gibi yalnız sözcük belirteçleri arasındaki sıradır.
    public static func cozum(_ sayfa: String, sozluk: [String: Giris], ayrik: [Ayrik] = []) throws -> SayfaCozumu {
        let sozcukler = belirtecle(sayfa).filter(\.kelimeMi).map { $0.metin.lowercased() }
        var ozel: [Int: Giris] = [:]
        for a in ayrik {
            let gecisler = sozcukler.indices.filter { sozcukler[$0] == a.fiil }
            guard gecisler.count >= a.kacinci else { throw Hata.ayrikYok(a.fiil) }
            let f = gecisler[a.kacinci - 1]
            guard let p = sozcukler.indices.first(where: { $0 > f && sozcukler[$0] == a.parcacik }) else {
                throw Hata.ayrikYok(a.fiil)
            }
            ozel[f] = Giris(lemma: a.lemma, tur: .fiil, sayilabilirlik: nil, duzensiz: a.duzensiz, bagli: p)
            ozel[p] = Giris(lemma: a.lemma, tur: .fiil, sayilabilirlik: nil, duzensiz: a.duzensiz, bagli: nil)
        }
        return SayfaCozumu(sozcukler: try sozcukler.enumerated().map { i, s in
            guard let g = ozel[i] ?? sozluk[s] else { throw Hata.cozumsuz(s) }
            return SozcukCozumu(i: i, lemma: g.lemma, tur: g.tur, sayilabilirlik: g.sayilabilirlik, duzensiz: g.duzensiz,
                                anlamNo: 1, bagli: g.bagli)
        })
    }

    public static func cozum(_ metin: OrnekMetin, sayfa: Int) throws -> SayfaCozumu {
        try cozum(metin.sayfalar[sayfa], sozluk: genelSozluk,
                  ayrik: metin.ayrik.indices.contains(sayfa) ? metin.ayrik[sayfa] : [])
    }

    // MARK: Kurulum

    /// Metinleri, çözümleri, kelime kayıtlarını, çizimleri ve parça simgelerini depoya yazar.
    /// Eksik çizim `Hata.svgYok` fırlatır (bir şey yazılmadan önce denetlenir).
    public static func kur(depo: Depo, svgKlasoru: URL, simdi: Date = Date()) async throws {
        func svg(_ ad: String) throws -> String {
            let url = svgKlasoru.appendingPathComponent("\(ad).svg")
            guard let veri = try? Data(contentsOf: url), let metin = String(data: veri, encoding: .utf8) else {
                throw Hata.svgYok(ad)
            }
            return metin
        }
        let resimler = try Dictionary(kelimeler.map { ($0.lemma, try svg($0.svg)) }, uniquingKeysWith: { a, _ in a })
        let parcalar = try Dictionary(parcaSimgeleri.map { ($0.key, try svg($0.value)) }, uniquingKeysWith: { a, _ in a })

        for m in metinler {
            try await depo.kaydet(Metin(id: m.id, baslik: m.baslik, kaynak: m.kaynak, sayfalar: m.sayfalar,
                                        eklenme: simdi.addingTimeInterval(-m.once), sonSayfa: 0,
                                        bolumler: m.bolumler))
            for s in m.sayfalar.indices {
                try await depo.cozumKaydet(try JSONEncoder().encode(try cozum(m, sayfa: s)), metin: m.id, sayfa: s)
            }
        }
        for (anahtar, metin) in parcalar {
            _ = try await depo.svgYaz(metin, ad: guvenliDosyaAdi(anahtar), klasor: "parcalar")
        }
        for k in kelimeler {
            let yol = try await depo.svgYaz(resimler[k.lemma] ?? "", ad: "\(guvenliDosyaAdi(k.lemma))-1-1")
            try await depo.kaydet(KelimeKaydi(
                id: KelimeAnahtari(lemma: k.lemma, anlamNo: 1), tur: k.tur, kart: k.kart,
                cizimler: [CizimKaydi(dosya: yol, teknik: "ornek", sahne: "ornek", tarih: simdi)],
                eklenme: simdi, turBelli: true))
        }
    }


    // MARK: Öğrenme örneği (Görev 10)

    /// Örnek taramanın eşiği: bu sıraya kadarki sık kelimeler bilinen sayılır (resimsiz). Eşiğin üstündeki her
    /// içerik sözcüğünün örnek kartı ve çizimi vardır.
    public static let taramaEsigi = 2000

    /// Bu akşam sönük (sırası gelmiş, bu akşamın seçimi): tuvaldeki yürüyüş listesi.
    static let sonukler = ["window", "table", "pencil", "cat", "bread", "board"]
    static let tanidiklar = ["bicycle", "raincoat", "teacher"]
    static let oturanlar = ["chalk", "bridge"]
    static let bilinenler = ["house", "book"]

    /// `kur`'dan sonra: `ogrenme.json`, `tarama.json` (tahmin 3200, eşik 2000) ve `aksam.json`'u yazar.
    /// Her örnek kelimenin kaydı var; durumlar FSRS'in zamanında `iyi` çizelgesiyle kurulur (K2):
    /// sönükler iki gün önce ilk kez bakılmış ve sırası gelmiş, tanıdıklar 4 gün, oturanlar 27 gün,
    /// bilinenler 71 gün önce başlamış; diğerleri bugün ilk kez bakılmış (yeni).
    public static func ogrenmeKur(depo: Depo, simdi: Date = Date(), takvim: Calendar = .current) async throws {
        let gun: TimeInterval = 86_400
        // `bas` gün önce ilk bakış; `gunler` ilk bakıştan sonraki zamanında `iyi`ler (K2'deki çizelge:
        // 1, 3, 9, 26, 70. gün).
        func kayit(_ lemma: String, bas: Int, gunler: [Int] = []) -> OgrenmeKaydi {
            func tarih(_ g: Int) -> Date { simdi.addingTimeInterval(-Double(bas - g) * gun) }
            var k = OgrenmeKaydi(anahtar: KelimeAnahtari(lemma: lemma, anlamNo: 1))
            var fsrs = Zamanlayici.ilk(.unuttu, simdi: tarih(0), takvim: takvim)
            k.tekrarEkle(Tekrar(tarih: tarih(0), not: .unuttu, kaynak: .ilkBakis))
            for g in gunler {
                fsrs = Zamanlayici.sonraki(fsrs, not: .iyi, simdi: tarih(g), takvim: takvim)
                k.ardisikBasari += 1
                k.tekrarEkle(Tekrar(tarih: tarih(g), not: .iyi, kaynak: .gecti))
            }
            k.fsrs = fsrs
            return k
        }
        var kayitlar: [OgrenmeKaydi] = []
        for k in kelimeler {
            let l = k.lemma
            if sonukler.contains(l) { kayitlar.append(kayit(l, bas: 2)) }
            else if tanidiklar.contains(l) { kayitlar.append(kayit(l, bas: 4, gunler: [1, 3])) }
            else if oturanlar.contains(l) { kayitlar.append(kayit(l, bas: 27, gunler: [1, 3, 9, 26])) }
            else if bilinenler.contains(l) { kayitlar.append(kayit(l, bas: 71, gunler: [1, 3, 9, 26, 70])) }
            else { kayitlar.append(kayit(l, bas: 0)) }
        }
        kayitlar.sort { $0.anahtar.description < $1.anahtar.description }
        let kodlayici = Depo.kodlayici()
        // R2-19 sırası: önce geçmiş, sonra özetler.
        try await depo.dosyaKaydet(try kodlayici.encode(OgrenmeDosyasi(kayitlar: kayitlar)), .ogrenme)
        try await depo.dosyaKaydet(try kodlayici.encode(
            TaramaSonucu(tarih: simdi, tahmin: 3200, esik: taramaEsigi, bilinenler: [], atlandi: false)), .tarama)
        try await depo.dosyaKaydet(try kodlayici.encode(AksamOzeti(
            gun: Zamanlayici.gun(simdi, takvim: takvim),
            secilenler: sonukler.map { KelimeAnahtari(lemma: $0, anlamNo: 1) }, yakilanlar: [])), .aksam)
    }

    // MARK: Okuma araçları örneği (Plan 3)

    /// Kolay sürümüyle gelen örnek metin: "Unit 3 · Simple Equations" (Kitaplık'ta "Asıl / Kolay" seçimi, Oku'da
    /// kolay metin).
    public static let kolayMetinKimligi = kimlik(2)

    /// `kolayMetinKimligi` metninin 0. sayfasının elle yazılmış kolay sürümü (K4): başlık paragrafı aynen,
    /// paragraf düzeni aynı, gövde okurun bildiği sık kelimelerle sade. Anlam için şart olan "equation" ve
    /// "seesaw" kalır.
    static let kolaySayfasi = """
        Unit 3 · Simple Equations

        An equation is like a seesaw. The left and the right are just as heavy.

        Take a pencil and write the equation on the board. Do the same thing on the left and on the right. Then the two sides stay the same.

        So you find the answer step by step.
        """

    /// Örnek kitaplığın önbellekteki cümle çevirisi (K6): ilk metnin "raincoat" cümlesi. "Cümleyi çevir"
    /// örnek kitaplıkta ağsız bununla çalışır; ekran görüntüsünün hazır baloncuğu da bunu gösterir.
    public static let ceviriOrnegiCumle = "It is raining hard, but her yellow raincoat keeps her dry."
    public static let ceviriOrnegi = "Yağmur şiddetli yağıyor ama sarı yağmurluğu onu kuru tutuyor."

    /// `kur` ve `ogrenmeKur`'dan sonra: örnek ders kitabı sayfasının kolay sürümünü (çözümüyle) önbelleğe
    /// yazar ve metni kolay sürümde açılacak biçimde kaydeder; örnek cümle çevirisini `ceviriler.json`'a
    /// yazar. Ağ kullanılmaz.
    public static func okumaAraclariKur(depo: Depo, simdi: Date = Date()) async throws {
        guard var metin = await depo.metinler().first(where: { $0.id == kolayMetinKimligi }),
              let asil = metin.sayfalar.first else {
            throw Hata.metinYok("Unit 3 · Simple Equations")
        }
        let kolay = KolaySayfa(asilOzet: ozetMetni(kararliOzet(asil)), istemSurumu: KolayIstemi.surum,
                               metin: kolaySayfasi, cozum: try cozum(kolaySayfasi, sozluk: genelSozluk),
                               ayni: false, tarih: simdi)
        try await depo.kolayKaydet(try Depo.kodlayici().encode(kolay), metin: metin.id, sayfa: 0)
        metin.kolayGorunum = true
        try await depo.kaydet(metin)
        try await CeviriDefteri(depo: depo, gonderici: { nil }, saat: { simdi })
            .ekle(cumle: ceviriOrnegiCumle, ceviri: ceviriOrnegi)
    }

    // MARK: Örnek hikâye (Plan 4)

    /// Tuvaldeki hikâye ("Ayşe Finds the Mistake"; §5.9: sahil kasabasına yeni taşınmış Ayşe): kareleri
    /// `panel1…4.svg`, kelimeleri örnek kelimelerden. `gun`, `olusturma` ve `altyaziCozumu` `hikayeKur`'da
    /// verilir; burada yer tutucudur.
    public static let ornekHikaye = Hikaye(
        id: kimlik(90), gun: "", olusturma: Date(timeIntervalSince1970: 0),
        baslik: "Ayşe Finds the Mistake", baslikTr: "Ayşe hatayı buluyor",
        kareler: [
            HikayeKaresi(en: "It is raining. Ayşe rides her bicycle to her English class in her yellow raincoat.",
                         tr: "Yağmur yağıyor. Ayşe sarı yağmurluğuyla bisikletine binip İngilizce dersine gidiyor.",
                         sahne: "Yağmurlu bir sahil kasabası sokağında sarı yağmurluklu Ayşe bisikletle İngilizce dersine gidiyor."),
            HikayeKaresi(en: "There is a sentence on the board. “Who wants to try?” asks the teacher.",
                         tr: "Tahtada bir cümle var. “Kim denemek ister?” diye soruyor öğretmen.",
                         sahne: "Sınıfta tahtada yazılı bir cümle; öğretmen elinde tebeşirle soruyor, Ayşe parmak kaldırıyor."),
            HikayeKaresi(en: "Ayşe picks the chalk up. The cat thinks: is she a genius?",
                         tr: "Ayşe tebeşiri alıyor. Kedi düşünüyor: Bu kız bir dahi mi?",
                         sahne: "Ayşe tebeşiri eline alıp tahtadaki cümleyi düzeltiyor; pencere kenarındaki kedi şaşkın bakıyor."),
            HikayeKaresi(en: "She found the mistake! After class, Ayşe rings her mother up.",
                         tr: "Hatayı buldu! Dersten sonra Ayşe annesini telefonla arıyor.",
                         sahne: "Ayşe okulun önünde, arkada deniz ve deniz feneri, telefonla annesini arıyor ve sevinçle zıplıyor."),
        ],
        kelimeler: ["ride", "bicycle", "raincoat", "board", "teacher", "pick up", "chalk", "cat", "mistake",
                    "ring up"].map { KelimeAnahtari(lemma: $0, anlamNo: 1) },
        pencere: HikayeKurali.yakinGun)

    /// Örnek hikâyenin altyazı çözümü (sözlükten; "picks … up" ve "rings … up" ayrık).
    public static func hikayeCozumu() throws -> SayfaCozumu {
        try cozum(altyaziMetni(ornekHikaye), sozluk: genelSozluk,
                  ayrik: [Ayrik(fiil: "picks", parcacik: "up", lemma: "pick up"),
                          Ayrik(fiil: "rings", parcacik: "up", lemma: "ring up", duzensiz: true)])
    }

    /// `kur`'dan sonra: örnek hikâyenin dört karesini (`panel1…4.svg`) `hikayeKaresiYolu`'na, hikâyeyi
    /// (altyazı çözümü sözlükten, bugünün günüyle) `hikaye.json`'a yazar. Okunmamıştır: kenar çubuğunda
    /// nokta görünür. Eksik kare `Hata.svgYok` fırlatır (bir şey yazılmadan önce denetlenir). Ağ kullanılmaz.
    public static func hikayeKur(depo: Depo, svgKlasoru: URL, simdi: Date = Date(),
                                 takvim: Calendar = .current) async throws {
        let kareler = try (1...HikayeKurali.kareSayisi).map { no -> String in
            let ad = "panel\(no)"
            guard let veri = try? Data(contentsOf: svgKlasoru.appendingPathComponent("\(ad).svg")),
                  let metin = String(data: veri, encoding: .utf8) else { throw Hata.svgYok(ad) }
            return metin
        }
        var h = ornekHikaye
        h.altyaziCozumu = try hikayeCozumu()
        h.gun = Zamanlayici.gun(simdi, takvim: takvim)
        h.olusturma = simdi
        for (i, svg) in kareler.enumerated() {
            _ = try await depo.svgYaz(svg, ad: "kare-\(i + 1)", klasor: hikayeKlasoru(h.id))
        }
        try await depo.dosyaKaydet(try Depo.kodlayici().encode(HikayeDosyasi(gecerli: h)), .hikaye)
    }

    // MARK: Kalabalık kasaba (ekran görüntüsü)

    /// Kalabalık tek sözcüklü kelimelerin sıklık listesindeki başlangıç sırası.
    static let kalabalikBaslangici = 3001

    /// Kalabalık kasabanın sırayla yerleştirdiği türler: kasabanın bütün yerleri ve tekne çeşitleri. Yalnız ekran
    /// görüntüsü içindir: sıklık listesinden gelen sözcüklerin türü ve sayılabilirliği bu sırayla DÖNDÜRÜLÜR,
    /// dil bilgisi gerçeği değildir (kart anlamı da "örnek"); yalnız düzensiz fiiller ve phrasal verb'ler gerçek.
    private enum KalabalikTuru: CaseIterable {
        case sayilabilir, sayilamaz, fiil, sifat, ikiTurlu, duzensiz, phrasal, zarf
    }

    /// Kalabalık kasabanın gerçek düzensiz fiilleri (mor yelkenli tekneler).
    public static let kalabalikDuzensizler = [
        "arise", "awake", "bend", "bind", "bite", "bleed", "blow", "breed", "burst", "cling", "creep", "dig",
        "draw", "feed", "flee", "fling", "forbid", "forgive", "freeze", "grind", "hang", "hide", "kneel", "lend",
        "overcome", "seek", "sew", "shake", "shine", "shrink", "sink", "slide", "sling", "spin", "spit", "split",
        "spring", "steal", "sting", "stink", "strike", "strive", "swear", "sweep", "swing", "tear", "tread",
        "weave", "weep", "wring",
    ]

    /// Kalabalık kasabanın gerçek phrasal verb'leri; parçacıklar up / out / off sırayla (üç iskele).
    public static let kalabalikPhrasallar = [
        "give up", "find out", "set off", "wake up", "carry out", "turn off", "grow up", "point out", "show off",
        "clean up", "run out", "call off", "end up", "sort out", "drop off", "fill up", "check out", "put off",
        "look up", "figure out", "switch off", "make up", "hand out", "cut off", "catch up", "try out", "see off",
        "set up", "leave out", "pay off", "sign up", "stand out", "log off", "speed up", "wear out", "kick off",
        "warm up", "rule out", "cool off", "shut up", "give out", "back off", "turn up", "help out", "break off",
        "open up", "hang out", "tell off",
    ]

    /// Kalabalık kasabanın en çok kelimesi: her tür sırada bir kez geldiğinden düzensiz ve phrasal listelerin
    /// kısası bitince durulur (8 × 48 = 384; ekran görüntüsü 320 kullanır).
    public static let kalabalikEnCok = KalabalikTuru.allCases.count
        * min(kalabalikDuzensizler.count, kalabalikPhrasallar.count)

    /// `--ornek-kalabalik <n>` (yalnız ekran görüntüsü): `kur`'dan sonra `sayi` kelimeyi kasabanın bütün türleriyle
    /// sırayla ekler: sayılabilir, sayılamaz ve iki türlü isim, düzenli fiil, sıfat, zarf listenin 3001.
    /// sırasından; düzensiz fiiller (mor yelken) ve phrasal verb'ler (up/out/off iskeleleri) gerçek listelerden.
    /// Kart anlamı "örnek", türü belli. Çizimler depodaki örnek çizimlerden sırayla paylaşılır; `eklenme`
    /// dakika arayla geriye gider (örnek kasaba önde kalır). Depoda zaten olan lemma atlanır. `sayi`
    /// `kalabalikEnCok`'la sınırlanır.
    public static func kalabalikKur(depo: Depo, siklik: SiklikListesi, sayi: Int, simdi: Date = Date()) async throws {
        let olan = await depo.kelimeler()
        let cizimler = Array(Set(olan.values.compactMap { $0.guncelCizim?.dosya })).sorted()
        guard !cizimler.isEmpty else { throw Hata.svgYok("örnek çizimler") }
        let turler = KalabalikTuru.allCases
        var sira = kalabalikBaslangici
        var duzensizler = kalabalikDuzensizler.makeIterator()
        var phrasallar = kalabalikPhrasallar.makeIterator()
        var eklenen = Set<String>()
        func siradaki(_ liste: inout IndexingIterator<[String]>) -> String? {
            while let l = liste.next() {
                if olan[KelimeAnahtari(lemma: l, anlamNo: 1)] == nil, !eklenen.contains(l) { return l }
            }
            return nil
        }
        func siklikta() -> String? {
            while let l = siklik.kelime(sira: sira) {
                sira += 1
                if olan[KelimeAnahtari(lemma: l, anlamNo: 1)] == nil, !eklenen.contains(l) { return l }
            }
            return nil
        }
        for n in 0..<min(sayi, kalabalikEnCok) {
            let tur = turler[n % turler.count]
            let lemma: String?
            switch tur {
            case .duzensiz: lemma = siradaki(&duzensizler)
            case .phrasal: lemma = siradaki(&phrasallar)
            default: lemma = siklikta()
            }
            // Sınır içinde boş kalmaz: iki liste örnek kelimelerden ayrıktır (sınanır) ve sıklık listesi 3001'den
            // sonra 17.000 kelime taşır. Depoda başka kayıtlar varsa liste erken bitebilir: o zaman durulur.
            guard let lemma else { break }
            eklenen.insert(lemma)
            let (sozcukTuru, sayilabilirlik): (SozcukTuru, Sayilabilirlik?) = switch tur {
            case .sayilabilir: (.isim, .c)
            case .sayilamaz: (.isim, .u)
            case .ikiTurlu: (.isim, .cu)
            case .fiil, .duzensiz, .phrasal: (.fiil, nil)
            case .sifat: (.sifat, nil)
            case .zarf: (.zarf, nil)
            }
            let tarih = simdi.addingTimeInterval(-Double(n + 1) * 60)
            try await depo.kaydet(KelimeKaydi(
                id: KelimeAnahtari(lemma: lemma, anlamNo: 1), tur: sozcukTuru,
                kart: KartIcerigi(anlam: "örnek", aha: "", okunus: "", sayilabilirlik: sayilabilirlik,
                                  duzensiz: tur == .duzensiz),
                cizimler: [CizimKaydi(dosya: cizimler[n % cizimler.count], teknik: "ornek", sahne: "ornek",
                                      tarih: tarih)],
                eklenme: tarih, turBelli: true))
        }
    }

    // MARK: Metinler

    private static func kimlik(_ n: Int) -> UUID {
        UUID(uuidString: String(format: "7D3F1C2A-%04d-4000-8000-%012d", n, n))!
    }

    private static let gun: TimeInterval = 86_400

    /// Örnek e-kitap (Plan 4): "Ayşe’s Week", üç bölüm (`oku-kitap*` çekimleri).
    public static let kitapKimligi = kimlik(8)

    /// En yeni önce (Kitaplık sırası). İlk altısı tuvaldeki kitaplık (bu proje için yazılmış özgün kısa metinler,
    /// A2–B2); yedincisi çözümlü ama resimsiz; sonuncusu örnek e-kitap (en eski: `oku` çekimlerinin açtığı
    /// ilk metin değişmez).
    public static let metinler: [OrnekMetin] = [
        yagmurluPazartesi,
        OrnekMetin(
            id: kimlik(2), baslik: "Unit 3 · Simple Equations", kaynak: .dosya, once: gun,
            sayfalar: [
                "Unit 3 · Simple Equations\n\nAn equation is just like a seesaw. Whatever sits on the left is exactly as heavy as whatever sits on the right.\n\nTake a pencil and copy the equation from the board. If you do the same thing to both sides, the seesaw stays level.\n\nIn this way you can work out the solution step by step.",
            ],
            ayrik: [[Ayrik(fiil: "work", parcacik: "out", lemma: "work out")]]),
        OrnekMetin(
            id: kimlik(3), baslik: "Team meeting moved to Thursday", kaynak: .yapistirma, once: 2 * gun,
            sayfalar: [
                "Team meeting moved to Thursday\n\nHi everyone,\n\nThis week our team meeting is moving from Tuesday to Thursday at ten. The big meeting room is actually busy that day, so we will use the small room next to the kitchen. There will be coffee and cake.\n\nPlease bring your laptop and a short update on your project. The agenda is attached. If you can’t come, let me know by Wednesday afternoon.\n\nThanks,\nDaniel",
            ],
            ayrik: []),
        OrnekMetin(
            id: kimlik(4), baslik: "New bridge makes the way to school safer", kaynak: .baglanti, once: 4 * gun,
            sayfalar: [
                "New bridge makes the way to school safer\n\nSince the new bridge over the river opened last month, more and more children walk or cycle to school. The route is now much safer, says the local council.\n\n“I always drove my son to school,” one mother says. “Now he rides his bike by himself. From our house it only takes ten minutes.”\n\nThe council wants to build two more bridges.",
            ],
            ayrik: []),
        OrnekMetin(
            id: kimlik(5), baslik: "At the doctor’s", kaynak: .baglanti, once: 6 * gun,
            sayfalar: [
                "At the doctor’s\n\n“Good morning. What can I do for you?”\n\n“I’ve been ill for three days. I have a fever and my head hurts.”\n\n“Please lie down on the bed for a moment, and I’ll listen to your chest.”\n\n“Should I go to hospital?”\n\n“No, that isn’t necessary. Drink plenty of water and stay at home for a few days. If you don’t feel better, call me again.”",
            ],
            ayrik: [[Ayrik(fiil: "lie", parcacik: "down", lemma: "lie down", duzensiz: true)]]),
        OrnekMetin(
            id: kimlik(6), baslik: "Chapter 1 · The Lighthouse", kaynak: .dosya, once: 12 * gun,
            sayfalar: [
                "Chapter 1 · The Lighthouse\n\nThe old lighthouse stood at the end of the pier, dark and silent. Nobody had climbed its stairs for years.\n\nOne windy evening Tom noticed a light at the top. He hesitated, then pushed the heavy door open. Inside, it smelled of salt and dust.\n\nHalfway up, he heard footsteps above him, and he realised that he was not alone.",
            ],
            ayrik: []),
        havaDurumu,
        ornekKitap,
    ]

    private static let yagmurluPazartesi = OrnekMetin(
        id: kimlik(1), baslik: "A Rainy Monday", kaynak: .yapistirma, once: 600,
        sayfalar: [
            "A Rainy Monday\n\nOn Monday morning Ayşe rides her bicycle to her English class. It is raining hard, but her yellow raincoat keeps her dry.\n\nIn the classroom there is a sentence on the board. The teacher holds up a piece of chalk. “Who wants to try?” he asks.\n\nAyşe stands up, picks the chalk up and finds the mistake in two steps. The school cat watches her in surprise.\n\nAfter the lesson she rings her mother up. “I found it!” she says.",
            "At home her mother puts bread and tea on the table. Ayşe takes off her wet raincoat and gets out a pencil and a book, because there is a test tomorrow.\n\nBut in the evening she feels a little ill. She looks through the window at the rain and thinks about the school cat.",
        ],
        ayrik: [[
            Ayrik(fiil: "holds", parcacik: "up", lemma: "hold up", duzensiz: true),
            Ayrik(fiil: "stands", parcacik: "up", lemma: "stand up", duzensiz: true),
            Ayrik(fiil: "picks", parcacik: "up", lemma: "pick up"),
            Ayrik(fiil: "rings", parcacik: "up", lemma: "ring up", duzensiz: true),
        ], [
            Ayrik(fiil: "takes", parcacik: "off", lemma: "take off", duzensiz: true),
            Ayrik(fiil: "gets", parcacik: "out", lemma: "get out", duzensiz: true),
        ]])

    private static let havaDurumu = OrnekMetin(
        id: kimlik(7), baslik: "Weather for the weekend", kaynak: .yapistirma, once: 400 * gun,
        sayfalar: [
            "Weather for the weekend\n\nOn Saturday it will stay grey and cold, with the odd shower. On Sunday the sun comes out and it gets a bit warmer. Take an umbrella just in case.",
        ],
        ayrik: [[Ayrik(fiil: "comes", parcacik: "out", lemma: "come out", duzensiz: true)]])

    /// Örnek e-kitap: sayfaları ve phrasal verb'leri "A Rainy Monday"in iki sayfasından ve "Weather for the
    /// weekend"in sayfasından; her sayfa bir bölümün başı.
    private static let ornekKitap = OrnekMetin(
        id: kitapKimligi, baslik: "Ayşe’s Week", kaynak: .epub, once: 500 * gun,
        sayfalar: yagmurluPazartesi.sayfalar + havaDurumu.sayfalar,
        ayrik: yagmurluPazartesi.ayrik + havaDurumu.ayrik,
        bolumler: [MetinBolumu(baslik: "Monday", ilkSayfa: 0), MetinBolumu(baslik: "At Home", ilkSayfa: 1),
                   MetinBolumu(baslik: "The Weekend", ilkSayfa: 2)])

    /// Örnek metinlerin, kolay sayfanın ve hikâye altyazısının bütün sözcükleri (küçük harfle yüzey biçimi).
    /// Phrasal verb'lerin geçişleri `OrnekMetin.ayrik`tadır. Lemmalar Amerikan yazımıyla (realised → realize).
    public static let genelSozluk: [String: Giris] = sozluk("""
        a:islev an:islev the:islev and:islev but:islev or:islev if:islev so:islev because:islev to:islev
        of:islev in:islev on:islev at:islev for:islev from:islev with:islev by:islev over:islev through:islev
        about:islev after:islev since:islev as:islev than:islev there:islev it:islev its:islev he:islev
        she:islev i:islev you:islev we:islev me:islev him:islev her:islev his:islev my:islev your:islev
        our:islev this:islev that:islev who:islev what:islev whatever:islev nobody:islev both:islev
        one:islev more:islev next:islev like:islev plenty:islev few:islev not:islev no:islev up:islev
        down:islev above:islev himself:islev everyone:islev is>be:islev are>be:islev was>be:islev
        been>be:islev be:islev will:islev can:islev should:islev had>have:islev can’t>can_not:islev
        i’ve>i_have:islev i’ll>i_will:islev isn’t>is_not:islev don’t>do_not:islev

        monday:ozelAd ayşe:ozelAd english:ozelAd tuesday:ozelAd thursday:ozelAd wednesday:ozelAd
        daniel:ozelAd saturday:ozelAd sunday:ozelAd tom:ozelAd two:sayi three:sayi ten:sayi

        rainy:sifat morning:isim:c rides>ride:fiil:d bicycle:isim:c class:isim:c raining>rain:fiil hard:zarf
        yellow:sifat raincoat:isim:c keeps>keep:fiil:d dry:sifat classroom:isim:c sentence:isim:c
        board:isim:c teacher:isim:c piece:isim:c chalk:isim:u wants>want:fiil try:fiil asks>ask:fiil
        finds>find:fiil:d mistake:isim:c steps>step:isim:c school:isim:c cat:isim:c watches>watch:fiil
        surprise:isim:u lesson:isim:c mother:isim:c found>find:fiil:d says>say:fiil:d

        home:isim:c puts>put:fiil:d bread:isim:u tea:isim:cu table:isim:c wet:sifat pencil:isim:c
        book:isim:c test:isim:c tomorrow:zarf evening:isim:c feels>feel:fiil:d little:zarf ill:sifat
        looks>look:fiil window:isim:c rain:isim:u thinks>think:fiil:d

        unit:isim:c simple:sifat equations>equation:isim:c equation:isim:c just:zarf seesaw:isim:c
        sits>sit:fiil:d left:isim:u exactly:zarf heavy:sifat right:isim:u take:fiil:d copy:fiil do:fiil:d
        same:sifat thing:isim:c sides>side:isim:c stays>stay:fiil level:sifat way:isim:c solution:isim:c
        step:isim:c write:fiil:d stay:fiil find:fiil:d answer:isim:c then:zarf

        team:isim:c meeting:isim:c moved>move:fiil hi:diger week:isim:c moving>move:fiil big:sifat
        room:isim:c actually:zarf busy:sifat day:isim:c use:fiil small:sifat kitchen:isim:c coffee:isim:cu
        cake:isim:cu please:zarf bring:fiil:d laptop:isim:c short:sifat update:isim:c project:isim:c
        agenda:isim:c attached>attach:fiil come:fiil:d let:fiil:d know:fiil:d afternoon:isim:c thanks:diger

        new:sifat bridge:isim:c makes>make:fiil:d safer>safe:sifat river:isim:c opened>open:fiil last:sifat
        month:isim:c children>child:isim:c walk:fiil cycle:fiil route:isim:c now:zarf much:zarf local:sifat
        council:isim:c always:zarf drove>drive:fiil:d son:isim:c bike:isim:c house:isim:c only:zarf
        takes>take:fiil:d minutes>minute:isim:c build:fiil:d bridges>bridge:isim:c

        doctor’s>doctor:isim:c good:sifat have:fiil:d fever:isim:c head:isim:c hurts>hurt:fiil:d
        lie:fiil:d bed:isim:c moment:isim:c listen:fiil chest:isim:c go:fiil:d hospital:isim:c
        necessary:sifat drink:fiil:d water:isim:u days>day:isim:c feel:fiil:d better>good:sifat
        call:fiil again:zarf

        chapter:isim:c old:sifat lighthouse:isim:c stood>stand:fiil:d end:isim:c pier:isim:c dark:sifat
        silent:sifat climbed>climb:fiil stairs>stair:isim:c years>year:isim:c windy:sifat
        noticed>notice:fiil light:isim:c top:isim:c hesitated>hesitate:fiil pushed>push:fiil door:isim:c
        open:sifat inside:zarf smelled>smell:fiil salt:isim:u dust:isim:u halfway:zarf heard>hear:fiil:d
        footsteps>footstep:isim:c realised>realize:fiil alone:sifat

        weather:isim:u weekend:isim:c grey>gray:sifat cold:sifat odd:sifat shower:isim:c sun:isim:c
        gets>get:fiil:d bit:isim:c warmer>warm:sifat umbrella:isim:c case:isim:c

        genius:isim:c
        """)

    // MARK: Kelimeler

    /// Parça anahtarı → çizim adı (`parcalar/<anahtar>.svg` olarak yazılır). `parca-` önekliler yalnız parça
    /// simgesidir; "house" kelimenin kendi çizimini paylaşır.
    public static let parcaSimgeleri: [String: String] = [
        "bi": "parca-bi", "cycle": "parca-cycle", "rain": "parca-rain", "coat": "parca-coat",
        "light": "parca-light", "house": "house", "equ": "parca-equ", "ation": "parca-ation",
    ]

    /// Örnek kart. `kaliplar` yalnız phrasal verb'de (PhrasalBilgisi); çizim adı lemmanın kendisi (boşluk "-").
    private static func k(_ lemma: String, _ tur: SozcukTuru, _ sayilabilirlik: Sayilabilirlik?,
                          _ anlam: String, aha: String, ipa: String, us: String? = nil, cogul: String? = nil,
                          bicimler: [String] = [], duzensiz: Bool = false, kaliplar: [String]? = nil,
                          ayrilabilir: Bool = true, parcalar: [Parca] = [], aile: [String] = [],
                          ornek: (String, String), dikkat: String? = nil) -> OrnekKelime {
        OrnekKelime(lemma: lemma, tur: tur, svg: lemma.replacingOccurrences(of: " ", with: "-"), kart: KartIcerigi(
            anlam: anlam, aha: aha, okunus: ipa, okunus2: us, sayilabilirlik: sayilabilirlik, cogul: cogul,
            fiilBicimleri: bicimler, duzensiz: duzensiz,
            phrasal: kaliplar.map { PhrasalBilgisi(ayrilabilir: ayrilabilir, kaliplar: $0) },
            parcalar: parcalar, aile: aile, ornek: Ornek(en: ornek.0, tr: ornek.1), yanlisDost: dikkat))
    }

    private static func p(_ anahtar: String, _ anlam: String) -> Parca { Parca(anahtar: anahtar, metin: anahtar, anlam: anlam) }

    /// Çizimli ve kartlı kelimeler: altı metinde taramanın bilmediği (eşiğin üstündeki) her içerik sözcüğü ve
    /// öğrenme durumları, kasaba türleri, phrasal verb'ler, yanlış dostlar için seçilmiş sık kelimeler.
    /// Ekran görüntüsü hedefleri: bicycle (parçalı isim), chalk (parçasız, sayılamaz), ring up (düzensiz,
    /// ayrılabilir phrasal verb), cycle (tür bekleyen kart). IPA İngiliz; `us` Amerikan, farklıysa.
    public static let kelimeler: [OrnekKelime] = [
        // A Rainy Monday
        k("rainy", .sifat, nil, "yağmurlu", aha: "rain (yağmur) + -y (-lı)", ipa: "/ˈreɪni/",
          aile: ["rain", "raincoat", "windy"],
          ornek: ("It was a cold, rainy day.", "Soğuk, yağmurlu bir gündü.")),
        k("ride", .fiil, nil, "(bisiklete, ata) binmek", aha: "Eski İngilizce rīdan: binip gitmek", ipa: "/raɪd/",
          bicimler: ["rode", "ridden"], duzensiz: true, aile: ["rider", "riding"],
          ornek: ("She rides her bike to work.", "İşe bisikletle gidiyor.")),
        k("bicycle", .isim, .c, "bisiklet", aha: "bi (iki) + cycle (tekerlek, Yun. kyklos)",
          ipa: "/ˈbaɪsɪkl/", cogul: "bicycles",
          parcalar: [p("bi", "iki"), p("cycle", "çember, tekerlek")],
          aile: ["tricycle", "motorcycle", "recycle", "bilingual"],
          ornek: ("I go to work by bicycle.", "İşe bisikletle gidiyorum.")),
        k("raincoat", .isim, .c, "yağmurluk", aha: "rain (yağmur) + coat (palto)", ipa: "/ˈreɪnkəʊt/",
          us: "/ˈreɪnkoʊt/", cogul: "raincoats",
          parcalar: [p("rain", "yağmur"), p("coat", "palto, ceket")],
          aile: ["rainy", "overcoat", "coat hanger"],
          ornek: ("Take your raincoat, it’s going to rain.", "Yağmurluğunu al, yağmur yağacak.")),
        k("classroom", .isim, .c, "sınıf, derslik", aha: "class (ders, sınıf) + room (oda)",
          ipa: "/ˈklɑːsruːm/", us: "/ˈklæsruːm/", cogul: "classrooms",
          aile: ["class", "classmate", "bedroom"],
          ornek: ("Our classroom is on the first floor.", "Sınıfımız birinci katta.")),
        k("board", .isim, .c, "(yazı) tahta", aha: "İlk anlamı: düz tahta parçası", ipa: "/bɔːd/",
          us: "/bɔːrd/", cogul: "boards", aile: ["whiteboard", "keyboard", "cardboard"],
          ornek: ("Write your name on the board.", "Adını tahtaya yaz.")),
        k("teacher", .isim, .c, "öğretmen", aha: "teach (öğretmek) + -er (yapan kişi)", ipa: "/ˈtiːtʃə/",
          us: "/ˈtiːtʃər/", cogul: "teachers", aile: ["teach", "teaching"],
          ornek: ("Our teacher explains everything twice.", "Öğretmenimiz her şeyi iki kez anlatır.")),
        k("hold up", .fiil, nil, "havaya kaldırmak", aha: "tut (hold) + yukarı (up)", ipa: "/ˌhəʊld ˈʌp/",
          us: "/ˌhoʊld ˈʌp/", bicimler: ["held up", "held up"], duzensiz: true,
          kaliplar: ["hold it up", "hold up your hand"],
          ornek: ("Hold up your hand if you know the answer.", "Cevabı biliyorsan elini kaldır.")),
        k("chalk", .isim, .u, "tebeşir", aha: "Latince calx: kireç taşı", ipa: "/tʃɔːk/",
          aile: ["chalky", "chalkboard"],
          ornek: ("Can I have a piece of chalk?", "Bir parça tebeşir alabilir miyim?")),
        k("stand up", .fiil, nil, "ayağa kalkmak", aha: "dur (stand) + yukarı (up)", ipa: "/ˌstænd ˈʌp/",
          bicimler: ["stood up", "stood up"], duzensiz: true, kaliplar: ["stand up slowly", "everyone stood up"],
          ayrilabilir: false,
          ornek: ("Everyone stood up and clapped.", "Herkes ayağa kalkıp alkışladı.")),
        k("pick up", .fiil, nil, "eline almak, yerden almak", aha: "al (pick) + yukarı (up)", ipa: "/ˌpɪk ˈʌp/",
          bicimler: ["picked up", "picked up"], kaliplar: ["pick it up", "pick up the kids"],
          ornek: ("She picked the pen up from the floor.", "Kalemi yerden aldı.")),
        k("mistake", .isim, .c, "hata, yanlış", aha: "mis (yanlış) + take (al): yanlış almak",
          ipa: "/mɪˈsteɪk/", cogul: "mistakes", aile: ["mistaken", "misunderstand", "misspell"],
          ornek: ("Everybody makes mistakes.", "Herkes hata yapar.")),
        k("cat", .isim, .c, "kedi", aha: "Yavrusu kitten: yavru kedi", ipa: "/kæt/", cogul: "cats",
          aile: ["kitten", "catfish"],
          ornek: ("The cat is sleeping on the sofa.", "Kedi kanepede uyuyor.")),
        k("ring up", .fiil, nil, "telefonla aramak", aha: "zili çaldır (ring) + up; İngiliz dili",
          ipa: "/ˌrɪŋ ˈʌp/", bicimler: ["rang up", "rung up"], duzensiz: true,
          kaliplar: ["ring her up", "ring up a friend"],
          ornek: ("I’ll ring you up tomorrow.", "Seni yarın ararım.")),
        k("bread", .isim, .u, "ekmek", aha: "Almanca Brot ile akraba", ipa: "/bred/",
          aile: ["breadcrumb", "breadboard"],
          ornek: ("Would you like some bread?", "Biraz ekmek ister misin?")),
        k("tea", .isim, .cu, "çay", aha: "Çince te’den; “çay” ise Çince cha’dan", ipa: "/tiː/",
          aile: ["teapot", "teacup", "teaspoon"],
          ornek: ("Two teas, please, and some milk.", "İki çay lütfen, biraz da süt.")),
        k("table", .isim, .c, "masa", aha: "Latince tabula: tahta, levha", ipa: "/ˈteɪbl/", cogul: "tables",
          aile: ["tablet", "timetable", "tablecloth"],
          ornek: ("Dinner is on the table.", "Yemek masada.")),
        k("take off", .fiil, nil, "(giysiyi) çıkarmak", aha: "al (take) + uzağa (off)", ipa: "/ˌteɪk ˈɒf/",
          us: "/ˌteɪk ˈɔːf/", bicimler: ["took off", "taken off"], duzensiz: true,
          kaliplar: ["take it off", "take off your shoes"],
          ornek: ("Please take off your shoes.", "Lütfen ayakkabılarını çıkar.")),
        k("pencil", .isim, .c, "kurşun kalem", aha: "Latince penicillus: küçük fırça", ipa: "/ˈpensl/",
          cogul: "pencils", aile: ["pencil case", "penicillin"],
          ornek: ("Can I borrow your pencil?", "Kalemini ödünç alabilir miyim?")),
        k("book", .isim, .c, "kitap", aha: "Almanca Buch ile akraba", ipa: "/bʊk/", cogul: "books",
          aile: ["notebook", "bookshop", "booking"],
          ornek: ("I’m reading a book about England.", "İngiltere hakkında bir kitap okuyorum.")),
        k("window", .isim, .c, "pencere", aha: "Eski Norsça: rüzgâr gözü (wind + eye)", ipa: "/ˈwɪndəʊ/",
          us: "/ˈwɪndoʊ/", cogul: "windows", aile: ["windowsill", "shop window"],
          ornek: ("Could you open the window, please?", "Pencereyi açar mısın lütfen?")),
        k("ill", .sifat, nil, "hasta", aha: "sick ile aynı; İngiltere’de ill yaygın", ipa: "/ɪl/",
          aile: ["illness"],
          ornek: ("I feel ill, so I’m staying at home.", "Kendimi hasta hissediyorum, evde kalıyorum.")),
        // Unit 3 · Simple Equations
        k("equation", .isim, .c, "denklem", aha: "Latince aequare: eşitlemek", ipa: "/ɪˈkweɪʒn/",
          cogul: "equations", parcalar: [p("equ", "eşit"), p("ation", "-ma/-me (iş adı)")],
          aile: ["equal", "equator", "equivalent", "adequate"],
          ornek: ("Solve the equation for x.", "Denklemi x için çöz.")),
        k("seesaw", .isim, .c, "tahterevalli", aha: "Testere (saw) gibi ileri geri gider", ipa: "/ˈsiːsɔː/",
          cogul: "seesaws",
          ornek: ("The children are playing on the seesaw.", "Çocuklar tahterevallide oynuyor.")),
        k("work out", .fiil, nil, "(sonucu) bulmak, çözmek", aha: "çalışıp sonucu dışarı (out) çıkar",
          ipa: "/ˌwɜːk ˈaʊt/", us: "/ˌwɜːrk ˈaʊt/", bicimler: ["worked out", "worked out"],
          kaliplar: ["work it out", "work out the answer"],
          ornek: ("I can’t work out this puzzle.", "Bu bulmacayı çözemiyorum.")),
        // Team meeting moved to Thursday
        k("laptop", .isim, .c, "dizüstü bilgisayar", aha: "lap (kucak) + top (üst): kucak üstü",
          ipa: "/ˈlæptɒp/", us: "/ˈlæptɑːp/", cogul: "laptops", aile: ["desktop", "tabletop"],
          ornek: ("My laptop is very slow today.", "Dizüstü bilgisayarım bugün çok yavaş.")),
        k("update", .isim, .c, "son durum, güncel bilgi", aha: "up (yukarı) + date (tarih): yenile",
          ipa: "/ˈʌpdeɪt/", cogul: "updates", aile: ["date", "up-to-date", "outdated"],
          ornek: ("Can you give me a quick update?", "Bana kısaca son durumu anlatır mısın?")),
        k("agenda", .isim, .c, "gündem (toplantının)", aha: "Latince: yapılacak şeyler", ipa: "/əˈdʒendə/",
          cogul: "agendas",
          ornek: ("What’s on the agenda today?", "Bugün gündemde ne var?"),
          dikkat: "“ajanda” (not defteri) değil, gündem"),
        k("actually", .zarf, nil, "aslında, gerçekte", aha: "actual (gerçek) + -ly", ipa: "/ˈæktʃuəli/",
          aile: ["actual", "act", "action"],
          ornek: ("Actually, I don’t like coffee.", "Aslında kahveyi sevmem."),
          dikkat: "“aktüel” (güncel) değil, aslında"),
        k("coffee", .isim, .cu, "kahve", aha: "Türkçe “kahve”den, Felemenkçe yoluyla", ipa: "/ˈkɒfi/",
          us: "/ˈkɔːfi/", aile: ["coffee shop", "coffee table"],
          ornek: ("Would you like a coffee?", "Bir kahve ister misin?")),
        k("cake", .isim, .cu, "kek, pasta", aha: "Eski Norsça kaka: yassı çörek", ipa: "/keɪk/",
          aile: ["cupcake", "pancake", "cheesecake"],
          ornek: ("Would you like a piece of cake?", "Bir dilim kek ister misin?")),
        k("attach", .fiil, nil, "(e-postaya) eklemek, iliştirmek", aha: "Eski Fransızca: kazığa bağlamak",
          ipa: "/əˈtætʃ/", bicimler: ["attached", "attached"], aile: ["attachment", "detach"],
          ornek: ("I’ve attached the file to this email.", "Dosyayı bu e-postaya ekledim.")),
        // New bridge makes the way to school safer
        k("bridge", .isim, .c, "köprü", aha: "Almanca Brücke ile akraba", ipa: "/brɪdʒ/", cogul: "bridges",
          aile: ["footbridge", "drawbridge"],
          ornek: ("We walked across the bridge.", "Köprünün üstünden yürüdük.")),
        k("house", .isim, .c, "ev", aha: "Almanca Haus ile aynı kök", ipa: "/haʊs/", cogul: "houses",
          aile: ["household", "lighthouse", "greenhouse"],
          ornek: ("Our house has a red door.", "Evimizin kırmızı bir kapısı var.")),
        k("child", .isim, .c, "çocuk", aha: "children: iki eski çoğul eki üst üste", ipa: "/tʃaɪld/",
          cogul: "children", duzensiz: true, aile: ["childhood", "childish", "grandchild"],
          ornek: ("They have two children.", "İki çocukları var.")),
        k("cycle", .fiil, nil, "bisiklete binmek", aha: "Yunanca kyklos: çember, tekerlek", ipa: "/ˈsaɪkl/",
          bicimler: ["cycled", "cycled"], aile: ["bicycle", "cyclist", "recycle"],
          ornek: ("I cycle to work every day.", "Her gün işe bisikletle gidiyorum.")),
        k("route", .isim, .c, "güzergâh, yol", aha: "“rota” ile akraba (Lat. rupta: açılmış)", ipa: "/ruːt/",
          us: "/ruːt, raʊt/", cogul: "routes",
          ornek: ("Which is the fastest route to the station?", "İstasyona en hızlı yol hangisi?")),
        // At the doctor’s
        k("fever", .isim, .c, "ateş (hastalıkta)", aha: "Latince febris: ateş, yanma", ipa: "/ˈfiːvə/",
          us: "/ˈfiːvər/", cogul: "fevers",
          ornek: ("She has a high fever.", "Ateşi yüksek.")),
        k("lie down", .fiil, nil, "uzanmak", aha: "yat (lie) + aşağı (down)", ipa: "/ˌlaɪ ˈdaʊn/",
          bicimler: ["lay down", "lain down"], duzensiz: true, kaliplar: ["lie down on the bed", "go and lie down"],
          ayrilabilir: false,
          ornek: ("I need to lie down for a while.", "Biraz uzanmam lazım.")),
        // Chapter 1 · The Lighthouse
        k("lighthouse", .isim, .c, "deniz feneri", aha: "light (ışık) + house (ev): ışık evi",
          ipa: "/ˈlaɪthaʊs/", cogul: "lighthouses", parcalar: [p("light", "ışık"), p("house", "ev")],
          aile: ["flashlight", "household", "greenhouse"],
          ornek: ("The lighthouse guides ships at night.", "Deniz feneri geceleri gemilere yol gösterir.")),
        k("pier", .isim, .c, "iskele (denize uzanan)", aha: "İlk anlamı: köprü ayağı, sütun", ipa: "/pɪə/",
          us: "/pɪr/", cogul: "piers",
          ornek: ("We walked to the end of the pier.", "İskelenin ucuna kadar yürüdük.")),
        k("windy", .sifat, nil, "rüzgârlı", aha: "wind (rüzgâr) + -y (-lı)", ipa: "/ˈwɪndi/",
          aile: ["wind", "window", "rainy"],
          ornek: ("It’s too windy to cycle today.", "Bugün bisiklet için hava fazla rüzgârlı.")),
        k("stair", .isim, .c, "basamak; (çoğ.) merdiven", aha: "Çoğulu stairs: merdivenin tamamı",
          ipa: "/steə/", us: "/ster/", cogul: "stairs", aile: ["upstairs", "downstairs", "staircase"],
          ornek: ("She ran up the stairs.", "Merdivenleri koşarak çıktı.")),
        k("footstep", .isim, .c, "ayak sesi, adım", aha: "foot (ayak) + step (adım)", ipa: "/ˈfʊtstep/",
          cogul: "footsteps", aile: ["footprint", "football", "step"],
          ornek: ("I heard footsteps in the hall.", "Koridorda ayak sesleri duydum.")),
        k("halfway", .zarf, nil, "yarı yolda, yarısında", aha: "half (yarım) + way (yol)", ipa: "/ˌhɑːfˈweɪ/",
          us: "/ˌhæfˈweɪ/", aile: ["half", "doorway", "motorway"],
          ornek: ("We stopped halfway to London.", "Londra yolunun yarısında durduk.")),
        k("hesitate", .fiil, nil, "tereddüt etmek, duraksamak", aha: "Latince haesitare: takılıp kalmak",
          ipa: "/ˈhezɪteɪt/", bicimler: ["hesitated", "hesitated"], aile: ["hesitation", "hesitant"],
          ornek: ("Don’t hesitate to ask me.", "Bana sormaktan çekinme.")),
        k("chapter", .isim, .c, "bölüm (kitapta)", aha: "Latince capitulum: küçük baş", ipa: "/ˈtʃæptə/",
          us: "/ˈtʃæptər/", cogul: "chapters", aile: ["capital", "captain"],
          ornek: ("I read one chapter every night.", "Her gece bir bölüm okuyorum.")),
        k("realize", .fiil, nil, "fark etmek, anlamak", aha: "real (gerçek) + -ize; İng. realise",
          ipa: "/ˈriːəlaɪz/", bicimler: ["realized", "realized"], aile: ["real", "reality", "really"],
          ornek: ("I didn’t realize it was so late.", "Bu kadar geç olduğunu fark etmemiştim."),
          dikkat: "“realize etmek” (gerçekleştirmek) değil"),
        k("salt", .isim, .u, "tuz", aha: "Latince sal: tuz; salad da buradan", ipa: "/sɔːlt/",
          aile: ["salty", "salad", "salary"],
          ornek: ("Could you pass the salt, please?", "Tuzu uzatır mısın lütfen?")),
    ]
}
