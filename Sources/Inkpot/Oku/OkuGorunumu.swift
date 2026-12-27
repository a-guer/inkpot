#if os(macOS)
import InkpotCore
import SwiftUI

/// Oku: seçili metnin açık sayfası, temanın düzeniyle (`TemaOku`). Sayfadaki sözcükler tanındıkça bilinen kelimelerin
/// üstünde küçük resimler durur; okurken Türkçe çeviri görünmez. ←/→ sayfa çevirir; okunan sayfa `Metin.sonSayfa`
/// olarak saklanır.
struct OkuGorunumu: View {
    let metinID: UUID
    @Environment(UygulamaDurumu.self) private var durum

    var body: some View {
        if let metin = durum.metinler.first(where: { $0.id == metinID }) {
            OkuEkrani(metin: metin)
        } else {
            BosDurum(simge: "book.pages",
                     baslik: "Bu metin artık yok",
                     aciklama: "Kitaplık'tan başka bir metin seç ya da yeni bir metin yapıştır.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Açık sayfanın modelini tutar: sayfa değişince yenisi kurulur. Gözlenmez; gövdede kurulması çizimi tetiklemez.
@MainActor
private final class SayfaModelDeposu {
    private var model: SayfaModeli?

    func al(_ metin: Metin, sayfa: Int, durum: UygulamaDurumu) -> SayfaModeli {
        if let model, model.metinID == metin.id, model.sayfa == sayfa { return model }
        let yeni = SayfaModeli(metin: metin, sayfa: sayfa, durum: durum)
        model = yeni
        return yeni
    }
}

/// Oku'nun konağı: `OkuBaglami`yı kurar, temanın düzenini çizer; klavye, kipsel kart, baloncuk, çeviri, ses rehberi ve
/// bölüm listesi katmanları burada, her temada aynıdır.
private struct OkuEkrani: View {
    let metin: Metin
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.kartKipi) private var kartKipi
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @AppStorage("okumaYaziBoyutu") private var kayitliBoyut: Double = Double(OkumaOlculeri.varsayilan)
    /// Son sayfa çevirme yönü (+1 ileri, −1 geri): geçişin hangi yandan geleceği.
    @State private var yon = 1
    @State private var modeller = SayfaModelDeposu()
    @State private var tuslar = OkuTuslari()
    @FocusState private var odakta: Bool
    /// Okuma alanının yüksekliği: kartın üst kenarı buna göre yerleşir.
    @State private var alanYuksekligi: CGFloat = 0
    /// E-kitabın bölüm listesi açık mı (pencere içi katman, R4-17). Ekran görüntüsünde `oku-kitap-bolumler` açık başlar.
    @State private var bolumListesiAcik = Baslatma.simdiki.ekran == .okuKitapBolumler

    private var sayfa: Int {
        metin.sayfalar.indices.contains(metin.sonSayfa) ? metin.sonSayfa : 0
    }

    /// Ekran görüntüsü modunda `--yazi` (yoksa varsayılan); ayarlara yazılmaz.
    private var yaziBoyutu: CGFloat {
        if durum.ekranModu { return Baslatma.simdiki.yazi ?? OkumaOlculeri.varsayilan }
        let b = CGFloat(kayitliBoyut)
        return OkumaOlculeri.boyutlar.contains(b) ? b : OkumaOlculeri.varsayilan
    }

    private var kartAcik: Bool { durum.acikKart != nil }
    /// Kart okuyucunun üstünde kipsel katman olarak açık (dar pencere).
    private var kipselKart: Bool { kartAcik && kartKipi == .kipsel }

    /// Açık sayfanın bölümü (1 tabanlı); bölümsüz metinde nil. Değişince yalnız o bölüm çözülür (K9).
    private var bolumNo: Int? { bolumBul(metin, sayfa: sayfa)?.no }

    /// "Bunun %x'ini anlıyorsun": kolay modda kolay yüzde (R3-5); metnin henüz kolay
    /// sayfası yoksa (ilk sayfa hazırlanırken asıl metin okunur) asıl yüzde.
    private var yuzde: Int? {
        if metin.kolayGorunum == true, let k = durum.kolayAnlayislari[metin.id] { return k.anlayis.yuzde }
        return durum.metinAnlayislari[metin.id]?.anlayis.yuzde
    }

    private func baglam(_ model: SayfaModeli) -> OkuBaglami {
        let icerik = model.icerik()
        let durum = self.durum
        return OkuBaglami(
            durum: durum, model: model, metin: metin,
            baslik: metin.baslik, sayfa: sayfa, toplam: max(metin.sayfalar.count, 1),
            yuzde: yuzde, yuzdeNotu: kitapYuzdeNotu(metin, durum.metinAnlayislari[metin.id]),
            bolumKonumu: bolumKonumu(metin, sayfa: sayfa),
            parcalar: icerik.parcalar, belirtecler: icerik.belirtecler,
            govdeBasi: sayfa == 0 ? govdeBaslangici(belirtecler: icerik.belirtecler, baslik: metin.baslik) : 0,
            icerik: icerik,
            dinleme: durum.seslendirici.dinleme.durum, okunan: durum.seslendirici.dinleme.okunan,
            dinle: { durum.dinleDugmesineBasildi() },
            kolayModu: model.kolayModu, kolayHazirlaniyor: model.kolayHazirlaniyor,
            kolayGosteriliyor: model.gosterilenKolay.map { !$0.ayni } ?? false,
            kolayDegistir: { durum.kolayGorunumu(metin.id, $0) },
            yaziBoyutu: yaziBoyutu, yaziBoyutuSecimi: $kayitliBoyut,
            cevir: { cevir($0) }, sayfayaGit: sayfayaGit, kitapliga: kitapliga,
            bolumListesiAcik: bolumListesiAcik, bolumListesiniAc: bolumListesiniAc,
            bolumListesiniKapat: bolumListesiniKapat, odagaDon: odagaDon,
            gecis: sayfaGecisi, tuslar: tuslar,
            acikKart: durum.acikKart, genis: kartKipi == .yanda, kartKapat: kartiKapat)
    }

    var body: some View {
        let model = modeller.al(metin, sayfa: sayfa, durum: durum)
        let o = baglam(model)
        let ustSinir = TemaOku.ustSinir
        okuyucu(o)
            // Kipsel kart açıkken sayfa ve araç çubuğu kendi içlerinde bulanıklaşır; tıklama ve fare
            // kartın zeminine (sıcak örtü) gider.
            .environment(\.kartAcik, kipselKart)
            .allowsHitTesting(!kipselKart)
            .accessibilityHidden(kipselKart)
            .overlayPreferenceValue(BaloncukCapasi.self) { capa in
                // Çeviri baloncuğu açıkken resim baloncuğu açılmaz (iki cam baloncuk üst üste binmesin).
                BaloncukKatmani(capa: capa, baloncuk: gecerliCeviri(o) == nil ? model.baloncuk : nil,
                                parcalar: o.parcalar, ustSinir: ustSinir)
            }
            // Çeviri baloncuğu: sağ tıklanan sözcüğün satırının altında (yer yoksa üstünde).
            .overlayPreferenceValue(CeviriCapasi.self) { capa in
                CeviriKatmani(capa: capa, ceviri: gecerliCeviri(o), ustSinir: ustSinir,
                              kapat: { durum.ceviriyiKapat() }, yenidenDene: { durum.ceviriyiYenidenDene() })
            }
        // Kipsel kart üst katmandır (`overlay`): boyu Oku alanının boyunu değiştirmez. Alanı dolduran kart yığının içindeyken
        // pencerenin düzenini birkaç nokta kısaltıyor, altta boş bir şerit bırakıyordu.
        .overlay {
            ZStack {
                if kipselKart, let anahtar = durum.acikKart {
                    KartZemini(kapat: kartiKapat)
                        // Örtü bütün pencereyi kaplar: kabuk da kartın arkasında kalır.
                        .padding(-3000)
                        .transition(.opacity)
                    KelimeKarti(anahtar: anahtar, alanYuksekligi: alanYuksekligi, kapat: kartiKapat)
                        .padding(.horizontal, 24)
                        .transition(kartGecisi)
                        .zIndex(1)
                }
            }
        }
        // Ses rehberi (İngilizce ses yok): pencere içi cam katman, açan düğmenin altında; kartın da üstünde.
        .overlayPreferenceValue(SesRehberiCapasi.self) { capalar in
            if let yer = durum.sesRehberiYeri, durum.seslendirici.rehber == .sesYok {
                SesRehberiKatmani(yer: yer, rehber: .sesYok, olcun: durum.seslendirici.olcun, capalar: capalar, kapat: rehberiKapat)
                    .transition(.opacity)
            }
        }
        // E-kitabın bölüm listesi: pencere içi cam katman, bölüm satırına çapalı (R4-17).
        .overlayPreferenceValue(BolumListesiCapasi.self) { capa in
            if bolumListesiAcik, let capa, !kipselKart {
                BolumListesiKatmani(satirlar: bolumListesi(metin, acikSayfa: sayfa), capa: capa,
                                    sec: bolumeGit, kapat: bolumListesiniKapat)
                    .transition(.opacity)
            }
        }
        .background {
            // Yandaki kart: Esc, odak okuyucuda değilken de (kartta seçili metin) kartı kapatır; üstünde açık bir
            // katman varsa önce o kapanır.
            EscDugmesi(etkin: kartAcik && kartKipi == .yanda && durum.sesRehberiYeri == nil && !bolumListesiAcik
                       && durum.acikCeviri == nil, eylem: kartiKapat)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { alanYuksekligi = $0 }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: kartAcik)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: kartKipi)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.sesRehberiYeri)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: bolumListesiAcik)
        .environment(\.okumaResmi, true)
        // Metin açılınca sayfaları bir kez çözülür (yüzde için, K11): bölümsüz metinde hepsi, e-kitapta açık
        // bölüm (K9); bağlantı sonradan kurulursa o zaman. E-kitapta okur başka bir bölüme geçince o bölüm.
        .task(id: durum.ayarlarTamam) { durum.butunSayfalariCozdur(metin, acikSayfa: sayfa) }
        .onChange(of: bolumNo) { durum.butunSayfalariCozdur(metin, acikSayfa: sayfa) }
        // Kart açılınca okuma duraklar; kapanınca kendiliğinden sürmez, düğme "Devam et" der (R3-30).
        // Kart kapanınca odak okuyucuya döner: ←/→ yeniden sayfa çevirir.
        .onChange(of: durum.acikKart) { _, acik in
            if acik != nil { durum.seslendirici.duraklat() } else { odagaDon() }
        }
        // Kartın nerede durduğunu uygulama durumu da bilir: yandaki kart menüleri ve Boşluk'u kapatmaz.
        .onChange(of: kartKipi, initial: true) { _, yeni in durum.kartYanda = yeni == .yanda }
        // Sayfa çevrilince ve Oku'dan çıkınca (metin değişince görünüm `.id` ile yenilenir) okuma durur. Yandaki kart
        // sayfa çevrilince açık kalır, Oku'dan çıkınca kapanır.
        .onChange(of: sayfa) { okumayiBitir() }
        .onDisappear {
            okumayiBitir()
            durum.okudanCikildi(metin.id)
        }
        // Ses indi (rehber artık "ses yok" değil): açık rehber kapanır, bir daha kendiliğinden açılmaz.
        .onChange(of: durum.seslendirici.rehber) { _, yeni in
            if yeni != .sesYok, durum.sesRehberiYeri != nil { durum.sesRehberiYeri = nil }
        }
        // Çeviri baloncuğu kapanınca (düğme, Esc, kâğıda tıklama) odak okuyucuya döner.
        .onChange(of: durum.acikCeviri == nil) { _, kapali in
            if kapali, !kipselKart { odagaDon() }
        }
    }

