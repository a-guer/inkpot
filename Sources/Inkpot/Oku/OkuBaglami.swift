#if os(macOS)
import InkpotCore
import SwiftUI

/// Türkçe taşımayan kelime özeti: öne çıkan ya da kartı açık kelimeyi sayfada büyük gösteren temalar (afişin sol yarısı,
/// panelin yanı) bunu çizer. Okurken Türkçe kendiliğinden görünmez; anlam yalnız kartta (`OkuKarti`) durur.
struct KelimeOzeti: Equatable {
    let anahtar: KelimeAnahtari
    let lemma: String
    /// "a", "an", "some"; iki türlüde ve isim olmayanda nil.
    let artikel: String?
    let halka: HalkaRengi
    /// Diskteki resmi (`SVGResmi`); henüz çizilmediyse nil.
    let resim: String?
    /// Seçili ölçünün IPA'sı (kart daha önce açıldıysa).
    let okunus: String?
    /// Sayfadaki sözcük; kart başka yerden açıldıysa nil.
    let parca: OkumaParcasi?
}

/// Metnin son sayfasından sonra dönülecek yer: metnin açıldığı liste.
struct OkuDonusu {
    /// "Yola dön", "Kitaplık'a dön".
    let ad: String
    let simge: CizgiSimgesi
    let git: () -> Void
}

/// Temanın kendi yön tuşu davranışı (Sahne: cümleler arasında gezme). `.okuYatayOk` doldurur, konak ←/→ gelince önce
/// buna sorar.
@MainActor
final class OkuTuslari {
    fileprivate var sahip: UUID?
    fileprivate(set) var yatayOk: ((Int) -> Bool)?
}

/// Bir temanın Oku düzenini (`XOku(o:)`) çizmek için gereken her şey. Değerler hazır hesaplanmıştır; eylemler
/// kapanışlardır; davranış taşıyan parçalar ayrı görünümlerdir (`OkuMetni`, `OkuKaydirma`, `OkuKarti`,
/// `OkuParcalari.swift`). Tema yalnız yerleştirir ve boyar: çözüm, kolay sürüm, ses, sinyaller, klavye, baloncuk, çeviri,
/// ses rehberi ve bölüm listesi konaktadır (`OkuEkrani`) ve her düzende kendiliğinden çalışır.
@MainActor
struct OkuBaglami {
    let durum: UygulamaDurumu
    /// Sayfanın durumu; parçalar okur. Tema doğrudan yalnız gerekirse kullanır.
    let model: SayfaModeli
    let metin: Metin

    // Sayfa
    let baslik: String
    /// Açık sayfa (0 tabanlı) ve toplam (en az 1).
    let sayfa: Int
    let toplam: Int
    /// "Bunun %x'ini anlıyorsun"; hiçbir sayfa çözülmediyse nil. `yuzdeNotu`: e-kitapta "çözülen bölümlere göre".
    let yuzde: Int?
    let yuzdeNotu: String?
    /// Hazır metinde kullanıcının seviyesi bilinmiyor (tarama yapılmamış): yüzde söylenemez.
    let seviyeBilinmiyor: Bool
    /// "Bölüm 2 / 3 · Thuis"; bölümsüz metinde nil.
    let bolumKonumu: String?
    /// Hazır metnin kaydı (çiftler, alıştırma, kaynak); kendi metninde ve okunana dek nil.
    let kayit: HazirKayit?
    /// Yolun metni.
    let yoldaMi: Bool

    // Metin
    /// Gösterilen sürümün (asıl ya da kolay) bütün parçaları; `id` belirteç sırasıdır.
    let parcalar: [OkumaParcasi]
    let belirtecler: [Belirtec]
    /// Gövdenin ilk belirteci: 0. sayfada başlık paragrafı metinde gösterilmez.
    let govdeBasi: Int
    let icerik: SayfaOnbellegi.Sonuc

    // Eş ve zıt anlamlılar
    /// Metindeki izler açık mı (⌘E). Kapalıyken de kartın eş/zıt bölümü doludur.
    let ciftlerGorunur: Bool
    /// Kartı açık sözcüğün çiftleri (`icerik.ciftler.ciftler`deki sıra): metindeki iki yanları da belirginleşir.
    let acikCift: Set<Int>

    // Dinleme
    let dinleme: Dinleme.Durum
    /// Sesli okunan sözcüğün belirteç sırası. Değer olarak taşınmaz: her sözcükte yalnız bunu gövdesinde okuyan görünüm
    /// yenilenir, temanın geri kalanı (duvar, afiş) durur.
    var okunan: Int? { durum.seslendirici.okunan }
    let dinle: () -> Void

    // Kolay sürüm
    /// Kolay mod açık; kolay sayfa hazırlanıyor; kolay metin gösteriliyor (asılla aynı değil).
    let kolayModu: Bool
    let kolayHazirlaniyor: Bool
    let kolayGosteriliyor: Bool
    let kolayDegistir: (Bool) -> Void

