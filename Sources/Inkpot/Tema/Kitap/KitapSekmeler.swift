#if os(macOS)
import InkpotCore
import SwiftUI

// MARK: - Sekmeler

/// Kurdele sekmeler. Kitap açıkken sayfa yığınının altından çıkar, uçları sağa bakar; kitap yokken (Hikâye, gece) aynı
/// yükseklikte pencerenin sağ kenarına yaslanır, uçları sola bakar. Seçili sekme daha uzundur.
struct KitapSekmeleri: View {
    let d: DuzenBaglami
    let duzen: KitapDuzeni
    let kitapta: Bool
    let pencere: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(d.satirlar) { satir in
                KitapSekmesiDugmesi(satir: satir, kitapta: kitapta, simgeKaymasi: kayma(satir))
                    .kitapYeri(cerceve(satir))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Bölümler"))
        // VoiceOver önce bölümleri okur (yığında içerikten sonra gelirler).
        .accessibilitySortPriority(1)
    }

    private func yer(_ satir: DuzenBaglami.Satir) -> KitapSekmesi? {
        guard let i = d.satirlar.firstIndex(where: { $0.id == satir.id }),
              duzen.sekmeler.indices.contains(i) else { return nil }
        return duzen.sekmeler[i]
    }

    private func cerceve(_ satir: DuzenBaglami.Satir) -> CGRect {
        guard let y = yer(satir) else { return .zero }
        if kitapta { return y.gorunen }
        let g: CGFloat = satir.secili ? 72 : 58
        return CGRect(x: pencere.width - g, y: y.gorunen.minY, width: g, height: y.gorunen.height)
    }

    /// Simge kurdelenin bütününde ortalıdır; yığının altında kalan pay kadar sola kayar.
    private func kayma(_ satir: DuzenBaglami.Satir) -> CGFloat {
        guard kitapta, let y = yer(satir) else { return 0 }
        return y.cizim.midX - y.gorunen.midX
    }
}

private struct KitapSekmesiDugmesi: View {
    let satir: DuzenBaglami.Satir
    let kitapta: Bool
    let simgeKaymasi: CGFloat

    var body: some View {
        BolumDugmesi(satir) {
            Image(systemName: simge)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Color.white.opacity(satir.secili ? 1 : 0.88))
                .overlay(alignment: .topTrailing) { isaret }
                .offset(x: simgeKaymasi)
        }
        .buttonStyle(KitapSekmeBicimi(renk: KitapRenk.sekme(satir.id, secili: satir.secili), kitapta: kitapta))
        .help(satir.ad)
    }

    /// Oku'nun simgesi taslaktaki açık kitap.
    private var simge: String { satir.id == .oku ? "book" : satir.simge }

    /// Kasaba'nın bu akşamki lamba sayısı ya da Hikâye'nin bekleyen noktası (VoiceOver düğmenin etiketinden okur).
    @ViewBuilder
    private var isaret: some View {
        if let rozet = satir.rozet {
            Text(verbatim: "\(rozet)")
                .font(KitapYazi.kalin(13))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.sabit(0x20242B))
                .padding(.horizontal, 5)
                .frame(minWidth: 17)
                .frame(height: 17)
                .background(Capsule().fill(Color.white))
                .fixedSize()
                .offset(x: 11, y: -9)
                .transition(.opacity)
        } else if satir.nokta {
            Circle()
                .fill(Color.white)
                .frame(width: 8, height: 8)
                .offset(x: 6, y: -4)
                .transition(.opacity)
        }
    }
}

private struct KitapSekmeBicimi: ButtonStyle {
    let renk: Color
    let kitapta: Bool