    /// Açık çeviri, yalnız gösterilen metinde açıldıysa.
    private func gecerliCeviri(_ o: OkuBaglami) -> AcikCeviri? {
        durum.acikCeviri.flatMap { $0.kaynak == o.icerik.kimlik ? $0 : nil }
    }

    /// Sayfa çevrilince ve Oku'dan çıkınca: okuma durur, rehber ve çeviri baloncuğu kapanır.
    private func okumayiBitir() {
        durum.seslendirici.durdur()
        if durum.sesRehberiYeri != nil { durum.sesRehberiYeri = nil }
        durum.ceviriyiKapat()
    }

    private func rehberiKapat() {
        durum.sesRehberiYeri = nil
        if !kipselKart { odagaDon() }
    }

    private func bolumListesiniAc() {
        guard !kipselKart else { return }
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { bolumListesiAcik = true }
    }

    private func bolumListesiniKapat() {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { bolumListesiAcik = false }
        if !kipselKart { odagaDon() }
    }

    /// Listeden seçilen bölümün ilk sayfasına yay ile atlar (konum `sonSayfaKaydet` ile kaydedilir) ve listeyi kapatır.
    private func bolumeGit(_ s: BolumSatiri) {
        bolumListesiniKapat()
        sayfayaGit(s.sayfa - 1)
    }

