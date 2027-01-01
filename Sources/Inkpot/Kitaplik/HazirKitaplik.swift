#if os(macOS)
import Accessibility
import InkpotCore
import SwiftUI

/// Hazır metinler: arama, seviye, kaynak, dönem ve sıra. Anlama oranı biliniyorsa sana uygun olanlar önce gelir. Süzgeç ve
/// kaydırma oturumdadır: metinden dönünce raf bıraktığın yerdedir.
struct HazirKitaplik: View {
    let k: KitaplikBaglami
    @Environment(BolumOturumu.self) private var oturum
    /// Süzgecin sonucu; ilk süzme bitene dek nil.
    @State private var bulunan: [HazirSatir]?
    /// Yeni süzgecin sonucu geldikçe artar: raf başa döner.
    @State private var surum = 0
    @State private var sonSuzgec: HazirSuzgec?

    init(k: KitaplikBaglami) { self.k = k }

    /// Sonucu değiştirebilecek her şey.
    private struct Anahtar: Equatable {
        let hazir: Bool
        let suzgec: HazirSuzgec
        let yuzde: [String: Int]?
    }

    private var suzgec: HazirSuzgec { oturum.kitaplik.hazir }
    private var suzuluMu: Bool {
        let f = suzgec
        return !f.sorgu.trimmingCharacters(in: .whitespaces).isEmpty || f.seviye != nil || f.kaynak != nil || f.donem != .hepsi
    }

    var body: some View {
        KitaplikRafSayfasi(k: k) {
            suzgecSirasi
        } icerik: { olcu in
            raflar(olcu)
        }
        .task(id: Anahtar(hazir: k.durum.hazirDizin != nil, suzgec: suzgec, yuzde: k.hazirYuzdeler)) { await suz() }
    }

    // MARK: Süzme

    /// Uzun listeyi ana iş parçacığının dışında süzer; yazarken son harften sonra bir kez.
    private func suz() async {
        guard let dizin = k.durum.hazirDizin else { return }
        let f = suzgec, yuzde = k.hazirYuzdeler
        if let sonSuzgec, sonSuzgec.sorgu != f.sorgu {
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
        }
        let yeni = await Task.detached(priority: .userInitiated) { dizin.suz(f, yuzde: yuzde) }.value
        guard !Task.isCancelled else { return }
        bulunan = yeni
        if let sonSuzgec, sonSuzgec != f {
            surum += 1
            AccessibilityNotification.Announcement(AttributedString("\(binlik(yeni.count)) metin")).post()
        }
        sonSuzgec = f
    }

    private func temizle() {
        oturum.kitaplik.hazir = HazirSuzgec(sira: suzgec.sira)
    }

    // MARK: Süzgeç

    private var suzgecSirasi: some View {
        @Bindable var o = oturum.kitaplik
        return SuzgecDuzeni {
            AramaAlani("Başlık, yazar ya da sözcük ara", metin: $o.hazir.sorgu, etiket: "Hazır kitaplıkta ara", cikis: k.odagaDon)
                .suzgecEsnek(340, 420)
            SeviyeCipleri($o.hazir.seviye)
            HStack(spacing: 8) {
                SuzgecMenusu("Kaynak", secili: $o.hazir.kaynak, secenekler: kaynaklar)
                SuzgecMenusu("Dönem", secili: $o.hazir.donem, secenekler: HazirDonem.allCases.map { ($0, $0.ad) })
                SuzgecMenusu("Sıra", secili: $o.hazir.sira, secenekler: HazirSira.allCases.map { ($0, siraAdi($0)) })
            }
            bilgi
                .suzgecEsnek(260)
        }
    }

    private var kaynaklar: [(deger: String?, ad: String)] {
        var liste: [(deger: String?, ad: String)] = [(nil, "Hepsi")]
        for s in k.durum.hazirDizin?.kaynaklar ?? [] { liste.append((s.deger, "\(s.ad) (\(binlik(s.sayi)))")) }
        return liste
    }

    /// Anlama oranı bilinmeden "Sana uygun" denemez.
    private func siraAdi(_ s: HazirSira) -> String {
        s == .uygun && !k.biliniyor ? "Kolaydan zora" : s.ad
    }

