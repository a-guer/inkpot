#if os(macOS)
import InkpotCore
import SwiftUI

/// Sayfadaki metnin biçimi. Varsayılanı ortak Oku'nun biçimidir (23 pt, 3,2 satır, daire resimler).
struct OkuMetniBicimi: Equatable {
    /// Resimli sözcüğün üstündeki resim.
    enum Resim: Equatable {
        /// Daire; `halka` > 0 ise sözcüğün renginde halka, 0 ise 1 pt kâğıt halkası.
        case daire(halka: CGFloat = 0)
        /// Köşeli (pul, fotoğraf); `kenar`: sözcüğün renginde çerçeve.
        case kare(kenar: CGFloat = 2, kose: CGFloat = 0)
        /// Resim satırda durmaz. Tema resimleri başka yere koyabilir (`okuSozcukKonumlari`); fareyle açılan baloncuk
        /// yine çalışır.
        case yok

        var cerceve: CGFloat {
            switch self {
            case .daire(let h): h
            case .kare(let k, _): k
            case .yok: 0
            }
        }

        var sekil: ResimSekli {
            switch self {
            case .daire, .yok: .daire
            case .kare(_, let kose): .kose(kose)
            }
        }
    }

    /// Kartı yanda açık olan sözcük. Verilmezse sözcüğün renginde açık zemin.
    struct Secili: Equatable {
        var zemin: Color
        var yazi: Color? = nil
        var kose: CGFloat = 6
        /// Zeminin sözcüğün iki yanına taşması (satırı kaydırmaz).
        var pay: CGFloat = 3
        /// Satırda sözcüğün iki yanında açılan yer, satır kırılırken hesaba katılır (0: satır kaymaz).
        var yer: CGFloat = 0
        /// `yer` gibi, ama satırlar yeniden kırılmaz: aynı satırdaki sonraki sözcükler sağa kayar, metin en çok bunun iki
        /// katı kadar `enGenis`i aşar.
        var bosluk: CGFloat = 0
        /// Zeminin her zamanki yüksekliğine (fare vurgusunun kutusu) ek: üstte ve altta.
        var ust: CGFloat = 0
        var alt: CGFloat = 0
        /// Seçili sözcüğün resmi için `resimUst`; nil: ötekilerle aynı.
        var resimUst: CGFloat? = nil
        /// Seçiliyken sözcüğün alt çizgisi de kalır (`OkuMetniBicimi.altCizgi`).
        var altCizgi = false
    }

    /// Yazı boyu, okurun seçtiği boyutun (varsayılan 23) katı: 50 pt için `50 / 23`.
    var katsayi: CGFloat = 1
    /// Satır yüksekliği, yazının katı; nil: 3,2 (çerçeveli resim sığmazsa daha fazla). Resimli biçimde küçük verilirse
    /// resimler üst satıra değer.
    var satirKati: CGFloat? = nil
    var paragrafKati: CGFloat = 0.35
    /// Satırın en çok genişliği (pt).
    var enGenis: CGFloat = 660
    /// Satırlar ortalanır.
    var ortala = false
    var agirlik: CGFloat = 400
    /// Harf aralığı (em).
    var harfAraligi: CGFloat = 0
    /// Yazı rengi; nil: `Tema.Renk.murekkep`.
    var renk: Color? = nil
    var resim: Resim = .daire()
    /// Çerçeveli (`.kare`, halkalı `.daire`) resmin arkasındaki kâğıt; nil: çizimlerin krem kâğıdı.
    var resimKagidi: Color? = nil
    /// Resim ile sözcük arasına eklenen boşluk, 23 pt yazıda (`OkumaOlculeri.resimBoslugu`).
    var resimBoslugu: CGFloat = 0
    /// Tanınan kelimede resmin küçülme payı (`OkumaOlculeri.resimKuculmesi`).
    var resimKuculmesi: Double = 1
    /// Resmin sözcükten ek uzaklığı (pt, yazıyla büyümez); üst satıra değecekse resim o kadar küçülür.
    var resimUst: CGFloat = 0
    /// Çerçeveli resmin yumuşak gölgesi.
    var resimGolgesi = true
    /// Resimli sözcüğün altında kendi renginde çizgi (kalınlık); nil: yok.
    var altCizgi: CGFloat? = nil
    var secili: Secili? = nil
    /// Verilirse kaydırılan sayfanın altında yarım satır görünmez: satır, resimleriyle birlikte, bütünüyle görünür alana
    /// (alt kenarın bu kadar üstüne) girince belirir. `OkuKaydirma`nın solması böyle bir biçimde 0 verilir.
    var satirSonu: CGFloat? = nil
    /// `okuSozcukKonumlari` yalnız resimlilerin değil bütün sözcüklerin yerini verir (satır sonlarını bilen tema).
    var butunKonumlar = false

