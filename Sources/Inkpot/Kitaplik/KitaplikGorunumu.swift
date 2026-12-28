#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI
import UniformTypeIdentifiers

/// Kitaplık'ın konağı: metin getirme (⌘V, .txt/.md/.epub bırakma ve seçme, web bağlantısı), açma, silme onayı ve notlar.
/// Çizim temanındır (`TemaKitaplik`): her şeyi `KitaplikBaglami`dan alır.
struct KitaplikGorunumu: View {
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    /// Dosya sürüklenirken getirme alanı vurgulanır.
    @State private var birakmaHedefi = false
    /// Silme onayı bekleyen metin.
    @State private var silinecek: Metin? = nil
    @State private var silmeSoruluyor = false
    @State private var dosyaSeciliyor = false
    /// ⌘V düzen menüsünün Yapıştır komutuyla gelir; görünüm odaktayken (metin alanı odakta değilken) çalışır.
    @FocusState private var odakta: Bool

    private var baglam: KitaplikBaglami {
        let renkler = kapakRenkSiralari(durum.metinler)
        return KitaplikBaglami(
            durum: durum,
            ogeler: durum.metinler.map { m in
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
            dosyaSec: { dosyaSeciliyor = true }, acilisNotunuKapat: acilisNotunuKapat)
    }

    var body: some View {
        TemaKitaplik(k: baglam)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.metinler.map(\.id))
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.geriYuklemeSonucu)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.kurtarilanGuvenlikYedegi)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: not)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: indiriliyor)
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.acilanKitap)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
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
#endif
