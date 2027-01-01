#if os(macOS)
import Foundation
import InkpotCore
import SwiftUI

// Oku sayfasının durumu ve işleri: çözüm, kolay sürüm, fare mantığı, ziyaret ve önbellek. Görünümden ayrıdır: beş
// temanın Oku düzeni aynı modeli çizer. Her sayfa için bir model kurulur (`BolumOturumu`; tema değişince aynısı kalır);
// süren işleri `SayfaSurucusu` başlatır ve durdurur.

/// Cümle vurgusunun aralığı ve açıldığı metnin kimliği.
struct VurguKaydi: Equatable {
    let aralik: ClosedRange<Int>
    let kaynak: UInt64
}

/// Sayfa çözümünün durumu. Çözüm yokken metin düz görünür ve okunur.
enum CozumDurumu: Equatable {
    /// İlk 250 ms: önbellekten gelen çözüm için şerit yanıp sönmesin.
    case bekliyor
    case cozuluyor
    case hazir(SayfaCozumu)
    case hata
    /// Sunucuya ulaşılamadı: bağlantı gelince (ya da geri çekilen beklemeyle) kendiliğinden yeniden denenir.
    case baglantiYok
    /// Bağlantı ayarlanmamış ya da anahtar reddedildi.
    case ayar(yetkisiz: Bool)

    var cozum: SayfaCozumu? {
        if case .hazir(let c) = self { return c }
        return nil
    }

    var seritVar: Bool {
        switch self {
        case .cozuluyor, .hata, .baglantiYok, .ayar: return true
        case .bekliyor, .hazir: return false
        }
    }
}

/// Sayfanın kolay sürümünün durumu (K5). Mod kapalıyken `kapali`; hazırlanırken ve notta asıl metin okunur.
enum KolayDurumu: Equatable {
    case kapali
    case hazirlaniyor
    case hazir(KolaySayfa)
    case not(SakinNot)
}

/// Açık sayfanın durumu. Okunan alanlar (`cozum`, `kolay`, `ustunde`, `baloncuk`…) değişince yalnız onları okuyan
/// görünümler yenilenir.
///
/// Alanlar `withAnimation` içinde yazılmaz: o sırada bekleyen başka bir güncelleme varsa SwiftUI onu değer yazılmadan önce
/// işler, görünüm eski değeri okur ve yenisinden haberi olmaz (tanınan sayfa resimsiz kalıyordu). Hareketi değeri çizen
/// görünümler `.animation(_:value:)` ile verir.
@MainActor
@Observable
final class SayfaModeli {
    let metinID: UUID
    let sayfa: Int
    @ObservationIgnored private let durum: UygulamaDurumu
    @ObservationIgnored private let ilkMetin: Metin

    fileprivate(set) var cozum: CozumDurumu = .bekliyor
    fileprivate(set) var deneme = 0
    /// Bağlantı yüzünden çözülemedi: kendiliğinden yeniden denemenin sırası (15 sn → 60 sn → 5 dk); nil: yok.
    fileprivate(set) var yoklamaAdimi: Int? = nil
    /// Fare mantığı (bekleme, ayrılış, tıklama); değişiklikleri aşağıdaki duruma yazar.
    @ObservationIgnored let fare = OkumaFaresi()
    /// Vurgulanan sözcük ve açık baloncuk: sözcüklerin ve baloncuğun okuduğu tek kaynak.
    private(set) var ustunde: Int? = nil
    private(set) var baloncuk: Int? = nil
    @ObservationIgnored private let onbellek = SayfaOnbellegi()
    /// Bu sayfanın ziyareti (görülen kısım, bakılan sözcükler): sayfadan çıkınca "geçti" sinyali.
    @ObservationIgnored let ziyaret = ZiyaretKaydi()
    /// Okurun sayfadaki yeri (`OkumaYeri`): düzen yazar, tema değişince yeni düzen buradan açılır.
    @ObservationIgnored var yer = 0.0
    /// Kartı açılan sözcüğün belirteci: aynı kelime sayfada birkaç kez geçerse tıklanan seçili görünür.
    private(set) var tiklanan: Int? = nil
    /// Kolay sürüm (K5): mod açıksa önce önbellekten, yoksa kolaylaştırılır.
    fileprivate(set) var kolay: KolayDurumu = .kapali
    /// Bu sayfanın önbellekten bilinen kolay sürümü: asıl okunurken de sessizce alınır, mod açılınca aynı
    /// karede gösterilir (geçiş anında).
    private var kolayKaydi: KolaySayfa? = nil
    fileprivate(set) var kolayDeneme = 0
    /// Cümle vurgusunun aralığı ve görünürlüğü: baloncuk kapanınca aralık solma bitene dek tutulur (vurgu
    /// yerinde söner), sonra bırakılır.
    fileprivate(set) var vurguAraligi: VurguKaydi? = nil
    fileprivate(set) var vurguGorunur = false
    /// "Bu sayfa zaten kolay" notu görünüyor (4 sn).
    fileprivate(set) var zatenKolayNotu = false
    /// Kolay sürümün ilk önbellek denetimi sürüyor (birkaç ms): sayfa kolay modda açılınca metin bu arada
    /// görünmez ve önbellekten gelen kolay metin solmadan yerine oturur; asıl metin bir an bile görünmez.
    /// Çapraz solma yalnız gerçek bir geçişte.
    private var ilkYukleme = true

