#if os(macOS)
import InkpotCore
import SwiftUI

/// Pul temasının Kitaplık'ı. Sözleşme: `TemaKabugu.swift` (5. bölüm). Üstte bölümün sekmeleri, biriken pulların sayısı ve
/// metin getirme düğmeleri; altta krem kartlar, her birinde metnin ilk üç pulu; en altta hazır kitaplığın önerileri.
/// Izgara çekirdekte: `PulKitaplikDuzeni`.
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
                        if k.bos, g.size.width > 0 {
                            PulBosRaf(k: k, duzen: PulKitaplikDuzeni(genislik: g.size.width, adet: 0))
                                .padding(.top, PulKitaplikDuzeni.izgaraPayi)
                                .padding(.bottom, 32)
                                .transition(.opacity)
                        }
                    } else if g.size.width > 0 {
                        izgara(genislik: g.size.width, guncel)
                    }
                    KitaplikHazirRafi(k: k, genislik: g.size.width - 48)
                        .padding(.horizontal, 24)
                        .padding(.top, 4)
                        .padding(.bottom, 32)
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
        .padding(.top, PulKitaplikDuzeni.izgaraPayi)
        .padding(.bottom, 32)
    }
}

// MARK: - Baş

/// Sekmeler, büyük sayı, altındaki cümle ve üç getirme düğmesi; "Bağlantı" altta alanı açar.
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
        VStack(alignment: .leading, spacing: 0) {
            KitaplikSekmeleri(k: k)
                .frame(height: PulKitaplikDuzeni.sekmeSatiri)
            if k.acilisNotu != nil {
                KitaplikAcilisSeridi(k: k)
                    .padding(.top, 12)
            }
            HStack(alignment: .center, spacing: 12) {
                basliklar
                    .frame(maxWidth: .infinity, alignment: .leading)
                dugmeler
            }
            .padding(.top, 8)
            .frame(minHeight: PulKitaplikDuzeni.basSatiri)
            if panelGorunur {
                panel
                    .padding(.top, 14)
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: -6)))
            }
        }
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
        func soluk(_ cizim: CizgiSimgesi) -> PulDugmeBicimi {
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
            KitaplikYapistirDugmesi(k: k)
                .buttonStyle(PulDugmeBicimi(zemin: Tema.Renk.zeminYazi, yazi: PulRenk.murekkep, cizim: .yapistir))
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

// MARK: - Hazır kitaplığın pulları

/// Hazır metnin kapağı Pul'da: dişli kâğıdın üstünde çiftin iki rengi, kesik dikiş. Kâğıt iki görünümde de açıktır,
/// yazısı hep koyu.
struct PulHazirKapagi: View {
    let id: String
    let k: [String]

    static var kagit: Color { PulRenk.pul }
    static var yazi: Color { PulRenk.murekkep }
    static var yuzde: Color { PulRenk.yuzde }
    static var kenar: Color { PulRenk.kenar }
    static var renkler: [Color] {
        [Tema.Renk.ikili(0xDCE8F4, 0xC8D3E1), Tema.Renk.ikili(0xE4DDF2, 0xD0C8DF), Tema.Renk.ikili(0xF6E3CF, 0xE2CFBB),
         Tema.Renk.ikili(0xDDEBDD, 0xC9D8CA), Tema.Renk.ikili(0xF3DCD6, 0xE0C8C2), Tema.Renk.ikili(0xF7EBC9, 0xE2D7B6)]
    }

    var body: some View {
        HazirKapak(id: id, k: k, renkler: Self.renkler, zemin: Self.kagit, yazi: Self.yazi, kose: 1)
            .padding(8)
            .background {
                PulDisleri(dis: 8).fill(Self.kagit)
                    .shadow(color: .black.opacity(0.26), radius: 0.8, y: 1.5)
            }
            .overlay {
                Rectangle()
                    .strokeBorder(PulRenk.dikis, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .padding(5.5)
                    .allowsHitTesting(false)
            }
    }
}

/// Bağlantının harfi Pul'da: sitesinin küçük pulu.
struct PulHarfPulu: View {
    let harf: String
    let renk: Int

    var body: some View {
        Text(verbatim: harf)
            .font(Tema.Yazi.baslik(20))
            .foregroundStyle(PulRenk.murekkep)
            .frame(width: 34, height: 34)
            .background(PulHazirKapagi.renkler[renk])
            .frame(width: 44, height: 44)
            .background(PulDisleri(dis: 5.5).fill(PulRenk.pul))
    }
}

/// Kenarları yarım daire delikli dikdörtgen. Dişler tam sığsın diye eni ve boyu `dis`in katına iner, ortalanır.
private struct PulDisleri: Shape {
    let dis: CGFloat

    func path(in r: CGRect) -> Path {
        let yatay = Int((r.width / dis).rounded(.down)), dikey = Int((r.height / dis).rounded(.down))
        guard yatay > 0, dikey > 0 else { return Path() }
        let en = CGFloat(yatay) * dis, boy = CGFloat(dikey) * dis
        let k = CGRect(x: r.midX - en / 2, y: r.midY - boy / 2, width: en, height: boy)
        let yaricap = dis * 0.31
        func orta(_ i: Int) -> CGFloat { (CGFloat(i) + 0.5) * dis }
        var p = Path()
        p.move(to: CGPoint(x: k.minX, y: k.minY))
        func delik(_ x: CGFloat, _ y: CGFloat, _ bas: Double) {
            p.addArc(center: CGPoint(x: x, y: y), radius: yaricap, startAngle: .degrees(bas),
                     endAngle: .degrees(bas - 180), clockwise: true)
        }
        for i in 0..<yatay { delik(k.minX + orta(i), k.minY, 180) }
        p.addLine(to: CGPoint(x: k.maxX, y: k.minY))
        for i in 0..<dikey { delik(k.maxX, k.minY + orta(i), 270) }
        p.addLine(to: CGPoint(x: k.maxX, y: k.maxY))
        for i in 0..<yatay { delik(k.maxX - orta(i), k.maxY, 0) }
        p.addLine(to: CGPoint(x: k.minX, y: k.maxY))
        for i in 0..<dikey { delik(k.minX, k.maxY - orta(i), 90) }
        p.closeSubpath()
        return p
    }
}

// MARK: - Boş raf

/// Metin yokken ilk sıranın yeri: soluk kartlar ve boş pul yuvaları; davet ortadaki kartta.
private struct PulBosRaf: View {
    let k: KitaplikBaglami
    let duzen: PulKitaplikDuzeni

    var body: some View {
        let kalip = PulKalibi(olcu: duzen.pul)
        let sekil = RoundedRectangle(cornerRadius: 12, style: .continuous)
        HStack(spacing: duzen.aralikX) {
            ForEach(0..<duzen.sutun, id: \.self) { i in
                let davetli = i == duzen.sutun / 2
                ZStack {
                    sekil.fill(Tema.Renk.zeminYazi.opacity(0.05))
                    sekil.strokeBorder(Tema.Renk.zeminYazi.opacity(0.16), lineWidth: 1)
                    if davetli {
                        KitaplikBosDurumu(k: k)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 20)
                    } else {
                        PulBosYerler(kalip: kalip, yerler: duzen.pulCerceveleri(adet: 3).map(\.origin),
                                     renk: Tema.Renk.zeminYazi)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .accessibilityHidden(true)
                    }
                }
                .frame(width: duzen.kart.width)
                .frame(minHeight: duzen.kart.height, maxHeight: .infinity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, duzen.cerceve(0).minX)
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