    // Yazı boyutu
    /// Okurun seçtiği boyut (19/21/23/26, varsayılan 23). Temanın kendi boyu bunun katıdır (`OkuMetniBicimi.katsayi`).
    let yaziBoyutu: CGFloat
    let yaziBoyutuSecimi: Binding<Double>

    // Gezinme
    /// −1 önceki, +1 sonraki sayfa; sınırdaysa false.
    let cevir: (Int) -> Bool
    let sayfayaGit: (Int) -> Void
    let donus: OkuDonusu
    let bolumListesiAcik: Bool
    let bolumListesiniAc: () -> Void
    let bolumListesiniKapat: () -> Void
    /// Klavye odağını okuyucuya geri verir (açılan pencereler kapanınca).
    let odagaDon: () -> Void
    /// Sayfa değişirken sayfaya bağlı parçanın geçişi (`.id(o.sayfa).transition(o.gecis)`); `OkuKaydirma` ve `OkuMetni`
    /// kendileri uygular.
    let gecis: AnyTransition
    let tuslar: OkuTuslari

    // Kart
    let acikKart: KelimeAnahtari?
    /// Geniş pencere: kart açılınca sayfanın yanında durur ve okuyucu canlı kalır (`OkuKarti` yerleştirilmelidir).
    /// Dar pencerede kartı konak kipsel katman olarak açar, `OkuKarti` boştur.
    let genis: Bool
    let kartKapat: () -> Void

    var ilkSayfa: Bool { sayfa == 0 }
    var sonSayfa: Bool { sayfa + 1 >= toplam }
    /// Eski hazır metnin ilk sayfası: kısa bir uyarı görünür.
    var eskiNotuVar: Bool { ilkSayfa && kayit?.eski == true }
    /// Belirteç sırası → eş/zıt işareti; izler kapalıyken boş.
    var isaretler: [Int: CiftIsareti] { ciftlerGorunur ? icerik.ciftler.isaretler : [:] }
    /// Yanda açık bir kart var.
    var kartYanda: Bool { genis && acikKart != nil }
    /// Başlık paragrafı hariç parçalar.
    var govde: ArraySlice<OkumaParcasi> { parcalar[min(govdeBasi, parcalar.count)...] }

    // MARK: Sözcükler

    /// Kartı açık kelimenin sayfadaki sözcüğü: tıklanan geçiş, yoksa ilk geçiş.
    var seciliParca: OkumaParcasi? {
        guard let a = acikKart else { return nil }
        if let t = model.tiklanan, parcalar.indices.contains(t), parcalar[t].kartAnahtari == a { return parcalar[t] }
        return govde.first { $0.anahtar == a } ?? govde.first { $0.kartAnahtari == a }
    }

    /// Sözcüğe tıklanmış gibi kartını açar (ilk bakış ve "baktı" sinyali tıklamadakiyle aynı).
    func kartAc(_ parca: OkumaParcasi) { model.kartAc(parca, belirtecler: belirtecler) }

    /// Sayfada olmayan bir kelimenin kartını açar (Pul'un pul duvarı). Kelime bu sayfadaysa ilk geçişi seçilir.
    func kartAc(_ anahtar: KelimeAnahtari) {
        if let p = govde.first(where: { $0.anahtar == anahtar }) { return kartAc(p) }
        guard let kayit = durum.kelimeler[anahtar],
              KartIstegi.gerekli(anahtar, cozumlu: kayit.turBiliniyor, acikKart: acikKart, istek: durum.kartIstegi) else { return }
        let durum = self.durum
        Task { await durum.kartAc(anahtar, tur: kayit.tur, cumle: "", cozumlu: kayit.turBiliniyor) }
    }

    /// Kelimenin öğrenme durumu (defter ve tarama); bilinmiyorsa nil.
    func ogrenme(_ a: KelimeAnahtari) -> OgrenmeDurumu? { durum.anlik.durum(a, siklik: durum.siklik) }

    /// Öne çıkan kelime: kartı açık olan; yoksa bu oturumda son bakılan, yoksa henüz oturmamış ilk resimli, yoksa ilk
    /// resimli sözcük. Resimli sözcük yoksa nil. Yalnız okur: öne çıkarmak öğrenme sinyali yazmaz.
    /// `icinde` verilirse yalnız o parçalar arasından (Sahne'nin cümlesi).
    func oneCikan(icinde: [OkumaParcasi]? = nil) -> KelimeOzeti? {
        if icinde == nil, let a = acikKart { return ozet(a, parca: seciliParca) }
        let p = oneCikanKelime(parcalar: icinde ?? Array(govde), oturum: durum.oturumKelimeleri) {
            (ogrenme($0) ?? .yeni) >= .oturdu
        }
        guard let p, let a = p.anahtar else { return nil }
        return ozet(a, parca: p)
    }

