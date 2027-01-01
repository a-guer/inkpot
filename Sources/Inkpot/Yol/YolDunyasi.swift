#if os(macOS)
import Foundation
import InkpotCore

/// Yol boyundaki bir şey: köylerin yapıları, tekneler, ağaçlar ve lambalar. Ölçüler ön plandaki birime göredir.
struct YolEsyasi {
    enum Tur { case ev, dukkan, kulube, tekne, servi, cam, lamba }
    let tur: Tur
    /// Yoldaki adımı ve yana uzaklığı (−1 yolun deniz kenarı, 1 kara kenarı).
    let yer: Double
    var yan = 0.0
    var kaldir = 0.0
    var en = 0.0
    var boy = 0.0
    /// Kararlı rastgeleliğin tohumu.
    var tohum = 0
    /// Lambanın satır sırası, yapının durak sırası.
    var sira = 0
    var govde: UInt32 = 0
    var tente: UInt32 = 0
    var yelkenli = false
}

/// Yol boyundaki her şey, uzaktan yakına çizilmek üzere sıralı. Liste başına bir kez kurulur.
func yolDunyasi(_ duzen: YolDuzeni) -> [YolEsyasi] {
    var l: [YolEsyasi] = []
    for (s, d) in duzen.duraklar.enumerated() {
        let yapilar = koyunYapilari(d.lvl)
        // Köy durağın girişinde sıktır, yol boyunca seyrelir.
        let uzun = duzen.yerler[d.satirlar.upperBound - 1] - d.yer
        for i in 0..<26 {
            let tohum = s * 100 + i, n = Double(tohum), yapi = yapilar[i % yapilar.count]
            let ara = i < 14 ? Double(i) * 0.95 : 14 + Double(i - 14) * max(2.5, (uzun - 16) / 12)
            let yer = d.yer + 1.2 + ara + yolRasgelesi(n) * 0.5
            if yer > duzen.boy - 1 { break }
            let arka = i % 3 == 2, tepe = d.lvl == "B2" ? 0.28 : 0.1
            let govde = switch yapi.tur {
            case .ev: YolBoyasi.tuglalar[tohum % 9]
            case .dukkan: YolBoyasi.dukkanlar[tohum % 9]
            case .kulube, .tekne, .servi, .cam, .lamba: YolBoyasi.tekneler[tohum % 6]
            }
            l.append(YolEsyasi(tur: yapi.tur, yer: yer, yan: arka ? 3.1 + yolRasgelesi(n + 5) * 1.4 : 1.75 + yolRasgelesi(n + 9) * 0.45,
                               kaldir: arka ? tepe * (1 + yolRasgelesi(n)) : 0, en: yapi.en * (0.9 + 0.2 * yolRasgelesi(n + 1)),
                               boy: yapi.boy * (0.9 + 0.22 * yolRasgelesi(n + 2)), tohum: tohum, sira: s, govde: govde,
                               tente: YolBoyasi.tenteler[tohum % 4]))
        }
        // İskelede ve barınakta tekne çoktur, öbür duraklarda bir iki.
        let (sayi, aralik) = d.lvl == "A1" ? (5, 4.2) : d.lvl == "A2" ? (7, 4.2) : (3, 9)
        for i in 0..<sayi {
            let tohum = s * 100 + 60 + i, n = Double(tohum)
            let acik = (Double(i) * 0.38 + yolRasgelesi(n + 3) * 0.3).truncatingRemainder(dividingBy: 1)
            l.append(YolEsyasi(tur: .tekne, yer: d.yer + 2.5 + Double(i) * aralik + yolRasgelesi(n) * 1.6, yan: -1.8 - acik * 3.6,
                               tohum: tohum, govde: YolBoyasi.tekneler[tohum % 6], yelkenli: i % 3 == 1))
        }
    }
    var yer = 2.0, i = 0
    while yer < duzen.boy + 60 {
        let n = Double(i), genis = yolRasgelesi(n + 61) < 0.4 ? 0.3 : 3.4
        l.append(YolEsyasi(tur: yolRasgelesi(n + 20) < 0.45 ? .servi : .cam, yer: yer, yan: 1.35 + yolRasgelesi(n + 60) * genis,
                           boy: 0.4 + yolRasgelesi(n + 80) * 0.45, tohum: i))
        yer += 1.7 + yolRasgelesi(n + 500) * 2.4
        i += 1
    }
    for (sira, yer) in duzen.yerler.enumerated() { l.append(YolEsyasi(tur: .lamba, yer: yer, sira: sira)) }
    // Aynı adımdakiler eklenme sırasında kalır.
    return l.enumerated().sorted { $0.element.yer != $1.element.yer ? $0.element.yer > $1.element.yer : $0.offset < $1.offset }.map(\.element)
}

