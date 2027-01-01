#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Ortak Kitaplık (kendi kitaplığını çizmeyen tema bunu kullanır; tuvaldeki `Kitaplik.dc.html`): üstte metin getirme
/// kartı, altta uyarlanabilir ızgarada metin kartları; çözülmüş metnin kartında "%x anlıyorsun" çubuğu, kolay sayfası
/// olan metnin kartında altta "Asıl / Kolay" seçimi. Başlığın yanında bölümün sekmeleri, en altta hazır kitaplığın önerileri.
struct StandartKitaplik: View {
    let k: KitaplikBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    /// Izgaranın genişliği: "Asıl / Kolay" seçim satırının yeri satır başına buna göre ayrılır (R3-32).
    @State private var izgaraGenisligi: CGFloat = 0

    /// Kartın en küçük genişliği ve kartlar arası boşluk (sütunlar ve `izgaraSutunSayisi` aynı ölçüyü kullanır).
    private static let kartEnAz: CGFloat = 270
    private static let aralik: CGFloat = 18
    private var sutunlar: [GridItem] {
        [GridItem(.adaptive(minimum: Self.kartEnAz), spacing: Self.aralik, alignment: .top)]
    }

    private var sutunSayisi: Int {
        izgaraSutunSayisi(genislik: Double(izgaraGenisligi), enAz: Double(Self.kartEnAz), aralik: Double(Self.aralik))
    }

    var body: some View {
        GeometryReader { g in
            kaydirma(genislik: g.size.width)
        }
    }

    private func kaydirma(genislik: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                KitaplikAcilisSeridi(k: k)
                KitaplikBasligi(k: k, punto: KitaplikRafOlculeri.adPuntosu(genislik: genislik))
                    .frame(height: 48)

                GetirKarti(k: k)

                if k.ogeler.isEmpty {
                    KitaplikBosDurumu(k: k)
                        .padding(.top, 36)
                } else {
                    izgara
                }
                KitaplikHazirRafi(k: k, genislik: genislik - 56)
                    .padding(.top, 14)
            }
            .padding(.top, 26)
            .padding(.horizontal, 28)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var izgara: some View {
        // Seçim satırının yeri yalnız seçimli kart bulunan ızgara satırlarında ayrılır (R3-32).
        let yerler = secimYeriAyrilir(k.ogeler.map(\.kolayVar), sutun: sutunSayisi)
        // E-kitabın yüzde notu (R4-19) da aynı kuralla: notlu kartın satırındaki kartlar eşit boyda.
        let notYerleri = secimYeriAyrilir(k.ogeler.map { $0.yuzdeNotu != nil }, sutun: sutunSayisi)
        return LazyVGrid(columns: sutunlar, spacing: Self.aralik) {
            ForEach(Array(k.ogeler.enumerated()), id: \.element.id) { i, oge in
                MetinKarti(oge: oge, notYeriAyir: notYerleri.indices.contains(i) && notYerleri[i],
                           yerAyir: yerler.indices.contains(i) && yerler[i])
                    .transition(.opacity.combined(with: .scale(scale: hareketiAzalt ? 1 : 0.96)))
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { genislikOlculdu($0) }
        // Satırın yeri açılıp kapanınca kartlar yay ile uzar/kısalır ("Hareketi azalt"ta solma).
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: yerler)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: notYerleri)
    }

    /// İlk ölçüm animasyonsuz (kartlar açılışta büyüyerek gelmesin); sonraki genişlik değişimleri (pencere
    /// boyutu) satırların yerini yay ile değiştirir.
    private func genislikOlculdu(_ yeni: CGFloat) {
        guard yeni != izgaraGenisligi else { return }
        if izgaraGenisligi == 0 {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { izgaraGenisligi = yeni }
        } else {
            izgaraGenisligi = yeni
        }
        if k.durum.ekranModu {
            let secimli = k.ogeler.filter(\.kolayVar).count
            let sutun = izgaraSutunSayisi(genislik: Double(yeni), enAz: Double(Self.kartEnAz), aralik: Double(Self.aralik))
            FileHandle.standardError.write(Data(("ekran: kitaplık ızgara \(Int(yeni)) pt sütun \(sutun) "
                + "seçimli kart \(secimli)\n").utf8))
        }
    }
}

// MARK: - Getirme kartı

