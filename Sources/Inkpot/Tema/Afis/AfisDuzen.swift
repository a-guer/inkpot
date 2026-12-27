#if os(macOS)
import InkpotCore
import SwiftUI

/// Afiş temasının kabuğu: solda 92 pt siyah ray, yanında bölüm; aralarında boşluk yok. Gecede ray sahnenin üstünde durur.
/// Sözleşme: `TemaKabugu.swift` (2. bölüm).
struct AfisDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    static func gecePayi(_ pencere: CGSize) -> GecePayi { GecePayi(solu: AfisOlcu.ray) }

    var body: some View {
        HStack(spacing: 0) {
            GeometryReader { g in
                AfisRayi(d: d, y: afisRayYerlesimi(yukseklik: g.size.height, ogeSayisi: d.satirlar.count))
            }
            .frame(width: AfisOlcu.ray)
            .kabukKapali(d)
            // Kipsel kartın örtüsü içerikten taşıp rayı da kaplar: içerik üstte.
            icerik
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .zIndex(1)
        }
        .background {
            if !d.gece {
                Tema.Renk.zemin
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - Ray

private struct AfisRayi: View {
    let d: DuzenBaglami
    let y: AfisRayYerlesimi
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Not düğmesinin yeri: adın hemen üstü; ad yoksa pencerenin altı.
    private func notUstu(_ yukseklik: CGFloat) -> CGFloat {
        (y.ad.map { $0.minY } ?? (yukseklik - 12)) - 14 - AfisRayNotu.boy
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .topLeading) {
                AfisRengi.siyah
                    .accessibilityHidden(true)
                ForEach(Array(d.satirlar.enumerated()), id: \.element.id) { i, satir in
                    if y.ogeler.indices.contains(i) {
                        AfisRayOgesi(satir: satir, yukseklik: y.ogeler[i].height)
                            .afisYeri(y.ogeler[i])
                    }
                }
                if AfisRayNotu.gorunur(d), notUstu(g.size.height) >= (y.ogeler.last?.maxY ?? 0) {
                    AfisRayNotu(d: d)
                        .offset(x: 10, y: notUstu(g.size.height))
                        .transition(.opacity)
                }
                if let ad = y.ad { marka.afisYeri(ad, .center) }
            }
        }
        .overlay(alignment: .trailing) {
            // Koyu görünümde ray ile zemin aynı siyahtır.
            if renkDuzeni == .dark {
                Rectangle().fill(AfisRengi.beyaz.opacity(0.10)).frame(width: 1).accessibilityHidden(true)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.kasaba).rozet)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.hikaye).nokta)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bölümler")
    }

    /// Aşağıdan yukarı okunan ad.
    private var marka: some View {
        Text(verbatim: "Inkpot")
            .font(AfisYazi.dev(26))
            .tracking(AfisYazi.devAralik * 26)
            .foregroundStyle(AfisRengi.beyaz)
            .fixedSize()
            .rotationEffect(.degrees(-90))
            .accessibilityHidden(true)
    }
}

/// Bölüm düğmesi: üstte simge, altında adı; seçili olan beyaz kutu.
private struct AfisRayOgesi: View {
    let satir: DuzenBaglami.Satir
    let yukseklik: CGFloat

    private var simge: AfisSimgesi.Ad {
        switch satir.id {
        case .oku: .oku
        case .kasaba: .kasaba
        case .hikaye: .hikaye
        case .kitaplik: .kitaplik
        }
    }

