#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Seçili temanın renkleri, köşeleri ve hareketi (yazı tipleri `TemaYazi.swift`'te). Değerler `TemaPaleti`'nden ve
/// taslaklardan (docs/tasarim/temalar).
enum Tema {

    // MARK: Renk

    /// Bütün renkler seçili temadan (`TemaDeposu`). Adlar bütün uygulamanın dilidir; değerler `TemaPaleti`'nden gelir ya
    /// da ondan türetilir. Kural: pencere zemini üstünde doğrudan duran yazı `zeminYazi` / `zeminIkincil`; cam, kart ya da
    /// kâğıt üstündeki yazı `murekkep` / `ikincil` / `soluk`; `dugme` dolgusu üstündeki yazı `dugmeYazi`.
    enum Renk {
        private static var tema: TemaKimligi { TemaDeposu.ortak.secili }
        private static var palet: TemaPaleti { TemaPaleti.palet(tema) }

        // Zemin
        static var zemin: Color { cift(palet.zemin) }
        static var zeminYazi: Color { cift(palet.zeminYazi) }
        static var zeminIkincil: Color { cift(palet.zeminIkincil) }

        // Kâğıt, kart, cam üstü
        static var sayfa: Color { cift(palet.sayfa) }
        /// Saydamlığı azalt açıkken camın yerine geçen opak yüzey. Sahne'de camın taslaktaki uçuk mavisi.
        static var kagit: Color { tema == .sahne ? ikili(0xD2EEFF, palet.sayfa.koyu) : sayfa }
        static var murekkep: Color { cift(palet.murekkep) }
        static var ikincil: Color { cift(palet.ikincil) }
        static var soluk: Color { cift(palet.soluk) }

        /// Belirgin düğme dolgusu ve üstündeki yazı.
        static var dugme: Color { cift(palet.dugme) }
        static var dugmeYazi: Color { cift(palet.dugmeYazi) }

        /// Pencere zemini üstünde tek sözcüklük vurgu (ör. İlk açılıştaki sayı): zemini renkli temalarda sıcak sarı.
        static var zeminVurgu: Color { tersZemin ? ikili(0xFFD98A, 0xFFD98A) : de }
        /// Belirgin düğme doğrudan pencere zemini üstündeyken: zemini düğme renginde olan temalarda ters.
        static var zeminDugme: Color { tersZemin ? zeminYazi : dugme }
        static var zeminDugmeYazi: Color { tersZemin ? zemin : dugmeYazi }
        private static var tersZemin: Bool { tema == .pul || tema == .kitap }

        /// Sayılabilir isim (§5.4): mavi halka, "a/an".
        static var sayilabilir: Color { cift(palet.sayilabilir) }
        /// Sayılamaz isim: kehribar halka, "some".
        static var sayilamaz: Color { cift(palet.sayilamaz) }
        /// Düzensiz fiil (ve düzensiz biçimler): mor vurgu, "≠".
        static var duzensiz: Color { cift(palet.duzensiz) }
        /// Vurgu ve bağlantı mavisi; uyarı kehribarı (sayılabilir / sayılamaz ile aynı değerler).
        static var de: Color { sayilabilir }
        static var het: Color { sayilamaz }

        /// Eş/zıt çiftin iki yanı: sıcak `a`, serin `b`. Yazının altında `TemaPaleti.ciftIzi` (%45) opaklıkla durur.
        static var ciftA: Color { cift(palet.ciftA) }
        static var ciftB: Color { cift(palet.ciftB) }
        /// `acikKart`: gece sahnesindeki hep açık kartta.
        static func ciftRengi(_ yan: CiftYani, acikKart: Bool = false) -> Color {
            switch yan {
            case .a: acikKart ? AcikKart.ciftA : ciftA
            case .b: acikKart ? AcikKart.ciftB : ciftB
            }
        }

