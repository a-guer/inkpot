#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Başka sitelerdeki okumalar: "Sitede aç" tarayıcıda açar, "Buraya getir" sayfayı indirip Metinlerin'e ekler ve
/// okuyucuda açar.
struct Baglantilar: View {
    let k: KitaplikBaglami
    @Environment(BolumOturumu.self) private var oturum
    /// Süzgecin sonucu; liste okunup ilk kez süzülene dek nil.
    @State private var bulunan: [DisBaglanti]?
    @State private var surum = 0

    init(k: KitaplikBaglami) { self.k = k }

    private struct Anahtar: Equatable {
        let hazir: Bool
        let sorgu: String
        let seviye: String?
    }

    private var hazir: Bool { k.durum.baglantilarDurumu == .hazir }

    var body: some View {
        KitaplikRafSayfasi(k: k) {
            suzgecSirasi
        } icerik: { olcu in
            raflar(olcu)
        }
        .task { await k.durum.baglantilariYukle() }
        .onChange(of: Anahtar(hazir: hazir, sorgu: oturum.kitaplik.baglantiSorgu, seviye: oturum.kitaplik.baglantiSeviye),
                  initial: true) { eski, yeni in
            bulunan = yeni.hazir ? baglantiListesi(k.durum.baglantiSatirlari, sorgu: yeni.sorgu, seviye: yeni.seviye) : nil
            guard eski != yeni, eski.hazir, yeni.hazir else { return }
            surum += 1
        }
    }

    private func temizle() {
        oturum.kitaplik.baglantiSorgu = ""
        oturum.kitaplik.baglantiSeviye = nil
    }

    private var suzgecSirasi: some View {
        @Bindable var o = oturum.kitaplik
        return SuzgecDuzeni {
            AramaAlani("Başlık, site ya da sözcük ara", metin: $o.baglantiSorgu, etiket: "Bağlantılarda ara", cikis: k.odagaDon)
                .suzgecEsnek(340, 420)
            SeviyeCipleri($o.baglantiSeviye)
            bilgi
                .suzgecEsnek(260)
        }
    }