    @MainActor
    func olcu(_ yaziBoyutu: CGFloat) -> OkumaOlculeri {
        let yazi = (yaziBoyutu * katsayi * 2).rounded() / 2
        var o = Tema.okumaOlculeri(yazi, agirlik: agirlik, satir: satirKati.map { (yazi * $0).rounded() },
                                   cerceve: resim.cerceve, paragrafKati: paragrafKati)
        o.resimBoslugu = (resimBoslugu * yazi / OkumaOlculeri.tabanYazi).rounded()
        o.resimKuculmesi = resimKuculmesi
        return o
    }
}

// MARK: - Sözcük konumları

/// Resimli sözcüklerin sınırları (belirteç sırası → yer).
struct OkuSozcukCapalari: PreferenceKey {
    static var defaultValue: [Int: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) {
        value.merge(nextValue()) { ilk, _ in ilk }
    }
}

extension View {
    /// İçindeki `OkuMetni`nin resimli sözcüklerinin yerleri, bu görünümün koordinatlarında (sol üst köşe 0, 0): kenar
    /// resimleri sözcüğünün satırına hizalanır. `ustune` görünümün üstüne çizilir. Kaydırılan içerikte `OkuKaydirma`nın
    /// içine konur: konumlar içerikle birlikte kayar.
    func okuSozcukKonumlari<Ust: View>(@ViewBuilder ustune: @escaping ([Int: CGRect], CGSize) -> Ust) -> some View {
        overlayPreferenceValue(OkuSozcukCapalari.self) { capalar in
            GeometryReader { g in
                ustune(capalar.mapValues { g[$0] }, g.size)
            }
        }
    }
}

extension EnvironmentValues {
    /// `OkuMetniBicimi.butunKonumlar` gibi, ama kaydırmadan gelir: `OkuKaydirma` sözcükleri tek tek sayarken açar.
    @Entry var okuButunKonumlar: Bool = false
}

// MARK: - Metin

/// Sayfanın metni: tıklanan sözcükler, üstlerindeki resimler, okunan sözcük, cümle vurgusu, fare baloncuğu, sağ tık
/// menüsü ve VoiceOver. Bütün davranış buradadır; tema yalnız `bicim` verir ve metni yerleştirir.
///
/// `parcalar` verilirse sayfanın yalnız o kısmı çizilir (`OkuBaglami.dilim`); verilmezse bütün sayfa (0. sayfada başlık
/// paragrafı hariç). Genişliği alanına uyar, `bicim.enGenis`i aşmaz. Sayfa değişince `o.gecis` ile değişir.
struct OkuMetni: View {
    let o: OkuBaglami
    var bicim = OkuMetniBicimi()
    var parcalar: [OkumaParcasi]? = nil
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(_ o: OkuBaglami, bicim: OkuMetniBicimi = OkuMetniBicimi(), parcalar: [OkumaParcasi]? = nil) {
        self.o = o
        self.bicim = bicim
        self.parcalar = parcalar
    }

    var body: some View {
        let kolay = o.model.gosterilenKolay != nil
        ZStack {
            // Asıl ↔ Kolay: 0,2 sn çapraz solma; "Hareketi azalt"ta anında.
            ZStack(alignment: .topLeading) {
                OkuAkisi(o: o, bicim: bicim, parcalar: parcalar)
                    .id(kolay)
                    .transition(.opacity)
            }
            .animation(hareketiAzalt ? nil : .easeInOut(duration: 0.2), value: kolay)
            .opacity(o.model.metinGizli ? 0 : 1)
            .id(o.sayfa)
            .transition(o.gecis)
        }
        .frame(maxWidth: bicim.enGenis)
        .kartBulaniklastir()
    }
}

