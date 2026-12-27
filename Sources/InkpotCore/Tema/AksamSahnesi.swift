#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Geçiş durağı: 0–1 arası konum ve renk (`0xRRGGBB`).
public struct AksamDurak: Equatable, Sendable {
    public let konum: CGFloat
    public let renk: UInt32
}

/// Beyaz yıldız.
public struct AksamYildizi: Equatable, Sendable {
    public let merkez: CGPoint
    public let yaricap: CGFloat
    public let saydamlik: Double
}

/// Sudaki yatay parıltı (`AksamBoya.acikIsik`, köşe 1).
public struct AksamDalgasi: Equatable, Sendable {
    public let cerceve: CGRect
    public let saydamlik: Double
}

/// Rıhtımdaki süs dükkânı.
public struct AksamDukkani: Equatable, Sendable {
    public let ev: AksamEvi
    /// Duvar rengi (`0xRRGGBB`).
    public let renk: UInt32
}

/// Tepedeki deniz feneri. Çizim sırası: `govde` (krem), `bantlar` (kırmızı), `lamba` (`isik`), `kulah`
/// (kırmızı), `isikHuzmeleri` (`acikIsik`).
public struct AksamFeneri: Equatable, Sendable {
    public let govde: AksamYolu
    public let bantlar: [AksamYolu]
    public let lamba: CGRect
    public let kulah: AksamYolu
    /// Sol ve sağ hüzme; saydamlıkları `huzmeSaydamliklari` sırasıyla.
    public let isikHuzmeleri: [AksamYolu]
    public static let huzmeSaydamliklari: [Double] = [0.16, 0.2]
    /// Hüzmeler hariç kule.
    public let cerceve: CGRect
}

/// Tam pencere gece limanı, verilen boyuta ölçeklenmiş (pt, y aşağı). Çizim sırası: `gok`, `yildizlar`, `tepe`,
/// `fener`, `dukkanlar` (Kitaplık'ta metinlerin evleri), `su`, evlerin yansıması (`yansit`), `rihtim`,
/// `dalgalar`. Aynı boyut ve tohum hep aynı sahneyi verir. Boyut kuralı `AksamKabuk`'unkidir.
public struct AksamSahnesi: Equatable, Sendable {
    /// Taslağa en yakın sıra: solda üçgen çatılı, yanında düz çatılı dükkân.
    public static let varsayilanTohum: UInt64 = 480

    public let boyut: CGSize
    /// Öğelerin taslağa (1440×900) göre ölçeği.
    public let olcek: CGFloat
    /// Suyun başladığı, evlerin bastığı y.
    public let ufuk: CGFloat
    /// Göğün alanı; ufkun 4 pt altına iner (dikiş görünmez). Geçiş yukarıdan aşağı `gokDuraklari`.
    public let gok: CGRect
    public let gokDuraklari: [AksamDurak]
    public let yildizlar: [AksamYildizi]
    /// Fenerin durduğu tepe (`AksamBoya.tepe`); pencerenin sağından taşar.
    public let tepe: AksamYolu
    public let fener: AksamFeneri
    /// Soldan sağa; ilki pencerenin solundan taşar. Fenere ulaşmaz, birbirine değmez.
    public let dukkanlar: [AksamDukkani]
    /// Ufuktan pencerenin dibine; geçiş yukarıdan aşağı `suDuraklari`.
    public let su: CGRect
    public let suDuraklari: [AksamDurak]
    /// Suyun kıyısındaki taş şerit; üst 3 × `olcek` pt'si krem, saydamlık 0,35.
    public let rihtim: CGRect
    public let dalgalar: [AksamDalgasi]

    /// Yansımanın saydamlığı.
    public static let yansimaSaydamligi: Double = 0.42
    /// Yansımanın bulanıklığı (`olcek` ile çarpılır): yatay 5, dikey 9 pt standart sapma.
    public static let yansimaBulanikligi = CGSize(width: 5, height: 9)

