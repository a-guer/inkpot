#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının kabuğu. Sözleşme: `TemaKabugu.swift` (2. bölüm). Kenar çubuğu yoktur: üstte tek satır (Inkpot adı, sakin
/// durum yazısı, beş bölüm), altında albüm yeşili zemin. Gecede zemin konağın sahnesidir, satır onun üstünde yüzer.
struct PulDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    /// Kasaba'nın çipleri kendi 22 pt payını ekler: sayfanın üst kenarıyla (76) hizalı durur.
    static func gecePayi(_ pencere: CGSize) -> GecePayi { GecePayi(solu: 0, ust: 56, alt: 0) }

    /// Üst satırın bölüme bıraktığı yer. Hikâye kendi 26 pt payını ekler.
    private var ustPay: CGFloat {
        switch d.bolum {
        case .yol, .kasaba, .yuruyus: 0
        case .hikaye: 60
        case .oku, .kitaplik: PulUstSatir.sayfaUstu
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            // Gündüz bölüm satırın üstündedir (kipsel kartın örtüsü bütün pencereyi kaplar); gecede bölüm tam pencere
            // olduğundan satır üstte kalmalıdır.
            PulUstSatir(d: d)
                .kabukKapali(d, bulanik: true)
                .zIndex(d.gece ? 2 : 0)
            icerik
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, ustPay)
                .zIndex(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if !d.gece {
                Tema.Renk.zemin
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }
        }
    }
}

// MARK: - Üst satır

/// Taslaktaki üst satır: 16 pt yukarıdan, 44 pt yüksek; solda trafik ışıklarına yer.
private struct PulUstSatir: View {
    let d: DuzenBaglami

    /// Sayfanın ve Kitaplık'ın başladığı yer (taslakta 76).
    static let sayfaUstu: CGFloat = 76

    var body: some View {
        HStack(spacing: 24) {
            Text(verbatim: "Inkpot")
                .font(PulYazi.baslik(24))
                .tracking(-0.72)
                .foregroundStyle(Tema.Renk.zeminYazi)
                .lineLimit(1)
                .fixedSize()
                .accessibilityHidden(true)
            PulDurumYazisi(d: d)
                .frame(maxWidth: .infinity, alignment: .trailing)
            PulGezinme(d: d)
        }
        .frame(height: 44)
        .padding(.top, 16)
        .padding(.leading, 100)
        .padding(.trailing, 24)
    }
}

/// Beş bölüm. Gecede sahnenin üstünde okunsun diye arkasında koyu bir kapsül durur.
private struct PulGezinme: View {
    let d: DuzenBaglami
    @Environment(\.accessibilityReduceTransparency) private var saydamligiAzalt

    var body: some View {
        HStack(spacing: 4) {
            ForEach(d.satirlar) { satir in
                BolumDugmesi(satir) { PulBolumEtiketi(satir: satir) }
                    .buttonStyle(PulBolumBicimi(secili: satir.secili))
            }
        }
        .background {
            if d.gece {
                Capsule().fill(Tema.Renk.zemin.opacity(saydamligiAzalt ? 1 : 0.62))
            }
        }
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Bölümler"))
    }
}

private struct PulBolumEtiketi: View {
    let satir: DuzenBaglami.Satir

    var body: some View {
        HStack(spacing: 9) {
            CizgiSimge(CizgiSimgesi(satir.id))
            Text(satir.ad)
                .font(PulYazi.baslik(15, 560))
                .lineLimit(1)
            if let rozet = satir.rozet {
                AmberRozet(sayi: rozet)
            } else if satir.nokta {
                AmberNokta()
                    .frame(width: 10)
            }
        }
    }
}

/// Seçili bölüm krem kapsül; öbürleri doğrudan zeminde.
private struct PulBolumBicimi: ButtonStyle {
    let secili: Bool

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed, secili: secili)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let basili: Bool
        let secili: Bool
        @State private var uzerinde = false

        private var zemin: Color {
            if secili { return Tema.Renk.zeminYazi }
            return Tema.Renk.zeminYazi.opacity(basili ? 0.20 : (uzerinde ? 0.12 : 0))
        }

        var body: some View {
            etiket
                .foregroundStyle(secili ? Tema.Renk.zemin : Tema.Renk.zeminYazi)
                .padding(.horizontal, 17)
                .frame(height: 44)
                .background(Capsule().fill(zemin))
                .contentShape(Capsule())
                .opacity(secili && basili ? 0.85 : 1)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
                .animation(Tema.Hareket.solma, value: secili)
        }
    }
}

// MARK: - Durum yazısı

/// Ortak kabuğun kutuları (`KenarNotlari`) üst satıra sığmaz: yerlerinde tek satırlık sakin bir yazı durur, tıklanınca
/// kutular küçük pencerede açılır. Söylenecek bir şey yoksa boş. Dar pencerede beş bölümün yanına yalnız simgesi sığar.
private struct PulDurumYazisi: View {
    let d: DuzenBaglami
    @State private var acik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    private var dar: Bool { d.pencere.width < 1000 }

    private struct Ozet: Equatable {
        let metin: String
        let simge: String
        var uyari = false
    }

    /// Not varsa not; yoksa kasabada kasabanın toplamı, öbür bölümlerde bu oturumun kelimeleri.
    private var ozet: Ozet? {
        let durum = d.durum
        if KenarNotu.gorunur(d) {
            if durum.ornekModu {
                return Ozet(metin: durum.ornekKurulamadi ? "Örnek açılamadı" : "Örnek kitaplık",
                            simge: durum.ornekKurulamadi ? "exclamationmark.circle" : "sparkles")
            }
            return Ozet(metin: "Bağlantı gerekli", simge: "exclamationmark.circle", uyari: true)
        }
        if d.kasabada {
            return Ozet(metin: "\(binlik(kasabaToplami(kasaba: durum.kasaba, sehir: durum.kasabaSehir))) kelime",
                        simge: "building.2")
        }
        let yeni = durum.oturumKelimeleri.count
        return yeni > 0 ? Ozet(metin: "\(yeni) yeni ev", simge: "house") : nil
    }

    var body: some View {
        ZStack {
            if let ozet {
                Button { acik.toggle() } label: {
                    if dar {
                        Image(systemName: ozet.simge)
                            .frame(minWidth: 20)
                    } else {
                        Label(ozet.metin, systemImage: ozet.simge)
                            .monospacedDigit()
                    }
                }
                .buttonStyle(PulDurumBicimi(uyari: ozet.uyari))
                .help(Text(verbatim: ozet.metin))
                .accessibilityLabel(Text(verbatim: ozet.metin))
                .popover(isPresented: $acik, arrowEdge: .bottom) { kutular }
                .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: ozet)
    }

    private var kutular: some View {
        KenarNotlari(d: d)
            .frame(width: 236)
            .padding(14)
            // Pencerenin oku da aynı renkte kalsın diye zemin dışarı taşar.
            .background(Tema.Renk.sayfa.padding(-60))
    }
}

private struct PulDurumBicimi: ButtonStyle {
    let uyari: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(PulYazi.baslik(13, 460))
            .foregroundStyle(uyari ? Tema.Renk.zeminVurgu : Tema.Renk.zeminIkincil)
            .lineLimit(1)
            .frame(height: 32)
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
#endif
