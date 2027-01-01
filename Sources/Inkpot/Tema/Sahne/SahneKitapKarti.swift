#if os(macOS)
import InkpotCore
import SwiftUI

/// Kartın iki yerleşimi: ortadaki (492×640) ve yandaki (320×450) üst üste durur, yakınlıkla birbirine solar: geçişte yazı
/// yeniden dizilmez. Tam ortadayken açılır; yandaki kart önce ortaya gelir.
private struct SahneIkiYuz<Orta: View, Yan: View>: View {
    let kart: SahneKarti
    let olcek: CGFloat
    let orta: Orta
    let yan: Yan

    init(kart: SahneKarti, olcek: CGFloat, @ViewBuilder orta: () -> Orta, @ViewBuilder yan: () -> Yan) {
        self.kart = kart
        self.olcek = olcek
        self.orta = orta()
        self.yan = yan()
    }

    var body: some View {
        let ortada = kart.ortada
        ZStack {
            orta
                .frame(width: 492 * olcek, height: 640 * olcek)
                .opacity(Double(kart.yakinlik))
                .allowsHitTesting(ortada)
                .accessibilityHidden(!ortada)
            yan
                .frame(width: 320 * olcek, height: 450 * olcek)
                .opacity(Double(1 - kart.yakinlik))
                .allowsHitTesting(!ortada)
                .accessibilityHidden(ortada)
        }
        .frame(width: kart.cerceve.width, height: kart.cerceve.height)
    }
}

extension SahneKarti {
    fileprivate var ortada: Bool { yakinlik > 0.5 }
}

extension View {
    /// Kartın camı.
    fileprivate func sahneKartCami(_ kart: SahneKarti) -> some View {
        let sekil = RoundedRectangle(cornerRadius: kart.kose, style: .circular)
        return clipShape(sekil)
            .sahneCam(sekil, kart.ortada ? .orta : .cam)
            .accessibilityElement(children: .contain)
    }
}

/// Karuselde kendi metninin kartı.
struct SahneKitapKarti: View {
    let oge: KitaplikBaglami.Oge
    let kart: SahneKarti
    let olcek: CGFloat
    /// ↩ bu kartı açar.
    let kisayol: Bool
    let ortala: () -> Void

    var body: some View {
        KitaplikResimleri(oge, enFazla: 1) { yollar in
            SahneIkiYuz(kart: kart, olcek: olcek) {
                SahneOrtaKitap(oge: oge, yollar: yollar, olcek: olcek, kisayol: kisayol)
            } yan: {
                SahneYanKitap(oge: oge, yollar: yollar, olcek: olcek, ortala: ortala)
            }
        }
        .sahneKartCami(kart)
        .kitaplikMenusu(oge)
    }
}

// MARK: - Hazır kitaplıktan öneri

/// Hazır kitaplıktan bir metin, karuselin durağı olarak.
@MainActor
struct SahneOnerisi {
    let r: HazirSatir
    let yuzde: Int?
    let aciliyor: Bool
    let ac: () -> Void

    var etiket: String {
        let temel = "\(r.t), Hazır kitaplık, \(r.lvl), \(r.sozcukSayisi)"
        return yuzde.map { "\(temel), %\($0) anlıyorsun" } ?? temel
    }
    /// "A1 · %92": listedeki satırın sağı.
    var kisaBilgi: String { yuzde.map { "\(r.lvl) · %\($0)" } ?? r.lvl }
}

/// Karuselde bir öneri: metinlerinle aynı kart, resmin yerinde metnin içindeki ilk çift.
struct SahneOneriKarti: View {
    let oneri: SahneOnerisi
    let kart: SahneKarti
    let olcek: CGFloat
    /// ↩ bu metni açar.
    let kisayol: Bool
    let ortala: () -> Void

    var body: some View {
        SahneIkiYuz(kart: kart, olcek: olcek) {
            SahneOrtaOneri(oneri: oneri, olcek: olcek, kisayol: kisayol)
        } yan: {
            SahneYanOneri(oneri: oneri, olcek: olcek, ortala: ortala)
        }
        .sahneKartCami(kart)
    }
}