    init(metin: Metin, sayfa: Int, durum: UygulamaDurumu) {
        metinID = metin.id
        ilkMetin = metin
        self.sayfa = sayfa
        self.durum = durum
    }

    /// Metnin güncel hâli (kolay görünüm seçimi değişebilir).
    var metin: Metin { durum.metinler.first { $0.id == metinID } ?? ilkMetin }

    var kolayModu: Bool { metin.kolayGorunum == true }
    var kolayHazirlaniyor: Bool { kolay == .hazirlaniyor }

    /// Bu sayfanın bilinen kolay sürümü: görünümde ya da uygulamanın belleğinde.
    private var bilinenKolay: KolaySayfa? { kolayKaydi ?? durum.kolayBellekte(metinID, sayfa: sayfa) }

    /// Açık kolaylaştırma notu (kendiliğinden yeniden denemenin zamanlayıcısı bununla kurulur).
    fileprivate var kolayNotu: SakinNot? {
        if case .not(let n) = kolay { return n }
        return nil
    }

    /// Gösterilen kolay sayfa; nil ise asıl metin. Mod yeni açıldıysa (görev henüz çalışmadı) önbellekteki
    /// kayıt hemen gösterilir.
    var gosterilenKolay: KolaySayfa? {
        guard kolayModu else { return nil }
        switch kolay {
        case .hazir(let k): return k
        case .kapali: return bilinenKolay
        case .hazirlaniyor, .not: return nil
        }
    }

    /// Kolay modda açılan sayfanın ilk önbellek denetimi sürerken metin görünmez.
    var metinGizli: Bool { kolayModu && ilkYukleme && gosterilenKolay == nil }

    /// Kâğıdın üstündeki şerit: kolay modda kolaylaştırmanın durumu, öbür hâlde sayfa çözümünün durumu.
    var serit: SeritDurumu? {
        if kolayModu {
            switch kolay {
            case .hazirlaniyor: return .kolaylastiriliyor
            case .not(let n): return .kolayNotu(n)
            case .hazir(let k): return k.ayni && zatenKolayNotu ? .zatenKolay : nil
            case .kapali: if bilinenKolay != nil { return nil }
            }
        }
        return cozum.seritVar ? .cozum(cozum) : nil
    }

    /// Gösterilen sürümün belirteçleri, parçaları ve akış öğeleri (önbellekli). Resim boyutu ve saydamlığı kelimenin
    /// öğrenme durumundan (K2); bilinen kelimede resim yok. Kolay sayfa hazırsa belirteçler ve çözüm ondan gelir;
    /// resimler, baloncuk, kart ve sinyaller aynı yoldan çalışır.
    func icerik() -> SayfaOnbellegi.Sonuc {
        let anlik = durum.anlik, siklik = durum.siklik
        let kolaySayfa = gosterilenKolay
        let metin = self.metin
        let ikiz = IkizKaynagi(surum: durum.ciftSurumu, kayit: metin.ikizId.flatMap { durum.hazirKayit($0) },
                               sozluk: durum.isaretSozlugu)
        return onbellek.hazirla(metin: metin, sayfa: sayfa, kolay: kolaySayfa, cozum: kolaySayfa?.cozum ?? cozum.cozum,
                                surum: durum.kelimelerSurumu, ogrenmeSurumu: durum.ogrenmeSurumu,
                                kelimeler: durum.kelimeler, ikiz: ikiz) {
            ResimDestegi.durum(anlik.durum($0.id, siklik: siklik))
        }
    }