    func ozet(_ a: KelimeAnahtari, parca: OkumaParcasi? = nil) -> KelimeOzeti {
        let kayit = durum.kelimeler[a]
        let kart = kayit?.kart
        let halka = parca.map { SozcukGorunumu.halka($0) }
            ?? halkaRengi(sayilabilirlik: kart?.sayilabilirlik, duzensiz: kart?.duzensiz ?? false, tur: kayit?.tur)
        let okunus = kart.flatMap { okunuslar($0, olcun: durum.seslendirici.olcun).ana } ?? kart?.okunus
        return KelimeOzeti(anahtar: a, lemma: a.lemma,
                           artikel: KartMantigi.artikel(lemma: a.lemma, halka: halka, okunus: kart?.okunus),
                           halka: halka, resim: kayit?.guncelCizim?.dosya ?? parca?.resim,
                           okunus: okunus.flatMap { $0.isEmpty ? nil : $0 }, parca: parca)
    }

    /// Sayfanın bir kısmı, tıklanabilir sözcükleriyle (`OkuMetni(parcalar:)`): belirteç sırası ve o parçada görünecek
    /// metin (noktalama belirteci iki cümleye bölünebilir). Sözcüğün rengi, resmi ve kartı sayfadakiyle aynıdır.
    func dilim(_ parcalari: [(belirtec: Int, metin: String)]) -> [OkumaParcasi] {
        parcalari.compactMap { b, m in
            guard parcalar.indices.contains(b) else { return nil }
            let p = parcalar[b]
            guard p.metin != m else { return p }
            return OkumaParcasi(id: p.id, metin: m, kelimeMi: p.kelimeMi, anahtar: p.anahtar, resim: p.resim,
                                resimBoyutu: p.resimBoyutu, resimSaydamligi: p.resimSaydamligi,
                                ayrikParcacik: p.ayrikParcacik, sayilabilirlik: p.sayilabilirlik,
                                duzensiz: p.duzensiz, tur: p.tur)
        }
    }

    /// Kaydırmasız düzende ekrana gelen belirteçler: "geçti" sinyali için. `OkuKaydirma` gördüğünü kendisi bildirir;
    /// sayfayı parça parça gösteren tema (Sahne) her parçada çağırır.
    func goruldu(belirtecler: some Sequence<Int>) { model.ziyaret.goruldu(belirtecler: belirtecler) }
}

// MARK: - Klavye

private struct YatayOk: ViewModifier {
    let tuslar: OkuTuslari
    let eylem: (Int) -> Bool
    @State private var kimlik = UUID()

    func body(content: Content) -> some View {
        // Kapanış her çizimde tazelenir (gözlenmeyen sınıf: çizimi tetiklemez).
        let _ = kur()
        content.onDisappear {
            guard tuslar.sahip == kimlik else { return }
            tuslar.sahip = nil
            tuslar.yatayOk = nil
        }
    }

    private func kur() {
        tuslar.sahip = kimlik
        tuslar.yatayOk = eylem
    }
}

extension View {
    /// ←/→ önce buraya sorulur (−1 sol, +1 sağ). `true`: iş görüldü; `false`: konak sayfa çevirir.
    func okuYatayOk(_ o: OkuBaglami, _ eylem: @escaping (Int) -> Bool) -> some View {
        modifier(YatayOk(tuslar: o.tuslar, eylem: eylem))
    }

    /// Kâğıdın boş yerine tıklama açık çeviri baloncuğunu kapatır (sözcükler kendi tıklamalarını alır).
    func okuBosTiklama(_ o: OkuBaglami) -> some View {
        contentShape(Rectangle())
            .onTapGesture { if o.durum.acikCeviri != nil { o.durum.ceviriyiKapat() } }
    }

    /// Kipsel kart açıkken içeriği bulanıklaştırır. Cam ve kaydırma görünümü dışarıdan bulanıklaşmaz: her cam çubuğun
    /// içeriğine ayrıca konur. `OkuKaydirma` ve `OkuMetni` kendileri uygular.
    func kartBulaniklastir(_ yaricap: CGFloat = 4, saydamlik: Double = 1) -> some View {
        modifier(KartBulanikligi(yaricap: yaricap, saydamlik: saydamlik))
    }
}

private struct KartBulanikligi: ViewModifier {
    let yaricap: CGFloat
    let saydamlik: Double
    @Environment(\.kartAcik) private var kartAcik

    func body(content: Content) -> some View {
        content
            // İçerideki parçalar bir daha bulanıklaşmasın.
            .environment(\.kartAcik, false)
            .blur(radius: kartAcik ? yaricap : 0)
            .opacity(kartAcik ? saydamlik : 1)
            .animation(Tema.Hareket.solma, value: kartAcik)
    }
}
#endif