/// Çiftin iki sözcüğü dairenin iki yarısında; tek sözcükse ortada.
private struct SahneCiftDairesi: View {
    let r: HazirSatir
    let cap: CGFloat

    private static var renkler: [Color] { [SahneRenk.sari, SahneRenk.mavi, SahneRenk.mor] }

    var body: some View {
        let i = kapakDeseni(r.id).renk % 3
        let cift = r.k.first.map { ciftYanlari($0) } ?? (a: String(r.t.prefix(1)), b: nil)
        VStack(spacing: 0) {
            yari(cift.a, Self.renkler[i])
            if let b = cift.b { yari(b, Self.renkler[(i + 1) % 3]) }
        }
        .frame(width: cap, height: cap)
        .clipShape(Circle())
        .environment(\.locale, ingilizceYerel)
        .accessibilityHidden(true)
    }

    private func yari(_ s: String, _ renk: Color) -> some View {
        Text(verbatim: s)
            .sahneYazisi((cap * 0.17).rounded(), 700, sikilik: -0.03)
            .foregroundStyle(Tema.Renk.murekkep)
            .lineLimit(1)
            .minimumScaleFactor(0.4)
            .frame(width: cap * 0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(renk)
    }
}

private struct SahneOrtaOneri: View {
    let oneri: SahneOnerisi
    let olcek: CGFloat
    let kisayol: Bool

    private var r: HazirSatir { oneri.r }
    private var satirBoyu: CGFloat { max((17 * olcek).rounded(), 13) }
    private var dugmeBoyu: CGFloat { max((58 * olcek).rounded(), 42) }

    private var resimCapi: CGFloat {
        let kalan = 554 * olcek - sahneBaslikBoyu(r.t, olcek) * 2.5 - satirBoyu * 2.7 - dugmeBoyu - 18
        return min(340 * olcek, max(kalan, 80)).rounded()
    }

    var body: some View {
        VStack(spacing: 0) {
            Button(action: oneri.ac) { govde }
                .buttonStyle(SahneBasma())
                .accessibilityLabel(Text(verbatim: oneri.etiket))
                .accessibilityValue(Text(verbatim: oneri.aciliyor ? "açılıyor" : ""))
            Button(action: oneri.ac) {
                HStack(spacing: 10) {
                    Text("Okumaya başla")
                    if oneri.aciliyor {
                        ProgressView().controlSize(.small)
                    } else {
                        CizgiSimge(.sag, max((19 * olcek).rounded(), 16))
                    }
                }
            }
            .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: dugmeBoyu, yatayPay: 34 * olcek,
                                      yazi: max((18 * olcek).rounded(), 14)))
            .keyboardShortcut(kisayol ? KeyboardShortcut(.return, modifiers: []) : nil)
        }
        .padding(.top, 22 * olcek)
        .padding(.horizontal, 40 * olcek)
        .padding(.bottom, 32 * olcek)
    }

    private var govde: some View {
        let punto = sahneBaslikBoyu(r.t, olcek)
        return VStack(spacing: 0) {
            SahneCiftDairesi(r: r, cap: resimCapi)
            Text(verbatim: r.t)
                .sahneYazisi(punto, 700, sikilik: -0.04)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .environment(\.locale, ingilizceYerel)
                .padding(.top, 10 * olcek)
            bilgi
                .sahneYazisi(satirBoyu, 400)
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .padding(.top, 10 * olcek)
            Text(verbatim: r.kunye)
                .sahneYazisi(13, 400)
                .foregroundStyle(Tema.Renk.ikincil)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.top, 2)
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    /// "Hazır kitaplık · A1 · 240 sözcük · %92 anlıyorsun"; satır yalnız ayraçta kırılır.
    private var bilgi: Text {
        let kaynak = "Hazır kitaplık · \(r.lvl) · \(r.sozcukSayisi)".split(separator: " · ")
            .map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }.joined(separator: " · ")
        guard let y = oneri.yuzde else { return Text(verbatim: kaynak) }
        let sayi = Text(verbatim: "%\(y)").font(Tema.yazi(.onest, satirBoyu, [.wght: 700]))
            .foregroundStyle(Tema.Renk.murekkep)
        return Text("\(Text(verbatim: kaynak)) · \(sayi)\u{00A0}anlıyorsun")
    }
}