    private var bilgi: some View {
        let sayi = Text(verbatim: bulunan.map { "\(binlik($0.count)) okuma, başka sitelerde" } ?? "").monospacedDigit()
        let not = Text(verbatim: k.baglantiKapali ? "Buraya getir: örnek kitaplıkta kapalı"
                                                  : "Buraya getirdiğin sayfa Metinlerin’e eklenir.")
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) {
                sayi.lineLimit(1)
                Spacer(minLength: 0)
                not.lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 2) {
                sayi
                not
            }
        }
        .font(Tema.Yazi.arayuz(13))
        .foregroundStyle(Tema.Renk.zeminIkincil)
        .frame(minHeight: 19)
    }

    @ViewBuilder
    private func raflar(_ olcu: KitaplikRafOlculeri) -> some View {
        switch k.durum.baglantilarDurumu {
        case .hata:
            RafDurumu {
                IkizDurumu("Bağlantılar okunamadı", aciklama: nil, dugme: "Yeniden dene") {
                    Task { await k.durum.baglantilariYukle() }
                }
            }
        case .bekliyor, .yukleniyor:
            RafDurumu { RafBekleme(yazi: nil) }
        case .hazir:
            if let bulunan {
                sonuc(bulunan, olcu)
            }
        }
    }

    @ViewBuilder
    private func sonuc(_ bulunan: [DisBaglanti], _ olcu: KitaplikRafOlculeri) -> some View {
        if bulunan.isEmpty {
            RafDurumu {
                IkizDurumu("Böyle bir bağlantı bulunamadı", aciklama: "Başka bir sözcükle ara ya da süzgeci boşalt.",
                           dugme: "Bütün bağlantıları göster", eylem: temizle)
            }
        } else {
            izgara(bulunan, olcu)
        }
    }

    private func izgara(_ bulunan: [DisBaglanti], _ olcu: KitaplikRafOlculeri) -> some View {
        let oturum = oturum.kitaplik
        let bos: EmptyView? = nil
        return KitaplikIzgarasi(bulunan, enAz: 280, aralik: 16, olcu: olcu, surum: surum, etiket: "Bağlantılar",
                                kayma: oturum.baglantiKayma, kaydi: { oturum.baglantiKayma = $0 }, ust: bos) { b in
            BaglantiKarti(b: b, geliyor: k.getirilen == b.url, mesgul: k.indiriliyor || k.getirilen != nil,
                          getirilebilir: !k.baglantiKapali, sitedeAc: { sitedeAc(b) }, getir: { k.baglantidanGetir(b) })
        }
    }

    private func sitedeAc(_ b: DisBaglanti) {
        guard !k.durum.ekranModu, let url = URL(string: b.url), url.scheme == "https" || url.scheme == "http" else { return }
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Kart

/// Bağlantı: sitesinin harfi, başlığı, örnek çiftleri ve iki yolu.
private struct BaglantiKarti: View {
    let b: DisBaglanti
    let geliyor: Bool
    /// Bir sayfa iniyor: başkası başlatılmaz.
    let mesgul: Bool
    let getirilebilir: Bool
    let sitedeAc: () -> Void
    let getir: () -> Void
    @State private var uzerinde = false

    private static let boy: CGFloat = 150

    private var site: String { b.src.hasPrefix("www.") ? String(b.src.dropFirst(4)) : b.src }
    /// PDF'in metni buraya alınamaz: yalnız sitesinde açılır.
    private var pdf: Bool {
        b.url.range(of: #"\.pdf($|[?#])"#, options: [.regularExpression, .caseInsensitive]) != nil
    }
    private var pul: Bool { TemaDeposu.ortak.secili == .pul }

    var body: some View {
        let pdf = self.pdf, site = self.site, pul = self.pul
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 13) {
                harf(site)
                yazi(site, pdf)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            HStack(spacing: 8) {
                Button(action: sitedeAc) { Label("Sitede aç", cizgi: .disari, boyut: 15) }
                    .accessibilityLabel(Text(verbatim: "Sitede aç: \(b.t)"))
                    .help(b.url)
                if getirilebilir, !pdf {
                    Button(action: getir) {
                        if geliyor {
                            HStack(spacing: 7) {
                                ProgressView().controlSize(.small).scaleEffect(0.8).frame(width: 15, height: 15)
                                Text("Getiriliyor…")
                            }
                        } else {
                            Label("Buraya getir", cizgi: .dosya, boyut: 15)
                        }
                    }
                    .disabled(mesgul)
                    .accessibilityLabel(Text(verbatim: "\(geliyor ? "Getiriliyor" : "Buraya getir"): \(b.t)"))
                    .help("Sayfanın metnini indir ve burada oku")
                }
            }
            .buttonStyle(BaglantiKartiDugmesi(geliyor: geliyor))
        }
        .padding(EdgeInsets(top: 14, leading: 14, bottom: 12, trailing: 14))
        .frame(height: Self.boy)
        .background { RafKartiZemini(pul: pul, uzerinde: uzerinde) }
        .onHover { uzerinde = $0 }
        .animation(Tema.Hareket.dokunus, value: uzerinde)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func harf(_ site: String) -> some View {
        let renk = kapakDeseni(site).renk
        let h = site.prefix(1).uppercased()
        Group {
            if pul {
                PulHarfPulu(harf: h, renk: renk)
            } else {
                let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.cip, 13), style: .continuous)
                Text(verbatim: h)
                    .font(Tema.Yazi.baslik(22))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .frame(width: 44, height: 44)
                    .background(Tema.Renk.kapak(renk), in: sekil)
                    .overlay(sekil.strokeBorder(Tema.Renk.murekkep.opacity(0.16), lineWidth: 1))
            }
        }
        .accessibilityHidden(true)
    }

    private func yazi(_ site: String, _ pdf: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: b.t)
                .font(Tema.Yazi.baslik(16.5))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .environment(\.locale, ingilizceYerel)
            HStack(spacing: 7) {
                Text(verbatim: b.lvl)
                    .font(Tema.Yazi.arayuz(12.5, .bold))
                    .foregroundStyle(Tema.Renk.ikincil)
                    .fixedSize()
                Text(verbatim: pdf ? "\(site) · PDF" : site)
                    .truncationMode(.tail)
                if b.enIyi {
                    Spacer(minLength: 0)
                    Text("en uygunlardan")
                        .font(Tema.Yazi.arayuz(12.5, .semibold))
                        .foregroundStyle(Tema.Renk.ikincil)
                        .fixedSize()
                        .help("Eş ve zıtlarla öğrenmeye en uygun okumalardan")
                }
            }
            .font(Tema.Yazi.arayuz(12.5))
            .foregroundStyle(Tema.Renk.soluk)
            .lineLimit(1)
            CiftOrnekleri(b.k, boyut: 12.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .help(b.t.count > 60 ? b.t : "")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(b.t), \(site), \(b.lvl)\(b.enIyi ? ", en uygunlardan" : "")"))
    }
}

private struct BaglantiKartiDugmesi: ButtonStyle {
    let geliyor: Bool

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, geliyor: geliyor, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let geliyor: Bool
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.isEnabled) private var acik

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 17), style: .continuous)
            etiket
                .labelStyle(CizgiEtiketi(aralik: 7))
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(Tema.Renk.murekkep.opacity(uzerinde && acik ? 0.13 : 0.07), in: sekil)
                .contentShape(sekil)
                .opacity(acik || geliyor ? (basili ? 0.7 : 1) : 0.45)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}
#endif