    // MARK: Yaşam

    fileprivate func basla() {
        fareyiBagla()
        ziyaret.basla()
        durum.gosterilenSurum(metinID, sayfa: sayfa, kolay: gosterilenKolay?.metin)
    }

    /// Sayfa çevrilince ya da Oku'dan çıkınca.
    fileprivate func bitir() {
        if let z = ziyaret.bitir() { durum.sayfadanCikildi(z, parcalar: onbellek.parcalar) }
        durum.gosterilenSurum(metinID, sayfa: sayfa, kolay: nil)
        // Aynı metin yeniden açılırsa model aynıdır: sayfa yine tepeden, seçimsiz başlar.
        yer = 0
        tiklanan = nil
        zatenKolayNotu = false
        fare.kapat()
    }

    // MARK: Eylemler

    /// Çözülmemiş sözcük de kart açar: anahtar yüzey biçiminden (küçük harf) gelir, tür "diger". Kartı zaten yanda açık
    /// olan kelimede yalnız seçim tıklanan sözcüğe geçer ve sözcük bu ziyarette bakılmış sayılır (kart önceki sayfadan ya da
    /// öbür sürümden açık kalmış olabilir); kartın eş/zıt bölümü tıklanan yerin işaretine geçer. Kart çözümsüz açıldıysa
    /// çözümle yeniden istenir.
    func kartAc(_ parca: OkumaParcasi, belirtecler: [Belirtec]) {
        guard let anahtar = parca.kartAnahtari else { return }
        tiklanan = parca.id
        ziyaret.bakildi(parca.anahtar)
        let cozumlu = parca.anahtar != nil
        let c = cumle(iceren: parca.id, belirtecler: belirtecler)
        let isaret = sozcukIsareti(icerik().ciftler, belirtecler: belirtecler, sira: parca.id)
        guard KartIstegi.gerekli(anahtar, cozumlu: cozumlu, acikKart: durum.acikKart, istek: durum.kartIstegi) else {
            durum.kartIsaretiDegisti(isaret, yuzey: parca.metin, cumle: c)
            return
        }
        let tur = parca.tur ?? .diger
        let durum = self.durum
        Task { await durum.kartAc(anahtar, tur: tur, cumle: c, cozumlu: cozumlu, yuzey: parca.metin, isaret: isaret) }
    }

    /// Sağ tık → "Cümleyi çevir": açık resim baloncuğu kapanır (çeviri baloncuğuyla üst üste binmesin).
    func cumleyiCevir(_ parca: OkumaParcasi, belirtecler: [Belirtec]) {
        fare.kapat()
        durum.cumleyiCevir(parca: parca.id, belirtecler: belirtecler)
    }

    func tekrarDene() {
        cozum = .cozuluyor
        deneme += 1
    }

    // MARK: Kolay sürüm

    /// Mod açıksa: önce önbellek (anında), yoksa kolaylaştırma; hazırlanırken asıl metin okunur. Mod
    /// kapalıysa kolay sürüm yalnız önbellekten sessizce alınır (geri açılınca geçiş anında olsun).
    fileprivate func kolayHazirla() async {
        let zorlama = durum.ekranModu ? Baslatma.simdiki.kolayZorlamasi : nil
        guard kolayModu else {
            kolay = .kapali
            zatenKolayNotu = false
            ilkYukleme = false
            if bilinenKolay == nil, zorlama == nil {
                kolayKaydi = await durum.kolayOnbellekte(metin, sayfa: sayfa)
            }
            return
        }
        if let zorlama {
            // Ekran görüntüsü: durum bellekte zorlanır, servise gidilmez.
            ilkYukleme = false
            switch zorlama {
            case .hazirlaniyor: kolay = .hazirlaniyor
            case .baglantisiz: kolay = .not(SakinNotlar.kolaylastirma(.baglantiYok, ayarlarTamam: durum.ayarlarTamam))
            }
            return
        }
        if let k = bilinenKolay {
            ilkYukleme = false
            kolayHazir(k)
            return
        }
        if let k = await durum.kolayOnbellekte(metin, sayfa: sayfa) {
            guard !Task.isCancelled else { return }
            if ilkYukleme {
                // Sayfa kolay modda açıldı: kolay metin solmadan gelir.
                var t = Transaction()
                t.disablesAnimations = true
                withTransaction(t) {
                    ilkYukleme = false
                    kolayHazir(k)
                }
            } else {
                kolayHazir(k)
            }
            return
        }
        guard !Task.isCancelled else { return }
        // Kolay sürüm yok: asıl metin hemen görünür, kolaylaştırma arkada sürer.
        ilkYukleme = false
        kolay = .hazirlaniyor
        // Kolay modda hızlı sayfa çevirmede her geçilen sayfa için Sonnet işi başlamasın (K5): istek kısa bir
        // beklemeden sonra gider; sayfa çevrilince görev iptal olur. Önbellek yolu bekletilmez.
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        do {
            let k = try await durum.kolaylastir(metin, sayfa: sayfa)
            // İş iptal edildiyse (mod kapandı, sayfa çevrildi) sonuç yine önbellekte kalır.
            guard !Task.isCancelled else { return }
            kolayHazir(k)
        } catch is CancellationError {
            return
        } catch let h as YZHatasi {
            guard !Task.isCancelled else { return }
            // Örnek kitaplıkta `ayarYok` "Örnek kitaplıkta kapalı" olur (çekirdekte seçilir).
            let not = SakinNotlar.kolaylastirma(h, ayarlarTamam: durum.ayarlarTamam, ornek: durum.ornekModu)
            kolay = .not(not)
            if h == .baglantiYok { durum.baglantiBekleniyor = true }
        } catch {
            guard !Task.isCancelled else { return }
            kolay = .not(SakinNotlar.kolaylastirma(.bicim, ayarlarTamam: durum.ayarlarTamam))
        }
    }