    var body: some View {
        BolumDugmesi(satir) {
            VStack(spacing: 6) {
                AfisSimgesi(ad: simge, boyut: 22)
                Text(satir.ad)
                    .font(AfisYazi.metin(12))
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .buttonStyle(AfisRayBicimi(secili: satir.secili, yukseklik: yukseklik))
        .overlay(alignment: .topTrailing) { isaret }
        .help(satir.erisim)
    }

    @ViewBuilder
    private var isaret: some View {
        if let rozet = satir.rozet {
            AmberRozet(sayi: rozet)
                // Simgenin çatısına değmesin.
                .padding(.top, 5)
                .padding(.trailing, 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else if satir.nokta {
            AmberNokta()
                .padding(.top, 11)
                .padding(.trailing, 6)
                .allowsHitTesting(false)
        }
    }
}

private struct AfisRayBicimi: ButtonStyle {
    var secili = false
    let yukseklik: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, basili: configuration.isPressed, secili: secili, yukseklik: yukseklik)
    }

    private struct Govde<Etiket: View>: View {
        let etiket: Etiket
        let basili: Bool
        let secili: Bool
        let yukseklik: CGFloat
        @State private var uzerinde = false

        private var zemin: Color {
            if secili { return AfisRengi.beyaz }
            return AfisRengi.beyaz.opacity(basili ? 0.22 : (uzerinde ? 0.12 : 0))
        }

        var body: some View {
            etiket
                .foregroundStyle(secili ? AfisRengi.siyah : AfisRengi.beyaz)
                .frame(width: 72, height: yukseklik)
                .background(zemin)
                .contentShape(Rectangle())
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.dokunus, value: basili)
                .animation(Tema.Hareket.solma, value: secili)
        }
    }
}

// MARK: - Notlar

/// Kabuğun kutuları (`KenarNotlari`) raya sığmaz: burada tek satırlık özetleri durur (sayı ya da simge), tıklayınca
/// kutular rayın yanında açılır.
private struct AfisRayNotu: View {
    let d: DuzenBaglami
    @State private var acik = false

    static let boy: CGFloat = 56

    static func gorunur(_ d: DuzenBaglami) -> Bool {
        d.gece || !d.durum.oturumKelimeleri.isEmpty || KenarNotu.gorunur(d)
    }

    private var baglantiYok: Bool { KenarNotu.gorunur(d) && !d.durum.ornekModu }
    private var toplam: Int { kasabaToplami(kasaba: d.durum.kasaba, sehir: d.durum.kasabaSehir) }

    var body: some View {
        Button { acik.toggle() } label: {
            VStack(spacing: 3) {
                ust.frame(height: 22)
                Text(alt)
                    .font(AfisYazi.metin(11, 600))
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .buttonStyle(AfisRayBicimi(yukseklik: Self.boy))
        .help(erisim)
        .accessibilityLabel(Text(erisim))
        .popover(isPresented: $acik, arrowEdge: .trailing) {
            KenarNotlari(d: d)
                .frame(width: 224)
                .padding(14)
        }
    }

    @ViewBuilder
    private var ust: some View {
        if baglantiYok {
            Image(systemName: "paintbrush.pointed")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AfisRengi.sari)
        } else if d.gece {
            sayi(binlik(toplam))
        } else if !d.durum.oturumKelimeleri.isEmpty {
            sayi("+\(d.durum.oturumKelimeleri.count)")
        } else {
            Image(systemName: "sparkles")
                .font(.system(size: 17, weight: .semibold))
        }
    }

    private func sayi(_ metin: String) -> some View {
        Text(verbatim: metin)
            .font(AfisYazi.dev(20))
            .tracking(-0.6)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: 66)
    }

    private var alt: String {
        if baglantiYok { return "Bağlantı" }
        if d.gece { return "kelime" }
        return d.durum.oturumKelimeleri.isEmpty ? "Örnek" : "yeni ev"
    }

    private var erisim: String {
        if baglantiYok { return d.durum.anahtarErisimiYok ? "Anahtar Zinciri erişimi yok" : "Bağlantı gerekli" }
        if d.gece { return "\(binlik(toplam)) kelime kasabanda yaşıyor" }
        let n = d.durum.oturumKelimeleri.count
        return n == 0 ? "Örnek kitaplık" : "Bu oturumda \(n) yeni ev"
    }
}
#endif