        // Ortak ekranların zemin parıltıları (`ArkaPlan`); Afiş düzdür.
        static var sicakParilti: Color {
            switch tema {
            case .aksam: ikili(0x3A2A52, 0x3A2A52)
            case .pul: ikili(0x2A5C4F, 0x14382F)
            case .kitap: ikili(0x6E2C3D, 0x3A1822)
            case .afis: zemin
            case .sahne: ikili(0xFFE3A6, 0x33304A)
            }
        }
        static var lilaParilti: Color {
            switch tema {
            case .aksam: ikili(0x342E66, 0x342E66)
            case .pul: ikili(0x275548, 0x12332B)
            case .kitap: ikili(0x6A2338, 0x351420)
            case .afis: zemin
            case .sahne: ikili(0xD3C8F2, 0x2C2A55)
            }
        }
        static var maviParilti: Color {
            switch tema {
            case .aksam: ikili(0x1F3F73, 0x1F3F73)
            case .pul: ikili(0x24564E, 0x103129)
            case .kitap: ikili(0x4C1A2C, 0x24101A)
            case .afis: zemin
            case .sahne: ikili(0x9CC6F6, 0x1E3560)
            }
        }

        /// Camın temaya göre tonu: zemini kâğıttan farklı temalarda (Pul, Açık kitap) cam üstündeki mürekkep okunsun diye
        /// cam sayfanın rengine yaklaşır. Gece sahnelerinde ton yoktur (`CamYuzey`).
        static var cam: Color {
            switch tema {
            case .aksam: cift(palet.sayfa, acikAlfa: 0.45, koyuAlfa: 0.45)
            case .pul, .kitap: cift(palet.sayfa, acikAlfa: 0.90, koyuAlfa: 0.75)
            case .afis: cift(palet.sayfa, acikAlfa: 0.75, koyuAlfa: 0.65)
            case .sahne: ikili(0xFFFFFF, 0x1D2B49, acikAlfa: 0.34, koyuAlfa: 0.45)
            }
        }
        /// Kelime kartının cam tonu: altındaki sayfa yazısı sızmasın diye `cam`'dan daha dolu.
        static var kartCami: Color {
            switch tema {
            case .aksam: cift(palet.sayfa, acikAlfa: 0.62, koyuAlfa: 0.62)
            case .pul, .kitap, .afis: cift(palet.sayfa, acikAlfa: 0.94, koyuAlfa: 0.88)
            case .sahne: cift(palet.sayfa, acikAlfa: 0.55, koyuAlfa: 0.62)
            }
        }
        /// Seçili satır.
        static var secili: Color {
            switch tema {
            case .aksam: ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.14, koyuAlfa: 0.14)
            case .sahne: ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.80, koyuAlfa: 0.14)
            case .pul, .kitap, .afis: cift(palet.murekkep, acikAlfa: 0.08, koyuAlfa: 0.13)
            }
        }
        /// İki parçalı seçimin (Asıl / Kolay) seçili parçası.
        static var seciliParca: Color { ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.90, koyuAlfa: 0.18) }
        /// Kart yüzeyi (metin kartı, "Nasıl kurulmuş?" paneli): hem zeminin hem sayfanın üstünde durur.
        static var kartYuzeyi: Color {
            switch tema {
            case .aksam: ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.09, koyuAlfa: 0.09)
            case .pul: ikili(0xF6F1DF, 0x1C2A26)
            case .kitap: ikili(0xF4F1EB, 0x2A2726)
            case .afis: ikili(0xF1F2F5, 0x1E242D)
            case .sahne: ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.58, koyuAlfa: 0.08)
            }
        }
        /// Bağlantı alanının zemini.
        static var baglantiZemini: Color { ikili(0xFFFFFF, 0xFFFFFF, acikAlfa: 0.9, koyuAlfa: 0.10) }
        /// Kitaplık kapaklarının ve tuğlaların yumuşak zeminleri (altı pastel); koyuda kısık karşılıkları.
        static func kapak(_ sira: Int) -> Color {
            let ciftler: [(UInt32, UInt32)] = [
                (0xDCE8F4, 0x2A3A5C), (0xE4DDF2, 0x3A3160), (0xF6E3CF, 0x4A3A3A),
                (0xDDEBDD, 0x27443F), (0xF3DCD6, 0x4B2F40), (0xF7EBC9, 0x474030),
            ]
            let (acik, koyu) = ciftler[((sira % ciftler.count) + ciftler.count) % ciftler.count]
            return ikili(acik, koyu)
        }
        static var kapakSayisi: Int { 6 }
        /// Çizimlerin kâğıdı (açık krem, görünümden bağımsız): resim çerçeveleri resimle bütünleşir.
        static var resimKagidi: Color { sabit(0xF4EFE6) }
        /// Kapak resimlerinin dış halkası, görünümden bağımsız.
        static var halka: Color { sabit(0xFFFDF8) }
        /// Ayrık parçacığın noktalı alt çizgisi ve renk dili dışındaki sözcüklerin halkası.
        static var notr: Color { tema == .aksam ? sabit(0x9FA2C6) : ikili(0x8A938D, 0x7D857F) }

        /// Halka renginin tek tonu: yazılı işaret, vurgu ve gölge. İki türlüde sayılabilir mavisi
        /// (iki renk halkada ve işaretin iki parçasında ayrı ayrı görünür: `halkaDolgusu`, `HalkaIsareti`).
        /// `acikKart`: gece sahnesindeki hep açık kartta (`AcikKart`).
        static func halkaTonu(_ r: HalkaRengi, acikKart: Bool = false) -> Color {
            switch r {
            case .sayilabilir, .ikili: acikKart ? AcikKart.sayilabilir : sayilabilir
            case .sayilamaz: acikKart ? AcikKart.sayilamaz : sayilamaz
            case .duzensiz: acikKart ? AcikKart.duzensiz : duzensiz
            case .notr: notr
            }
        }

        /// Halkanın dolgusu: iki türlüde çapraz ikiye bölünmüş mavi / kehribar (sol üst mavi), ötekilerde tek renk.
        static func halkaDolgusu(_ r: HalkaRengi, acikKart: Bool = false) -> AnyShapeStyle {
            guard r == .ikili else { return AnyShapeStyle(halkaTonu(r, acikKart: acikKart)) }
            return ikiYarim(halkaTonu(.sayilabilir, acikKart: acikKart), halkaTonu(.sayilamaz, acikKart: acikKart))
        }
        /// Metindeki resmin halkası. Afiş'te açık görünümde afişin kendi canlı rengi (halka yazı değildir, koyulaşması
        /// gerekmez); öbür temalarda `halkaDolgusu`.
        static func resimHalkasi(_ r: HalkaRengi) -> AnyShapeStyle {
            guard tema == .afis, r != .notr else { return halkaDolgusu(r) }
            func canli(_ r: HalkaRengi, _ koyu: RenkCifti) -> Color { ikili(AfisRenkleri.renkler(r).zemin.acik, koyu.koyu) }
            switch r {
            case .ikili: return ikiYarim(canli(.sayilabilir, palet.sayilabilir), canli(.sayilamaz, palet.sayilamaz))
            case .sayilamaz: return AnyShapeStyle(canli(r, palet.sayilamaz))
            case .duzensiz: return AnyShapeStyle(canli(r, palet.duzensiz))
            case .sayilabilir, .notr: return AnyShapeStyle(canli(.sayilabilir, palet.sayilabilir))
            }
        }
        private static func ikiYarim(_ mavi: Color, _ kehribar: Color) -> AnyShapeStyle {
            AnyShapeStyle(LinearGradient(
                stops: [.init(color: mavi, location: 0), .init(color: mavi, location: 0.5),
                        .init(color: kehribar, location: 0.5), .init(color: kehribar, location: 1)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        /// 0,5 pt ayırıcılar: mürekkebin soluk hâli.
        static var ayirici: Color { murekkep.opacity(tema == .aksam ? 0.16 : 0.10) }

        /// Palet çiftinden renk; hep koyu temada iki görünümde de koyu değer. Çift, dinamik renge çağrı anında yakalanır:
        /// tema değişince gövde yeniden çalışır ve yeni renk kurulur.
        static func cift(_ c: RenkCifti, acikAlfa: CGFloat = 1, koyuAlfa: CGFloat = 1) -> Color {
            ikili(c.acik, c.koyu, acikAlfa: acikAlfa, koyuAlfa: koyuAlfa)
        }

        /// Görünümden bağımsız renk (`0xRRGGBB`): temaların kendi sabitleri de bununla yazılır.
        static func sabit(_ h: UInt32, _ alfa: CGFloat = 1) -> Color {
            Color(nsColor: NSColor(onaltilik: h, alfa: alfa))
        }

        static func ikili(_ acik: UInt32, _ koyu: UInt32,
                          acikAlfa: CGFloat = 1, koyuAlfa: CGFloat = 1) -> Color {
            if tema.hepKoyu { return sabit(koyu, koyuAlfa) }
            return Color(nsColor: NSColor(name: nil) { gorunum in
                gorunum.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                    ? NSColor(onaltilik: koyu, alfa: koyuAlfa)
                    : NSColor(onaltilik: acik, alfa: acikAlfa)
            })
        }
    }

    // MARK: Açık kart

    /// Gece sahnelerinin (Kasaba, Akşam yürüyüşü) hep açık cam kartlarındaki renkler: seçili temanın açık değerleri; hep
    /// koyu temanın (Akşam) açık karşılığı olmadığından onda sıcak kâğıt mürekkebi.
    enum AcikKart {
        private static func sec(_ cift: KeyPath<TemaPaleti, RenkCifti>, _ yedek: UInt32) -> Color {
            let tema = TemaDeposu.ortak.secili
            return Renk.sabit(tema.hepKoyu ? yedek : TemaPaleti.palet(tema)[keyPath: cift].acik)
        }
        static var kagit: Color { Renk.sabit(0xFFFDF8) }
        static var murekkep: Color { sec(\.murekkep, 0x23302A) }
        static var ikincil: Color { sec(\.ikincil, 0x3E4A44) }
        static var soluk: Color { sec(\.soluk, 0x4A5650) }
        static var sayilabilir: Color { sec(\.sayilabilir, 0x1F5FC4) }
        static var sayilamaz: Color { sec(\.sayilamaz, 0xB5480F) }
        static var duzensiz: Color { sec(\.duzensiz, 0x74509F) }
        static var ciftA: Color { sec(\.ciftA, 0xFFD84A) }
        static var ciftB: Color { sec(\.ciftB, 0x6EDCC0) }
    }

    // MARK: Köşe

    enum Kose {
        private static func sec(_ aksam: CGFloat, _ pul: CGFloat, _ kitap: CGFloat, _ afis: CGFloat,
                                _ sahne: CGFloat) -> CGFloat {
            switch TemaDeposu.ortak.secili {
            case .aksam: aksam
            case .pul: pul
            case .kitap: kitap
            case .afis: afis
            case .sahne: sahne
            }
        }
        /// Büyük yüzeyler (kenar çubuğu, kâğıt, getirme kartı).
        static var yuzey: CGFloat { sec(30, 16, 8, 0, 34) }
        /// Kartlar (Kitaplık metin kartı).
        static var kart: CGFloat { sec(20, 14, 6, 0, 24) }
        /// Çipler.
        static var cip: CGFloat { sec(14, 8, 5, 0, 14) }
        /// Metinli düğmeler: kapsül yarıçapına kırpılır.
        static var dugme: CGFloat { sec(999, 999, 8, 0, 999) }
        /// Kenar çubuğu satırı: yüzeyin 12 pt içinde eşmerkezli.
        static var satir: CGFloat { sec(18, 10, 5, 0, 22) }
    }

    // MARK: Hareket

    enum Hareket {
        /// Temel yay.
        static var yay: Animation { .spring(response: 0.35, dampingFraction: 0.85) }
        /// "Hareketi azalt" açıkken yay yerine solma.
        static var solma: Animation { .easeInOut(duration: 0.2) }
        static func uygun(_ hareketiAzalt: Bool) -> Animation { hareketiAzalt ? solma : yay }
        /// Tema değişimi: bütün pencere çapraz solar.
        static var tema: Animation { .easeInOut(duration: 0.25) }
        /// Fareyle üstüne gelme / basılma geri bildirimi.
        static var dokunus: Animation { .easeOut(duration: 0.12) }
    }
}

extension NSColor {
    convenience init(onaltilik h: UInt32, alfa: CGFloat = 1) {
        self.init(srgbRed: CGFloat((h >> 16) & 0xFF) / 255,
                  green: CGFloat((h >> 8) & 0xFF) / 255,
                  blue: CGFloat(h & 0xFF) / 255,
                  alpha: alfa)
    }
}
#endif