    /// Kolay sayfa hazır: gösterilir (çapraz solma `kagit`'ta), zaten kolaysa not 4 sn görünür, sonraki
    /// sayfa arkadan hazırlanır.
    private func kolayHazir(_ k: KolaySayfa) {
        kolayKaydi = k
        kolay = .hazir(k)
        if k.ayni { zatenKolayNotu = true }
        kolaySonrakiniHazirla()
    }

    func kolayTekrarDene() {
        kolay = .hazirlaniyor
        kolayDeneme += 1
    }

    /// Mod açıkken sonraki sayfa arkadan kolaylaştırılır (yalnız ayarlar tamamsa; ekran ve örnek modunda
    /// ağa çıkılmaz). Servis eşzamanlı çağrıları birleştirir; sonuç önbelleğe ve kolay yüzdeye gider.
    private func kolaySonrakiniHazirla() {
        guard kolayModu, durum.ayarlarTamam, !durum.ekranModu, !durum.ornekModu,
              sayfa + 1 < metin.sayfalar.count else { return }
        let durum = self.durum, m = metin, s = sayfa + 1
        Task(priority: .utility) { _ = try? await durum.kolaylastir(m, sayfa: s) }
    }

    /// Gösterilen sürüm değişti (R3-24): giden sürümün ziyareti, onun parçalarıyla biter (Plan 2'nin süre
    /// kuralı geçerli); gelen sürüm için yeni ziyaret başlar. Baloncuklar (resim ve çeviri) kapanır, sesli
    /// okuma durur, Dinle yeni sürümü okur.
    fileprivate func surumDegisti(eskiKolay: Bool) {
        if let z = ziyaret.bitir() { durum.sayfadanCikildi(z, parcalar: onbellek.parcalar(kolay: eskiKolay)) }
        ziyaret.yenidenBasla()
        fare.kapat()
        durum.ceviriyiKapat()
        durum.seslendirici.durdur()
        durum.gosterilenSurum(metinID, sayfa: sayfa, kolay: gosterilenKolay?.metin)
    }

    // MARK: Çözüm