    /// - Parameters:
    ///   - ufuk: Ufkun y'si; `nil` Oku taslağındaki oran (760/900). En az yüksekliğin yarısı; altında en az 30 pt su kalır.
    ///   - tepeYukseltme: Tepenin ufuktan yüksekliği (ölçeksiz pt; Oku 0, Kitaplık 190).
    ///   - olcek: `nil` ise iki kenardan küçük olanın oranı. Fener üst satırın altında kalacak kadar küçülür.
    ///   - dukkanVar: Süs dükkânları çizilsin mi.
    ///   - yaziYeri: Göğün üstünde duran başlık; yıldızlar oraya düşmez, sağına geçer.
    public init(boyut ham: CGSize, ufuk istenenUfuk: CGFloat? = nil, tepeYukseltme: CGFloat = 0,
                olcek istenenOlcek: CGFloat? = nil, dukkanVar: Bool = true, yaziYeri: CGRect? = nil, tohum: UInt64 = Self.varsayilanTohum) {
        let kabuk = AksamKabuk(boyut: ham)
        let g = kabuk.boyut.width, y = kabuk.boyut.height
        let ufuk = aksamKirp(istenenUfuk ?? y * 760 / 900, y * 0.5, y - 30)
        let yuk = aksamKirp(tepeYukseltme, 0, 1000)
        let s = aksamKirp(istenenOlcek ?? min(g / 1440, y / 900), 0.05,
                          min(g / 560, (ufuk - kabuk.ustSatir.maxY - 8) / (300 + yuk)))
        boyut = kabuk.boyut
        olcek = s
        self.ufuk = ufuk

        func duraklar(_ r: [UInt32], _ k: [CGFloat]) -> [AksamDurak] { zip(k, r).map { AksamDurak(konum: $0, renk: $1) } }
        gok = CGRect(x: 0, y: 0, width: g, height: ufuk + 4)
        gokDuraklari = duraklar(AksamBoya.gok, [0, 0.45, 0.8, 1])
        su = CGRect(x: 0, y: ufuk, width: g, height: y - ufuk)
        suDuraklari = duraklar(AksamBoya.su, [0, 1])
        let derinlik = y - ufuk
        rihtim = CGRect(x: 0, y: ufuk, width: g, height: min(14 * s, derinlik / 4))

        // Her öğe kendi dizisinden: yıldız sayısı değişince dükkânlar değişmez.
        var yu = SabitUretec(tohum: tohum ^ 0x59_494C)
        let yildizSayisi = Int(aksamKirp((70 * g * ufuk / (1440 * 760)).rounded(), 40, 260))
        yildizlar = (0..<yildizSayisi).map { _ in
            var m = CGPoint(x: yu.arasi(0, g), y: yu.arasi(0, ufuk * 0.55))
            // Harflerin arasındaki yıldız kesme işareti ya da nokta gibi okunur: üst satırın yazılarından yukarı,
            // başlıktan sağa çekilir.
            let ust = kabuk.ustSatir
            if m.y > ust.minY && m.y < ust.maxY { m.y = 4 + (m.y - ust.minY) / ust.height * (ust.minY - 6) }
            if let r = yaziYeri, r.contains(m), r.maxX < g { m.x = r.maxX + (m.x - r.minX) / r.width * (g - r.maxX) }
            return AksamYildizi(merkez: m,
                         yaricap: yu.sec([1, 1, 1.5, 2]) * aksamKirp(s, 1, 1.5), saydamlik: yu.sec([0.4, 0.6, 0.9]))
        }

        var du = SabitUretec(tohum: tohum ^ 0x44_414C)
        let d = min(1, derinlik / 140)
        let dalgaUstu = ufuk + rihtim.height + 16 * d
        let dalgaSayisi = Int(aksamKirp((26 * g / 1440).rounded(), 16, 60))
        dalgalar = (0..<dalgaSayisi).map { _ in
            let w = du.arasi(30, 120)
            return AksamDalgasi(cerceve: CGRect(x: du.arasi(0, g - w), y: du.arasi(dalgaUstu, y - 10 * d - 2), width: w, height: 2),
                                saydamlik: du.sec([0.12, 0.2, 0.3]))
        }

        // Tepe ve fener pencerenin sağına bağlı: taslaktaki x, sağ kenardan ölçülür.
        let t = ufuk - yuk * s
        func n(_ x: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: g - (1440 - x) * s, y: t + dy * s) }
        // Yükseltilmişse solda yamaç: taslakta evin örttüğü dik kenar, az metinde açıkta kalırdı. Denetim noktası
        // tepenin başlangıç teğetinde (90, −70), geçiş kırılmaz.
        tepe = AksamYolu([.basla(n(1010 - yuk, yuk)), .egri(kontrol: n(1010 - yuk * 0.42, yuk * 0.42 * 70 / 90), son: n(1010, 0)),
                          .egri(kontrol: n(1100, -70), son: n(1220, -74)),
                          .egri(kontrol: n(1350, -78), son: n(1450, 0)),
                          .cizgi(CGPoint(x: n(1450, 0).x, y: ufuk)), .kapat])
        fener = AksamFeneri(
            govde: AksamYolu(cokgen: [n(1200, -70), n(1212, -240), n(1248, -240), n(1260, -70)]),
            bantlar: [AksamYolu(cokgen: [n(1204, -125), n(1207, -167), n(1253, -167), n(1256, -125)]),
                      AksamYolu(cokgen: [n(1209, -196), n(1211, -226), n(1249, -226), n(1251, -196)])],
            lamba: CGRect(origin: n(1210, -274), size: CGSize(width: 40 * s, height: 34 * s)),
            kulah: AksamYolu(cokgen: [n(1204, -274), n(1230, -300), n(1256, -274)]),
            isikHuzmeleri: [AksamYolu(cokgen: [n(1210, -262), n(880, -318), n(880, -222)]),
                            AksamYolu(cokgen: [n(1250, -262), n(1440, -310), n(1440, -220)])],
            cerceve: CGRect(origin: n(1200, -300), size: CGSize(width: 60 * s, height: 230 * s)))

