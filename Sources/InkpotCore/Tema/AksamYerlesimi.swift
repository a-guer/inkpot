#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Akşam'ın bütün bölümlerde ortak iskeleti: üst satır, altta rıhtım çubuğu (dock), arada içerik (pt).
/// Ölçülmemiş, sonsuz ya da en küçük pencereden (900×600) küçük boyut o kenarda en küçüğe tamamlanır; bütün
/// `Aksam…` yerleşimleri ve sahne aynı kuralı buradan alır.
public struct AksamKabuk: Equatable, Sendable {
    public static let enKucuk = CGSize(width: 900, height: 600)

    /// Güvenli kılınmış pencere boyutu.
    public let boyut: CGSize
    /// Ad ve düğmeler: 24 kenar, 18 üst, 44 yükseklik. Sol ucunda pencerenin kendi düğmeleri durur; ad
    /// `adSol`'dan başlar.
    public let ustSatir: CGRect
    /// Uygulama adının sol kenarı: pencere düğmelerinin (24–76) sağı.
    public static let adSol: CGFloat = 96
    /// Rıhtım çubuğunun yeri: ortada, alttan 20, 64 yüksek. 592 genişlik beş kapsülündür (900'e de sığar);
    /// görünüm kendi genişliğiyle ortalayabilir, yerleşimler yalnız yüksekliğine dayanır.
    public let dock: CGRect
    /// Üst satırla rıhtım çubuğu arasında panele kalan yer (üstte 22, altta 14 boşluk, yanlarda 24).
    public let icerik: CGRect

    public init(boyut ham: CGSize) {
        func kenar(_ x: CGFloat, _ enAz: CGFloat) -> CGFloat { x.isFinite ? min(max(x, enAz), 20_000) : enAz }
        let g = kenar(ham.width, Self.enKucuk.width), y = kenar(ham.height, Self.enKucuk.height)
        boyut = CGSize(width: g, height: y)
        ustSatir = CGRect(x: 24, y: 18, width: g - 48, height: 44)
        dock = CGRect(x: (g - 592) / 2, y: y - 84, width: 592, height: 64)
        icerik = CGRect(x: 24, y: 84, width: g - 48, height: y - 182)
    }

    /// Kasaba'nın caddesi sonundan kaç adım önce biter: en yakın tezgâhın tabanı alttaki kartın (rıhtım çubuğunun 24
    /// üstünde, 76 yüksek) üstünde kalsın.
    public var kasabaYolSonu: Double {
        let H = Double(boyut.height), kartUstu = Double(dock.minY) - 24 - 76
        // `KasabaDuzeni`: tabanın yeri `H / 900 × (470 + 380 k)`, ölçek `k = 0,72^d`.
        let k = min(max(((kartUstu - 8) * 900 / H - 470) / 380, 0.3), 1)
        return log(k) / log(KasabaDuzeni.perspektif)
    }

    /// Taslağa (1440×900) göre büyüme: iki kenar da büyüdükçe, 1 ile `enCok` arasında.
    func buyume(enCok: CGFloat) -> CGFloat { aksamKirp(min(boyut.width / 1440, boyut.height / 900), 1, enCok) }
}

// MARK: - Kitaplık

/// Kitaplık sokağındaki bir metnin evi. `x`'ler kayan içeriğin, `y`'ler pencerenin koordinatındadır.
public struct AksamSokakEvi: Equatable, Sendable, Identifiable {
    /// Metnin listedeki sırası; metnin kimliği **değildir**. Boy, çatı ve renk sıraya bağlıdır: başa metin
    /// eklenince hepsi kayar. Görünüm `ForEach`'te metnin kendi kimliğini kullanmalıdır.
    public let id: Int
    public let govde: CGRect
    public let cati: AksamCatiTuru
    /// Duvar rengi (`0xRRGGBB`).
    public let renk: UInt32
    /// Çatıdaki yuvarlak resim (taslakta 74); 4 × `olcek` krem halka bunun dışına çizilir.
    public let madalyon: CGRect
    /// Tabana binen cam levha (taslakta 206×134).
    public let levha: CGRect
    /// Evin ayrıntı ölçeği (`AksamEvi.olcek`).
    public let olcek: CGFloat
    /// Çatı, madalyon halkası ve levha dahil; tıklama alanı. Komşu evlerinki çakışmaz.
    public let cerceve: CGRect