    fileprivate func coz() async {
        if durum.ekranModu, let z = Baslatma.simdiki.okuZorlamasi {
            switch z {
            case .cozuluyor: cozum = .cozuluyor
            case .hata: cozum = .hata
            case .ayarYok: cozum = .ayar(yetkisiz: false)
            }
            return
        }
        if case .hata = cozum { cozum = .cozuluyor }
        if case .baglantiYok = cozum { cozum = .cozuluyor }
        if case .ayar = cozum { cozum = .cozuluyor }
        let gosterge = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled, cozum == .bekliyor else { return }
            cozum = .cozuluyor
        }
        defer { gosterge.cancel() }
        do {
            let c = try await durum.servis.sayfaCozumu(metin: metin, sayfa: sayfa)
            cozum = .hazir(c)
            yoklamaAdimi = nil
            ekranBaloncugu()
            sonrakiniHazirla()
        } catch is CancellationError {
            return
        } catch let h as YZHatasi {
            switch h {
            case .ayarYok: cozum = .ayar(yetkisiz: false)
            case .yetkisiz: cozum = .ayar(yetkisiz: true)
            case .baglantiYok: cozum = .baglantiYok
            default: cozum = .hata
            }
            if h == .baglantiYok {
                durum.baglantiBekleniyor = true
                yoklamaAdimi = (yoklamaAdimi ?? -1) + 1
            } else {
                yoklamaAdimi = nil
            }
        } catch {
            cozum = .hata
        }
    }

    /// Sonraki sayfa sessizce çözülür (ayarlar tamamsa); servis önbelleğe yazar, eşzamanlı
    /// çağrıları birleştirir.
    private func sonrakiniHazirla() {
        guard durum.ayarlarTamam, !durum.ekranModu, sayfa + 1 < metin.sayfalar.count else { return }
        let servis = durum.servis, m = metin, s = sayfa + 1
        Task.detached(priority: .utility) { _ = try? await servis.sayfaCozumu(metin: m, sayfa: s) }
    }

    /// Ekran görüntüsü modunda (`oku-baloncuk`): baloncuk belirli bir resimli sözcükte açık.
    private func ekranBaloncugu() {
        guard durum.ekranModu, Baslatma.simdiki.ekran == .okuBaloncuk, let c = cozum.cozum,
              metin.sayfalar.indices.contains(sayfa) else { return }
        let anlik = durum.anlik, siklik = durum.siklik
        let parcalar = resimliMetin(belirtecler: belirtecle(metin.sayfalar[sayfa]), cozum: c,
                                    kelimeler: durum.kelimeler) {
            ResimDestegi.durum(anlik.durum($0.id, siklik: siklik))
        }
        let resimli = parcalar.filter { $0.resim != nil }
        let id = (resimli.last { $0.anahtar?.lemma == "mistake" } ?? resimli.first)?.id
        // Gerçek zincir: fare mantığı → `degisti` → sayfanın `@State`'i (fareyle açılan baloncukla aynı yol).
        fareyiBagla()
        fare.sabitle(id)
        FileHandle.standardError.write(Data(("ekran: baloncuk \(id.map(String.init) ?? "yok") "
            + "sayfa durumu \(baloncuk.map(String.init) ?? "yok") resimli \(resimli.count)\n").utf8))
    }

    /// Fare mantığının bildirimlerini sayfa durumuna bir kez bağlar (gövdede yan etki yok).
    private func fareyiBagla() {
        guard fare.degisti == nil else { return }
        fare.degisti = { [weak self] u, b in
            guard let self else { return }
            let onceki = baloncuk
            ustunde = u
            baloncuk = b
            // Baloncuk açıldı: sözcüğe bakıldı (bu sayfada "geçti" almaz; defterde "baktı"). Çeviri açıkken
            // resim baloncuğu görünmez: sinyal de yok.
            guard let b, b != onceki, durum.acikCeviri == nil,
                  let parca = onbellek.parcalar.first(where: { $0.id == b && $0.resim != nil }) else { return }
            ziyaret.bakildi(parca.anahtar)
            durum.baloncukAcildi(parca)
        }
    }
}

// MARK: - Ziyaret

/// Sayfa ziyaretinin kaydı (`SayfaZiyareti`). Sınıftır: kaydırırken güncellenir ama sayfayı yeniden
/// çizdirmez. Görülen oran iki yoldan gelir: kaydırmasız görünen kısım (görünür yükseklik / içerik
/// yüksekliği; kaydırmasız sayfada 1) ve kaydırma. Ziyaret kurulmadan gelen ölçüm kurulunca işlenir.
@MainActor
final class ZiyaretKaydi {
    private var ziyaret: SayfaZiyareti?
    private var enBuyukOran = 0.0
    private var gosterilenler: Set<Int> = []
    private var kap: CGFloat = 0
    private var icerik: CGFloat = 0
    /// Metnin altındaki metin sonunun boyu (`MetninSonu`): görülen oran yalnız metne göredir.
    private(set) var son: CGFloat = 0

    func basla() {
        var z = SayfaZiyareti(baslangic: Date())
        z.gorundu(enBuyukOran)
        z.gosterildi(gosterilenler)
        // Ziyaret kurulduktan sonrakiler doğrudan ona yazılır.
        gosterilenler = []
        ziyaret = z
    }

