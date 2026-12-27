#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Üstte biriken pulların sayısı ve metin getirme
/// düğmeleri; altta krem kartlar, her birinde metnin ilk üç pulu. Izgara çekirdekte: `PulKitaplikDuzeni`.
struct PulKitaplik: View {
    let k: KitaplikBaglami
    @State private var defter = PulDefteri()
    /// "Bağlantı" düğmesi alanı açtı.
    @State private var baglantiAcik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(k: KitaplikBaglami) { self.k = k }

    var body: some View {
        let guncel = defter.guncel(k.durum)
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    PulKitaplikBasi(k: k, birikmis: guncel.birikmis, toplam: guncel.pullar.count,
                                    dar: g.size.width < 1080, baglantiAcik: $baglantiAcik)
                        .padding(.horizontal, 24)
                    if k.ogeler.isEmpty {
                        KitaplikBosDurumu(k: k)
                            .padding(.top, 30)
                            .padding(.bottom, 24)
                        if k.bos, g.size.width > 0 {
                            PulBosRaf(duzen: PulKitaplikDuzeni(genislik: g.size.width, adet: 0))
                                .padding(.top, 20)
                                .padding(.bottom, 32)
                                .transition(.opacity)
                        }
                    } else if g.size.width > 0 {
                        izgara(genislik: g.size.width, guncel)
                    }
                }
                .frame(width: g.size.width, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .overlay {
            if k.birakmaHedefi { PulBirakmaDaveti().transition(.opacity) }
        }
        .animation(Tema.Hareket.solma, value: k.birakmaHedefi)
    }

    private func izgara(genislik: CGFloat, _ guncel: PulDefteri) -> some View {
        let duzen = PulKitaplikDuzeni(genislik: genislik, adet: k.ogeler.count)
        let kalip = PulKalibi(olcu: duzen.pul)
        let sutun = GridItem(.fixed(duzen.kart.width), spacing: duzen.aralikX, alignment: .topLeading)
        return LazyVGrid(columns: Array(repeating: sutun, count: duzen.sutun), alignment: .leading,
                         spacing: duzen.aralikY) {
            ForEach(k.ogeler) { oge in
                PulMetinKarti(oge: oge, duzen: duzen, kalip: kalip, resimden: guncel.resimden)
                    .transition(.opacity.combined(with: .scale(scale: hareketiAzalt ? 1 : 0.97)))
            }
        }
        .padding(.leading, duzen.cerceve(0).minX)
        .padding(.top, 28)
        .padding(.bottom, 32)
    }
}

// MARK: - Baş

