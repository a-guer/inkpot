#if os(macOS)
import CoreGraphics
import CoreText
import Foundation
import InkpotCore
import SwiftUI

// Temanın yazı tipleri. Üç rol vardır: başlık, okuma (sayfadaki İngilizce) ve arayüz. Her değişken yazı tipinde bütün
// eksenler açıkça verilir: varsayılan örnekler normal ağırlık değildir (Figtree 300, Bricolage 800, Archivo 600).

extension Tema {
    enum Yazi {
        private static var secili: TemaKimligi { TemaDeposu.ortak.secili }

        /// Okuma metni; optik boyutu olan yazılarda boyut puntoyu izler. `tema`: önizlemeler için (yoksa seçili).
        static func okuma(_ boyut: CGFloat, agirlik: CGFloat = 400, italik: Bool = false,
                          tema: TemaKimligi? = nil) -> Font {
            okumaCT(boyut, agirlik: agirlik, italik: italik, tema: tema).map { Font($0) }
                ?? .system(size: boyut, design: .serif)
        }

        static func okumaCT(_ boyut: CGFloat, agirlik: CGFloat = 400, italik: Bool = false,
                            tema: TemaKimligi? = nil) -> CTFont? {
            switch tema ?? secili {
            case .aksam:
                Tema.degiskenCT(.literata, boyut: boyut, eksenler: [.wght: agirlik, .opsz: sikistir(boyut, 7, 72)],
                                egik: italik)
            case .pul:
                Tema.degiskenCT(.sourceSerif, boyut: boyut, eksenler: [.wght: agirlik, .opsz: sikistir(boyut, 8, 60)],
                                egik: italik)
            case .kitap:
                Tema.degiskenCT(italik ? .garamondItalik : .garamond, boyut: boyut,
                                eksenler: [.wght: sikistir(agirlik, 400, 800)])
            case .afis:
                Tema.degiskenCT(italik ? .newsreaderItalik : .newsreader, boyut: boyut,
                                eksenler: [.wght: agirlik, .opsz: sikistir(boyut, 6, 72)])
            case .sahne:
                Tema.degiskenCT(.onest, boyut: boyut, eksenler: [.wght: agirlik], egik: italik)
            }
        }

        /// Başlıklar ve kelimenin kendisi. `agirlik` ortak ekranların dilidir (500–650); her tema onu kendi yazısının
        /// karakterine çevirir (Garamond inceltir, Archivo hep geniş ve 850). Tam denetim gereken tema `Tema.yazi`'yi
        /// çağırır. `dar`: iki sözcüğün yan yana durduğu dar yer (kapak, çift penceresi); Archivo orada normal enindedir.
        static func baslik(_ boyut: CGFloat, agirlik: CGFloat = 650, italik: Bool = false, dar: Bool = false,
                           tema: TemaKimligi? = nil) -> Font {
            baslikCT(boyut, agirlik: agirlik, italik: italik, dar: dar, tema: tema).map { Font($0) }
                ?? .system(size: boyut, weight: .semibold, design: .serif)
        }

        static func baslikCT(_ boyut: CGFloat, agirlik: CGFloat = 650, italik: Bool = false, dar: Bool = false,
                             tema: TemaKimligi? = nil) -> CTFont? {
            switch tema ?? secili {
            case .aksam:
                Tema.degiskenCT(.literata, boyut: boyut, eksenler: [.wght: agirlik, .opsz: sikistir(boyut, 7, 72)],
                                egik: italik)
            case .pul:
                Tema.degiskenCT(.bricolage, boyut: boyut,
                                eksenler: [.wght: min(agirlik + 100, 800), .opsz: sikistir(boyut, 12, 96), .wdth: 100],
                                egik: italik)
            case .kitap:
                Tema.degiskenCT(italik ? .garamondItalik : .garamond, boyut: boyut,
                                eksenler: [.wght: sikistir(agirlik - 130, 400, 520)])
            case .afis:
                Tema.degiskenCT(.archivo, boyut: boyut, eksenler: [.wght: 850, .wdth: dar ? 100 : 125], egik: italik)
            case .sahne:
                Tema.degiskenCT(.onest, boyut: boyut, eksenler: [.wght: agirlik], egik: italik)
            }
        }

