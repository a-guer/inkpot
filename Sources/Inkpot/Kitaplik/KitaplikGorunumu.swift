#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI
import UniformTypeIdentifiers

/// Kitaplık'ın konağı: metin getirme (⌘V, .txt/.md/.epub bırakma ve seçme, web bağlantısı), açma, silme onayı, notlar ve üç
/// sekme. "Metinlerin"i tema çizer (`TemaKitaplik`): her şeyi `KitaplikBaglami`dan alır. Metin her sekmede getirilebilir.
struct KitaplikGorunumu: View {
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    /// Dosya sürüklenirken getirme alanı vurgulanır.
    @State private var birakmaHedefi = false
    /// Silme onayı bekleyen metin.
    @State private var silinecek: Metin? = nil
    @State private var silmeSoruluyor = false
    @State private var dosyaSeciliyor = false
    /// Açılmakta olan hazır metin ve indirilmekte olan bağlantının adresi.
    @State private var acilan: String? = nil
    @State private var getirilen: String? = nil
    /// İlk değer önceki girişten: raf her girişte boş belirip dolmasın.
    @State private var onerilenler: [HazirSatir] = KitaplikGorunumu.sonOnerilenler
    /// ⌘V düzen menüsünün Yapıştır komutuyla gelir; görünüm odaktayken (metin alanı odakta değilken) çalışır.
    @FocusState private var odakta: Bool

    private static var sonOnerilenler: [HazirSatir] = []

    private var sekme: KitaplikSekmesi { oturum.kitaplik.sekme }

    private var baglam: KitaplikBaglami {
        let metinler = durum.kendiMetinler
        let renkler = kapakRenkSiralari(metinler)
        return KitaplikBaglami(
            durum: durum,
            ogeler: metinler.map { m in
                KitaplikBaglami.Oge(metin: m, renkSirasi: renkler[m.id] ?? 0,
                                    asilYuzde: durum.metinAnlayislari[m.id]?.anlayis.yuzde,
                                    kolay: durum.kolayAnlayislari[m.id],
                                    yuzdeNotu: kitapYuzdeNotu(m, durum.metinAnlayislari[m.id]),
                                    ac: { ac(m) }, sil: { silmeyiSor(m) }, surumSec: { surumSec(m, kolay: $0) })
            },
            yuklendi: durum.yuklendi,
            not: not, indiriliyor: indiriliyor, kitapAciliyor: durum.acilanKitap > 0, birakmaHedefi: birakmaHedefi,
            baglantiKapali: baglantiKapali,
            baglanti: Binding(get: { durum.baglantiAlani }, set: { durum.baglantiAlaniniYaz($0) }),
            baglantiGonder: { baglantiyiEkle(durum.baglantiAlani) }, yapistir: yapistir,
            dosyaSec: { dosyaSeciliyor = true }, acilisNotunuKapat: acilisNotunuKapat,
            sekme: sekme, sekmeSec: sekmeSec, onerilenler: onerilenler, hazirAc: hazirAc, acilan: acilan,
            hazirYuzdeler: durum.hazirYuzdeler(), baglantidanGetir: baglantidanGetir, getirilen: getirilen,
            odagaDon: { odakta = true })
    }