    /// Evin çizimi: 12 pencerenin `yananPencere(yuzde:)` kadarı yanık.
    public func ev(yuzde: Int?) -> AksamEvi {
        AksamEvi(govde: govde, cati: cati, yanan: yananPencere(yuzde: yuzde), olcek: olcek, tohum: UInt64(id) &+ 1)
    }
}

/// Kitaplık'ın sokağı: her metin bir ev. Başlık, madalyonlar, levhalar ve rıhtım çubuğu hiçbir pencerede
/// çakışmaz; alçak pencerede başlık küçülür ve evler kısalır, büyükte sokak en çok 1,5 kat büyür.
public struct AksamSokagi: Equatable, Sendable {
    public let boyut: CGSize
    /// Genişlik ölçeği (1–1,5): levha yazısı ve köşeleri bununla büyütülür.
    public let olcek: CGFloat
    /// Evlerin boy ve ayrıntı ölçeği; alçak pencerede 1'in altına iner.
    public let dikeyOlcek: CGFloat
    /// Levhada başlığa sığan satır (17 × `olcek` pt Literata, 14 iç boşluk, altta sayfa ve yüzde): 3, alçak
    /// pencerede 2. Uzun başlık burada kesilir (`lineLimit`).
    public let levhaBaslikSatiri: Int
    /// Evlerin bastığı çizgi; sahnenin ufku da budur.
    public let taban: CGFloat
    /// "Bu akşam hangi kapıyı çalalım?" (tek satır); evlerle kaymaz.
    public let baslik: CGRect
    public let baslikPunto: CGFloat
    /// Başlığın altındaki tek satır açıklama.
    public let altBaslik: CGRect
    public let altBaslikPunto: CGFloat
    public let evler: [AksamSokakEvi]
    /// Yatay kayan içeriğin genişliği; evler sığıyorsa pencere genişliği.
    public let icerikGenisligi: CGFloat
    /// Evler pencereye sığmıyor, sokak yatay kayar.
    public let kayar: Bool

    /// Evler arası adım ve ilk evin sol kenarı.
    private let adim: CGFloat
    private let ilk: CGFloat

    static let boylar: [CGFloat] = [330, 290, 350, 300, 320, 280]