/// Sayfanın akışı: sözcükler ve üstlerindeki resimler (İngilizce yerel ayarla).
private struct OkuAkisi: View {
    let o: OkuBaglami
    let bicim: OkuMetniBicimi
    let parcalar: [OkumaParcasi]?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.okuButunKonumlar) private var butunKonumlar

    /// Çizilen parçalar, akış öğeleri ve VoiceOver etiketleri.
    private struct Icerik {
        let parcalar: [OkumaParcasi]
        let ogeler: [AkisOgesi]
        let etiketler: [Int: String]
    }

    private struct ResimliOge {
        let oge: Int
        let parca: OkumaParcasi
        let boyut: CGFloat
    }

    private var icerik: Icerik {
        guard let parcalar else {
            return Icerik(parcalar: o.icerik.parcalar, ogeler: o.icerik.ogeler, etiketler: o.icerik.etiketler)
        }
        let ogeler = akisOgeleri(parcalar)
        return Icerik(parcalar: parcalar, ogeler: ogeler, etiketler: erisimEtiketleri(ogeler))
    }

    var body: some View {
        let ic = icerik
        let olcu = bicim.olcu(o.yaziBoyutu)
        let bosluk = Tema.okumaOlcusu(olcu.yazi, agirlik: bicim.agirlik).bosluk + bicim.harfAraligi * olcu.yazi
        let model = o.model
        // Açık çeviri: baloncuğun çapalandığı sözcük ve cümle vurgusunu taşıyan öğeler. Yalnız açıldığı metinde
        // (aynı kimlik) geçerlidir: gösterilen sürüm değişince aynı karede görünmez olur, sonra kapanır.
        let ceviri = o.durum.acikCeviri.flatMap { $0.kaynak == o.icerik.kimlik ? $0 : nil }
        let vurguOgeleri = model.vurguAraligi.flatMap { v in
            v.kaynak == o.icerik.kimlik ? cumleVurgusu(ic.ogeler, parcalar: ic.parcalar, aralik: v.aralik) : nil
        } ?? []
        let secili = o.kartYanda ? o.seciliParca?.id : nil
        let izler = sayfaIzleri(ic.ogeler, parcalar: ic.parcalar, isaretler: o.isaretler, acik: o.acikCift,
                                secili: bicim.secili == nil ? secili : nil)
        let izliler = izler.izliler
        let kayanSecili: Int? = (bicim.secili?.bosluk ?? 0) > 0 ? secili : nil
        let resimliler: [ResimliOge] = bicim.resim == .yok ? [] : ic.ogeler.indices.compactMap { i in
            guard let p = ic.ogeler[i].parca, ic.parcalar.indices.contains(p),
                  let b = SozcukGorunumu.resimBoyutu(ic.parcalar[p], olcu) else { return nil }
            return ResimliOge(oge: i, parca: ic.parcalar[p], boyut: b)
        }

        AkisDuzeni(olcu: olcu, ortala: bicim.ortala) {
            ForEach(Array(ic.ogeler.enumerated()), id: \.offset) { i, oge in
                ogeGorunumu(i, oge, ic, olcu: olcu, bosluk: bosluk, ceviriSozcugu: ceviri?.parca,
                            cumlede: vurguOgeleri.contains(i), secili: secili, izli: izliler.contains(i),
                            notlu: izler.notlar.contains(i))
                    .bitenSatir(oge.tur == .sozcuk || oge.tur == .noktalama ? bicim.satirSonu : nil)
                    .akisTuru(oge.tur)
                    .akisDizesi(oge.dizeMi)
                    .akisPayi(pay(oge, ic, secili: secili))
            }
            // Resimler akıştan sonra: düzen onları sözcüklerin üstüne koyar, kelimeleri itmez.
            ForEach(resimliler, id: \.parca.id) { r in
                SozcukResmi(parca: r.parca, bicim: bicim.resim, kagit: bicim.resimKagidi,
                            golge: bicim.resimGolgesi, fare: model.fare,
                            tikla: { o.kartAc(r.parca) })
                    // Resim satırıyla birlikte: altındaki yazı kutusunun payı kadar erken.
                    .bitenSatir(bicim.satirSonu.map { $0 + olcu.kutu - olcu.resimAltKenari })
                    .akisResmi(oge: r.oge, boyut: r.boyut)
                    .transition(hareketiAzalt ? .opacity
                                : .scale(scale: 0.6, anchor: .bottom).combined(with: .opacity))
            }
        }
        // Eş ve zıtların izi: çevirinin vurgusunun ve sözcüklerin arkasında.
        .backgroundPreferenceValue(CiftIzCapalari.self) {
            CiftIzleri(capalar: $0, izler: izler, satirSonu: bicim.satirSonu)
        }
        // Açık çevirinin cümlesi: sözcük ve noktalamaların arkasında tek katmanlı %8 vurgu.
        .backgroundPreferenceValue(CumleVurgusuCapalari.self) { CumleVurgusu(capalar: $0, gorunur: model.vurguGorunur) }
        // Durum değişince (ör. bakılan kelime yeniden büyür) resim boyutu yay ile değişir; sözcükler
        // yerinde kalır. "Hareketi azalt"ta solma.
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.durum.ogrenmeSurumu)
        // Seçili sözcüğün yanına boşluk açan biçimde satırın kayması.
        .animation(hareketiAzalt ? nil : Tema.Hareket.solma, value: kayanSecili)
        .environment(\.locale, ingilizceYerel)
        .environment(\.okumaOlculeri, olcu)
    }

    private func pay(_ oge: AkisOgesi, _ ic: Icerik, secili: Int?) -> AkisPayi {
        guard let secili, let s = bicim.secili, let i = oge.parca, ic.parcalar.indices.contains(i),
              ic.parcalar[i].id == secili else { return AkisPayi(ust: bicim.resimUst) }
        return AkisPayi(yan: s.bosluk, ust: s.resimUst ?? bicim.resimUst)
    }

    @ViewBuilder
    private func ogeGorunumu(_ sira: Int, _ oge: AkisOgesi, _ ic: Icerik, olcu: OkumaOlculeri, bosluk: CGFloat,
                             ceviriSozcugu: Int?, cumlede: Bool, secili: Int?, izli: Bool, notlu: Bool) -> some View {
        switch oge.tur {
        case .sozcuk:
            if let i = oge.parca, ic.parcalar.indices.contains(i) {
                let parca = ic.parcalar[i]
                let belirtecler = o.belirtecler, model = o.model, durum = o.durum
                let yeriVar = parca.resim != nil || bicim.butunKonumlar || butunKonumlar
                SozcukGorunumu(parca: parca, olcu: olcu, bicim: bicim, etiket: ic.etiketler[sira] ?? parca.metin,
                               etkin: model.ustunde == parca.id, baloncukAcik: model.baloncuk == parca.id,
                               okunuyor: o.okunan == parca.id, secili: secili == parca.id, fare: model.fare,
                               tikla: { o.kartAc(parca) },
                               ceviriCapasi: ceviriSozcugu == parca.id, cumlede: cumlede, izli: izli,
                               menu: durum.kartKipselAcik ? nil : SozcukMenusu(
                                   cevir: { model.cumleyiCevir(parca, belirtecler: belirtecler) },
                                   dinle: { durum.buradanDinle(parca: parca.id, belirtecler: belirtecler) }))
                    .anchorPreference(key: OkuSozcukCapalari.self, value: .bounds) {
                        yeriVar ? [parca.id: $0] : [:]
                    }
                    .anchorPreference(key: CiftIzCapalari.self, value: .bounds) { izli || notlu ? [sira: $0] : [:] }
                    .padding(.horizontal, secili == parca.id ? bicim.secili?.yer ?? 0 : 0)
            } else {
                // Her öğe tam bir alt görünüm olmalı (düzen öğe sırasına göre resim bağlar).
                Color.clear.frame(width: 0, height: 0)
            }
        case .noktalama:
            Text(oge.metin)
                .font(Tema.Yazi.okuma(olcu.yazi, agirlik: bicim.agirlik))
                .tracking(bicim.harfAraligi * olcu.yazi)
                .foregroundStyle(bicim.renk ?? Tema.Renk.murekkep)
                .lineLimit(1)
                .fixedSize()
                .anchorPreference(key: CumleVurgusuCapalari.self, value: .bounds) { cumlede ? [$0] : [] }
                .accessibilityHidden(true)
        case .bosluk, .yapisikBosluk:
            Color.clear.frame(width: bosluk, height: 1).accessibilityHidden(true)
        case .paragraf:
            Color.clear.frame(width: 0, height: 0).accessibilityHidden(true)
        }
    }
}

