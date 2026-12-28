#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Bir evin yanan pencere sayısı: `yuvarla(yüzde / 100 × toplam)`, yarım yukarı. Anlayış henüz bilinmiyorsa
/// (`nil`) 0. Yüzde 0–100'e kırpılır; `toplam` 0 ya da negatifse 0.
public func yananPencere(yuzde: Int?, toplam: Int = AksamEvi.kitaplikPenceresi) -> Int {
    guard let yuzde, toplam > 0 else { return 0 }
    // Tam sayıyla: ondalıkta 29/100 × 50 = 14,4999… olur ve yarım aşağı iner.
    let y = min(max(yuzde, 0), 100)
    return toplam / 100 * y + (toplam % 100 * y + 50) / 100
}

public enum AksamCatiTuru: String, CaseIterable, Equatable, Sendable {
    /// Üçgen çatı ve baca.
    case uc
    /// Kornişli düz dükkân çatısı (taslakta "tente").
    case duz
}

/// Tek evin geometrisi (pt, y aşağı). Verilen dikdörtgen **gövdedir**; çatı onun üstüne taşar (`cerceve`
/// hepsini sarar). Çizim sırası: çatı, gövde, `sacakBandi`, pencereler, kapı, vitrinler, tente. Tente kapı kemerinin ucuna
/// önden sarkar; pencere, vitrin ve kapının düz kısmı (`kapi`) hiçbir ölçüde birbirine ya da tenteye binmez.
public struct AksamEvi: Equatable, Sendable {
    /// Kitaplık evinin pencere sayısı: 4 kat × 3 sütun.
    public static let kitaplikPenceresi = 12

    public enum Cati: Equatable, Sendable {
        /// `AksamBoya.cati` renginde üçgen ve baca.
        case uc(sol: CGPoint, tepe: CGPoint, sag: CGPoint, baca: CGRect)
        /// `kornis` krem (saydamlık 0,9), arkasındaki `ustKat` gövde renginde.
        case duz(kornis: CGRect, ustKat: CGRect)

        public var tur: AksamCatiTuru {
            switch self {
            case .uc: .uc
            case .duz: .duz
            }
        }
    }

    public struct Pencere: Equatable, Sendable {
        /// 0 en üst kat.
        public let satir: Int
        /// 0 en sol.
        public let sutun: Int
        public let cerceve: CGRect
        /// Yanıkken arkasındaki hale (köşe 8, `isik`, saydamlık 0,16). Komşu haleler çakışmaz.
        public let isilti: CGRect
        public let yanik: Bool
        /// Yanarken `acikIsik` tonunda mı (yaklaşık dörtte biri); yanmasa da kararlıdır.
        public let acikTon: Bool
        /// Cam rengi (`0xRRGGBB`).
        public var renk: UInt32 { yanik ? (acikTon ? AksamBoya.acikIsik : AksamBoya.isik) : AksamBoya.karanlik }
        /// Çıtaların kesiştiği nokta: dikey çıta ortada, yatay çıta %42'de.
        public var cita: CGPoint { CGPoint(x: cerceve.midX, y: cerceve.minY + cerceve.height * 0.42) }
    }

    /// Tentenin bir şeridi: düz kısım ve altındaki yarım daire.
    public struct TenteSeridi: Equatable, Sendable {
        public let duz: CGRect
        /// Yarım dairenin derinliği.
        public let sarkma: CGFloat
        /// Kırmızı mı krem mi; ilk ve son şerit kırmızı.
        public let kirmizi: Bool
        public var cerceve: CGRect { CGRect(x: duz.minX, y: duz.minY, width: duz.width, height: duz.height + sarkma) }
        public var yol: AksamYolu {
            // Yarım elips: iki kübik, 0,5523 çeyrek daire katsayısı.
            let r = duz.width / 2, k: CGFloat = 0.5523, y = duz.maxY
            return AksamYolu([
                .basla(CGPoint(x: duz.minX, y: duz.minY)), .cizgi(CGPoint(x: duz.maxX, y: duz.minY)),
                .cizgi(CGPoint(x: duz.maxX, y: y)),
                .kubik(k1: CGPoint(x: duz.maxX, y: y + sarkma * k), k2: CGPoint(x: duz.midX + r * k, y: y + sarkma),
                       son: CGPoint(x: duz.midX, y: y + sarkma)),
                .kubik(k1: CGPoint(x: duz.midX - r * k, y: y + sarkma), k2: CGPoint(x: duz.minX, y: y + sarkma * k),
                       son: CGPoint(x: duz.minX, y: y)),
                .kapat,
            ])
        }
    }