/// "Okumak istediğin bir şey getir": tuvaldeki kesik kenarlı cam kart. Dosya sürüklenirken kenar mavi olur ve
/// kart bırakmaya davet eder. Açıklamanın sağında web bağlantısı alanı, onun sağında Yapıştır düğmesi; dar
/// pencerede alan ve düğme alt satıra sarar (tuvaldeki `flex-wrap`).
private struct GetirKarti: View {
    let k: KitaplikBaglami

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
        let hedefte = k.birakmaHedefi
        GetirDuzeni(aralik: 14, metinEnAz: 300) {
            VStack(alignment: .leading, spacing: 3) {
                Text(hedefte ? "Bırak, Kitaplık'a ekleyeyim" : "Okumak istediğin bir şey getir")
                    .font(Tema.Yazi.arayuz(17, .semibold))
                    .foregroundStyle(hedefte ? Tema.Renk.de : Tema.Renk.murekkep)
                    .contentTransition(.opacity)
                KitaplikDurumSatiri(k: k)
                KitaplikNotSatiri(k: k)
                    .padding(.top, 4)
            }
            KitaplikBaglantiAlani(k: k)
            KitaplikYapistirDugmesi(k: k)
                .buttonStyle(.tema(.dolu))
        }
        .padding(.vertical, 18)
        .padding(.leading, 24)
        .padding(.trailing, 18)
        .camYuzey(sekil)
        .background(Tema.Renk.de.opacity(hedefte ? 0.06 : 0), in: sekil)
        .overlay(sekil.strokeBorder(hedefte ? Tema.Renk.de.opacity(0.7) : Tema.Renk.murekkep.opacity(0.22),
                                    style: StrokeStyle(lineWidth: hedefte ? 2 : 1.5, dash: [6, 5])))
        .accessibilityElement(children: .contain)
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }
}

/// Tuvaldeki `flex-wrap`: açıklama (ilk alt görünüm) en az `metinEnAz` genişlikle solda, alan ve düğme sağda;
/// sığmazsa alan ve düğme açıklamanın altında yeni bir satıra sarar. Bir satırdakiler dikeyde ortalanır.
private struct GetirDuzeni: Layout {
    var aralik: CGFloat = 14
    /// Tuvaldeki `flex: 1 1 300px`.
    var metinEnAz: CGFloat = 300

    private struct Olcu {
        let tekSatir: Bool
        let metin: CGSize
        let digerleri: [CGSize]
        var satir: CGFloat { digerleri.map(\.height).max() ?? 0 }
    }

    private func olc(_ genislik: CGFloat?, _ subviews: Subviews) -> (Olcu, CGFloat) {
        let digerleri = subviews.dropFirst().map { $0.sizeThatFits(.unspecified) }
        let sag = digerleri.reduce(0) { $0 + $1.width + aralik }
        let g = genislik.flatMap { $0.isFinite ? $0 : nil } ?? metinEnAz + sag
        let tek = g - sag >= metinEnAz
        let metinGenisligi = tek ? g - sag : g
        let yukseklik = subviews.first?.sizeThatFits(ProposedViewSize(width: metinGenisligi, height: nil)).height ?? 0
        return (Olcu(tekSatir: tek, metin: CGSize(width: metinGenisligi, height: yukseklik), digerleri: digerleri), g)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (o, g) = olc(proposal.width, subviews)
        let yukseklik = o.tekSatir ? max(o.metin.height, o.satir) : o.metin.height + aralik + o.satir
        return CGSize(width: g, height: yukseklik)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let ilk = subviews.first else { return }
        let (o, _) = olc(bounds.width, subviews)
        let metinOnerisi = ProposedViewSize(width: o.metin.width, height: o.metin.height)
        let satirOrtasi: CGFloat
        var x: CGFloat
        if o.tekSatir {
            ilk.place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: metinOnerisi)
            satirOrtasi = bounds.midY
            x = bounds.minX + o.metin.width + aralik
        } else {
            ilk.place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading, proposal: metinOnerisi)
            satirOrtasi = bounds.minY + o.metin.height + aralik + o.satir / 2
            x = bounds.minX
        }
        for (alt, boyut) in zip(subviews.dropFirst(), o.digerleri) {
            alt.place(at: CGPoint(x: x, y: satirOrtasi), anchor: .leading, proposal: ProposedViewSize(boyut))
            x += boyut.width + aralik
        }
    }
}

// MARK: - Metin kartı

