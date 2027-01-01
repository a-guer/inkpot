import Testing
@testable import InkpotCore

@Suite struct KartCiftleriTests {
    private let dil = IngilizceIsaret()
    private let buyuk = CiftGrubu(k: "big|small", a: ["big", "large", "huge"], b: ["small", "little"], ta: "büyük", tb: "küçük", lvl: "A1", n: "not")

    private func kart(_ g: [YanliGrup]) -> KartCifti { KartCifti(gruplar: g, turkce: nil, ifade: nil) }
    private func gruplar(_ g: [YanliGrup], _ sozler: [String]) -> [KartCiftGrubu] { KartCiftleri.gruplar(kart(g), sozler: sozler, dil: dil) }

    @Test func gruplarYanaGore() {
        #expect(gruplar([YanliGrup(grup: buyuk, yan: .a)], ["big", "Big"]) == [
            KartCiftGrubu(k: "big|small", yan: .a, es: ["large", "huge"], zit: ["small", "little"], esAnlam: "büyük", zitAnlam: "küçük", not: "not"),
        ])
        #expect(gruplar([YanliGrup(grup: buyuk, yan: .b)], ["small"]) == [
            KartCiftGrubu(k: "big|small", yan: .b, es: ["little"], zit: ["big", "large", "huge"], esAnlam: "küçük", zitAnlam: "büyük", not: "not"),
        ])
        // Çekimli biçimin tabanı eş anlamlı sayılmaz.
        #expect(gruplar([YanliGrup(grup: buyuk, yan: .a)], ["bigger"])[0].es == ["large", "huge"])
        #expect(KartCiftleri.gruplar(nil, sozler: ["x"], dil: dil).isEmpty && KartCiftleri.acikGrup == 2)
    }

    @Test func yeniSozKatmayanGrupYok() {
        func g(_ k: String, _ a: [String], _ b: [String], n: String? = nil) -> YanliGrup {
            YanliGrup(grup: CiftGrubu(k: k, a: a, b: b, ta: "büyük", tb: "", lvl: "A1", n: n), yan: .a)
        }
        #expect(gruplar([YanliGrup(grup: buyuk, yan: .a), g("x", ["big", "large"], ["little"]), g("y", ["big", "large"], ["tiny"])], ["big"]).map(\.k) == ["big|small", "y"])
        // Gösterecek sözü olmayan grup, notu yoksa atılır.
        let yalniz = gruplar([g("x", ["big"], []), g("y", ["big"], [], n: "not"), g("z", ["big", "great"], [])], ["big"])
        #expect(yalniz.map(\.k) == ["y", "z"] && yalniz[1].zitAnlam == nil)
    }

    @Test func baslikIcindekineGore() {
        func g(_ es: [String], _ zit: [String]) -> KartCiftGrubu { KartCiftGrubu(k: "\(es)\(zit)", yan: .a, es: es, zit: zit) }
        #expect([[g(["a"], []), g([], ["b"])], [g(["a"], [])], [g([], ["b"])], [g([], [])]].map(KartCiftleri.baslik) == ["Eş ve zıt", "Eş anlamlısı", "Zıddı", "Kullanımı"])
    }

    @Test func baglamCumlesi() {
        let g = KartCiftGrubu(k: "hot|cold", yan: .a, es: ["hot", "warm"], zit: ["cold", "cool"], esAnlam: "sıcak", zitAnlam: "soğuk")
        #expect(KartCiftleri.cumle("hot", g, dil: dil) == "hot (sıcak), opposite of cold, similar to warm")
        #expect(KartCiftleri.cumle("cool", g, dil: dil) == "cool (soğuk), opposite of hot, similar to cold")
        #expect(KartCiftleri.cumle("ask", KartCiftGrubu(k: "ask|", yan: .a, es: ["ask"], zit: []), dil: dil) == "ask")
    }

    // MARK: kartCiftiBul

    private let isik = CiftGrubu(k: "light|dark", a: ["light", "bright"], b: ["dark"], ta: "aydınlık, açık", tb: "karanlık", lvl: "A1", m: ["x"])
    private let hafif = CiftGrubu(k: "light|heavy", a: ["light"], b: ["heavy"], ta: "hafif", tb: "ağır", lvl: "A2")
    private var dizin: CiftDizini { CiftDizini(gruplar: [isik, hafif], sozluk: IsaretSozlugu("A1|v|burn|freeze|yanmak|donmak\n", dil: dil)) }

    private func bul(_ lemma: String, _ yuzey: String? = nil, _ isaret: SozcukIsareti? = nil, _ kayit: HazirKayit? = nil) -> KartCifti? {
        kartCiftiBul(lemma: lemma, yuzey: yuzey, isaret: isaret, kayit: kayit, dizin: dizin)
    }

    @Test func isaretAnlamiOneAlir() throws {
        let yalin = try #require(bul("light"))
        #expect(yalin.gruplar.map(\.grup.k) == ["light|dark", "light|heavy"] && yalin.veriAnlami == "aydınlık, açık" && yalin.ifade == nil)
        let isaretli = try #require(bul("light", "Light", .grup(MetinGrubu(a: ["light"], b: ["heavy"], ta: "hafif", tb: "ağır"), .a, obek: nil)))
        #expect(isaretli.gruplar.map(\.grup.k) == ["light|heavy", "light|dark"] && isaretli.turkce == "hafif" && isaretli.gruplar[0].grup.lvl == "A2")
        #expect(bul("river") == nil && bul("burning")?.turkce == "yanmak")
    }

    @Test func metninGrubuOrtaktakiyleBirlesir() throws {
        // Anlam yakınsa ortak listenin sözleri katılır; değilse metindeki gibi kalır.
        let kayit = HazirKayit(id: "m", t: "T", lvl: "B1", p: [], g: [MetinGrubu(a: ["light"], b: ["dark", "black"], ta: "açık (renk)", tb: "koyu", n: "not")])
        let g = try #require(bul("light", nil, nil, kayit)).gruplar
        #expect(g.count == 2 && g[0] == YanliGrup(grup: CiftGrubu(k: "light|dark", a: ["light", "bright"], b: ["dark", "black"], ta: "açık (renk)", tb: "koyu", lvl: "B1", m: ["m"], n: "not"), yan: .a))
        let uzak = HazirKayit(id: "m", t: "T", lvl: "B1", p: [], g: [MetinGrubu(a: ["light"], b: ["dark"], ta: "neşeli", tb: "karanlık")])
        #expect(bul("light", nil, nil, uzak)?.gruplar[0].grup.a == ["light"])
        // Yanları ters grup metindeki yönüyle kalır: kartın rengi sayfadaki izle aynıdır.
        let ters = HazirKayit(id: "m", t: "T", lvl: "B1", p: [], g: [MetinGrubu(a: ["dark"], b: ["light"], ta: "karanlık", tb: "aydınlık")])
        #expect(bul("light", nil, nil, ters)?.gruplar.first == YanliGrup(grup: CiftGrubu(k: "light|dark", a: ["dark"], b: ["light", "bright"], ta: "karanlık", tb: "aydınlık", lvl: "B1", m: ["m"]), yan: .b))
        #expect(bul("light", nil, nil, ters)?.gruplar.map(\.grup.k) == ["light|dark", "light|heavy"])
    }

    /// Sözleri ortak bir grupta geçen ama başka anlamdaki grup onun yerine geçmez: ortak grup da kartta kalır.
    @Test func baskaAnlamdakiGrupOrtaktakiniGizlemez() throws {
        let akil = CiftGrubu(k: "foolish|wise", a: ["foolish", "stupid"], b: ["wise", "sensible"], ta: "akılsız", tb: "akıllı", lvl: "A2")
        let g = MetinGrubu(a: ["sensible"], b: ["foolish"], ta: "mantıklı", tb: "saçma")
        let c = try #require(kartCiftiBul(lemma: "foolish", yuzey: nil, isaret: .grup(g, .b, obek: nil), kayit: nil, dizin: CiftDizini(gruplar: [akil], sozluk: nil)))
        #expect(c.turkce == "saçma" && c.gruplar == [YanliGrup(grup: CiftGrubu(k: "sensible|foolish", a: ["sensible"], b: ["foolish"], ta: "mantıklı", tb: "saçma", lvl: ""), yan: .b),
                                                    YanliGrup(grup: akil, yan: .a)])
    }

    /// Ortak listede olmayan grup, aynı adlı sözlük grubunun sözlerini alır.
    @Test func sozlukGrubuDaKatilir() throws {
        let d = CiftDizini(gruplar: [], sozluk: IsaretSozlugu("A1|n|buyer,customer|seller|alıcı|satıcı\n", dil: dil))
        let c = try #require(kartCiftiBul(lemma: "seller", yuzey: nil, isaret: .grup(MetinGrubu(a: ["buyer"], b: ["seller"], ta: "alıcı", tb: "satıcı"), .b, obek: nil), kayit: nil, dizin: d))
        #expect(c.gruplar.map(\.grup.a) == [["buyer", "customer"]])
    }

    /// Plaatje'nin eş grupları `kapot~stuk` kimliklidir: metindeki ile ortak listedeki tek grupta birleşir.
    @Test func esGrupTekKalir() {
        let d = CiftDizini(gruplar: [CiftGrubu(k: "kapot~stuk", a: ["stuk", "kapot", "defect"], b: [], ta: "bozuk", tb: "", lvl: "A2")], sozluk: nil)
        let g = MetinGrubu(a: ["kapot", "stuk"], b: [], ta: "bozuk", tb: "")
        let kayit = HazirKayit(id: "m", t: "T", lvl: "A1", p: [], g: [g])
        let c = kartCiftiBul(lemma: "kapot", yuzey: nil, isaret: .grup(g, .a, obek: nil), kayit: kayit, dizin: d)
        #expect(c?.gruplar.map(\.grup.k) == ["kapot~stuk"] && c?.gruplar.first?.grup.a == ["kapot", "stuk", "defect"])
        #expect(KartCiftleri.gruplar(c, sozler: ["kapot"], dil: dil).map(\.es) == [["stuk", "defect"]])
    }

    @Test func notVeObek() throws {
        let kayit = HazirKayit(id: "m", t: "T", lvl: "A1", p: [], v: [SozNotu(soz: "hat", turkce: "şapka"), SozNotu(soz: "get burnt", turkce: "yanmak")])
        #expect(bul("hat", "Hat", nil, kayit) == KartCifti(gruplar: [], turkce: "şapka", ifade: nil))
        let obek = try #require(bul("get", "get", .not(SozNotu(soz: "get burnt", turkce: "yanmak"), obek: "get badly burnt"), kayit))
        #expect(obek.ifade == "get burnt" && obek.veriAnlami == "get burnt: yanmak")
        // Notun sözünde geçmeyen sözcükte metindeki öbek.
        #expect(bul("river", nil, .not(SozNotu(soz: "get burnt", turkce: "yanmak"), obek: "by the river"))?.ifade == "by the river")
        // Grup işaretliyse nota bakılmaz.
        let g = SozcukIsareti.grup(MetinGrubu(a: ["hat"], b: [], ta: "başlık", tb: ""), .a, obek: nil)
        #expect(bul("hat", nil, g, kayit)?.turkce == "başlık")
    }
}
