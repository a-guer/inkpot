#if os(macOS)
import Foundation
import InkpotCore

/// İstenince okunan bir verinin durumu.
enum IkizYukleme: Equatable { case bekliyor, yukleniyor, hazir, hata }

/// Okunan metinden sonra gelen metin.
struct SiradakiMetin: Equatable {
    let id, t, au: String
    let w: Int
}

/// Hazır metinlerin anlama yüzdeleri; anahtarı değişince yeniden kurulur.
struct YuzdeOnbellegi {
    struct Anahtar: Equatable {
        let ogrenme, cift, kelime: Int
        let siklikVar: Bool
        let anlayislar: [UUID: MetinAnlayisi]
    }

    let anahtar: Anahtar
    let tahmin: YuzdeTahmini
    let yuzdeler: [String: Int]
}

// MARK: Açılış

extension UygulamaDurumu {
    /// Kendi metni olmayan ama hazır metin okuyan kullanıcı boş Kitaplık'ta değil, kaldığı yerde (Yol) başlar. Okunamayan veri
    /// varsa Kitaplık'ta: açılış şeridi oradadır.
    static func ilkBolum(_ bolum: Bolum, metinler: [Metin], okunanVar: Bool, okunamayanVar: Bool) -> Bolum {
        guard bolum == .kitaplik, !okunamayanVar, metinler.allSatisfy({ $0.ikizId != nil }) else { return bolum }
        return okunanVar || !metinler.isEmpty ? .yol : bolum
    }

    func ikiziBaslat() {
        guard ikizYuklemesi == nil else { return }
        ikizYuklemesi = Task { await ikiziYukle() }
    }

    /// Yol, çiftler, çift defteri, sözlük ve bantlar okundu (ya da okunamadı).
    func ikizHazir() async {
        ikiziBaslat()
        await ikizYuklemesi?.value
    }

    /// "Yeniden dene": okunamayan parçalar yeniden okunur, okunanlar bellektedir.
    func ikizYenidenDene() {
        guard yolDurumu != .yukleniyor else { return }
        yolDurumu = .yukleniyor
        let onceki = ikizYuklemesi
        ikizYuklemesi = Task {
            await onceki?.value
            await ikiziYukle()
        }
    }

    /// Parçalar birbirini beklemez; okunamayan parça günlüğe bir satır yazar, öbürleri sürer.
    private func ikiziYukle() async {
        yolDurumu = .yukleniyor
        let oncekiNot = veriNotu(await depo.okunamayanlar())
        async let yol = yoluOku()
        async let ciftler: Void = ciftListesiniOku()
        async let defter: Void = defteriOku()
        async let sozluk: Void = sozluguOku()
        async let bantlar: Void = bantlariOku()
        let (yolTamam, _, _, _, _) = await (yol, ciftler, defter, sozluk, bantlar)
        // Yol okunanlarla birlikte hazırdır: defter gelmeden bütün lambalar sönük görünürdü.
        yolDurumu = yolTamam ? .hazir : .hata
        ciftSurumu &+= 1
        kartCiftiniYenile()
        // Çift defterinin kendi dosyaları da okunamamış olabilir; kapatılmış eski not geri gelmez.
        let not = veriNotu(await depo.okunamayanlar())
        if not != oncekiNot { okunamayanVeriNotu = not }
        // Akşamın çiftleri ancak şimdi bellidir.
        await anligiYenile()
    }

    @discardableResult
    private func oku(_ ad: String, _ is_: @MainActor () async throws -> Void) async -> Bool {
        do {
            try await is_()
            return true
        } catch {
            Self.gunluk("eş/zıt verisi okunamadı (\(ad): \(error))")
            return false
        }
    }

    private func yoluOku() async -> Bool {
        await oku("yol") { self.yolListesi = try await self.ikizVerisi.yolListesi() }
    }

    private func ciftListesiniOku() async {
        await oku("çiftler") {
            let liste = try await self.ikizVerisi.ciftler()
            let arama = await Task.detached(priority: .userInitiated) { CiftArama(liste) }.value
            self.ciftListesiTumu = liste
            self.ciftArama = arama
        }
    }

    /// Yazımlarla aynı sıradan: arada yazılan bir kayıt eski anlık görüntünün altında kalmaz.
    private func defteriOku() async {
        await oku("çift defteri") { try await self.siradaYaz { (try await $0.yukle(), ()) } }
    }