        var dukkanlar: [AksamDukkani] = []
        if dukkanVar {
            var u = SabitUretec(tohum: tohum)
            var x = -30 * s
            let son = g - 480 * s
            while x < son {
                let w = u.arasi(104, 150), h = u.arasi(190, 300) * s
                let cati = u.sec([AksamCatiTuru.uc, .duz, .uc])
                // Ara 2 pt: saçak 1'i geçmez ki komşuya binmesin.
                let ev = AksamEvi(govde: CGRect(x: x, y: ufuk - h, width: w * s, height: h), cati: cati, kat: 3,
                                  sutun: w > 118 ? 3 : 2, yanan: nil, olcek: s, sacak: 1, tohum: u.next())
                dukkanlar.append(AksamDukkani(ev: ev, renk: AksamBoya.duvarlar[dukkanlar.count % AksamBoya.duvarlar.count]))
                x += (w + 2) * s
            }
        }
        self.dukkanlar = dukkanlar
    }

    /// Oku'nun (ve Kitaplık dışındaki bölümlerin) sahnesi.
    public static func oku(boyut: CGSize) -> AksamSahnesi { AksamSahnesi(boyut: boyut) }

    /// Kitaplık'ın sahnesi: ufuk sokağın tabanında, süs dükkânı yok. Fener de hüzmeleri de alt başlığın altında
    /// kalır (dar pencerede yazının arkasına düşerlerdi); kısa evlerin üstünden görünür, uzun ev önünü kapatabilir.
    public static func kitaplik(sokak: AksamSokagi) -> AksamSahnesi {
        let yuk: CGFloat = 190
        // Hüzmenin üst ucu tepeden 318 yukarıda.
        let sigan = (sokak.taban - sokak.altBaslik.maxY) / (318 + yuk)
        return AksamSahnesi(boyut: sokak.boyut, ufuk: sokak.taban, tepeYukseltme: yuk,
                            olcek: min(max(min(sokak.boyut.width / 1440, sokak.boyut.height / 900), sokak.dikeyOlcek), sigan),
                            dukkanVar: false, yaziYeri: sokak.yaziYeri)
    }

    /// Dikdörtgenin sudaki yansıması: rıhtım şeridinin alt kenarı eksendir. Görünüm evleri aynı dönüşümle
    /// (`y → 2 × ufuk + rihtim.height − y`) ters çizer, `su`'ya kırpar.
    public func yansit(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: 2 * ufuk + rihtim.height - r.maxY, width: r.width, height: r.height)
    }
}