private func koyunYapilari(_ lvl: String) -> [(tur: YolEsyasi.Tur, en: Double, boy: Double)] {
    switch lvl {
    case "A2": [(.kulube, 0.6, 0.48), (.kulube, 0.68, 0.44), (.ev, 0.7, 0.78), (.ev, 0.62, 0.72)]
    case "B1": [(.dukkan, 0.92, 0.98), (.dukkan, 0.8, 1.12), (.ev, 0.72, 0.9), (.dukkan, 0.86, 0.9)]
    case "B2": [(.ev, 0.66, 1.2), (.ev, 0.72, 1.45), (.ev, 0.6, 1.05), (.ev, 0.7, 1.3)]
    case "C1": [(.ev, 0.72, 0.78), (.kulube, 0.62, 0.42), (.ev, 0.66, 0.84), (.kulube, 0.58, 0.4)]
    default: [(.kulube, 0.62, 0.42), (.ev, 0.74, 0.8), (.kulube, 0.55, 0.38), (.kulube, 0.7, 0.45)]
    }
}

/// Yolun boyaları, sayı olarak: uzaktakiler pusla karışır. Tonlar kasabanın akşamınınkidir (`AksamRenkleri`).
enum YolBoyasi {
    static let krem: UInt32 = 0xFFF4D6, yanik: UInt32 = 0xFFD37A, ay: UInt32 = 0xFFF3D2, silme: UInt32 = 0xE6DCC8
    static let cati: UInt32 = 0x3A3846, catiAcik: UInt32 = 0x55536A, kapi: UInt32 = 0x221C1A, vitrin: UInt32 = 0xFFE3A6
    static let direk: UInt32 = 0x3A2A22, yelken: UInt32 = 0xEFE6D2, tekneSeridi: UInt32 = 0xF4EFE6, karanlikCam: UInt32 = 0x2B2740
    static let tuglalar: [UInt32] = [0x9C4A33, 0x7E3A2C, 0xB0603F, 0x8C5A3C, 0x6B3A30, 0xA8563A, 0x5E4034, 0xB87452, 0x7C4A3E]
    static let dukkanlar: [UInt32] = [0x2F5E4E, 0x2F3E57, 0x6E2A35, 0x2E5D66, 0x2A2D33, 0x8A6A2E, 0x4E3550, 0x55603A, 0x46505E]
    static let tenteler: [UInt32] = [0xB8433A, 0x2F6E5A, 0x2F5E8E, 0xC08A2E]
    static let tekneler: [UInt32] = [0x2F6E8E, 0xB8433A, 0xC08A2E, 0x2F6E5A, 0xE6DCC8, 0x7A5A8E]
    private static let pus: UInt32 = 0x4D4068

    /// Uzaktaki (`k` küçük) renk akşamın pusuna karışır; on altı basamakta.
    static func puslu(_ h: UInt32, _ k: Double) -> UInt32 {
        let t = (min(max(0.86 - k * 2.3, 0), 0.8) * 16).rounded() / 16
        func kar(_ s: UInt32) -> UInt32 {
            let yakin = Double((h >> s) & 255), uzak = Double((pus >> s) & 255)
            return UInt32((yakin + (uzak - yakin) * t).rounded()) << s
        }
        return t == 0 ? h : kar(16) | kar(8) | kar(0)
    }
}
#endif