    private func sozluguOku() async {
        await oku("sözlük") { self.isaretSozlugu = try await self.ikizVerisi.sozluk() }
    }

    private func bantlariOku() async {
        await oku("bantlar") { self.yuzdeBantlari = try await self.ikizVerisi.bantlar() }
    }

    // MARK: İstenince okunanlar

    func hazirListeyiYukle() async {
        guard hazirDizin == nil else { return }
        hazirDurumu = .yukleniyor
        let tamam = await oku("hazır kitaplık") {
            let liste = try await self.ikizVerisi.kitaplikListesi()
            let dizin = await Task.detached(priority: .userInitiated) { HazirDizin(liste) }.value
            if self.hazirDizin == nil { self.hazirDizin = dizin }
        }
        hazirDurumu = tamam ? .hazir : .hata
    }

    func baglantilariYukle() async {
        guard baglantilarDurumu != .hazir else { return }
        baglantilarDurumu = .yukleniyor
        let tamam = await oku("bağlantılar") { self.baglantiSatirlari = try await self.ikizVerisi.baglantilar() }
        baglantilarDurumu = tamam ? .hazir : .hata
    }

    func sayilariYukle() async {
        guard ikizSayilari == nil else { return }
        await oku("sayılar") { self.ikizSayilari = try await self.ikizVerisi.sayilar() }
    }

    /// Bellekteki kayıt; okumayı başlatmaz (görünüm gövdesinden sorulabilir).
    func hazirKayit(_ ikizId: String) -> HazirKayit? { hazirKayitlar[ikizId] }

    /// Hazır metnin bütün kaydı (çiftler, notlar, sorular); veride yoksa ya da okunamadıysa nil.
    func hazirKayitYukle(_ ikizId: String) async -> HazirKayit? {
        if let k = hazirKayitlar[ikizId] { return k }
        if let suren = kayitOkumalari[ikizId] { return await suren.value }
        let okuma = Task { () -> HazirKayit? in
            defer { kayitOkumalari[ikizId] = nil }
            do {
                guard let kayit = try await ikizVerisi.metin(ikizId) else { return nil }
                hazirKayitlar[ikizId] = kayit
                ciftSurumu &+= 1
                kartCiftiniYenile()
                return kayit
            } catch {
                Self.gunluk("eş/zıt verisi okunamadı (\(ikizId): \(error))")
                return nil
            }
        }
        kayitOkumalari[ikizId] = okuma
        return await okuma.value
    }
}

// MARK: Metinler

extension UygulamaDurumu {
    /// Kullanıcının kendi getirdiği metinler.
    var kendiMetinler: [Metin] { metinler.filter { $0.ikizId == nil } }
    /// Açılmış hazır metinler, en son açılan önce.
    var sonOkunanHazirlar: [Metin] { metinler.filter { $0.ikizId != nil } }
    /// Yolda kaldığın yer: okunmamış ilk metin; hepsi okunduysa nil.
    var yoldaKalinan: YolSatiri? { yolListesi.first { !ciftAnligi.okunduMu($0.id) } }

    /// Metni listenin başına alır: en son açılan odur.
    func metniOneAl(_ id: UUID) {
        guard var metin = metinler.first(where: { $0.id == id }) else { return }
        metin.eklenme = Date()
        metinler = [metin] + metinler.filter { $0.id != id }
        if !ekranModu { metniKaydet(id) }
    }

    /// Hazır metni kitaplığa koyar (yoksa), en son açılan yapar ve (kullanıcı bu arada başka bölüme geçmediyse) okuyucuda açar.
    /// false: metin veride yok. Veri okunamadıysa ya da metin kaydedilemediyse fırlatır.
    @discardableResult
    func hazirMetinAc(_ ikizId: String) async throws -> Bool {
        let id = ikizKimligi(ikizId), yer = bolum
        func acik() -> Bool { metinler.contains { $0.id == id } }
        let yeni = try await acik() ? nil : ikizVerisi.metniYap(ikizId, simdi: Date())
        // Beklerken ikinci bir tıklama da açmış olabilir.
        if acik() {
            metniOneAl(id)
        } else if let yeni {
            // Silinmiş metin aynı kimlikle geri gelir; yazımları yeniden serbesttir.
            silinenler.remove(id)
            if ekranModu { metinler.insert(yeni, at: 0) } else { try await kitapEkle(yeni) }
            anlayislariYakinda()
        } else {
            return false
        }
        _ = await hazirKayitYukle(ikizId)
        if bolum == yer { bolum = .oku(id) }
        return true
    }