    private var bilgi: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                sonucSayisi
                Spacer(minLength: 0)
                oranDaveti
            }
            VStack(alignment: .leading, spacing: 2) {
                sonucSayisi
                oranDaveti
            }
        }
        .font(Tema.Yazi.arayuz(13))
        .foregroundStyle(Tema.Renk.zeminIkincil)
        .frame(minHeight: 19)
    }

    private var sonucSayisi: some View {
        var s = ""
        if let bulunan {
            s = "\(binlik(bulunan.count)) metin"
            if !bulunan.isEmpty, suzgec.sira == .uygun, k.biliniyor { s += ", çoğunu anlayacakların önce" }
        }
        return Text(verbatim: s).monospacedDigit().lineLimit(1)
    }

    @ViewBuilder private var oranDaveti: some View {
        if !k.biliniyor, k.durum.hazirDizin != nil {
            if k.durum.taramaYenilenebilirMi {
                HStack(spacing: 0) {
                    Button("Taramayı aç") { k.durum.taramayiYenidenAc() }
                        .buttonStyle(.plain)
                        .font(Tema.Yazi.arayuz(13, .semibold))
                        .foregroundStyle(Tema.Renk.zeminVurgu)
                    Text(verbatim: " ve anlama oranını gör.")
                }
                .lineLimit(1)
            } else {
                Text("Seviyeni öğrenince anlama oranın görünür.").lineLimit(1)
            }
        }
    }

    // MARK: Raflar

    @ViewBuilder
    private func raflar(_ olcu: KitaplikRafOlculeri) -> some View {
        if k.durum.hazirDizin == nil {
            if k.durum.hazirDurumu == .hata {
                RafDurumu {
                    IkizDurumu("Hazır kitaplık okunamadı",
                               aciklama: "Uygulamanın dosyaları eksik olabilir. Yeniden dene; olmazsa Inkpot’u bir kez kapatıp aç.",
                               dugme: "Yeniden dene") { Task { await k.durum.hazirListeyiYukle() } }
                }
            } else {
                RafDurumu { RafBekleme(yazi: "Raflar diziliyor…") }
            }
        } else if let bulunan {
            if bulunan.isEmpty {
                RafDurumu {
                    IkizDurumu("Böyle bir metin bulunamadı", aciklama: "Başka bir sözcükle ara ya da süzgeci boşalt.",
                               dugme: "Bütün metinleri göster", eylem: temizle)
                }
            } else {
                izgara(bulunan, olcu)
            }
        }
    }

    private func izgara(_ bulunan: [HazirSatir], _ olcu: KitaplikRafOlculeri) -> some View {
        let oturum = oturum.kitaplik
        let okunanlar = k.durum.ciftAnligi.okunanlar
        let sonlar = suzuluMu ? [] : Array(k.durum.sonOkunanHazirlar.prefix(SonActiklarin.enFazla))
        let ust = sonlar.isEmpty ? nil : SonActiklarin(
            metinler: sonlar, okunanlar: Set(sonlar.compactMap(\.ikizId).filter { okunanlar[$0] != nil }), ac: k.hazirAc)
        return KitaplikIzgarasi(bulunan, enAz: 204, aralik: 18, olcu: olcu, surum: surum, etiket: "Hazır metinler",
                                kayma: oturum.hazirKayma, kaydi: { oturum.hazirKayma = $0 }, ust: ust) { r in
            HazirKart(r: r, yuzde: k.hazirYuzde(r.id), okundu: okunanlar[r.id] != nil, aciliyor: k.acilan == r.id) {
                k.hazirAc(r.id)
            }
        }
    }
}

// MARK: - Ortak durumlar

/// Rafın yerinde boş, hata ya da bekleme: üstten biraz aşağıda, ortada.
struct RafDurumu<Icerik: View>: View {
    let icerik: Icerik

    init(@ViewBuilder icerik: () -> Icerik) { self.icerik = icerik() }

    var body: some View {
        ScrollView {
            icerik
                .frame(maxWidth: .infinity)
                .padding(.top, 76)
                .padding(.bottom, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// Veri okunurken dönen gösterge; kısa işte görünüp kaybolmasın diye biraz sonra belirir.
struct RafBekleme: View {
    let yazi: String?
    @State private var gorunur = false

    init(yazi: String?) { self.yazi = yazi }

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            if let yazi {
                Text(verbatim: yazi)
                    .font(Tema.Yazi.arayuz(14))
                    .foregroundStyle(Tema.Renk.zeminIkincil)
            }
        }
        .opacity(gorunur ? 1 : 0)
        .task {
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(Tema.Hareket.solma) { gorunur = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: yazi ?? "Yükleniyor"))
    }
}
#endif