        /// Tek satırın eni, pt. Yazıda olmayan karakter, yerine geçen yazıyla ölçülür. Yazı yoksa harf başına 0,6 em.
        static func en(_ metin: String, _ ct: CTFont?, boyut: CGFloat) -> CGFloat {
            guard let ct else { return CGFloat(metin.count) * 0.6 * boyut }
            let dizgi = NSAttributedString(string: metin, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): ct])
            return CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(dizgi as CFAttributedString), nil, nil, nil))
        }

        /// Arayüz metni: düğme, etiket, not. `.system(size:weight:)` ile aynı biçimde çağrılır. SF Symbols, yerel ayar
        /// formları ve menüler sistem yazısında kalır.
        static func arayuz(_ boyut: CGFloat, _ agirlik: Font.Weight = .regular, italik: Bool = false,
                           tema: TemaKimligi? = nil) -> Font {
            let w = sayi(agirlik)
            let ct: CTFont? = switch tema ?? secili {
            case .aksam:
                Tema.degiskenCT(.figtree, boyut: boyut, eksenler: [.wght: w], egik: italik)
            case .pul:
                Tema.degiskenCT(.bricolage, boyut: boyut,
                                eksenler: [.wght: min(w, 800), .opsz: sikistir(boyut, 12, 96), .wdth: 100], egik: italik)
            case .kitap:
                // Alegreya Sans küçük gözlüdür: aynı puntoda öbürleriyle aynı büyüklükte görünsün diye %10 büyür.
                Tema.degiskenCT(w < 450 ? .alegreya : (w < 600 ? .alegreyaOrta : .alegreyaKalin), boyut: boyut * 1.1,
                                eksenler: [:], egik: italik)
            case .afis:
                Tema.degiskenCT(.archivo, boyut: boyut, eksenler: [.wght: w, .wdth: 100], egik: italik)
            case .sahne:
                Tema.degiskenCT(.onest, boyut: boyut, eksenler: [.wght: w], egik: italik)
            }
            return ct.map { Font($0) } ?? .system(size: boyut, weight: agirlik)
        }

        /// IPA satırı. Tema yazılarının çoğunda ʊ ɪ ʃ ˈ yoktur ve eksik harfler başka yazıdan gelip sözcüğün içinde
        /// sırıtır; bütün satır tek yazıdan gelsin: Açık kitap'ta EB Garamond (hepsi var), öbürlerinde sistem yazısı.
        static func okunus(_ boyut: CGFloat, agirlik: Font.Weight = .regular, tema: TemaKimligi? = nil) -> Font {
            if (tema ?? secili) == .kitap,
               let ct = Tema.degiskenCT(.garamond, boyut: boyut * 1.08, eksenler: [.wght: max(sayi(agirlik), 400)]) {
                return Font(ct)
            }
            return .system(size: boyut, weight: agirlik)
        }

        private static func sikistir(_ x: CGFloat, _ enAz: CGFloat, _ enCok: CGFloat) -> CGFloat {
            min(max(x, enAz), enCok)
        }

        private static func sayi(_ w: Font.Weight) -> CGFloat {
            switch w {
            case .ultraLight, .thin, .light: 300
            case .medium: 500
            case .semibold: 600
            case .bold: 700
            case .heavy: 800
            case .black: 900
            default: 400
            }
        }
    }

    // MARK: Yazı tipi kaydı

    enum FontDosyasi: String, CaseIterable {
        case newsreader = "Newsreader-VF"
        case newsreaderItalik = "Newsreader-Italic-VF"
        case literata = "Literata-VF"
        case figtree = "Figtree-VF"
        case bricolage = "BricolageGrotesque-VF"
        case sourceSerif = "SourceSerif4-VF"
        case garamond = "EBGaramond-VF"
        case garamondItalik = "EBGaramond-Italic-VF"
        case alegreya = "AlegreyaSans-Regular"
        case alegreyaOrta = "AlegreyaSans-Medium"
        case alegreyaKalin = "AlegreyaSans-Bold"
        case archivo = "Archivo-VF"
        case onest = "Onest-VF"
    }

    enum Eksen: UInt32 {
        case wght = 0x7767_6874
        case opsz = 0x6F70_737A
        case wdth = 0x7764_7468
    }

    /// Paketteki yazı tiplerini süreç kapsamında kaydeder (bir kez).
    static func fontlariKaydet() { _ = tanimlar }

    /// Kaydedilen her dosyanın temel tanımı; değişken eksenler bunun üstüne kurulur.
    private nonisolated(unsafe) static let tanimlar: [FontDosyasi: CTFontDescriptor] = {
        var sonuc: [FontDosyasi: CTFontDescriptor] = [:]
        for dosya in FontDosyasi.allCases {
            guard let url = fontURL(dosya.rawValue) else { continue }
            var hata: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &hata) {
                // Zaten kayıtlıysa da false döner; tanım yine dosyadan alınır.
                _ = hata?.takeRetainedValue()
            }
            if let dizi = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
               let ilk = dizi.first {
                sonuc[dosya] = ilk
            }
        }
        return sonuc
    }()

    /// `.app` içinde `Contents/Resources/Fonts`; `swift run` ile SwiftPM kaynak paketi.
    private static func fontURL(_ ad: String) -> URL? {
        let paket = "Inkpot_Inkpot.bundle"
        let klasorler: [URL?] = [
            Bundle.main.resourceURL?.appendingPathComponent("Fonts"),
            Bundle.main.resourceURL?.appendingPathComponent("\(paket)/Fonts"),
            Bundle.main.resourceURL?.appendingPathComponent("\(paket)/Contents/Resources/Fonts"),
            Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("\(paket)/Fonts"),
            Bundle.main.executableURL?.deletingLastPathComponent()
                .appendingPathComponent("\(paket)/Contents/Resources/Fonts"),
        ]
        for case let klasor? in klasorler {
            let url = klasor.appendingPathComponent("\(ad).ttf")
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    /// Temanın kendi eksen değerleriyle yazısı (ör. Afiş'in 118 pt'lik kelimesi). Dosya yoksa sistem yazısı.
    static func yazi(_ dosya: FontDosyasi, _ boyut: CGFloat, _ eksenler: [Eksen: CGFloat] = [:],
                     egik: Bool = false) -> Font {
        degiskenCT(dosya, boyut: boyut, eksenler: eksenler, egik: egik).map { Font($0) } ?? .system(size: boyut)
    }

    /// `egik`: italik dosyası olmayan yazıda 11° eğim.
    static func degiskenCT(_ dosya: FontDosyasi, boyut: CGFloat, eksenler: [Eksen: CGFloat],
                           egik: Bool = false) -> CTFont? {
        guard let temel = tanimlar[dosya] else { return nil }
        let anahtar = FontOnbellegi.Anahtar(dosya: dosya, boyut: boyut, eksenler: eksenler, egik: egik)
        return FontOnbellegi.ortak.al(anahtar) {
            var tanim = temel
            if !eksenler.isEmpty {
                var degisim: [NSNumber: NSNumber] = [:]
                for (eksen, deger) in eksenler {
                    degisim[NSNumber(value: eksen.rawValue)] = NSNumber(value: Double(deger))
                }
                tanim = CTFontDescriptorCreateCopyWithAttributes(
                    temel, [kCTFontVariationAttribute as String: degisim] as CFDictionary)
            }
            guard egik else { return CTFontCreateWithFontDescriptor(tanim, boyut, nil) }
            var egim = CGAffineTransform(a: 1, b: 0, c: 0.194, d: 1, tx: 0, ty: 0)
            return CTFontCreateWithFontDescriptor(tanim, boyut, &egim)
        }
    }

    /// Okuma yazısının ölçüleri: boşluk genişliği ve yazı kutusu (çıkıntı + iniş). Temanın okuma yazısını izler; yazı
    /// tipi yoksa boşluk 0,25 em, kutu 1 em.
    static func okumaOlcusu(_ boyut: CGFloat, agirlik: CGFloat = 400) -> OkumaYaziOlcusu {
        guard let ct = Yazi.okumaCT(boyut, agirlik: agirlik) else {
            return OkumaYaziOlcusu(bosluk: boyut * 0.25, kutu: boyut, ustBosluk: 0, altBosluk: 0)
        }
        var karakter: [UniChar] = [0x20]
        var glif: [CGGlyph] = [0]
        var bosluk = boyut * 0.25
        if CTFontGetGlyphsForCharacters(ct, &karakter, &glif, 1) {
            bosluk = CGFloat(CTFontGetAdvancesForGlyphs(ct, .horizontal, &glif, nil, 1))
        }
        // Kutunun harfin üstünde ve altında boş kalan payı: "d"nin tepesi ve "p"nin kuyruğu kutunun kenarına değmez.
        let ust = CTFontGetAscent(ct), alt = CTFontGetDescent(ct)
        let d = harfSiniri(ct, 0x64), p = harfSiniri(ct, 0x70)
        return OkumaYaziOlcusu(bosluk: bosluk, kutu: ust + alt + CTFontGetLeading(ct),
                               ustBosluk: d.map { max(0, (ust - $0.maxY).rounded(.down)) } ?? 0,
                               altBosluk: p.map { max(0, (alt + $0.minY).rounded(.down)) } ?? 0)
    }

    /// Okuma metninin satır ve resim ölçüleri, temanın okuma yazısıyla.
    static func okumaOlculeri(_ boyut: CGFloat, agirlik: CGFloat = 400, satir: CGFloat? = nil, cerceve: CGFloat = 0,
                              paragrafKati: CGFloat = 0.35) -> OkumaOlculeri {
        let o = okumaOlcusu(boyut, agirlik: agirlik)
        return OkumaOlculeri(yazi: boyut, kutu: o.kutu, satir: satir, ustBosluk: o.ustBosluk, altBosluk: o.altBosluk,
                             cerceve: cerceve, paragrafKati: paragrafKati)
    }

    private static func harfSiniri(_ ct: CTFont, _ kod: UniChar) -> CGRect? {
        var karakter: [UniChar] = [kod]
        var glif: [CGGlyph] = [0]
        guard CTFontGetGlyphsForCharacters(ct, &karakter, &glif, 1) else { return nil }
        let r = CTFontGetBoundingRectsForGlyphs(ct, .horizontal, &glif, nil, 1)
        return r.isNull || r.isEmpty ? nil : r
    }
}

/// Kurulan yazı tipleri: her gövde aynı tanımı yeniden kurmasın.
/// Okuma yazısının ölçüleri: sözcük arası boşluk, yazı kutusunun yüksekliği ve kutunun harflerin üstünde ("d") ile
/// altında ("p") boş kalan payları (`OkumaOlculeri`).
struct OkumaYaziOlcusu: Equatable {
    let bosluk: CGFloat
    let kutu: CGFloat
    let ustBosluk: CGFloat
    let altBosluk: CGFloat
}

private final class FontOnbellegi: @unchecked Sendable {
    struct Anahtar: Hashable {
        let dosya: Tema.FontDosyasi
        let boyut: CGFloat
        let eksenler: [Tema.Eksen: CGFloat]
        let egik: Bool
    }

    static let ortak = FontOnbellegi()
    private let kilit = NSLock()
    private var kayitlar: [Anahtar: CTFont] = [:]

    func al(_ anahtar: Anahtar, _ kur: () -> CTFont) -> CTFont {
        kilit.lock()
        defer { kilit.unlock() }
        if let f = kayitlar[anahtar] { return f }
        let yeni = kur()
        // Akıcı boyutlu yazılar (pencere genişliğine göre) sözlüğü sınırsız büyütmesin.
        if kayitlar.count > 400 { kayitlar.removeAll() }
        kayitlar[anahtar] = yeni
        return yeni
    }
}
#endif