    /// "Buraya getir": sayfanın metni kendi metinlerine eklenir ve (kullanıcı bu arada başka bölüme geçmediyse) açılır; nil.
    /// Olmazsa neden. Kitaplık'ın bağlantı alanına ve orada bekleyen adrese dokunmaz.
    func baglantidanGetir(_ b: DisBaglanti) async -> SakinNot? {
        guard !ekranModu, !ornekModu else { return SakinNotlar.ornekteKapali }
        let yer = bolum
        do throws(IceAlmaHatasi) {
            guard let url = baglantiAdresi(b.url) else { throw IceAlmaHatasi.gecersizAdres }
            switch try await WebIceAlma.al(url, tasiyici: URLSessionWebTasiyici(), gonderici: gondericiKutusu.al()) {
            case .metin(let baslik, let metni, let adres):
                let eklenen: Metin?
                do {
                    eklenen = try await metinEkle(metni, kaynak: .baglanti, baslik: baslik, adres: adres.absoluteString)
                } catch {
                    return SakinNot(simge: "exclamationmark.circle", metin: "Metin kaydedilemedi. Diskte yer olduğundan emin ol.",
                                    eylem: .yenidenDene, kendiligindenYeniden: false)
                }
                guard let metin = eklenen else { throw IceAlmaHatasi.metinYok }
                if bolum == yer { bolum = .oku(metin.id) }
                return nil
            }
        } catch {
            return Self.baglantiNotu(error)
        }
    }

    /// Yeniden denemenin işe yarayabileceği hatalarda düğme vardır. Alandaki adresin tersine kendiliğinden denenmez.
    static func baglantiNotu(_ h: IceAlmaHatasi) -> SakinNot {
        switch h {
        case .baglantiYok:
            SakinNot(simge: "wifi.slash", metin: "Bağlantı yok; internet gelince yeniden dene.", eylem: .yenidenDene, kendiligindenYeniden: false)
        case .sunucu, .acilamadi, .adresBulunamadi:
            SakinNot(simge: "exclamationmark.circle", metin: iceAlmaNotu(h), eylem: .yenidenDene, kendiligindenYeniden: false)
        case .gecersizAdres, .desteklenmeyenTur, .cokBuyuk, .metinYok, .guvenliDegil:
            SakinNot(simge: "exclamationmark.circle", metin: iceAlmaNotu(h), eylem: .yok, kendiligindenYeniden: false)
        }
    }

    /// Listede bu metinden sonra gelen: yol metninde yol, değilse hazır kitaplık. Sondaysa nil.
    func siradakiMetin(_ ikizId: String) async -> SiradakiMetin? {
        await ikizHazir()
        if let i = yolListesi.firstIndex(where: { $0.id == ikizId }) {
            return yolListesi.dropFirst(i + 1).first.map { SiradakiMetin(id: $0.id, t: $0.t, au: $0.au, w: $0.w) }
        }
        await hazirListeyiYukle()
        guard let liste = hazirDizin?.liste, let i = liste.firstIndex(where: { $0.id == ikizId }) else { return nil }
        return liste.dropFirst(i + 1).first.map { SiradakiMetin(id: $0.id, t: $0.t, au: $0.au, w: $0.w) }
    }
}

// MARK: Anlama yüzdesi

extension UygulamaDurumu {
    /// Yüzde söylenebilir mi: tarama yapılmış ya da bir kelimenin kaydı var.
    var yuzdeBiliniyor: Bool { yuzdeBilinir(anlik) }

    /// Açılmış ve bütün sayfaları çözülmüş metinde gerçek hesap, değilse ağsız tahmin; bilinmiyorsa nil.
    func hazirYuzde(_ ikizId: String) -> Int? { yuzdeleriKur()?.yuzdeler[ikizId] }

    /// Bütün hazır metinlerin yüzdesi; kullanıcının seviyesi bilinmiyorsa nil.
    func hazirYuzdeler() -> [String: Int]? { yuzdeleriKur()?.yuzdeler }