/// Metin kartı: üç resimli kapak, Fraunces başlık, kaynak satırı, anlayış çubuğu ve (kolay sayfası olan
/// metinde) "Asıl / Kolay" seçimi. 18 pt köşe. Kart kabı açma düğmesini ve seçimi alt alta taşır (iç içe
/// düğme yok); kartın zemini, kalkışı ve basılması kabı sarar.
private struct MetinKarti: View {
    let oge: KitaplikBaglami.Oge
    /// Notsuz kartta notun satırı gizlice ayrılır mı: ızgara satırında notlu bir kart varsa (R3-32).
    let notYeriAyir: Bool
    /// Seçimsiz kartta seçim satırının yeri gizlice ayrılır mı: ızgara satırında seçimli bir kart varsa
    /// (`secimYeriAyrilir`, R3-32). Seçimsiz satırlarda kart Plan 2'deki boydadır.
    let yerAyir: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var basili = false

    var body: some View {
        let altSatir = oge.kaynakSatiri
        let gosterilen = oge.yuzde
        let yuzdeNotu = oge.yuzdeNotu
        VStack(alignment: .leading, spacing: 0) {
            Button(action: oge.ac) {
                // Tuvaldeki aralıklar: 14 iç boşluk, 12 dikey ara.
                VStack(alignment: .leading, spacing: 12) {
                    Kapak(oge: oge)
                    // Kaynak satırı başlığın hemen altında (tuvaldeki gibi); iki satırlık başlık yeri
                    // bloğun altında ayrılır: bir satırdaki kartlar yine eşit boyda.
                    ZStack(alignment: .topLeading) {
                        basliklar(baslik: "A\nA", altSatir: altSatir).hidden()
                        basliklar(baslik: oge.baslik, altSatir: altSatir)
                    }
                    // Yüzde yoksa çubuk görünmez, ama satırın yeri ayrılır: ızgaradaki kartlar eşit boyda (R2-32).
                    // E-kitabın notu yüzdenin altında, sağa yaslı; notsuz kart notlu satırda yeri gizlice ayırır.
                    VStack(alignment: .trailing, spacing: 4) {
                        if let gosterilen {
                            AnlayisCubugu(yuzde: gosterilen)
                                .transition(.opacity)
                        } else {
                            AnlayisCubugu(yuzde: 0)
                                .hidden()
                                .accessibilityHidden(true)
                        }
                        if let yuzdeNotu, gosterilen != nil {
                            YuzdeNotu(metin: yuzdeNotu)
                                .transition(.opacity)
                        } else if notYeriAyir || yuzdeNotu != nil {
                            YuzdeNotu(metin: "A")
                                .hidden()
                                .accessibilityHidden(true)
                        }
                    }
                }
                .padding([.top, .horizontal], 14)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(KartDugmesiBicimi(basili: $basili))
            .kitaplikOgesi(oge)

            // Seçim yalnız kolay sayfası olan metinde görünür. Seçimli kartın satırındaki öbür kartlar yeri
            // gizlice ayırır: bir ızgara satırındaki kartlar eşit boyda (R3-32, R2-32).
            if oge.kolayVar {
                KitaplikSurumSecimi(oge: oge)
                    .padding([.horizontal, .bottom], 14)
            } else if yerAyir {
                SurumSecimi(kolay: false, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: false,
                            bicim: .kart, sec: { _ in })
                    .padding([.horizontal, .bottom], 14)
                    .hidden()
                    .accessibilityHidden(true)
            } else {
                // Seçimsiz satır: alt boşluk Plan 2'deki 14 pt'ye tamamlanır.
                Color.clear.frame(height: 2).accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: gosterilen)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: yuzdeNotu)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: oge.kolayVar)
        .modifier(KartBicimi(basili: basili))
        .kitaplikMenusu(oge)
        .accessibilityElement(children: .contain)
    }

    private func basliklar(baslik: String, altSatir: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(baslik)
                .font(Tema.Yazi.baslik(19, agirlik: 600))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.locale, Locale(identifier: "en"))
            Text(altSatir)
                .font(Tema.Yazi.arayuz(13))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.soluk)
                .lineLimit(1)
        }
    }
}

/// Kapak: metnin ilk sayfasında çizimi olan ilk üç kelimenin resmi (ortadaki biraz büyük,
/// yanlar hafifçe altına girer). Resim yoksa yumuşak renkli boş kapak.
private struct Kapak: View {
    let oge: KitaplikBaglami.Oge