    /// Duvar; alt kenarı taban çizgisidir.
    public let govde: CGRect
    /// Duvarın tepesindeki ince krem çizgi (saydamlık 0,5).
    public let sacakBandi: CGRect
    /// Ayrıntı ölçeği: çizgi kalınlığı ve köşeler bununla çarpılır. Çizgilerin hepsi krem: pencere 2,5 (saydamlık
    /// 0,7, köşe 2), çıta 2 (0,6), kapı 2,5 (0,6), vitrin 2 (1, köşe 2).
    public let olcek: CGFloat
    public let cati: Cati
    /// Üst kattan alta, soldan sağa.
    public let pencereler: [Pencere]
    /// Kapının düz kısmı; kemer `kapiYolu`'ndadır.
    public let kapi: CGRect
    public let kapiYolu: AksamYolu
    /// Kapı tokmağının ortası (yarıçap 2,5 × ölçek).
    public let tokmak: CGPoint
    /// Sol ve sağ vitrin; hep yanık (`isik`, saydamlık 0,92).
    public let vitrinler: [CGRect]
    /// Dokuz şerit, soldan sağa.
    public let tente: [TenteSeridi]
    /// Çatı ve saçak dahil bütün ev.
    public let cerceve: CGRect

    /// - Parameters:
    ///   - govde: Duvar dikdörtgeni; geçersizse (sayı değil, 1 pt'den küçük) en az 1×1'e tamamlanır.
    ///   - kat: Pencere katı, en az 1. - sutun: Kattaki pencere, en az 1.
    ///   - yanan: Yanan pencere sayısı, alt kattan yukarı ve soldan sağa; sınır dışı kırpılır. `nil`: sahnenin
    ///     dükkânları gibi rastgele (yaklaşık %62).
    ///   - olcek: Ayrıntı ölçeği; `nil` 1. Gövdeye sığmıyorsa kendiliğinden küçülür.
    ///   - sacak: Çatının yanlara taşması (ölçeksiz pt).
    ///   - tohum: Aynı girdi ve tohum aynı evi verir.
    public init(govde ham: CGRect, cati tur: AksamCatiTuru, kat: Int = 4, sutun: Int = 3, yanan: Int?,
                olcek istenen: CGFloat? = nil, sacak: CGFloat = 5, tohum: UInt64 = 0) {
        func sayi(_ x: CGFloat, _ yedek: CGFloat) -> CGFloat { x.isFinite ? x : yedek }
        let kat = max(1, kat), sutun = max(1, sutun)
        let x = sayi(ham.origin.x, 0), y = sayi(ham.origin.y, 0)
        let w = max(1, sayi(ham.size.width, 1)), h = max(1, sayi(ham.size.height, 1))
        let govde = CGRect(x: x, y: y, width: w, height: h)
        let taban = y + h
        // Kapı katı + her pencere katına 24, her sütuna 19 pt kalacak en büyük ölçek.
        let sigan = min(h / CGFloat(106 + 24 * kat), w / max(80, CGFloat(22 + 19 * sutun)))
        let s = min(max(sayi(istenen ?? 1, 1), 0.01), sigan)
        let e = max(0, sayi(sacak, 0)) * s

        switch tur {
        case .uc:
            cati = .uc(sol: CGPoint(x: x - e, y: y), tepe: CGPoint(x: x + w / 2, y: y - 78 * s),
                       sag: CGPoint(x: x + w + e, y: y),
                       baca: CGRect(x: x + w * 0.7, y: y - 74 * s, width: 16 * s, height: 50 * s))
        case .duz:
            cati = .duz(kornis: CGRect(x: x - e * 0.8, y: y - 26 * s, width: w + e * 1.6, height: 26 * s),
                        ustKat: CGRect(x: x + 10 * s, y: y - 44 * s, width: w - 20 * s, height: 18 * s))
        }
        let catiBoyu = AksamEvi.catiBoyu(tur) * s
        cerceve = CGRect(x: x - e, y: y - catiBoyu, width: w + 2 * e, height: h + catiBoyu)

        // Pencereler: 92 kapı katı, 14 pay; kat aralığı 16.
        let katBoyu = (h - 106 * s) / CGFloat(kat)
        let pw = min(34 * s, (w - 22 * s) / CGFloat(sutun) - 10 * s)
        let ara = (w - CGFloat(sutun) * pw) / CGFloat(sutun + 1)
        let hale = min(7 * s, ara / 2)
        var u = SabitUretec(tohum: tohum)
        var pencereler: [Pencere] = []
        pencereler.reserveCapacity(kat * sutun)
        for r in 0..<kat {
            for c in 0..<sutun {
                let p = CGRect(x: x + ara + CGFloat(c) * (pw + ara), y: y + 18 * s + CGFloat(r) * katBoyu,
                               width: pw, height: katBoyu - 16 * s)
                // İki çekiliş de her pencerede yapılır: yanan sayısı tonları kaydırmaz.
                let zar = u.birim(), ton = u.birim()
                let yanik = yanan.map { (kat - 1 - r) * sutun + c < $0 } ?? (zar < 0.62)
                pencereler.append(Pencere(satir: r, sutun: c, cerceve: p, isilti: p.insetBy(dx: -hale, dy: -7 * s),
                                          yanik: yanik, acikTon: ton >= 0.75))
            }
        }
        self.pencereler = pencereler

        let kx = x + w / 2 - 19 * s, kw = 38 * s, ky = taban - 62 * s
        kapi = CGRect(x: kx, y: ky, width: kw, height: 62 * s)
        kapiYolu = AksamYolu([.basla(CGPoint(x: kx, y: taban)), .cizgi(CGPoint(x: kx, y: ky)),
                              .egri(kontrol: CGPoint(x: kx + kw / 2, y: ky - 20 * s), son: CGPoint(x: kx + kw, y: ky)),
                              .cizgi(CGPoint(x: kx + kw, y: taban)), .kapat])
        tokmak = CGPoint(x: kx + 30 * s, y: taban - 28 * s)

        // Dar evde vitrin kapıya değmeden daralır.
        let kenar = min(16 * s, w * 0.08)
        let vw = min(40 * s, w * 0.22, w / 2 - 19 * s - kenar - 4 * s)
        vitrinler = [x + kenar, x + w - kenar - vw].map { CGRect(x: $0, y: ky, width: vw, height: 42 * s) }

        let q = (w - 12 * s) / 9
        tente = (0..<9).map { i in
            TenteSeridi(duz: CGRect(x: x + 6 * s + CGFloat(i) * q, y: taban - 92 * s, width: q, height: 18 * s),
                        sarkma: min(q / 2, 11 * s), kirmizi: i % 2 == 0)
        }
        self.govde = govde
        sacakBandi = CGRect(x: x, y: y, width: w, height: 4 * s)
        olcek = s
    }

    /// Çatının gövde üstündeki boyu (ölçeksiz pt).
    static func catiBoyu(_ t: AksamCatiTuru) -> CGFloat { t == .uc ? 78 : 44 }
}