    /// Yoldaki bir durağın metinlerinin ortalaması.
    func hazirOrtalama(_ ids: [String]) -> Int? { yuzdeleriKur()?.tahmin.ortalama(ids) }

    private func yuzdeleriKur() -> YuzdeOnbellegi? {
        guard yuzdeBiliniyor else { return nil }
        let anahtar = YuzdeOnbellegi.Anahtar(ogrenme: ogrenmeSurumu, cift: ciftSurumu, kelime: kelimelerSurumu,
                                             siklikVar: siklik != nil, anlayislar: metinAnlayislari)
        if let o = yuzdeOnbellegi, o.anahtar == anahtar { return o }
        let bantlar = yuzdeBantlari ?? BantTablosu(sinirlar: [], metinler: [:])
        let tahmin = YuzdeTahmini(bantlar: bantlar, anlik: anlik, siklik: siklik)
        var yuzdeler: [String: Int] = [:]
        for id in bantlar.metinler.keys { yuzdeler[id] = tahmin.yuzde(id) }
        for m in metinler {
            if let ikizId = m.ikizId, let a = metinAnlayislari[m.id], a.toplamSayfa > 0, a.cozulenSayfa == a.toplamSayfa,
               let gercek = a.anlayis.yuzde { yuzdeler[ikizId] = gercek }
        }
        let yeni = YuzdeOnbellegi(anahtar: anahtar, tahmin: tahmin, yuzdeler: yuzdeler)
        yuzdeOnbellegi = yeni
        return yeni
    }
}

// MARK: Çiftler

extension UygulamaDurumu {
    /// Bu akşam sorulacak kelime ve çiftler (kasabanın rozeti).
    var aksamSayisi: Int { anlik.sonukler.count + aksamCiftleri.count }

    /// Kasabanın kartı için.
    var tekrarOzeti: TekrarOzeti {
        tekrarOzetiOnbellegi.ozet(ciftAnligi, surum: ciftSurumu, simdi: Date(), takvim: .autoupdatingCurrent)
    }

    /// Çift defterine yazım, öğrenme sinyalleriyle aynı sırada (yedek ikisini de bekler). Öğrenme defterinin kapalı olması onu
    /// durdurmaz; hata görevden fırlar. Çağıran ekran modunda yazmaz.
    func siradaGorev<S: Sendable>(_ is_: @escaping @Sendable (CiftDefteri) async throws -> (CiftAnligi, S)) -> Task<S, any Error> {
        let onceki = sinyalGorevi
        let defter = ciftDefteri
        let gorev = Task { () async throws -> S in
            await onceki?.value
            let (yeni, sonuc) = try await is_(defter)
            ciftAnligi = yeni
            ciftSurumu &+= 1
            return sonuc
        }
        sinyalGorevi = Task { _ = await gorev.result }
        return gorev
    }

    func siradaYaz<S: Sendable>(_ is_: @escaping @Sendable (CiftDefteri) async throws -> (CiftAnligi, S)) async throws -> S {
        try await siradaGorev(is_).value
    }

    /// "Okudum": yolun lambası yanar, metnin çiftleri tekrara girer. Yazılamazsa fırlatır.
    func metniOkudum(_ ikizId: String, sonuc: AlistirmaSonucu) async throws {
        guard !ekranModu else { return }
        let simdi = Date()
        try await siradaYaz { (try await $0.okundu(ikizId, sonuc: sonuc, simdi: simdi), ()) }
        await anligiYenile()
    }

    /// Kullanıcının kendi metnindeki bütün çiftler; arka planda, metin başına bir kez bulunur. Hazır metinde boş. Tekrarda olanlar
    /// süzülmez (`CiftAnligi.tekrardaOlmayanlar`).
    func kendiCiftleri(_ metin: Metin) async -> [MetinGrubu] {
        guard metin.ikizId == nil else { return [] }
        if let suren = kendiCiftGorevleri[metin.id] { return await suren.value }
        await ikizHazir()
        guard let sozluk = isaretSozlugu else { return [] }
        let gorev = kendiCiftGorevleri[metin.id] ?? Task.detached(priority: .utility) {
            metin.sayfalar.flatMap { otomatikIsaretle(belirtecle($0), sozluk: sozluk).ciftler }
        }
        kendiCiftGorevleri[metin.id] = gorev
        return await gorev.value
    }