extension View {
    /// Görünümün altı, kaydırma görünümünün alt kenarının `pay` üstüne inmişse görünmez (`OkuMetniBicimi.satirSonu`).
    /// Yalnız çizimi etkiler; kaydırdıkça yerleşim değişmez. `ilk`: `satirSaydamligi`.
    @ViewBuilder
    func bitenSatir(_ pay: CGFloat?, ilk: CGFloat = .infinity) -> some View {
        if let pay {
            visualEffect { icerik, yer in
                icerik.opacity(yer.bounds(of: .scrollView).map {
                    satirSaydamligi(gorunenAlt: $0.maxY, boy: yer.size.height, pay: pay, ilk: ilk)
                } ?? 1)
            }
        } else {
            self
        }
    }

    /// Metin sonunun bir parçası (başlık, soru, seçenek, kutu): metnin satırları gibi, altta yarım görünmez. Payı
    /// `MetninSonuBicimi.satirSonu` verir; verilmeyen biçimde etkisizdir.
    func sonuParcasi(ilk: CGFloat = .infinity) -> some View { modifier(SonuParcasi(ilk: ilk)) }

    /// Kayan metin üstte sert kesilmesin: sayfanın renginde solma, yalnız kaydırılınca görünür ki baştayken ilk satırın
    /// resmini soldurmasın. Kenara değen ilk 9 pt düz kâğıttır: yarım harf üstündekine yapışmaz. `OkuKaydirma`ya uygulanır.
    func okuUstSolmasi() -> some View { modifier(OkuUstSolmasi()) }
}