    /// `metinSayisi` negatifse 0; metin yokken `evler` boştur, başlığın yeri değişmez.
    public init(metinSayisi: Int, boyut ham: CGSize) {
        let kabuk = AksamKabuk(boyut: ham)
        let g = kabuk.boyut.width, y = kabuk.boyut.height
        let n = max(0, metinSayisi)
        let b = kabuk.buyume(enCok: 1.5)
        // 600'de sıkışık, 900'den itibaren taslaktaki gibi.
        let t = aksamKirp((y - 600) / 300, 0, 1)
        func ara(_ sikisik: CGFloat, _ tam: CGFloat) -> CGFloat { sikisik + (tam - sikisik) * t }

        let levhaBoyu = ara(108, 134) * b
        // Satır 25, iç boşluk 28, alt satır 20 pt.
        levhaBaslikSatiri = levhaBoyu / b >= 3 * 25 + 48 ? 3 : 2
        let levhaUstu = kabuk.dock.minY - 4 - levhaBoyu
        let taban = levhaUstu + ara(14, 22) * b

        let yazi = min(b, 1.25)
        baslikPunto = ara(32, 44) * yazi
        altBaslikPunto = ara(15, 18) * yazi
        let baslikUstu = ara(76, 88)
        let baslikBoyu = baslikPunto * 1.5, altBoy = altBaslikPunto * 1.3
        let altUst = baslikUstu + baslikBoyu + ara(6, 8)

        // En uzun ev (350) ve çatısı (78) alt başlıkla taban arasına sığar.
        let enUzun = (Self.boylar.max() ?? 350) + AksamEvi.catiBoyu(.uc)
        let k = min(b, (taban - (altUst + altBoy + 12)) / enUzun)

        let en = 206 * b, adim = 220 * b
        func sokakEni(_ n: Int) -> CGFloat { n == 0 ? 0 : CGFloat(n) * adim - 14 * b }
        kayar = sokakEni(n) + 48 > g
        let ilk = kayar ? Self.kayanIlk(genislik: g, adim: adim, en: en) : (g - sokakEni(n)) / 2
        // Başlık ilk evle hizalı; altıdan az evde altı evlik sokağın yerinde durur ki metin eklenince oynamasın.
        let bx = kayar || n >= 6 ? ilk
            : (sokakEni(6) + 48 > g ? Self.kayanIlk(genislik: g, adim: adim, en: en) : (g - sokakEni(6)) / 2)
        baslik = CGRect(x: bx, y: baslikUstu, width: g - 2 * bx, height: baslikBoyu)
        altBaslik = CGRect(x: bx, y: altUst, width: g - 2 * bx, height: altBoy)
        icerikGenisligi = kayar ? sokakEni(n) + 2 * ilk : g

        evler = (0..<n).map { i in
            let x = ilk + CGFloat(i) * adim
            let h = Self.boylar[i % Self.boylar.count] * k
            let govde = CGRect(x: x, y: taban - h, width: en, height: h)
            let cati: AksamCatiTuru = i % 2 == 0 ? .uc : .duz
            let cap = 74 * k
            // Halka dahil 70, üçgen çatının tepesi 78.
            let tepe = max(AksamEvi.catiBoyu(cati), 70) * k
            let levha = CGRect(x: x, y: levhaUstu, width: en, height: levhaBoyu)
            return AksamSokakEvi(id: i, govde: govde, cati: cati, renk: AksamBoya.duvarlar[i % AksamBoya.duvarlar.count],
                                 madalyon: CGRect(x: govde.midX - cap / 2, y: govde.minY - 66 * k, width: cap, height: cap),
                                 levha: levha, olcek: k,
                                 cerceve: CGRect(x: x - 5 * k, y: govde.minY - tepe, width: en + 10 * k,
                                                 height: levha.maxY - govde.minY + tepe))
        }
        boyut = kabuk.boyut
        olcek = b
        dikeyOlcek = k
        self.taban = taban
        self.adim = adim
        self.ilk = ilk
    }

    /// Kayan sokakta ilk evin sol kenarı (taslakta 66). Pencerenin sağında kesilen ev, devamı olduğunu söyleyecek kadar
    /// görünür: ne ince bir şerit ne de neredeyse tam ev. Kenar bunun için 24'ten başlayarak biraz oynar.
    private static func kayanIlk(genislik g: CGFloat, adim: CGFloat, en: CGFloat) -> CGFloat {
        func gorunen(_ ilk: CGFloat) -> CGFloat {
            let x = (g - ilk).truncatingRemainder(dividingBy: adim)
            return x > en ? 0 : x   // iki evin arasındaki boşluk: hiç ev kesilmez
        }
        let enAz = 0.2 * en, enCok = 0.9 * en
        func iyi(_ ilk: CGFloat) -> Bool { (enAz...enCok).contains(gorunen(ilk)) }
        if iyi(66) { return 66 }
        // En az oynayan kenar.
        let enSag = max(36, 0.35 * adim - 40)
        for d in stride(from: CGFloat(2), through: max(42, enSag), by: 2) {
            if d <= 42, iyi(66 - d) { return 66 - d }
            if d <= enSag, iyi(66 + d) { return 66 + d }
        }
        return 66
    }

    /// Başlığın ve açıklamanın yazısının kapladığı yer (kutuları pencere boyunca uzanır): yıldızlar buraya düşmez.
    var yaziYeri: CGRect {
        CGRect(x: baslik.minX - 6, y: baslik.minY, width: 17.5 * baslikPunto + 12, height: altBaslik.maxY - baslik.minY)
    }