    private func okuyucu(_ o: OkuBaglami) -> some View {
        ZStack {
            // Temanın boş bıraktığı yerlere tıklama da çeviri baloncuğunu kapatır.
            Color.clear
                .okuBosTiklama(o)
                .accessibilityHidden(true)
            TemaOku(o: o)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            SayfaSurucusu(model: o.model)
                .id(o.sayfa)
                .transition(.identity)
        }
        .focusable(!kipselKart)
        .focusEffectDisabled()
        .focused($odakta)
        .onKeyPress(.rightArrow) { yatayOk(1) ? .handled : .ignored }
        .onKeyPress(.leftArrow) { yatayOk(-1) ? .handled : .ignored }
        // Boşluk Dinle'yi başlatır, duraklatır, sürdürür (K8, R3-23): yalnız okuyucu odaktayken (hiçbir
        // metin alanı etkin değil). Sayfayı kaydırmaz.
        .onKeyPress(.space, phases: .down) { tus in
            // Yalnız çıplak Boşluk (⇧/⌥/⌘/⌃ ile değil; Caps Lock engel olmaz).
            guard tus.modifiers.isDisjoint(with: [.shift, .option, .command, .control]) else { return .ignored }
            durum.dinleDugmesineBasildi()
            return .handled
        }
        // Esc sırası (R3-23, K8): kipsel kart kendi Esc'iyle kapanır (okuyucu o an odakta değildir); yoksa açık ses
        // rehberi, sonra bölüm listesi (R4-17), sonra çeviri baloncuğu, sonra yandaki kart, o da yoksa sesli okuma durur.
        .onKeyPress(.escape) {
            if durum.sesRehberiYeri != nil {
                rehberiKapat()
                return .handled
            }
            if bolumListesiAcik {
                bolumListesiniKapat()
                return .handled
            }
            if durum.acikCeviri != nil {
                durum.ceviriyiKapat()
                return .handled
            }
            if kartAcik {
                kartiKapat()
                return .handled
            }
            guard durum.seslendirici.dinleme.durum != .durgun else { return .ignored }
            durum.seslendirici.durdur()
            return .handled
        }
        .onAppear { odakta = true }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(metin.baslik))
    }

    /// Kart açılışı: yay ile ölçek 0,96 → 1 ve solma; "Hareketi azalt" açıkken yalnız solma.
    private var kartGecisi: AnyTransition {
        hareketiAzalt ? .opacity : .scale(scale: 0.96).combined(with: .opacity)
    }

    private func kartiKapat() {
        durum.kartKapat()
    }

    /// Okuyucuya klavye odağı (kart kapanınca, yazı boyutu penceresi kapanınca). Görünüm
    /// güncellemesi bitince verilir: kapanan görünüm odağı bırakmış olur.
    private func odagaDon() {
        Task { @MainActor in odakta = true }
    }

    /// Gelen sayfa çevirme yönünden kayarak gelir; giden sayfa yerinde hafifçe küçülüp solar.
    /// Gidenin geçişi yöne bağlı değildir: giden görünüm geçişini önceki çizimden taşır, yöne
    /// bağlı olsaydı ilk geri dönüşte eski yöne kayardı.
    private var sayfaGecisi: AnyTransition {
        if hareketiAzalt { return .opacity }
        let kayma: CGFloat = 28
        return .asymmetric(insertion: .offset(x: kayma * CGFloat(yon)).combined(with: .opacity),
                           removal: .scale(scale: 0.985).combined(with: .opacity))
    }

    /// ←/→: önce temanın kendi gezinmesi (Sahne'de cümle), sonra sayfa.
    private func yatayOk(_ fark: Int) -> Bool {
        guard !kipselKart else { return false }
        if tuslar.yatayOk?(fark) == true { return true }
        return cevir(fark)
    }

    /// Sayfa çevirir; sınırdaysa false (tuş olayı başkasına geçer).
    @discardableResult
    private func cevir(_ fark: Int) -> Bool {
        let yeni = sayfa + fark
        guard !kipselKart, metin.sayfalar.indices.contains(yeni) else { return false }
        sayfayaGit(yeni)
        return true
    }

    private func sayfayaGit(_ hedef: Int) {
        guard hedef != sayfa, metin.sayfalar.indices.contains(hedef) else { return }
        yon = hedef > sayfa ? 1 : -1
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
            durum.sonSayfaKaydet(metin.id, sayfa: hedef)
        }
    }

    private func kitapliga() {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.bolum = .kitaplik }
    }
}
#endif