    func makeBody(configuration: Configuration) -> some View {
        KitapSekmeGovdesi(renk: renk, kitapta: kitapta, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct KitapSekmeGovdesi<Etiket: View>: View {
    let renk: Color
    let kitapta: Bool
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false

    private var sekil: UnevenRoundedRectangle {
        let r = KitapDuzeni.sekmeKosesi
        return UnevenRoundedRectangle(topLeadingRadius: kitapta ? 0 : r, bottomLeadingRadius: kitapta ? 0 : r,
                                      bottomTrailingRadius: kitapta ? r : 0, topTrailingRadius: kitapta ? r : 0)
    }

    /// Yığının sekmeye düşen gölgesi.
    private var golge: LinearGradient {
        LinearGradient(stops: [.init(color: Color.black.opacity(0.24), location: 0),
                               .init(color: Color.black.opacity(0.08), location: 0.5),
                               .init(color: Color.black.opacity(0.01), location: 1)],
                       startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        etiket
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { zemin }
            .contentShape(sekil)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    private var zemin: some View {
        ZStack {
            sekil.fill(renk)
            if kitapta { sekil.fill(golge) }
            sekil.fill(Color.white.opacity(uzerinde && !basili ? 0.12 : 0))
            sekil.fill(Color.black.opacity(basili ? 0.14 : 0))
        }
    }
}

// MARK: - Üst satır

/// Pencere düğmelerinin yanında uygulamanın adı; sağda tek satırlık notlar: bu oturumun kelimeleri (gecede kasabanın
/// toplamı) ve gerekiyorsa örnek kitaplık / bağlantı notu (tıklayınca bütünü açılır).
struct KitapUstSatir: View {
    let d: DuzenBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        HStack(spacing: 18) {
            Text(verbatim: "Inkpot")
                .font(KitapYazi.serif(25, 430))
                .foregroundStyle(Tema.Renk.zeminYazi)
                .accessibilityAddTraits(.isHeader)
                .allowsHitTesting(false)
            Spacer(minLength: 12)
            KitapSayaci(d: d)
            if KenarNotu.gorunur(d) {
                KitapNotDugmesi(d: d)
                    .transition(.opacity)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.oturumKelimeleri)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.durum.ayarlarTamam)
    }
}

private struct KitapSayaci: View {
    let d: DuzenBaglami

    var body: some View {
        if d.gece {
            let toplam: Int = kasabaToplami(kasaba: d.durum.kasaba, sehir: d.durum.kasabaSehir)
            yazi(kalin: binlik(toplam), kalan: " kelime kasabanda yaşıyor")
                .accessibilityElement(children: .combine)
        } else if !d.durum.oturumKelimeleri.isEmpty {
            oturum(d.durum.oturumKelimeleri)
        }
    }

    private func yazi(kalin: String, kalan: String) -> some View {
        let sayi = Text(verbatim: kalin).font(KitapYazi.kalin(16)).foregroundStyle(Tema.Renk.zeminYazi)
        return Text("\(sayi)\(Text(verbatim: kalan))")
            .font(KitapYazi.duz(16))
            .monospacedDigit()
            .foregroundStyle(Tema.Renk.zeminIkincil)
            .lineLimit(1)
            .fixedSize()
    }

    /// Bu oturumda kartı açılan son kelimelerin resimleri ve sayısı.
    private func oturum(_ anahtarlar: [KelimeAnahtari]) -> some View {
        let sonlar: [KelimeAnahtari] = Array(anahtarlar.suffix(3).reversed())
        let adlar: String = anahtarlar.map(\.lemma).joined(separator: ", ")
        return HStack(spacing: 9) {
            HStack(spacing: -7) {
                ForEach(sonlar, id: \.self) { a in
                    SVGResmi(d.durum.kelimeler[a]?.guncelCizim?.dosya, boyut: 26, cerceve: false)
                        .overlay(Circle().strokeBorder(Tema.Renk.zemin, lineWidth: 1.5))
                        .transition(.opacity)
                }
            }
            yazi(kalin: "\(anahtarlar.count)", kalan: " yeni ev")
        }
        .help(adlar)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Bu oturumda \(anahtarlar.count) yeni ev: \(adlar)"))
    }
}

/// Örnek kitaplık ya da bağlantı notu, tek satırda; tıklayınca ortak not (Ayarlar düğmesiyle) açılır.
private struct KitapNotDugmesi: View {
    let d: DuzenBaglami
    @State private var acik = false
    @State private var uzerinde = false

    private var ornek: Bool { d.durum.ornekModu }

    private var metin: String {
        if ornek { return d.durum.ornekKurulamadi ? "Örnek açılamadı" : "Örnek kitaplık" }
        return d.durum.anahtarErisimiYok ? "Anahtar Zinciri erişimi yok" : "Bağlantı gerekli"
    }

    private var simge: String {
        if ornek { return d.durum.ornekKurulamadi ? "exclamationmark.circle" : "sparkles" }
        return d.durum.anahtarErisimiYok ? "lock.fill" : "paintbrush.pointed"
    }

    var body: some View {
        // Yapılması gereken bir iş (bağlantı) sıcak sarı, örnek kitaplığın notu sakin.
        let renk: Color = ornek ? Tema.Renk.zeminIkincil : Tema.Renk.zeminVurgu
        Button { acik.toggle() } label: {
            HStack(spacing: 6) {
                Image(systemName: simge)
                    .font(.system(size: 12, weight: .medium))
                Text(metin)
                    .font(KitapYazi.orta(16))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(renk)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(uzerinde || acik ? 0.12 : 0)))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .onHover { uzerinde = $0 }
        .animation(Tema.Hareket.dokunus, value: uzerinde)
        .popover(isPresented: $acik, arrowEdge: .bottom) {
            KenarNotu(d: d)
                .frame(width: 236)
                .padding(12)
        }
    }
}
#endif