extension EnvironmentValues {
    @Entry var sonuSatirPayi: CGFloat? = nil
}

extension View {
    func sonuSatirPayi(_ pay: CGFloat?) -> some View { environment(\.sonuSatirPayi, pay) }
}

private struct SonuParcasi: ViewModifier {
    let ilk: CGFloat
    @Environment(\.sonuSatirPayi) private var pay

    func body(content: Content) -> some View { content.bitenSatir(pay, ilk: ilk) }
}

private struct OkuUstSolmasi: ViewModifier {
    @State private var kaydi = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { g in
                g.contentOffset.y + g.contentInsets.top > 2
            } action: { _, yeni in
                kaydi = yeni
            }
            .overlay(alignment: .top) {
                LinearGradient(stops: [.init(color: Tema.Renk.sayfa, location: 0), .init(color: Tema.Renk.sayfa, location: 0.3),
                                       .init(color: Tema.Renk.sayfa.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 30)
                    .opacity(kaydi ? 1 : 0)
                    .animation(Tema.Hareket.solma, value: kaydi)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

// MARK: - Kaydırma

/// "Aşağıda devamı var": görünen son satırın altında küçük ok. Sayfanın sonuna gelince kaybolur. İçeriğin altına konur,
/// oradan görünür alanın altına çekilir. Yarım satır göstermeyen biçimlerle (`OkuMetniBicimi.satirSonu`) kullanılır.
struct OkuDevami: View {
    var body: some View {
        Image(systemName: "chevron.down")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Tema.Renk.soluk)
            .frame(height: 12)
            .visualEffect { icerik, yer in
                let kalan = yer.bounds(of: .scrollView).map { $0.maxY - yer.size.height } ?? 0
                return icerik
                    .offset(y: min(kalan, 0))
                    .opacity(Double(min(max((-kalan - 20) / 20, 0), 1)))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Sayfayı kaydıran görünüm: görülen kısmı ziyarete bildirir ("geçti" sinyali), altta devamı varsa yumuşak solma gösterir,
/// okunan sözcüğü görünür alanda tutar, kipsel kartta bulanıklaşır ve sayfa değişince baştan başlar. Kaydırma çubuğu yer
/// kaplamaz (tekerlek, iz dörtgeni ve klavyeyle).
struct OkuKaydirma<Icerik: View>: View {
    let o: OkuBaglami
    /// Alttaki solmanın yüksekliği.
    var solma: CGFloat = 64
    /// Görülen oran yerine ekrana gelen sözcükler tek tek bildirilir: sayfanın üstünü göstermeden ortasından açılabilen
    /// düzen için. Okurun saklanan yerinden (`SayfaModeli.yer`) açılan sayfada, yani okurken tema değişince, kendiliğinden
    /// böyledir.
    var sozcukSozcuk = false
    @ViewBuilder let icerik: Icerik

    init(_ o: OkuBaglami, solma: CGFloat = 64, sozcukSozcuk: Bool = false, @ViewBuilder icerik: () -> Icerik) {
        self.o = o
        self.solma = solma
        self.sozcukSozcuk = sozcukSozcuk
        self.icerik = icerik()
    }

    var body: some View {
        ZStack {
            Govde(o: o, solma: solma, sozcukSozcuk: sozcukSozcuk, icerik: icerik)
                .id(o.sayfa)
                .transition(o.gecis)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private struct Govde: View {
        let o: OkuBaglami
        let solma: CGFloat
        let icerik: Icerik
        /// Sayfa açılırken bir kez seçilir: yer kaydırdıkça değişir, sayma biçimi değişmez.
        @State private var sozcukSozcuk: Bool
        /// `sozcukSozcuk`: görünen sözcükler. Sınıftır: kaydırırken sayfa yeniden çizilmez.
        @State private var izci: GorunenIzcisi
        /// Kaydırılabilir içeriğin altında görünmeyen kısım var: altta yumuşak solma ipucu.
        @State private var asagidaVar = false
        /// Otomatik kaydırma için en son denetlenen okunan sözcük (her sözcük bir kez denetlenir).
        @State private var kaydirmaDenetlenen: Int? = nil
        /// Okurun yeri (`SayfaModeli.yer`): tema değişince yeni düzen aynı yerden açılır. Yerine gelene dek yeni yer
        /// yazılmaz (ilk ölçüm tepeyi bildirir).
        @State private var geriYuklenecek: Double?
        /// Görünmez çapanın yüksekliği (pt, içeriğin tepesinden).
        @State private var capaYeri: CGFloat? = nil
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        private static var capaKimligi: String { "okumaYeri" }
        private static var sonKimligi: String { "okumaSonu" }
        /// Ekran görüntüsünde metnin sonu istendi: içerik uzadıkça sayfa sonunda durur.
        private var sonda: Bool { Baslatma.simdiki.okuSonu && o.sonSayfa }

        private struct Olcu: Equatable {
            let konum: Double
            let icerik: Double
            let kap: Double
        }

        init(o: OkuBaglami, solma: CGFloat, sozcukSozcuk: Bool, icerik: Icerik) {
            self.o = o
            self.solma = solma
            self.icerik = icerik
            // Ortadan açılan sayfada görülen en alt nokta yetmez: Sahne'de atlanan cümleler hiç gösterilmemiştir.
            _sozcukSozcuk = State(initialValue: sozcukSozcuk || o.model.yer > 0)
            _izci = State(initialValue: GorunenIzcisi(donus: o.model.yer))
            _geriYuklenecek = State(initialValue: o.model.yer > 0 ? o.model.yer : nil)
        }

        /// Kaydırma ya da yerleşim değişti: önce saklanan yere dönülür, sonra yer izlenir.
        private func olculdu(_ m: Olcu) {
            if sozcukSozcuk {
                izci.goruldu(o) { $0.kaydirildi(konum: m.konum, icerik: m.icerik, kap: m.kap, solma: Double(solma / 2)) }
            }
            guard let oran = geriYuklenecek else {
                o.model.yer = OkumaYeri.oran(konum: m.konum, icerik: m.icerik)
                return
            }
            guard m.icerik > 0, m.kap > 0, capaYeri == nil else { return }
            if let y = OkumaYeri.konum(oran: oran, icerik: m.icerik, kap: m.kap) {
                capaYeri = CGFloat(y)
            } else {
                geriYuklenecek = nil
            }
        }

        private struct Yazi: Equatable {
            let kimlik: UInt64
            let gizli: Bool
        }

        @ViewBuilder
        private var izlenen: some View {
            if sozcukSozcuk {
                icerik
                    .environment(\.okuButunKonumlar, true)
                    .okuSozcukKonumlari { yerler, _ in
                        Color.clear
                            .onChange(of: yerler, initial: true) { _, yeni in izci.goruldu(o) { $0.yerler = yeni } }
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .onAppear { o.model.ziyaret.kaydirmayiBirak() }
                    // Sürüm geçişinde iki metin bir an üst üstedir ve ziyaret yenilenir: yazı oturunca bildirilir.
                    .task(id: Yazi(kimlik: o.icerik.kimlik, gizli: o.model.metinGizli)) {
                        izci.oturan = nil
                        guard !o.model.metinGizli else { return }
                        try? await Task.sleep(for: .milliseconds(300))
                        guard !Task.isCancelled else { return }
                        izci.oturan = o.icerik.kimlik
                        izci.goruldu(o)
                    }
            } else {
                icerik
            }
        }

        var body: some View {
            let ziyaret = o.model.ziyaret
            let okunan = o.okunan
            ScrollViewReader { kaydirma in
                ScrollView {
                    izlenen
                        // Kipsel kart: bulanıklık kaydırma görünümünün içinde (dışarıdan `.blur` ulaşmaz).
                        .kartBulaniklastir()
                        .frame(maxWidth: .infinity)
                        // Kaydırılmadan görünen kısım için içerik yüksekliği (kaydırmasız sayfa tamamen görülür).
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if !sozcukSozcuk { ziyaret.icerikDegisti($0) } }
                        .background(alignment: .top) {
                            if let capaYeri {
                                Color.clear
                                    .frame(width: 1, height: 1)
                                    .id(Self.capaKimligi)
                                    .padding(.top, capaYeri)
                                    .accessibilityHidden(true)
                            }
                        }
                        .background(alignment: .bottom) {
                            if sonda { Color.clear.frame(width: 1, height: 1).id(Self.sonKimligi).accessibilityHidden(true) }
                        }
                }
                .scrollIndicators(.never)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if !sozcukSozcuk { ziyaret.kapDegisti($0) } }
                // Ziyaret boyunca görülen en alt nokta, metnin boyuna göre (altındaki metin sonu sayılmaz).
                .onScrollGeometryChange(for: Double.self) { g in
                    let oran = metinOrani(gorulenAlt: Double(g.contentOffset.y + g.containerSize.height),
                                          icerik: Double(g.contentSize.height), son: Double(ziyaret.son))
                    return (oran * 100).rounded() / 100
                } action: { _, oran in
                    if !sozcukSozcuk { ziyaret.goruldu(oran) }
                }
                .onScrollGeometryChange(for: Olcu.self) { g in
                    Olcu(konum: Double(g.contentOffset.y + g.contentInsets.top), icerik: Double(g.contentSize.height),
                         kap: Double(g.containerSize.height))
                } action: { eski, yeni in
                    olculdu(yeni)
                    if sonda, eski.icerik != yeni.icerik {
                        Task { @MainActor in kaydirma.scrollTo(Self.sonKimligi, anchor: .bottom) }
                    }
                }
                .onChange(of: capaYeri) { _, yeni in
                    guard yeni != nil else { return }
                    // Çapa yerleştikten sonra: aynı güncellemede kaydırma görünümü onu daha tanımaz.
                    Task { @MainActor in
                        kaydirma.scrollTo(Self.capaKimligi, anchor: .top)
                        geriYuklenecek = nil
                    }
                }
                // "Aşağıda devamı var": görünür alanın altında içerik kaldıkça altta yumuşak solma.
                .onScrollGeometryChange(for: Bool.self) { g in
                    g.visibleRect.maxY < g.contentSize.height - 2
                } action: { _, yeni in
                    withAnimation(Tema.Hareket.solma) { asagidaVar = yeni }
                }
                .mask {
                    VStack(spacing: 0) {
                        Rectangle()
                        LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                            .frame(height: asagidaVar ? solma : 0)
                    }
                }
                // Otomatik kaydırma: okunan sözcük görünür alanın alt 80 pt'sine girince sayfa onu üçte bir
                // yüksekliğe getirir (yay; "Hareketi azalt"ta animasyonsuz).
                .overlayPreferenceValue(OkunanCapasi.self) { capa in
                    GeometryReader { g in
                        let alt = capa.map { g[$0].maxY }
                        // Çapa yerleşimden sonra yeni sözcüğe geçer: denetim çapanın konumu değişince yapılır,
                        // her sözcük için bir kez (elle kaydırma okunan sözcüğü geri çekmez).
                        Color.clear
                            .onChange(of: alt) { _, yeniAlt in
                                guard let okunan, okunan != kaydirmaDenetlenen, let yeniAlt else { return }
                                kaydirmaDenetlenen = okunan
                                guard yeniAlt > g.size.height - 80 else { return }
                                withAnimation(hareketiAzalt ? nil : Tema.Hareket.yay) {
                                    kaydirma.scrollTo(OkunanCapasi.kimlik, anchor: UnitPoint(x: 0.5, y: 0.35))
                                }
                            }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
        }
    }
}

/// Kaydırılan sayfanın görünen sözcüklerini (`GorunenSozcukler`) her değişimde ziyarete yazar.
@MainActor
private final class GorunenIzcisi {
    private var gorunen: GorunenSozcukler
    /// Ekranda oturmuş metnin kimliği. Sürüm değişince yerler yeni metnindir ama kimlik eskidir: o arada bildirilmez.
    var oturan: UInt64?

    init(donus: Double) { gorunen = GorunenSozcukler(donus: donus) }

    func goruldu(_ o: OkuBaglami, _ degistir: (inout GorunenSozcukler) -> Void = { _ in }) {
        degistir(&gorunen)
        gorunen.hazir = oturan == o.icerik.kimlik && !o.model.metinGizli
        let belirtecler = gorunen.belirtecler
        if !belirtecler.isEmpty { o.goruldu(belirtecler: belirtecler) }
    }
}

// MARK: - Baloncuk

/// Açık baloncuk: sözcüğün resminin üstünde; araç çubuğuna değecekse sözcüğün altında. Tıklamayı
/// ve fareyi almaz (odak çalmaz), fare ayrılınca kapanır.
struct BaloncukKatmani: View {
    let capa: BaloncukCapasi.Deger?
    let baloncuk: Int?
    let parcalar: [OkumaParcasi]
    /// Baloncuğun üst kenarının inemeyeceği yer (araç çubuğunun altı).
    let ustSinir: CGFloat
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        GeometryReader { g in
            if let capa, let id = baloncuk, capa.parca == id, let parca = parcalar.first(where: { $0.id == id }),
               parca.resim != nil {
                let r = g[capa.capa]
                let gen = BaloncukGorunumu.genislik
                let x = min(max(r.midX, gen / 2 + 12), g.size.width - gen / 2 - 12)
                let alt = r.minY - capa.resimPayi - 8
                let ustte = alt - BaloncukGorunumu.tahminiYukseklik >= ustSinir
                BaloncukGorunumu(parca: parca)
                    .onAppear {
                        if Baslatma.simdiki.ekranModu {
                            FileHandle.standardError.write(Data("ekran: baloncuk çizildi \(id)\n".utf8))
                        }
                    }
                    .fixedSize()
                    .frame(width: g.size.width, height: ustte ? max(alt, 0) : nil,
                           alignment: ustte ? .bottom : .top)
                    .offset(x: x - g.size.width / 2, y: ustte ? 0 : r.maxY + 10)
                    .transition(hareketiAzalt ? .opacity
                                : .scale(scale: 0.92, anchor: ustte ? .bottom : .top).combined(with: .opacity))
                    .id(id)
            }
        }
        .allowsHitTesting(false)
        .animation(hareketiAzalt ? Tema.Hareket.solma : .spring(response: 0.3, dampingFraction: 0.82),
                   value: baloncuk)
    }
}
#endif