private struct SahneYanOneri: View {
    let oneri: SahneOnerisi
    let olcek: CGFloat
    let ortala: () -> Void

    var body: some View {
        let r = oneri.r
        Button(action: ortala) {
            SahneYanYerlesimi(baslik: r.t, olcek: olcek, ingilizce: true) {
                SahneCiftDairesi(r: r, cap: (220 * olcek).rounded())
            } bilgi: {
                bilgi
            }
        }
        .buttonStyle(SahneBasma())
        .accessibilityLabel(Text(verbatim: oneri.etiket))
        .accessibilityHint(Text("Ortaya getirir"))
        .accessibilityAction(named: Text("Aç"), oneri.ac)
    }

    private var bilgi: Text {
        let temel = Text(verbatim: "\(oneri.r.lvl) · \(oneri.r.sozcukSayisi)")
        guard let y = oneri.yuzde else { return temel }
        let sayi = Text(verbatim: "%\(y)").bold().foregroundStyle(Tema.Renk.murekkep)
        return Text("\(temel) · \(sayi)")
    }
}

/// Ortadaki kartın başlık puntosu: uzun başlık küçülür.
private func sahneBaslikBoyu(_ s: String, _ olcek: CGFloat) -> CGFloat {
    let n = s.count
    return ((n > 60 ? 26 : (n > 44 ? 30 : 36)) * olcek).rounded()
}

// MARK: - Kendi metni

/// Metnin resmi: ilk resimli kelimenin çizimi; resim yoksa başlığın ilk harfi renkli dairede.
private struct SahneKitapResmi: View {
    let oge: KitaplikBaglami.Oge
    /// nil: yükleniyor.
    let yollar: [String]?
    let cap: CGFloat
    @Environment(\.colorScheme) private var renkDuzeni

    private var renk: Color {
        switch oge.renkSirasi % 3 {
        case 0: SahneRenk.sari
        case 1: SahneRenk.mavi
        default: SahneRenk.mor
        }
    }

    private var harf: String { oge.baslik.first(where: { $0.isLetter || $0.isNumber }).map { String($0) } ?? "" }

    var body: some View {
        ZStack {
            if let yol = yollar?.first {
                SVGResmi(yol, boyut: cap.rounded(), cerceve: false, yerTutucu: false, solarak: true,
                         kagit: SahneRenk.kagit(renkDuzeni))
            } else if yollar != nil {
                Circle().fill(renk)
                Text(verbatim: harf)
                    .sahneYazisi((cap * 0.42).rounded(), 700, sikilik: -0.04)
                    .foregroundStyle(Tema.Renk.murekkep.opacity(0.75))
            } else {
                Circle().fill(SahneRenk.resimZemini)
            }
        }
        .frame(width: cap, height: cap)
        .accessibilityHidden(true)
    }
}

/// Ortadaki kart: büyük resim, başlık, kaynak satırı ve "Okumaya başla".
private struct SahneOrtaKitap: View {
    let oge: KitaplikBaglami.Oge
    let yollar: [String]?
    let olcek: CGFloat
    let kisayol: Bool

    private var baslikBoyu: CGFloat { sahneBaslikBoyu(oge.baslik, olcek) }
    private var satirBoyu: CGFloat { max((17 * olcek).rounded(), 13) }
    private var dugmeBoyu: CGFloat { max((58 * olcek).rounded(), 42) }

    /// Resim, iki satır başlık ve alttakilerden kalan yere sığar.
    private var resimCapi: CGFloat {
        let secim: CGFloat = oge.kolayVar ? 54 : 0
        let not: CGFloat = oge.yuzdeNotu == nil ? 0 : 18
        let kalan = 640 * olcek - 54 * olcek - baslikBoyu * 2.5 - satirBoyu * 2.7 - dugmeBoyu - secim - not - 32 * olcek
        return min(340 * olcek, max(kalan, 80)).rounded()
    }