    /// Çiftler tekrara girer, ilk sıraları yarın gelir. Eklenen çift sayısı. Yazılamazsa fırlatır.
    @discardableResult
    func ciftleriAksamaKat(_ g: [MetinGrubu]) async throws -> Int {
        let yeni = ciftAnligi.tekrardaOlmayanlar(g)
        guard !ekranModu, !yeni.isEmpty else { return 0 }
        let simdi = Date()
        let sayi = try await siradaYaz { defter in
            let (anlik, eklenen) = try await defter.ekle(yeni, lvl: nil, simdi: simdi)
            return (anlik, eklenen)
        }
        await anligiYenile()
        return sayi
    }

    /// Yürüyüşteki çiftin cevabı.
    func ciftCevabi(_ kimlik: String, hatirladi: Bool) {
        guard !ekranModu else { return }
        let simdi = Date()
        let yazim = siradaGorev { (try await $0.cevap(kimlik, hatirladi: hatirladi, simdi: simdi), ()) }
        Task {
            do { try await yazim.value } catch { Self.gunluk("çiftin cevabı yazılamadı (\(error))") }
            await anligiYenile()
        }
    }

    /// ⌘E açık mı: okuyucuda ve üstünde kipsel kart yokken.
    var ciftlerDegisebilir: Bool { okunanMetin != nil && !kartKipselAcik && !ilkAcilisGorunur }

    func ciftleriDegistir() {
        if ciftlerDegisebilir { ciftlerGorunur.toggle() }
    }

    // MARK: Akşamın paylaşılması

    /// Akşamın sınırını kelimelerle çiftler arasında böler. Dönen anlığın `sonukler`i yürüyüşe giren kelimelerdir.
    func aksamiBol(_ ham: OgrenmeAnligi, secim: [KelimeAnahtari]) -> (anlik: OgrenmeAnligi, ciftler: [CiftGrubu], pay: CiftPayi) {
        let simdi = Date(), takvim = Calendar.autoupdatingCurrent
        let gun = Zamanlayici.gun(simdi, takvim: takvim)
        let ciftler = ciftAnligi.sirasiGelenler(simdi: simdi, takvim: takvim, sinir: aksamCiftYeri(secilen: secim.count))
        let onceki = aksamCiftPayi.flatMap { $0.gun == gun ? $0.sayi : nil } ?? 0
        let pay = aksamiPaylastir(secilenler: secim, sonukler: ham.sonukler, siradakiCift: ciftler.count, oncekiPay: onceki)
        var anlik = ham
        anlik.sonukler = pay.sonukler
        return (anlik, ciftler, CiftPayi(gun: gun, sayi: pay.cift))
    }

    func aksamPayiniSakla(_ pay: CiftPayi) {
        guard pay != aksamCiftPayi else { return }
        aksamCiftPayi = pay
        if !ekranModu, !ornekModu { Ayarlar.aksamCiftPayiniYaz(pay) }
    }

    // MARK: Kart

    /// Açık kartın kelimesinin metindeki biçimi.
    var kartYuzeyi: String? { kartIstegi?.yuzey }

    /// Açık kartın eş/zıt bölümünü isteğinden kurar (istek, veri ya da metnin kaydı değişince).
    func kartCiftiniYenile() {
        guard let i = kartIstegi, acikKart == i.anahtar else { return }
        let yeni = kartCiftiBul(lemma: i.anahtar.lemma, yuzey: i.yuzey, isaret: i.isaret,
                                kayit: okunanMetin?.ikizId.flatMap { hazirKayitlar[$0] }, dizin: ciftAnligi.dizin)
        if yeni != kartCifti { kartCifti = yeni }
    }