    var body: some View {
        sayfa
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                if birakmaHedefi, sekme != .metinlerin { BaskaSekmedeBirakma().transition(.opacity) }
            }
            .task { await durum.hazirListeyiYukle() }
            .task(id: oneriAnahtari) { await onerileriBul() }
            .dropDestination(for: URL.self) { urller, _ in
                birak(urller)
            } isTargeted: { hedefte in
                withAnimation(Tema.Hareket.dokunus) { birakmaHedefi = hedefte }
            }
            // Yalnız düzenleme etkileşimi (klavye girdisi): tıklayınca odak alır, böylece ⌘V buraya
            // gelir; düğme gibi "etkinleştirme" odağı istemez (tam klavye erişimi kapalıyken Tab durağı olmaz).
            .focusable(interactions: .edit)
            .focusEffectDisabled()
            .focused($odakta)
            .onPasteCommand(of: [.plainText, .utf8PlainText, .text, .url]) { _ in yapistir() }
            .onAppear { odakta = true }
            .onChange(of: sekme) { if !KitaplikSekmeleri.klavyeyle { odakta = true } }
            // Not görünmeden de duyulsun (indirme sonucu, alan odakta değilken gelebilir).
            .onChange(of: not) { _, yeni in
                if let yeni { AccessibilityNotification.Announcement(AttributedString(yeni.metin)).post() }
            }
            .fileImporter(isPresented: $dosyaSeciliyor, allowedContentTypes: Self.dosyaTurleri,
                          allowsMultipleSelection: true) { sonuc in
                if case .success(let urller) = sonuc, !urller.isEmpty { _ = birak(urller) }
            }
            .confirmationDialog("Bu metni silmek istiyor musun?", isPresented: $silmeSoruluyor,
                                titleVisibility: .visible, presenting: silinecek) { metin in
                Button("Sil", role: .destructive) { sil(metin) }
                Button("Vazgeç", role: .cancel) { silinecek = nil }
            } message: { metin in
                Text("“\(metin.baslik)” ve okuma ilerlemesi silinir. Öğrendiğin kelimeler ve resimleri kalır.")
            }
    }

    /// Açık sekme. Canlandırmalar yalnız "Metinlerin"dedir: hazır kitaplığın uzun listesi onlarla yeniden ölçülmesin.
    private var sayfa: some View {
        let k = baglam
        return ZStack {
            switch k.sekme {
            case .metinlerin:
                TemaKitaplik(k: k)
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.ogeler.map(\.id))
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.onerilenler.map(\.id))
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.acilisNotu?.metin)
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: not)
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: indiriliyor)
                    .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.acilanKitap)
                    .transition(.opacity)
            case .hazir:
                HazirKitaplik(k: k)
                    .transition(.opacity)
            case .baglantilar:
                Baglantilar(k: k)
                    .transition(.opacity)
            }
        }
    }

    // MARK: Öneriler

    /// Önerileri değiştirebilecek her şey.
    private struct OneriAnahtari: Equatable {
        let dizinVar, defterVar, biliniyor: Bool
        let ogrenme, cift, kelimeler: Int
        let anlayislar: [UUID: MetinAnlayisi]
        let acilmislar: [String]
    }

    private var oneriAnahtari: OneriAnahtari {
        OneriAnahtari(dizinVar: durum.hazirDizin != nil, defterVar: durum.yolDurumu == .hazir || durum.yolDurumu == .hata,
                      biliniyor: durum.yuzdeBiliniyor, ogrenme: durum.ogrenmeSurumu, cift: durum.ciftSurumu,
                      kelimeler: durum.kelimelerSurumu, anlayislar: durum.metinAnlayislari,
                      acilmislar: durum.metinler.compactMap(\.ikizId))
    }

    /// Okunmuş ve açılmış metinler önerilmez; çift defteri okunana dek beklenir.
    private func onerileriBul() async {
        let a = oneriAnahtari
        guard let dizin = durum.hazirDizin, a.defterVar else { return }
        let yuzdeler = durum.hazirYuzdeler()
        let atla = Set(durum.ciftAnligi.okunanlar.keys).union(a.acilmislar)
        let yeni = await Task.detached(priority: .userInitiated) { dizin.onerilen(yuzde: yuzdeler, atla: atla) }.value
        guard !Task.isCancelled, yeni != onerilenler else { return }
        onerilenler = yeni
        Self.sonOnerilenler = yeni
    }

    /// "Dosya seç" penceresinin kabul ettiği türler (bırakmadakiyle aynı uzantılar).
    private static let dosyaTurleri: [UTType] = [.plainText, .epub]
        + ["md", "markdown"].compactMap { UTType(filenameExtension: $0) }

    private var indiriliyor: Bool {
        if case .indiriliyor = durum.baglantiDurumu { return true }
        return false
    }

    /// Satır içi not: önce görünümün kendi hatası (yapıştırma, bırakma), sonra bağlantının durumu.
    private var not: KitaplikBaglami.Not? {
        if let hata = durum.kitaplikNotu { return .init(metin: hata, sakin: false) }
        switch durum.baglantiDurumu {
        case .hata(let metin): return .init(metin: metin, sakin: false)
        case .bekliyor: return .init(metin: iceAlmaNotu(.baglantiYok), sakin: true)
        case .bos, .indiriliyor: return nil
        }
    }

    // MARK: Eylemler

    private func sekmeSec(_ s: KitaplikSekmesi) {
        guard s != sekme else { return }
        withAnimation(Tema.Hareket.solma) { oturum.kitaplik.sekme = s }
    }

    private func hazirAc(_ id: String) {
        guard acilan == nil else { return }
        acilan = id
        Task {
            defer { acilan = nil }
            do {
                durum.kitaplikNotu = try await durum.hazirMetinAc(id) ? nil : "Bu metin veride bulunamadı."
            } catch {
                durum.kitaplikNotu = "Metin açılamadı. Birkaç saniye sonra yeniden dene."
            }
        }
    }

    /// Gelen sayfa kendi metinlerine eklenir ve açılır; gelmezse neden satır içi nottadır.
    private func baglantidanGetir(_ b: DisBaglanti) {
        guard !baglantiKapali, getirilen == nil, !indiriliyor else { return }
        getirilen = b.url
        durum.kitaplikNotu = nil
        durum.baglantiHatasiniKapat()
        Task {
            defer { getirilen = nil }
            if let not = await durum.baglantidanGetir(b) { durum.kitaplikNotu = not.metin }
        }
    }

    private func acilisNotunuKapat() {
        guard !durum.ekranModu else { return }
        durum.acilisNotunuKapat()
    }

    private func ac(_ metin: Metin) {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.bolum = .oku(metin.id) }
    }

    /// Karttaki "Asıl / Kolay" seçimi: metni açmaz, yalnız sürümü değiştirir (Oku'daki seçimle aynı alan).
    private func surumSec(_ metin: Metin, kolay: Bool) {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { durum.kolayGorunumu(metin.id, kolay) }
    }

    /// Örnek kitaplıkta bağlantı alanı kapalı; yapıştırılan ve bırakılan bağlantılar da yok sayılır (R3-27).
    /// Ekran modunda alan etkin görünür (düğmeleri bir şey yapmaz).
    private var baglantiKapali: Bool { durum.ornekModu && !durum.ekranModu }

    private func yapistir() {
        let pano = NSPasteboard.general
        guard let ham = pano.string(forType: .string) ?? pano.string(forType: .URL),
              !ham.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            durum.kitaplikNotu = "Panoda metin yok. Bir metni kopyalayıp yeniden dene."
            return
        }
        // Panodaki tek bir http(s) adresi metin değil, bağlantı olarak eklenir.
        if case .baglanti(let url) = yapistirmaTuru(ham) {
            guard !baglantiKapali else { return }
            baglantiyiEkle(url.absoluteString)
            return
        }
        durum.kitaplikNotu = nil
        durum.baglantiHatasiniKapat()
        Task {
            do {
                if let metin = try await durum.metinEkle(ham, kaynak: .yapistirma) { ac(metin) }
            } catch {
                durum.kitaplikNotu = Self.kaydedilemedi
            }
        }
    }

    private static let kaydedilemedi = "Metin kaydedilemedi. Diskte yer olduğundan emin ol."

    private func birak(_ urller: [URL]) -> Bool {
        let uygun = urller.filter(DosyaBirakma.kabulEdilir)
        // Dosya değil, bir web bağlantısı (Safari'den sürüklenen adres) bırakıldı.
        if uygun.isEmpty, let baglanti = urller.lazy.compactMap(DosyaBirakma.webBaglantisi).first {
            guard !baglantiKapali else { return false }
            baglantiyiEkle(baglanti.absoluteString)
            return true
        }
        guard !uygun.isEmpty else {
            durum.kitaplikNotu = KitaplikMetni.yalnizBunlar
            return false
        }
        durum.kitaplikNotu = nil
        durum.baglantiHatasiniKapat()
        // E-kitaplar düz metin yoluna (2 MB sınırı, metin kod çözme) hiç girmez (R4-3). Tek dosya bırakıldıysa
        // eklenen metin açılır; birden çok dosyada Kitaplık'ta kalınır.
        let kitaplar = uygun.filter(DosyaBirakma.epubMu)
        let metinler = uygun.filter { !DosyaBirakma.epubMu($0) }
        let tek = uygun.count == 1
        Task {
            if !kitaplar.isEmpty { await kitaplariEkle(kitaplar, tekse: tek) }
            if !metinler.isEmpty { await dosyalariEkle(metinler, tekse: tek) }
        }
        return true
    }

    /// Sayfayı indirir; başarıda alan temizlenir ve metin açılır (indirme sürerken Kitaplık'tan çıkıldıysa
    /// okuyucu kendiliğinden açılmaz). Not ve hata satır içinde görünür; hata penceresi yok.
    private func baglantiyiEkle(_ girdi: String) {
        guard !baglantiKapali, !girdi.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        durum.kitaplikNotu = nil
        Task {
            if let metin = await durum.baglantiEkle(girdi), durum.bolum == .kitaplik { ac(metin) }
        }
    }

    /// E-kitapları sırayla okur (ana iş parçacığı dışında, bellekte; K8) ve ekler. 100 MB'tan büyük dosya
    /// belleğe hiç alınmaz. Okunamayan kitabın sakin notu Kitaplık notunda görünür (`epubHataMetni`); başlık
    /// OPF'den (yoksa dosya adından), 60 karakter kuralıyla (R4-19). Okunurken getirme kartı "E-kitap açılıyor…"
    /// der. `tekse`: bırakılan tek dosya buysa eklenen kitap açılır (yalnız hâlâ Kitaplık'taysa).
    private func kitaplariEkle(_ urller: [URL], tekse: Bool) async {
        durum.acilanKitap += 1
        defer { durum.acilanKitap -= 1 }
        var son: Metin? = nil
        var not: String? = nil
        for url in urller {
            let sonuc = await Task.detached(priority: .userInitiated) { () -> Result<Metin, EpubHatasi> in
                epubDosyasiniOku(url)
            }.value
            switch sonuc {
            case .success(let metin):
                do {
                    try await durum.kitapEkle(metin)
                    son = metin
                } catch {
                    durum.kitaplikNotu = Self.kaydedilemedi
                    return
                }
            case .failure(let h):
                not = not ?? epubHataMetni(h)
            }
        }
        if let not { durum.kitaplikNotu = not }
        // Bağlantıdaki kural: okuma sürerken Kitaplık'tan çıkıldıysa okuyucu kendiliğinden açılmaz.
        if tekse, let son, durum.bolum == .kitaplik { ac(son) }
    }

    /// Düz metin dosyalarını sırayla okur ve ekler. `tekse`: bırakılan tek dosya buysa metin hemen açılır; çok
    /// dosyada Kitaplık'ta kalınır.
    private func dosyalariEkle(_ urller: [URL], tekse: Bool) async {
        var son: Metin? = nil
        var okunamayan = 0
        for url in urller {
            let ham: String? = await Task.detached(priority: .userInitiated) { () -> String? in
                // Boyut okumadan önce denetlenir: büyük bir dosya belleğe hiç alınmaz.
                guard let boyut = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                      boyut <= DosyaBirakma.enBuyukBayt,
                      let veri = try? Data(contentsOf: url) else { return nil }
                return dosyaMetni(veri)
            }.value
            guard let ham else { okunamayan += 1; continue }
            let metin = DosyaBirakma.markdownMu(url) ? markdownSadelestir(ham) : ham
            do {
                if let eklenen = try await durum.metinEkle(metin, kaynak: .dosya) {
                    son = eklenen
                } else {
                    okunamayan += 1
                }
            } catch {
                durum.kitaplikNotu = Self.kaydedilemedi
                return
            }
        }
        if okunamayan > 0 {
            durum.kitaplikNotu = urller.count == 1
                ? "Bu dosya okunamadı. Düz metin (.txt ya da .md) olduğundan emin ol."
                : "\(okunamayan) dosya okunamadı. Düz metin (.txt ya da .md) olduklarından emin ol."
        }
        if tekse, let son { ac(son) }
    }

    private func silmeyiSor(_ metin: Metin) {
        silinecek = metin
        silmeSoruluyor = true
    }

    private func sil(_ metin: Metin) {
        silinecek = nil
        Task {
            do {
                try await durum.metinSil(metin.id)
                durum.kitaplikNotu = nil
            } catch {
                durum.kitaplikNotu = "Metin silinemedi. Veri klasörünün yazılabilir olduğundan emin ol."
            }
        }
    }
}

/// "Hazır kitaplık" ve "Bağlantılar"da dosya sürüklenirken: bıraktığın metin buraya değil Metinlerin'e gider.
private struct BaskaSekmedeBirakma: View {
    var body: some View {
        RoundedRectangle(cornerRadius: min(Tema.Kose.yuzey, 20), style: .continuous)
            .strokeBorder(Tema.Renk.zeminVurgu, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .padding(8)
            .overlay(alignment: .bottom) {
                Label("Bırak, Metinlerin’e ekleyeyim", cizgi: .arti)
                    .font(Tema.Yazi.arayuz(15, .semibold))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .padding(.horizontal, 20)
                    .frame(height: 44)
                    .camYuzey(RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 22), style: .continuous))
                    .padding(.bottom, 28)
            }
            .allowsHitTesting(false)
    }
}
#endif
