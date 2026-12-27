#if os(macOS)
import InkpotCore
import SwiftUI

/// Karuselin bir kartı. Ortadaki (492×640) ve yandaki (320×450) yerleşim üst üste durur, yakınlıkla birbirine solar:
/// geçişte yazı yeniden dizilmez.
struct SahneKitapKarti: View {
    let oge: KitaplikBaglami.Oge
    let kart: SahneKarti
    let olcek: CGFloat
    /// ↩ bu kartı açar.
    let kisayol: Bool
    let ortala: () -> Void

    /// Tam ortadayken açılır; yandaki kart önce ortaya gelir.
    private var ortada: Bool { kart.yakinlik > 0.5 }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: kart.kose, style: .circular)
        KitaplikResimleri(oge, enFazla: 1) { yollar in
            ZStack {
                SahneOrtaKitap(oge: oge, yollar: yollar, olcek: olcek, kisayol: kisayol)
                    .frame(width: 492 * olcek, height: 640 * olcek)
                    .opacity(Double(kart.yakinlik))
                    .allowsHitTesting(ortada)
                    .accessibilityHidden(!ortada)
                SahneYanKitap(oge: oge, yollar: yollar, olcek: olcek, ortala: ortala)
                    .frame(width: 320 * olcek, height: 450 * olcek)
                    .opacity(Double(1 - kart.yakinlik))
                    .allowsHitTesting(!ortada)
                    .accessibilityHidden(ortada)
            }
            .frame(width: kart.cerceve.width, height: kart.cerceve.height)
        }
        .clipShape(sekil)
        .sahneCam(sekil, ortada ? .orta : .cam)
        .kitaplikMenusu(oge)
        .accessibilityElement(children: .contain)
    }
}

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

    private var baslikBoyu: CGFloat {
        let n = oge.baslik.count
        return ((n > 60 ? 26 : (n > 44 ? 30 : 36)) * olcek).rounded()
    }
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
                    SahneSimge(.sag, max((19 * olcek).rounded(), 16))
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

/// Yandaki kart: tıklanınca ortaya gelir.
private struct SahneYanKitap: View {
    let oge: KitaplikBaglami.Oge
    let yollar: [String]?
    let olcek: CGFloat
    let ortala: () -> Void

    var body: some View {
        Button(action: ortala) {
            VStack(spacing: 0) {
                SahneKitapResmi(oge: oge, yollar: yollar, cap: 220 * olcek)
                Text(verbatim: oge.baslik)
                    .sahneYazisi(((oge.baslik.count > 40 ? 20 : 24) * olcek).rounded(), 700, sikilik: -0.03)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .environment(\.locale, ingilizceYerel)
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

/// Metin yokken ortadaki kart.
struct SahneBosKarti: View {
    let olcek: CGFloat
    let boyut: CGSize

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            SahneSimge(.kitaplik, (96 * olcek).rounded())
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
        .frame(width: boyut.width, height: boyut.height)
        .sahneCam(RoundedRectangle(cornerRadius: 60 * olcek, style: .circular), .orta)
        .accessibilityElement(children: .contain)
    }
}
#endif