    /// Kartın eş/zıt bölümünde basılan sözcüğün kartı. Kartı daha önce yapılmış anlam yeğlenir; yoksa türü grubundan bilinir ve
    /// kart resim de ister.
    func ciftKartiAc(_ sozcuk: String, _ g: KartCiftGrubu) async {
        // Açık kartın kelimesi grupta yazmaz ama aynı yandadır.
        let kendi = acikKart?.lemma
        let es = (kendi.map { k in g.es.contains(k) ? [] : [k] } ?? []) + g.es
        let grup = KartCiftGrubu(k: g.k, yan: g.yan, es: es, zit: g.zit, esAnlam: g.esAnlam, zitAnlam: g.zitAnlam, not: g.not)
        let cumle = KartCiftleri.cumle(sozcuk, grup, dil: uygulamaDili)
        let yapilmis = [1, 0, 2].compactMap { kelimeler[KelimeAnahtari(lemma: sozcuk, anlamNo: $0)] }.first { $0.kart != nil }
        if let yapilmis {
            return await kartAc(yapilmis.id, tur: yapilmis.tur, cumle: cumle, cozumlu: yapilmis.turBiliniyor, yuzey: sozcuk)
        }
        let tur = isaretSozlugu?.tur(sozcuk, komsular: (es + g.zit).filter { $0 != sozcuk })
        await kartAc(KelimeAnahtari(lemma: sozcuk, anlamNo: 1), tur: tur ?? .diger, cumle: cumle, cozumlu: tur != nil, yuzey: sozcuk)
    }
}

// MARK: Ekran görüntüleri

extension UygulamaDurumu {
    /// Örnek kitaplığın geçici deposunda yolun ilk metinleri geçen hafta okunmuş gibi: lambaları yanar, çiftlerinin sırası
    /// gelmiştir. `acilacak` okunmamış kalır. Yalnız ekran modunda ve örnek kitaplıkta: kullanıcının klasörüne yazılmaz.
    func ekranIkizKur(acilacak: String? = nil) async {
        guard ekranModu, ornekModu else { return }
        await ikizHazir()
        let gun: TimeInterval = 86_400
        let okunacak = yolListesi.prefix(3).filter { $0.id != acilacak }
        do {
            for (i, satir) in okunacak.enumerated() {
                let tarih = Date().addingTimeInterval(-Double(12 - 2 * i) * gun)
                try await siradaYaz { defter in
                    (try await defter.okundu(satir.id, sonuc: AlistirmaSonucu(dogru: 3, cevaplanan: 4), simdi: tarih), ())
                }
            }
        } catch {
            Self.gunluk("ekran: çift defteri kurulamadı (\(error))")
        }
        await anligiYenile()
    }

    /// Hazır kitaplığın "son açtıkların" sırası dolu görünsün: yolun ilk iki metni açılmış gibi, yalnız bellekte.
    func ekranHazirlariAc() async {
        guard ekranModu, ornekModu else { return }
        for satir in yolListesi.prefix(2) {
            if let m = try? await ikizVerisi.metniYap(satir.id, simdi: Date()), !metinler.contains(where: { $0.id == m.id }) {
                metinler.insert(m, at: 0)
            }
        }
    }

    /// `kart-cift`: açık hazır metindeki ilk "big"in kartı, eş/zıt bölümüyle. Kartın içeriği ve resmi bellektedir; resim örnek
    /// kitaplığın evidir.
    func ekranCiftKartiGoster() -> KelimeAnahtari? {
        guard ekranModu, let metin = okunanMetin, let sayfa = metin.sayfalar.first else { return nil }
        let belirtecler = belirtecle(sayfa)
        guard let sira = belirtecler.firstIndex(where: { $0.metin == "big" }) else { return nil }
        let anahtar = KelimeAnahtari(lemma: "big", anlamNo: 1)
        let resim = kelimeler[KelimeAnahtari(lemma: "house", anlamNo: 1)]?.guncelCizim
        let kart = KartIcerigi(anlam: "büyük", aha: "big bang: büyük patlama", okunus: "/bɪɡ/", aile: ["bigger", "biggest"],
                               ornek: Ornek(en: "I live in a big house.", tr: "Büyük bir evde yaşıyorum."))
        kelimeler[anahtar] = KelimeKaydi(id: anahtar, tur: .sifat, kart: kart, cizimler: resim.map { [$0] } ?? [], eklenme: Date(),
                                         turBelli: true)
        let sayfadaki = sayfaCiftleri(kayit: metin.ikizId.flatMap { hazirKayit($0) }, metin: metin, sayfa: 0,
                                      belirtecler: belirtecler, sozluk: isaretSozlugu)
        kartGoster(anahtar, tur: .sifat, yuzey: "big", isaret: sozcukIsareti(sayfadaki, belirtecler: belirtecler, sira: sira))
        return anahtar
    }
}
#endif