    /// Aynı sayfada yeni ziyaret (Asıl ↔ Kolay, R3-24): görülen oran sıfırdan başlar. Kaydırmadan görünen
    /// kısım yeni sürümün yerleşimi ölçüldükten sonra (bir sonraki adımda) işlenir.
    func yenidenBasla() {
        enBuyukOran = 0
        gosterilenler = []
        basla()
        Task { @MainActor [weak self] in self?.kaydirmadanGorunen() }
    }

    func goruldu(_ oran: Double) {
        guard oran.isFinite else { return }
        enBuyukOran = max(enBuyukOran, oran)
        ziyaret?.gorundu(oran)
    }

    /// Cümle cümle ya da ortasından gösteren düzen (Sahne): yalnız ekrana gelen belirteçler görülmüş sayılır.
    func goruldu(belirtecler: some Sequence<Int>) {
        if ziyaret == nil { gosterilenler.formUnion(belirtecler) } else { ziyaret?.gosterildi(belirtecler) }
    }

    /// Oranla bildirmeyen düzene geçildi (Sahne): önceki düzenin ölçüleri yeni ziyarette sayfanın başını görülmüş yapmasın.
    func olculeriBirak() {
        kaydirmayiBirak()
        son = 0
    }

    /// Kaydıran ama sözcük sözcük bildiren düzen: `son` kalır, onu kullanır ve metin sonu boyunu bundan önce bildirmiş olabilir.
    func kaydirmayiBirak() {
        kap = 0
        icerik = 0
    }

    func kapDegisti(_ y: CGFloat) {
        kap = y
        kaydirmadanGorunen()
    }

    func icerikDegisti(_ y: CGFloat) {
        icerik = y
        kaydirmadanGorunen()
    }

    /// İçeriğin yeni boyu da gelsin diye bir adım sonra hesaplanır: eskisinden düşülürse metin olduğundan kısa görünürdü.
    func sonDegisti(_ y: CGFloat) {
        guard y != son else { return }
        son = y
        Task { @MainActor [weak self] in self?.kaydirmadanGorunen() }
    }

    /// Kaydırma ne olursa olsun en az görünür yükseklik kadarı görülmüştür.
    private func kaydirmadanGorunen() {
        guard kap > 0, icerik > 0 else { return }
        goruldu(metinOrani(gorulenAlt: Double(kap), icerik: Double(icerik), son: Double(son)))
    }

    func bakildi(_ a: KelimeAnahtari?) {
        guard let a else { return }
        ziyaret?.bakildi(a)
    }

    /// Ziyareti bitirir (bir kez): sonraki çağrı nil döner.
    func bitir() -> SayfaZiyareti? {
        defer {
            ziyaret = nil
            enBuyukOran = 0
            gosterilenler = []
        }
        return ziyaret
    }
}

// MARK: - Önbellek

/// Sayfanın eş ve zıt işaretlerinin geldiği yer: hazır metnin kaydı, kendi metninde ve kolay sayfada sözlük.
struct IkizKaynagi {
    /// `UygulamaDurumu.ciftSurumu`: kayıt ya da sözlük gelince artar.
    let surum: Int
    let kayit: HazirKayit?
    let sozluk: IsaretSozlugu?
}

/// Sayfanın belirteçleri, resimli parçaları, akış öğeleri, VoiceOver etiketleri ve eş/zıt işaretleri; yalnız sayfa,
/// sürüm (asıl/kolay), çözüm, kelimeler ya da çift verisi değişince yeniden hesaplanır (gövde her çizimde yeniden
/// belirteçlemez). İki sürüm ayrı tutulur: geri dönüş anındadır ve giden sürümün parçaları ziyaretin
/// sonu için okunabilir.
@MainActor
final class SayfaOnbellegi {
    struct Sonuc {
        var belirtecler: [Belirtec] = []
        /// Gösterilen metnin kimliği (`belirtecKimligi`): çeviri baloncuğu yalnız bu kimlikte geçerli.
        var kimlik: UInt64 = belirtecKimligi([])
        var parcalar: [OkumaParcasi] = []
        var ogeler: [AkisOgesi] = []
        var etiketler: [Int: String] = [:]
        var ciftler: SayfaCiftleri = .bos
    }

    private struct Anahtar: Equatable {
        let metin: UUID
        let sayfa: Int
        /// Kolay sürümün metni; asılda nil.
        let kolay: String?
        let cozum: SayfaCozumu?
        let surum: Int
        let ogrenme: Int
        let ciftSurumu: Int
    }