    /// Yatay kayma `kayma` iken (içeriğin sol kenarı pencerenin `kayma` pt solunda) penceredeki evlerin sıraları;
    /// çok metinde yalnız bunlar çizilir. Sayı olmayan kayma 0 sayılır; sokağın dışında boş aralık.
    public func gorunenler(kayma: CGFloat) -> Range<Int> {
        let k = kayma.isNaN ? 0 : aksamKirp(kayma, -1e9, 1e9)
        let n = evler.count, sacak = 5 * dikeyOlcek
        func sira(_ x: CGFloat) -> Int { min(max(Int((x / adim).rounded(.down)) + 1, 0), n) }
        let bas = sira(k - ilk - 206 * olcek - sacak)
        return bas..<max(bas, sira(k + boyut.width - ilk + sacak))
    }
}

// MARK: - Oku

/// Oku'nun okuma paneli ve kelime kartı (pt). **Geniş** (≥ 1080): kart metnin yanında; kapalıyken panel aynı
/// genişlikte ortadadır (yanında önizleme duracaksa `kartAcik: true` ile çağrılır: panel hiç kaymaz). **Dar**: panel tam genişlik, kart
/// onun üstünde kipsel katman. İkisi de üst satırla rıhtım çubuğu arasında kalır, uzun içerik içinde kayar.
public struct AksamOkuYerlesimi: Equatable, Sendable {
    /// Kartın metnin yanına sığdığı en küçük pencere genişliği.
    public static let genisSiniri: CGFloat = 1080

    public let genis: Bool
    public let panel: CGRect
    /// Kart; kapalıyken `nil`.
    public let kart: CGRect?
    /// Kartın açıkken duracağı yer, kapalıyken de bilinir (sağdan giriş geçişi için).
    public let kartYeri: CGRect
    /// Kart açık ve panelin üstünde kipsel katman (dar pencere).
    public let kartKatman: Bool
    /// Karttaki yuvarlak resmin çapı (taslakta 256); alçak pencerede küçülür, en az 120.
    public let kartResimCapi: CGFloat
    /// Panelde metnin iki yanındaki boşluk (taslakta 56); metin sütunu 760 pt'yi geçmez.
    public let panelYanBoslugu: CGFloat

    public init(boyut ham: CGSize, kartAcik: Bool) {
        let kabuk = AksamKabuk(boyut: ham)
        let g = kabuk.boyut.width
        // Çok yüksek pencerede panel 1100'de durur, ortalanır.
        let boy = min(kabuk.icerik.height, 1100)
        let ust = kabuk.icerik.midY - boy / 2
        let b = kabuk.buyume(enCok: 1.25)
        genis = g >= Self.genisSiniri
        let panelEni: CGFloat, kartEni: CGFloat
        if genis {
            // 1080'de 24 kenar ve 20 ara, 1440'ta taslaktaki 96 ve 32.
            let t = aksamKirp((g - Self.genisSiniri) / 360, 0, 1)
            let grup = min(g - 2 * (24 + 72 * t), 1248 * b)
            let ara = (20 + 12 * t) * b
            panelEni = (grup - ara) * 700 / 1216
            kartEni = (grup - ara) * 516 / 1216
            let sol = (g - grup) / 2
            kartYeri = CGRect(x: sol + grup - kartEni, y: ust, width: kartEni, height: boy)
            panel = CGRect(x: kartAcik ? sol : (g - panelEni) / 2, y: ust, width: panelEni, height: boy)
        } else {
            panelEni = g - 48
            kartEni = min(516, panelEni - 48)
            kartYeri = CGRect(x: (g - kartEni) / 2, y: ust, width: kartEni, height: boy)
            panel = CGRect(x: 24, y: ust, width: panelEni, height: boy)
        }
        kart = kartAcik ? kartYeri : nil
        kartKatman = kartAcik && !genis
        kartResimCapi = aksamKirp(256 * boy / 718, 120, 256 * b)
        panelYanBoslugu = max(aksamKirp(56 * panelEni / 700, 36, 72), (panelEni - 760) / 2)
    }
}
