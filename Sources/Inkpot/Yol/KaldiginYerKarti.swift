#if os(macOS)
import InkpotCore
import SwiftUI

/// Kartın dar ve alçak pencerede küçülen ölçüleri.
struct KaldiginYerOlcusu: Equatable {
    let dar: Bool
    let alcak: Bool

    func baslik(_ uzun: Bool) -> CGFloat { dar ? (uzun ? 19 : 23) : (uzun ? 24 : 30) }
    var pay: EdgeInsets {
        dar ? EdgeInsets(top: 14, leading: 16, bottom: 16, trailing: 16) : EdgeInsets(top: 18, leading: 20, bottom: 20, trailing: 20)
    }
}

/// Sahnenin önündeki kart: kaldığın metin ve tek büyük eylem. Yolun başında "Başla", metin yarım kaldıysa sayfası yazılı, bütün
/// lambalar yandıysa Hazır kitaplık'a geçiş.
struct KaldiginYerKarti: View {
    let harita: YolHaritasi
    let hal: YolHali
    let olcu: KaldiginYerOlcusu
    /// Metin açılmışsa kaldığı sayfa (1'den), açılmadıysa 0.
    let sayfa: Int
    let aciliyor: Bool
    /// Açılamadıysa nedeni.
    let not: String?
    let ac: (String) -> Void
    let goster: () -> Void
    let hazirKitapliga: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let kalan = hal.kalan { kaldigin(kalan) } else { yolunSonu }
        }
        .modifier(KaldiginYerPanosu(olcu: olcu))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(hal.kalan == nil ? "Yolun sonu" : "Kaldığın yer")
    }

    // MARK: Kaldığın metin

    @ViewBuilder
    private func kaldigin(_ sira: Int) -> some View {
        let r = harita.liste[sira], durak = harita.duzen.duraklar[harita.durak(sira)], basta = !hal.okunan.contains(true)
        Button(action: goster) {
            HStack(spacing: 8) {
                YolLambasi(yanik: false, bekleyen: true, boy: 22)
                Text(basta ? "Yolun başı" : "Kaldığın yer")
                    .font(Tema.Yazi.arayuz(13, .semibold))
                    .foregroundStyle(IkizGecesi.sicak)
                Text(verbatim: olcu.dar ? durak.lvl : "\(durak.lvl) · \(durak.ad)")
                    .font(Tema.Yazi.arayuz(13, .medium))
                    .foregroundStyle(IkizGecesi.ikincil)
            }
            .lineLimit(1)
            .padding(EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 8))
        }
        .buttonStyle(YolSessizBicimi(kose: 12, uzerindeki: 0.07))
        .help("Yolda göster")
        .padding(EdgeInsets(top: -4, leading: -6, bottom: 8, trailing: -6))
        Text(verbatim: r.t)
            .font(Tema.Yazi.baslik(olcu.baslik(r.t.count > 44)))
            .foregroundStyle(.white)
            .environment(\.locale, ingilizceYerel)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        Text(verbatim: r.tt)
            .font(Tema.Yazi.arayuz(olcu.dar ? 14 : 15))
            .foregroundStyle(IkizGecesi.yazi)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 5)
        if !olcu.alcak { cumle(r.s) }
        bilgi(r)
        Button { ac(r.id) } label: {
            dugme(sayfa > 1 ? "Devam et, \(sayfa). sayfa" : basta && sayfa == 0 ? "Başla" : "Devam et", bekliyor: aciliyor)
        }
        .buttonStyle(YolAmberBicimi(kose: 27))
        .disabled(aciliyor)
        .accessibilityHint(Text(verbatim: r.t))
        .modifier(AmberIsigi())
        .padding(.top, olcu.dar ? 12 : 16)
        if let not {
            Text(verbatim: not)
                .font(Tema.Yazi.arayuz(13))
                .foregroundStyle(Tema.Renk.sabit(0xFFC79A))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
                .transition(.opacity)
        }
    }

    /// "54 sözcük · %93’ünü anlıyorsun" ve örnek çiftler; yan yana sığmazsa alt alta.
    private func bilgi(_ r: YolSatiri) -> some View {
        let sayi = HStack(spacing: 12) {
            Text(verbatim: "\(r.w) sözcük")
                .monospacedDigit()
                .foregroundStyle(IkizGecesi.ikincil)
            if let y = hal.yuzdeler?[r.id] {
                Text(verbatim: YolMetni.anliyorsun(y))
                    .font(Tema.Yazi.arayuz(13, .semibold))
                    .foregroundStyle(IkizGecesi.baglanti)
            }
        }
        .font(Tema.Yazi.arayuz(13))
        .lineLimit(1)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                sayi
                CiftOrnekleri(r.k, boyut: 13)
                    .fixedSize()
            }
            VStack(alignment: .leading, spacing: 3) {
                sayi
                CiftOrnekleri(r.k, boyut: 13)
            }
        }
        .padding(.top, 10)
    }

    private func cumle(_ s: String) -> some View {
        Text(verbatim: s)
            .font(Tema.Yazi.arayuz(olcu.dar ? 13 : 14))
            .foregroundStyle(IkizGecesi.ikincil)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, olcu.dar ? 7 : 9)
    }

    private func dugme(_ ad: String, bekliyor: Bool = false) -> some View {
        HStack(spacing: 14) {
            Text(verbatim: ad)
                .font(Tema.Yazi.arayuz(olcu.dar ? 15.5 : 17, .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            if bekliyor {
                ProgressView()
                    .controlSize(.small)
                    .environment(\.colorScheme, .light)
            } else {
                CizgiSimge(.sag, 20, kalinlik: 2.2)
            }
        }
        .padding(.leading, 22)
        .padding(.trailing, 20)
        .frame(height: olcu.dar ? 48 : 54)
    }

    // MARK: Yolun sonu

    @ViewBuilder
    private var yolunSonu: some View {
        HStack(spacing: 8) {
            YolLambasi(yanik: true, boy: 22)
            Text("Yolun sonu")
                .font(Tema.Yazi.arayuz(13, .semibold))
                .foregroundStyle(IkizGecesi.sicak)
        }
        .padding(.bottom, 8)
        Text("Bütün lambalar yanıyor")
            .font(Tema.Yazi.baslik(olcu.baslik(false)))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        cumle("Fenere vardın. Buradaki her metne istediğin zaman dönebilirsin; Hazır kitaplık’ta da okunacak çok şey var.")
        Button(action: hazirKitapliga) { dugme("Hazır kitaplık") }
            .buttonStyle(YolAmberBicimi(kose: 27))
            .modifier(AmberIsigi())
            .padding(.top, olcu.dar ? 12 : 16)
    }
}

/// Yolun metinleri gelmeden ya da okunamadıysa: sahne durur, not sakindir.
struct YolBekleyisKarti: View {
    let okunamadi: Bool
    let olcu: KaldiginYerOlcusu
    let yenile: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if okunamadi {
                Text("Yolun metinleri okunamadı")
                    .font(Tema.Yazi.baslik(olcu.baslik(true)))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text("Uygulamanın dosyaları eksik olabilir. Yeniden dene; olmazsa Inkpot'u bir kez kapatıp aç.")
                    .font(Tema.Yazi.arayuz(olcu.dar ? 13 : 14))
                    .foregroundStyle(IkizGecesi.ikincil)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 9)
                Button(action: yenile) {
                    Text("Yeniden dene")
                        .font(Tema.Yazi.arayuz(olcu.dar ? 15.5 : 17, .bold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 22)
                        .frame(height: olcu.dar ? 48 : 54)
                }
                .buttonStyle(YolAmberBicimi(kose: 27))
                .modifier(AmberIsigi())
                .padding(.top, olcu.dar ? 12 : 16)
            } else {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Lambalar diziliyor…")
                        .font(Tema.Yazi.arayuz(13, .semibold))
                        .foregroundStyle(IkizGecesi.sicak)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .modifier(KaldiginYerPanosu(olcu: olcu))
        .accessibilityElement(children: .contain)
    }
}

private struct KaldiginYerPanosu: ViewModifier {
    let olcu: KaldiginYerOlcusu

    func body(content: Content) -> some View {
        content
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(olcu.pay)
            .modifier(YolPanosu(zemin: Tema.Renk.sabit(0x151636), opaklik: 0.94, kenar: Tema.Renk.sabit(0xFFE7AE, 0.26)))
    }
}

/// Ana düğmenin çevresine düşen lamba ışığı.
private struct AmberIsigi: ViewModifier {
    func body(content: Content) -> some View { content.shadow(color: Tema.Renk.sabit(0xFFCB6E, 0.32), radius: 17) }
}
#endif