    private struct Kayit {
        var anahtar: Anahtar
        var belirtecAnahtari: BelirtecAnahtari
        var sonuc: Sonuc
    }

    private struct BelirtecAnahtari: Equatable {
        let metin: UUID
        let sayfa: Int
        let kolay: String?
    }

    /// Sürüm başına (`true` kolay) son kurulan sonuç.
    private var kayitlar: [Bool: Kayit] = [:]
    /// En son hazırlanan sürüm.
    private var sonKolay = false

    /// Gösterilen sürümün parçaları (sayfadan çıkarken ve baloncukta okunur).
    var parcalar: [OkumaParcasi] { parcalar(kolay: sonKolay) }

    /// Bir sürümün son kurulan parçaları (sürüm değişince giden sürümün ziyareti bunlarla biter).
    func parcalar(kolay: Bool) -> [OkumaParcasi] { kayitlar[kolay]?.sonuc.parcalar ?? [] }

    /// `kolay`: gösterilen kolay sayfa (nil: asıl). `surum`: kelimeler, `ogrenmeSurumu`: öğrenme durumları;
    /// `destek` durumdan resim boyutunu verir.
    func hazirla(metin: Metin, sayfa: Int, kolay: KolaySayfa?, cozum: SayfaCozumu?, surum: Int,
                 ogrenmeSurumu: Int, kelimeler: [KelimeAnahtari: KelimeKaydi], ikiz: IkizKaynagi,
                 destek: (KelimeKaydi) -> ResimDestegi?) -> Sonuc {
        let surumKolay = kolay != nil
        sonKolay = surumKolay
        let yeni = Anahtar(metin: metin.id, sayfa: sayfa, kolay: kolay?.metin, cozum: cozum, surum: surum,
                           ogrenme: ogrenmeSurumu, ciftSurumu: ikiz.surum)
        if let k = kayitlar[surumKolay], k.anahtar == yeni { return k.sonuc }
        let belirtecAnahtari = BelirtecAnahtari(metin: metin.id, sayfa: sayfa, kolay: kolay?.metin)
        var sonuc = Sonuc()
        func isaretle() {
            sonuc.ciftler = sayfaCiftleri(kayit: ikiz.kayit, metin: metin, sayfa: sayfa, belirtecler: sonuc.belirtecler,
                                          sozluk: ikiz.sozluk)
        }
        if let k = kayitlar[surumKolay], k.belirtecAnahtari == belirtecAnahtari {
            sonuc.belirtecler = k.sonuc.belirtecler
            sonuc.kimlik = k.sonuc.kimlik
            if k.anahtar.ciftSurumu == ikiz.surum { sonuc.ciftler = k.sonuc.ciftler } else { isaretle() }
        } else {
            if let kolay {
                sonuc.belirtecler = belirtecle(kolay.metin)
            } else {
                sonuc.belirtecler = metin.sayfalar.indices.contains(sayfa) ? belirtecle(metin.sayfalar[sayfa]) : []
            }
            sonuc.kimlik = belirtecKimligi(sonuc.belirtecler)
            isaretle()
        }
        sonuc.parcalar = resimliMetin(belirtecler: sonuc.belirtecler, cozum: cozum, kelimeler: kelimeler,
                                      destek: destek)
        // Başlık iki sürümde de gizli: kolay metin 0. sayfanın başlık paragrafını aynen taşır.
        // Hazır metinlerde şiir de vardır: dizeleri korunur.
        sonuc.ogeler = akisOgeleri(sonuc.parcalar, baslik: sayfa == 0 ? metin.baslik : nil, dizeli: metin.ikizId != nil)
        sonuc.etiketler = erisimEtiketleri(sonuc.ogeler)
        kayitlar[surumKolay] = Kayit(anahtar: yeni, belirtecAnahtari: belirtecAnahtari, sonuc: sonuc)
        return sonuc
    }
}

// MARK: - Sürücü