    var body: some View {
        VStack(spacing: 0) {
            KitaplikOgeDugmesi(oge) { govde }
                .buttonStyle(SahneBasma())
            if oge.kolayVar {
                KitaplikSurumSecimi(oge: oge)
                    .frame(maxWidth: 320)
                    .padding(.bottom, 12)
            }
            Button(action: oge.ac) {
                HStack(spacing: 10) {
                    Text(verbatim: eylem)
                    CizgiSimge(.sag, max((19 * olcek).rounded(), 16))
                }
            }
            .buttonStyle(SahneDugmesi(tur: .koyu, yukseklik: dugmeBoyu, yatayPay: 34 * olcek,
                                      yazi: max((18 * olcek).rounded(), 14)))
            .keyboardShortcut(kisayol ? KeyboardShortcut(.return, modifiers: []) : nil)
        }
        .padding(.top, 22 * olcek)
        .padding(.horizontal, 40 * olcek)
        .padding(.bottom, 32 * olcek)
    }

    private var eylem: String {
        oge.kalinanSayfa > 1 ? "Devam et · Sayfa \(oge.kalinanSayfa)" : "Okumaya başla"
    }

    private var govde: some View {
        VStack(spacing: 0) {
            SahneKitapResmi(oge: oge, yollar: yollar, cap: resimCapi)
            Text(verbatim: oge.baslik)
                .sahneYazisi(baslikBoyu, 700, sikilik: -0.04)
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .environment(\.locale, ingilizceYerel)
                .padding(.top, 10 * olcek)
            bilgi
                .padding(.top, 10 * olcek)
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    private var bilgi: some View {
        VStack(spacing: 2) {
            bilgiMetni
                .sahneYazisi(satirBoyu, 400)
                .monospacedDigit()
                .lineLimit(2)
            if let not = oge.yuzdeNotu, oge.yuzde != nil {
                Text(verbatim: not)
                    .sahneYazisi(13, 400)
                    .lineLimit(1)
            }
        }
        .foregroundStyle(Tema.Renk.murekkep)
    }

    /// Tarihsiz (taslaktaki gibi tek satıra sığsın); tarih kartın sesli adında kalır.
    private var kaynak: String { kaynakSatiri(oge.metin, tarihli: false) }

    /// "Web bağlantısı · 1 sayfa · %90 anlıyorsun".
    private var bilgiMetni: Text {
        guard let y = oge.yuzde else { return Text(verbatim: kaynak) }
        let sayi = Text(verbatim: "%\(y)").font(Tema.yazi(.onest, satirBoyu, [.wght: 700]))
            .foregroundStyle(Tema.Renk.murekkep)
        // Yüzde ile fiil aynı satırda kalır.
        return Text("\(Text(verbatim: kaynak)) · \(sayi)\u{00A0}anlıyorsun")
    }
}

/// Yandaki kartın yerleşimi: resim, başlık, altta bilgi satırı.
private struct SahneYanYerlesimi<Resim: View, Bilgi: View>: View {
    let baslik: String
    let olcek: CGFloat
    let ingilizce: Bool
    let resim: Resim
    let bilgi: Bilgi

    init(baslik: String, olcek: CGFloat, ingilizce: Bool, @ViewBuilder resim: () -> Resim, @ViewBuilder bilgi: () -> Bilgi) {
        self.baslik = baslik
        self.olcek = olcek
        self.ingilizce = ingilizce
        self.resim = resim()
        self.bilgi = bilgi()
    }

    var body: some View {
        VStack(spacing: 0) {
            resim
            baslikYazisi
                .padding(.top, 14 * olcek)
            Spacer(minLength: 0)
            bilgi
                .sahneYazisi(max((15 * olcek).rounded(), 12), 400)
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
        }
        .padding(.top, 22 * olcek)
        .padding(.horizontal, 26 * olcek)
        .padding(.bottom, 24 * olcek)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var baslikYazisi: some View {
        let yazi = Text(verbatim: baslik)
            .sahneYazisi(((baslik.count > 40 ? 20 : 24) * olcek).rounded(), 700, sikilik: -0.03)
            .foregroundStyle(Tema.Renk.murekkep)
            .multilineTextAlignment(.center)
            .lineLimit(3)
        if ingilizce {
            yazi.environment(\.locale, ingilizceYerel)
        } else {
            yazi
        }
    }
}

/// Yandaki kart: tıklanınca ortaya gelir.
private struct SahneYanKitap: View {
    let oge: KitaplikBaglami.Oge
    let yollar: [String]?
    let olcek: CGFloat
    let ortala: () -> Void

    var body: some View {
        Button(action: ortala) {
            SahneYanYerlesimi(baslik: oge.baslik, olcek: olcek, ingilizce: true) {
                SahneKitapResmi(oge: oge, yollar: yollar, cap: 220 * olcek)
            } bilgi: {
                bilgi
            }
        }
        .buttonStyle(SahneBasma())
        .accessibilityLabel(Text(verbatim: oge.erisimEtiketi))
        .accessibilityHint(Text("Ortaya getirir"))
        .accessibilityAction(named: Text("Aç"), oge.ac)
        .accessibilityAction(named: Text("Sil"), oge.sil)
    }

    private var bilgi: Text {
        let sayfa = Text(verbatim: "\(oge.sayfaSayisi) sayfa")
        guard let y = oge.yuzde else { return sayfa }
        let sayi = Text(verbatim: "%\(y)").bold().foregroundStyle(Tema.Renk.murekkep)
        return Text("\(sayfa) · \(sayi)")
    }
}

// MARK: - Metin yokken

/// Metin yokken karuselin ilk kartı; ardından öneriler gelir.
struct SahneBosKarti: View {
    let kart: SahneKarti
    let olcek: CGFloat
    let ortala: () -> Void

    var body: some View {
        SahneIkiYuz(kart: kart, olcek: olcek) {
            SahneBosDaveti(olcek: olcek)
        } yan: {
            Button(action: ortala) {
                SahneYanYerlesimi(baslik: "Rafların seni bekliyor", olcek: olcek, ingilizce: false) {
                    CizgiSimge(.kitaplik, (88 * olcek).rounded())
                        .foregroundStyle(Tema.Renk.murekkep)
                        .frame(width: 220 * olcek, height: 220 * olcek)
                        .background(SahneRenk.sari, in: Circle())
                        .accessibilityHidden(true)
                } bilgi: {
                    EmptyView()
                }
            }
            .buttonStyle(SahneBasma())
            .accessibilityHint(Text("Ortaya getirir"))
        }
        .sahneKartCami(kart)
    }
}

private struct SahneBosDaveti: View {
    let olcek: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            CizgiSimge(.kitaplik, (96 * olcek).rounded())
                .foregroundStyle(Tema.Renk.murekkep)
                .frame(width: 240 * olcek, height: 240 * olcek)
                .background(SahneRenk.sari, in: Circle())
                .accessibilityHidden(true)
            Text("Rafların seni bekliyor")
                .sahneYazisi((34 * olcek).rounded(), 700, sikilik: -0.04)
                .foregroundStyle(Tema.Renk.murekkep)
                .padding(.top, 26 * olcek)
                .accessibilityAddTraits(.isHeader)
            Text("Okul mektubu, haber ya da ders kitabı sayfası: getirdiğin her metin burada bir kartla durur ve kaldığın yerden açılır.")
                .sahneYazisi(max((17 * olcek).rounded(), 13), 400)
                .foregroundStyle(Tema.Renk.ikincil)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12 * olcek)
            Text("Bir İngilizce metin kopyala, ⌘V ile yapıştır.")
                .sahneYazisi(max((15 * olcek).rounded(), 12), 600)
                .foregroundStyle(SahneRenk.vurgu)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 22 * olcek)
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 44 * olcek)
    }
}
#endif