/// Büyük sayı, altındaki cümle ve üç getirme düğmesi; "Bağlantı" altta alanı açar.
private struct PulKitaplikBasi: View {
    let k: KitaplikBaglami
    let birikmis: Int
    let toplam: Int
    let dar: Bool
    @Binding var baglantiAcik: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Alan: düğmeyle açıldı ya da içinde iş var (yazılan adres, inen sayfa).
    private var alanGorunur: Bool { baglantiAcik || k.indiriliyor || !k.baglanti.wrappedValue.isEmpty }
    private var panelGorunur: Bool { alanGorunur || k.kitapAciliyor || k.not != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            KitaplikAcilisSeridi(k: k)
            HStack(alignment: .center, spacing: 12) {
                basliklar
                    .frame(maxWidth: .infinity, alignment: .leading)
                dugmeler
            }
            .frame(minHeight: 104)
            if panelGorunur {
                panel
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: -6)))
            }
        }
        .padding(.top, 20)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: panelGorunur)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: alanGorunur)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: k.not)
    }

    private var basliklar: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: pulBasligi(birikmis: birikmis, toplam: toplam))
                .font(PulYazi.baslik(dar ? 44 : 54))
                .tracking(dar ? -1.98 : -2.43)
                .foregroundStyle(Tema.Renk.zeminYazi)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .contentTransition(.numericText(value: Double(birikmis)))
                .accessibilityLabel(Text(verbatim: "Kitaplık, \(pulBasligi(birikmis: birikmis, toplam: toplam))"))
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: pulAltBasligi(birikmis: birikmis, toplam: toplam))
                .font(PulYazi.baslik(dar ? 16 : 18, 450))
                .foregroundStyle(Tema.Renk.zeminYazi)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 5)
    }

    private var dugmeler: some View {
        func soluk(_ cizim: PulSimgesi.Cizim) -> PulDugmeBicimi {
            PulDugmeBicimi(zemin: Tema.Renk.zeminYazi.opacity(0.16), yazi: Tema.Renk.zeminYazi, agirlik: 560,
                           cizim: cizim)
        }
        return HStack(spacing: 12) {
            KitaplikDosyaDugmesi(k: k, etiket: "Dosya")
                .buttonStyle(soluk(.dosya))
            Button(action: baglantiDugmesi) {
                Label("Bağlantı", systemImage: "link")
            }
            .buttonStyle(soluk(.baglanti))
            .help("Bir web sayfasının adresini ver")
            .accessibilityValue(Text(alanGorunur ? "açık" : "kapalı"))
            KitaplikYapistirDugmesi(k: k, etiket: "Yapıştır ⌘V", tusGorunur: false)
                .buttonStyle(PulDugmeBicimi(zemin: Tema.Renk.zeminYazi, yazi: PulRenk.murekkep, cizim: .yapistir))
                .accessibilityLabel(Text("Yapıştır"))
        }
        .fixedSize()
    }

    /// Açık alanı kapatırken yazılmış adres de silinir (yoksa alan açık kalırdı); inen sayfa kesilmez.
    private func baglantiDugmesi() {
        guard !k.indiriliyor else { return }
        if alanGorunur {
            baglantiAcik = false
            k.baglanti.wrappedValue = ""
        } else {
            baglantiAcik = true
        }
    }

    /// Bağlantı alanı, sürenin durumu ve notlar: krem kâğıt.
    private var panel: some View {
        VStack(alignment: .leading, spacing: 10) {
            if alanGorunur {
                HStack(alignment: .top, spacing: 10) {
                    KitaplikBaglantiAlani(k: k, genislik: nil)
                    Button("Getir", action: k.baglantiGonder)
                        .buttonStyle(PulDugmeBicimi(zemin: Tema.Renk.dugme, yazi: Tema.Renk.dugmeYazi, yatayPay: 20))
                        .disabled(k.baglantiKapali || k.indiriliyor || k.baglanti.wrappedValue.isEmpty)
                        .help("Sayfayı indirip Kitaplık'a ekle (↩)")
                }
            }
            KitaplikDurumSatiri(k: k, davet: nil)
            KitaplikNotSatiri(k: k)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(PulRenk.metinKarti, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Boş raf

/// Metin yokken notun altında ilk sıranın yeri: soluk kartlar ve boş pul yuvaları.
private struct PulBosRaf: View {
    let duzen: PulKitaplikDuzeni

    var body: some View {
        let kalip = PulKalibi(olcu: duzen.pul)
        let sekil = RoundedRectangle(cornerRadius: 12, style: .continuous)
        HStack(spacing: duzen.aralikX) {
            ForEach(0..<duzen.sutun, id: \.self) { _ in
                ZStack(alignment: .topLeading) {
                    sekil.fill(Tema.Renk.zeminYazi.opacity(0.05))
                    sekil.strokeBorder(Tema.Renk.zeminYazi.opacity(0.16), lineWidth: 1)
                    PulBosYerler(kalip: kalip, yerler: duzen.pulCerceveleri(adet: 3).map(\.origin),
                                 renk: Tema.Renk.zeminYazi)
                }
                .frame(width: duzen.kart.width, height: duzen.kart.height)
            }
        }
        .padding(.leading, duzen.cerceve(0).minX)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Bırakma

/// Dosya ya da bağlantı sürüklenirken: albümün üstünde kesik çerçeve ve davet.
private struct PulBirakmaDaveti: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Tema.Renk.zemin.opacity(0.55))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Tema.Renk.zeminYazi.opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            }
            .overlay {
                Label("Bırak, Kitaplık'a ekleyeyim", systemImage: "square.and.arrow.down")
                    .font(Tema.Yazi.arayuz(18, .semibold))
                    .foregroundStyle(Tema.Renk.zemin)
                    .padding(.horizontal, 24)
                    .frame(height: 52)
                    .background(Tema.Renk.zeminYazi, in: Capsule())
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
            .allowsHitTesting(false)
    }
}
#endif