/// Sayfanın süren işlerini çalıştıran görünmez görünüm: çözüm, kolaylaştırma, yeniden denemeler, ziyaretin başı ve sonu.
/// `OkumaSurucusu` onu sayfa kimliğiyle kurar: yalnız sayfa değişince yenilenir, tema değişince sürer.
struct SayfaSurucusu: View {
    let model: SayfaModeli
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.kartAcik) private var kartAcik

    var body: some View {
        let kimlik = model.icerik().kimlik
        let kaynakAyni = durum.acikCeviri.map { $0.kaynak == kimlik } ?? false
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onAppear {
                model.basla()
            }
            // Sayfa çevrilince ya da Oku'dan çıkınca.
            .onDisappear { model.bitir() }
            // Asıl ↔ Kolay: gösterilen sürüm değişince ziyaret biter (R3-24).
            .onChange(of: model.gosterilenKolay != nil) { eski, _ in model.surumDegisti(eskiKolay: eski) }
            // Hazır metnin kaydı (eş ve zıtlar, alıştırma, kaynak): uygulama bu metinle açıldıysa henüz okunmamıştır.
            .task {
                if let ikizId = model.metin.ikizId { _ = await durum.hazirKayitYukle(ikizId) }
            }
            .task(id: "\(model.kolayModu)|\(model.kolayDeneme)|\(durum.ayarlarTamam)") { await model.kolayHazirla() }
            // Bağlantı gelince ya da 60 sn sonra (hangisi önce gelirse) kendiliğinden yeniden denenir.
            .onChange(of: durum.baglantiSurumu) {
                if let n = model.kolayNotu, n.kendiligindenYeniden { model.kolayTekrarDene() }
            }
            .task(id: model.kolayNotu) {
                guard let n = model.kolayNotu, n.kendiligindenYeniden else { return }
                try? await Task.sleep(for: SakinNotlar.yenidenDenemeSuresi)
                guard !Task.isCancelled, let simdiki = model.kolayNotu, simdiki.kendiligindenYeniden else { return }
                model.kolayTekrarDene()
            }
            // Cümle vurgusu baloncukla gelir ve solarak gider (aralık solma bitene dek tutulur).
            .onChange(of: durum.acikCeviri.map { VurguKaydi(aralik: $0.aralik, kaynak: $0.kaynak) },
                      initial: true) { _, yeni in
                if let yeni { model.vurguAraligi = yeni }
                model.vurguGorunur = yeni != nil
            }
            // Gösterilen sürüm değişti (arkadan gelen kolay sayfa, Asıl ↔ Kolay): baloncuk kapanır, vurgu solmadan
            // bırakılır (eski belirteç sıraları yeni metinde başka sözcükleri gösterir).
            .onChange(of: kimlik, initial: true) { _, yeni in
                if let a = durum.acikCeviri, a.kaynak != yeni { durum.ceviriyiKapat() }
                if let v = model.vurguAraligi, v.kaynak != yeni {
                    var t = Transaction()
                    t.disablesAnimations = true
                    withTransaction(t) {
                        model.vurguAraligi = nil
                        model.vurguGorunur = false
                    }
                }
            }
            // Çeviri kapanınca fare altındaki resimli sözcüğün baloncuğu "baktı" sinyalsiz açılmasın: fare sözcükten
            // ayrılana dek bastırılır.
            .onChange(of: kaynakAyni) { _, acik in
                if !acik { model.fare.kapat() }
            }
            .task(id: model.vurguGorunur) {
                guard !model.vurguGorunur, model.vurguAraligi != nil else { return }
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled, !model.vurguGorunur else { return }
                model.vurguAraligi = nil
            }
            // "Bu sayfa zaten kolay" 4 sn görünür.
            .task(id: model.zatenKolayNotu) {
                guard model.zatenKolayNotu else { return }
                try? await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled else { return }
                model.zatenKolayNotu = false
            }
            // Kipsel kart açılınca açık ya da bekleyen baloncuk kapanır (örtünün üstünde keskin kalmasın).
            .onChange(of: kartAcik) { _, acik in
                if acik { model.fare.kapat() }
            }
            .task(id: "\(model.deneme)|\(durum.ayarlarTamam)") { await model.coz() }
            // Bağlantı gelince (ağ yolu açıldı ya da kuyruk bir çizim başardı) hemen yeniden dener.
            .onChange(of: durum.baglantiSurumu) {
                if model.cozum == .baglantiYok { model.tekrarDene() }
            }
            // Bağlantı hiç "gelmiş" görünmese de (Tailscale gibi tünellerde yol açık kalır) geri çekilerek dener.
            .task(id: model.yoklamaAdimi) {
                guard let adim = model.yoklamaAdimi else { return }
                try? await Task.sleep(for: GeriCekilme.aralik(adim))
                guard !Task.isCancelled, model.cozum == .baglantiYok else { return }
                model.tekrarDene()
            }
    }
}
#endif