    var body: some View {
        RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous)
            .fill(Tema.Renk.kapak(oge.renkSirasi))
            .frame(height: 92)
            .overlay {
                KitaplikResimleri(oge) { resimler in
                    ZStack {
                        if let resimler, !resimler.isEmpty {
                            UcResim(resimler: resimler)
                        } else if resimler != nil {
                            // Resimsiz metin: resimli kapaklarla aynı kâğıt mat (64 pt + 3 pt halka), içinde
                            // sakin bir kitap simgesi. Resimler geldikçe yerini onlar alır.
                            Image(systemName: "text.book.closed")
                                .font(.system(size: 24, weight: .regular))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(Tema.AcikKart.soluk)
                                .frame(width: 64, height: 64)
                                .background(Circle().fill(Tema.Renk.resimKagidi))
                                .padding(3)
                                .background(Circle().fill(Tema.Renk.halka)
                                    .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1))
                                .transition(.opacity)
                        }
                    }
                }
            }
            .overlay(RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous)
                .strokeBorder(Tema.Renk.ayirici, lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}

/// Tuvaldeki üçlü: 64 / 72 / 64 pt resimler, dışlarında 3 pt `#FFFDF8` halka (tuvaldeki
/// `box-shadow: 0 0 0 3px #FFFDF8`), yanlar 10 pt bindirmeli. Resimler planın boyutlarında
/// (64, 72) çizilir; halka resmin dışına eklenir. Halka iki görünümde de aynı açık kâğıttır:
/// koyuda koyu halka resmi kalın siyah bir çizgiyle çerçeveliyordu (CI g10-1).
private struct UcResim: View {
    let resimler: [String]
    private static let halka: CGFloat = 3

    var body: some View {
        HStack(spacing: -10) {
            ForEach(Array(resimler.enumerated()), id: \.element) { sira, yol in
                let buyuk = resimler.count != 2 && sira == resimler.count / 2
                // Tek temiz mat (tuval): resmin kendi iç halkası ve gölgesi kapalı, gölge matta.
                SVGResmi(yol, boyut: buyuk ? 72 : 64, cerceve: false)
                    .padding(Self.halka)
                    .background(Circle().fill(Tema.Renk.halka)
                        .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1))
                    .zIndex(buyuk ? 1 : 0)
            }
        }
    }
}

/// E-kitap yüzdesinin notu: 12 pt ikincil, tek satır (VoiceOver kartın etiketinden okur).
private struct YuzdeNotu: View {
    let metin: String

    var body: some View {
        Text(metin)
            .font(Tema.Yazi.arayuz(12))
            .foregroundStyle(Tema.Renk.ikincil)
            .lineLimit(1)
            .accessibilityHidden(true)
            .help("Yüzde, şimdiye dek çözülen bölümlerin sayfalarından hesaplanır")
    }
}

// MARK: - Kart biçimi

/// Kartın zemini ve kalkışı (kabı sarar): üstüne gelince hafifçe kalkar (`1.015` + gölge), açma düğmesi
/// basılınca içe çöker. "Hareketi azalt" açıkken ölçek değişmez; yalnız gölge ve ton değişir.
struct KartBicimi: ViewModifier {
    /// Kartın açma düğmesi basılı (`KartDugmesiBicimi` bildirir).
    let basili: Bool

    func body(content: Content) -> some View {
        KartGovdesi(etiket: content, basili: basili)
    }
}

/// Kartın açma düğmesi: kendisi çizim yapmaz, basılı olduğunu kaba bildirir (zemin ve çökme kabın).
struct KartDugmesiBicimi: ButtonStyle {
    @Binding var basili: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .onChange(of: configuration.isPressed) { _, yeni in basili = yeni }
    }
}

private struct KartGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    private var sekil: RoundedRectangle { RoundedRectangle(cornerRadius: Tema.Kose.kart, style: .continuous) }

    private var olcek: CGFloat {
        guard !hareketiAzalt else { return 1 }
        return basili ? 0.98 : (uzerinde ? 1.015 : 1)
    }

    var body: some View {
        etiket
            .background(Tema.Renk.kartYuzeyi, in: sekil)
            .overlay(sekil.fill(Tema.Renk.murekkep.opacity(basili ? 0.04 : 0)).allowsHitTesting(false))
            .shadow(color: Color.black.opacity(uzerinde ? 0.12 : 0.08), radius: uzerinde ? 18 : 13, y: uzerinde ? 10 : 8)
            .scaleEffect(olcek)
            .contentShape(sekil)
            .onHover { uzerinde = $0 }
            .animation(hareketiAzalt ? Tema.Hareket.solma : Tema.Hareket.yay, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}
#endif
