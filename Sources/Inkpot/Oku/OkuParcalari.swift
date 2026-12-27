#if os(macOS)
import InkpotCore
import SwiftUI

// Oku'nun hazır denetimleri: her tema bunları `OkuBaglami` ile çağırıp istediği yere koyar. Davranış, ipucu, VoiceOver
// ve çapalar (ses rehberi, bölüm listesi) parçanın içindedir; düğmelerin görünüşü `.buttonStyle(…)` ile verilir
// (ortak biçimler: `OkuDenetimBicimi`, `CamDaireBicimi`, `.tema(…)`).

// MARK: - Dinle

/// Dinle / Duraklat / Devam et (Boşluk). Okurken yanında dalgalanan hoparlör. Ses rehberi bu düğmeye çapalıdır.
struct OkuDinleDugmesi: View {
    let o: OkuBaglami
    /// Yalnız simge (dar yer); adı VoiceOver ve ipucunda kalır.
    var yalnizSimge = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let d = dinleDugmesi(o.dinleme)
        let okunuyor = o.dinleme == .okunuyor
        Button(action: o.dinle) {
            HStack(spacing: 7) {
                if okunuyor && !yalnizSimge {
                    Image(systemName: "speaker.wave.2")
                        .symbolEffect(.variableColor.iterative, isActive: !hareketiAzalt)
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
                if yalnizSimge {
                    simge(d.simge)
                } else {
                    Label { Text(d.ad) } icon: { simge(d.simge) }
                        .contentTransition(.opacity)
                        // Tek satır: "Duraklat" "Dura/klat" diye kırılıyordu (tas-3). Başlık kısalır, düğme kısalmaz.
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .symbolRenderingMode(.hierarchical)
        }
        .anchorPreference(key: SesRehberiCapasi.self, value: .bounds) { [.dinle: $0] }
        .help("\(d.ad) · Boşluk")
        .accessibilityLabel(Text(d.ad))
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.dinleme)
    }

    /// Dururken taslaktaki hoparlör; duraklat ve devam sistemin simgeleriyle.
    @ViewBuilder
    private func simge(_ ad: String) -> some View {
        if o.dinleme == .durgun {
            CizgiSimge(.ses)
        } else {
            Image(systemName: ad)
                .contentTransition(.opacity)
        }
    }
}

/// Oku denetimlerinin ortak cam kapsülü. `vurgulu`: düğme renginde (okurken Dinle).
struct OkuDenetimBicimi: ButtonStyle {
    var vurgulu = false
    var yukseklik: CGFloat = 40
    var yatayPay: CGFloat = 14
    var yazi: CGFloat = 13

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.Yazi.arayuz(yazi, .medium))
            .foregroundStyle(vurgulu ? Tema.Renk.dugmeYazi : Tema.Renk.murekkep)
            .padding(.horizontal, yatayPay)
            .frame(height: yukseklik)
            .contentShape(Capsule())
            .camDenetim(Capsule(), dolgu: vurgulu)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Yazı boyutu

/// Yazı boyutu: tıklayınca küçük bir pencerede 19/21/23/26.
struct OkuBoyutDugmesi: View {
    let o: OkuBaglami
    var simge: CGFloat = 15
    /// Verilirse simgenin yanında yazı da durur.
    var etiket: String? = nil
    @State private var acik = false

    var body: some View {
        Button { acik.toggle() } label: {
            HStack(spacing: 8) {
                Image(systemName: "textformat.size")
                    .font(.system(size: simge, weight: .medium))
                if let etiket { Text(etiket).lineLimit(1).fixedSize() }
            }
        }
        .help("Yazı boyutu")
        .accessibilityLabel(Text("Yazı boyutu"))
        .accessibilityValue(Text("\(Int(o.yaziBoyutu)) punto"))
        // Pencere kapanınca okuyucuya odak (←/→ yeniden çalışsın).
        .onChange(of: acik) { _, acik in
            if !acik { o.odagaDon() }
        }
        .popover(isPresented: $acik, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Yazı boyutu")
                    .font(Tema.Yazi.arayuz(12, .semibold))
                    .foregroundStyle(Tema.Renk.ikincil)
                Picker("Yazı boyutu", selection: o.yaziBoyutuSecimi) {
                    ForEach(OkumaOlculeri.boyutlar, id: \.self) { b in
                        Text("\(Int(b))").tag(Double(b))
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 200)
                Text("Varsayılan \(Int(OkumaOlculeri.varsayilan)) pt")
                    .font(Tema.Yazi.arayuz(11))
                    .foregroundStyle(Tema.Renk.soluk)
            }
            .padding(14)
        }
    }
}

// MARK: - Kolay sürüm

/// Kolaylaştır / "Asıl | Kolay" (⌘K), ortak cam görünüşüyle (`KolayDenetimi`). Kendi görünüşünü çizen tema
/// `o.kolayModu`, `o.kolayHazirlaniyor` ve `o.kolayDegistir`'i kullanır.
struct OkuKolayDenetimi: View {
    let o: OkuBaglami

    var body: some View {
        KolayDenetimi(acik: o.kolayModu, hazirlaniyor: o.kolayHazirlaniyor, degistir: o.kolayDegistir)
    }
}

/// Hazır kolay sayfada küçük çip: "Kolay metin". Asıl metinde ve zaten kolay sayfada boş.
struct OkuKolayCipi: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            if o.kolayGosteriliyor {
                Label("Kolay metin", systemImage: "text.badge.checkmark")
                    .font(Tema.Yazi.arayuz(12, .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Tema.Renk.de)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(Tema.Renk.de.opacity(0.10), in: Capsule())
                    .help("Bu sayfanın kolaylaştırılmış metnini okuyorsun · ⌘K ile asıl metne dön")
                    .transition(.opacity)
            }
        }
        .animation(hareketiAzalt ? nil : Tema.Hareket.solma, value: o.kolayGosteriliyor)
    }
}

// MARK: - Anlayış ve bölüm

/// "Bunun %93'ünü anlıyorsun": yüzde kalın. Ek, sayının okunuşundan (`yuzdeBelirtmeEki`). Değer değişince rakamlar
/// kayarak değişir. Yüzde henüz bilinmiyorsa boş. E-kitapta altında "çözülen bölümlere göre".
struct OkuAnlayis: View {
    let o: OkuBaglami
    var boyut: CGFloat = 13
    var renk: Color? = nil
    var vurgu: Color? = nil
    var hizalama: HorizontalAlignment = .trailing

    var body: some View {
        if let y = o.yuzde {
            VStack(alignment: hizalama, spacing: 1) {
                satir(y)
                if let not = o.yuzdeNotu {
                    Text(not)
                        .font(Tema.Yazi.arayuz(boyut - 1))
                        .foregroundStyle(renk ?? Tema.Renk.ikincil)
                        .lineLimit(1)
                        .fixedSize()
                        .transition(.opacity)
                }
            }
            .accessibilityElement(children: .combine)
            .transition(.opacity)
        }
    }

    private func satir(_ y: Int) -> some View {
        let sayi = Text(verbatim: "%\(y)").font(Tema.Yazi.arayuz(boyut, .semibold))
            .foregroundStyle(vurgu ?? Tema.Renk.murekkep)
        return Text("Bunun \(sayi)\(Text(verbatim: yuzdeBelirtmeEki(y))) anlıyorsun")
            .font(Tema.Yazi.arayuz(boyut))
            .monospacedDigit()
            .foregroundStyle(renk ?? Tema.Renk.ikincil)
            .lineLimit(1)
            .fixedSize()
            .contentTransition(.numericText(value: Double(y)))
            .help("Bu metnin sözcüklerinin ne kadarını bildiğin (tanınan sayfalara göre)")
    }
}

/// E-kitapta açık bölüm; tıklanınca bölüm listesi bu satıra çapalı açılır (R4-17). Bölümsüz metinde boş. Renkler
/// kâğıt / cam üstü içindir; koyu renkli zeminde `.environment(\.colorScheme, .dark)` ya da kendi düğmen
/// (`o.bolumListesiniAc`, `.okuBolumCapasi()`).
struct OkuBolumDugmesi: View {
    let o: OkuBaglami

    var body: some View {
        if let konum = o.bolumKonumu {
            BolumSatiriDugmesi(metin: konum, acik: o.bolumListesiAcik, ac: o.bolumListesiniAc)
                .okuBolumCapasi()
                .transition(.opacity)
        }
    }
}

extension View {
    /// Bölüm listesinin açılacağı yer.
    func okuBolumCapasi() -> some View {
        anchorPreference(key: BolumListesiCapasi.self, value: .bounds) { $0 }
    }
}

// MARK: - Sayfa çevirme

/// Önceki sayfa (←). İlk sayfada boş.
struct OkuOncekiDugmesi: View {
    let o: OkuBaglami
    var etiket: String? = "Önceki"

    var body: some View {
        if !o.ilkSayfa {
            Button { _ = o.cevir(-1) } label: {
                HStack(spacing: 7) {
                    Image(systemName: "chevron.left")
                    if let etiket { Text(etiket) }
                }
            }
            .help("Önceki sayfa (sol ok)")
            .accessibilityLabel(Text("Önceki sayfa"))
        }
    }
}

/// Sonraki sayfa (→); son sayfada "Kitaplık'a dön".
struct OkuSonrakiDugmesi: View {
    let o: OkuBaglami
    var etiket: String? = "Sonraki sayfa"
    var sonEtiket: String? = "Kitaplık'a dön"

    var body: some View {
        if o.sonSayfa {
            Button(action: o.kitapliga) {
                HStack(spacing: 7) {
                    Image(systemName: "books.vertical")
                    if let sonEtiket { Text(sonEtiket) }
                }
            }
            .help("Kitaplık'a dön")
            .accessibilityLabel(Text("Kitaplık'a dön"))
        } else {
            Button { _ = o.cevir(1) } label: {
                HStack(spacing: 7) {
                    if let etiket { Text(etiket) }
                    Image(systemName: "chevron.right")
                }
            }
            .help("Sonraki sayfa (sağ ok)")
            .accessibilityLabel(Text("Sonraki sayfa"))
        }
    }
}

// MARK: - Şerit

/// İnce durum şeridi: tanınıyor, tanınamadı · tekrar dene, bağlantı kur; kolaylaştırılıyor ve kolaylaştırmanın sakin
/// notları. Söylenecek bir şey yoksa boş. Kâğıt ya da cam üstüne, metni itmeyecek bir yere konur (`.overlay`).
struct OkuSeridi: View {
    let o: OkuBaglami
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack {
            if let serit = o.model.serit {
                Serit(durum: serit, ayarlarTamam: o.durum.ayarlarTamam, tekrar: { o.model.tekrarDene() },
                      kolayTekrar: { o.model.kolayTekrarDene() })
                    .transition(.opacity.combined(with: .offset(y: hareketiAzalt ? 0 : -4)))
            }
        }
        .animation(Tema.Hareket.solma, value: o.model.serit)
    }
}

/// Şeridin gösterdiği durum: sayfa çözümü (Plan 1) ya da kolay modda kolaylaştırma.
enum SeritDurumu: Equatable {
    case cozum(CozumDurumu)
    /// Kolay sayfa hazırlanıyor (asıl metin okunur).
    case kolaylastiriliyor
    case kolayNotu(SakinNot)
    /// Asıl sayfa zaten okurun düzeyinde (4 sn).
    case zatenKolay
}

/// Kâğıdın üst boşluğunda ince durum şeridi: tanınıyor, tanınamadı · tekrar dene, bağlantı kur;
/// kolaylaştırılıyor ve kolaylaştırmanın sakin notları. Metni itmez; hiçbiri hata dökümü gibi görünmez.
private struct Serit: View {
    let durum: SeritDurumu
    /// Adres ve anahtar girilmiş: `ayarYok` artık "kurulmadı" değil, adres/ayar sorunu demektir.
    let ayarlarTamam: Bool
    let tekrar: () -> Void
    let kolayTekrar: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            switch durum {
            case .cozum(let c):
                cozumIcerigi(c)
            case .kolaylastiriliyor:
                gosterge
                Text("Sayfa kolaylaştırılıyor")
            case .kolayNotu(let n):
                // Çeviri baloncuğuyla ortak satır (renk kuralı ve eylem bağlantısı tek yerde).
                SakinNotSatiri(not: n, yenidenDene: kolayTekrar)
            case .zatenKolay:
                Image(systemName: "checkmark.circle")
                    .foregroundStyle(Tema.Renk.de)
                Text(SakinNotlar.zatenKolay)
            }
        }
        .symbolRenderingMode(.hierarchical)
        .font(Tema.Yazi.arayuz(12.5, .medium))
        .foregroundStyle(Tema.Renk.ikincil)
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(Tema.Renk.murekkep.opacity(0.045), in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var gosterge: some View {
        ProgressView()
            .controlSize(.small)
            .scaleEffect(0.8)
            .frame(width: 14, height: 14)
    }

    @ViewBuilder
    private func cozumIcerigi(_ c: CozumDurumu) -> some View {
        switch c {
        case .cozuluyor:
            gosterge
            Text("Kelimeler tanınıyor")
        case .hata:
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(Tema.Renk.het)
            Text("Kelimeler şu an tanınamadı")
            Text("·").foregroundStyle(Tema.Renk.soluk)
            Button("tekrar dene", action: tekrar)
                .buttonStyle(.link)
                .foregroundStyle(Tema.Renk.de)
                .font(Tema.Yazi.arayuz(12.5, .semibold))
        case .baglantiYok:
            Image(systemName: "wifi.slash")
                .foregroundStyle(Tema.Renk.soluk)
            Text("Bağlantı yok, gelince tanırım")
            Text("·").foregroundStyle(Tema.Renk.soluk)
            Button("şimdi dene", action: tekrar)
                .buttonStyle(.link)
                .foregroundStyle(Tema.Renk.de)
                .font(Tema.Yazi.arayuz(12.5, .semibold))
        case .ayar(let yetkisiz):
            Image(systemName: yetkisiz ? "key" : (ayarlarTamam ? "gearshape" : "paintbrush.pointed"))
                .foregroundStyle(Tema.Renk.het)
            Text(yetkisiz ? "Bağlantı anahtarı kabul edilmedi"
                 : (ayarlarTamam ? "Sunucu adresini kontrol et" : "Resimler için bağlantıyı kur"))
            Text("·").foregroundStyle(Tema.Renk.soluk)
            SettingsLink { Text("Ayarlar'ı aç") }
                .buttonStyle(.link)
                .foregroundStyle(Tema.Renk.de)
                .font(Tema.Yazi.arayuz(12.5, .semibold))
        case .bekliyor, .hazir:
            EmptyView()
        }
    }
}

// MARK: - Yandaki kart

/// Geniş pencerede kartı açık kelimenin kartı (`TemaKarti`); kart kapalıyken ve dar pencerede boş (dar pencerede kart
/// kipsel katmandır). Tema onu istediği yere koyar; kart kapalıyken yerine öne çıkan kelimeyi gösterebilir:
///
///     if o.kartYanda { OkuKarti(o) } else if let k = o.oneCikan() { … }
///
/// `icerik` verilirse temanın kartı yerine o çizilir (kelimeyi sayfaya yayan tema: aynı `KartBaglami` parçalarıyla).
struct OkuKarti<Icerik: View>: View {
    let o: OkuBaglami
    @ViewBuilder let icerik: (KartBaglami) -> Icerik
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(_ o: OkuBaglami, @ViewBuilder icerik: @escaping (KartBaglami) -> Icerik) {
        self.o = o
        self.icerik = icerik
    }

    var body: some View {
        ZStack {
            if o.genis, let anahtar = o.acikKart {
                YandakiKart(anahtar: anahtar, kapat: o.kartKapat, icerik: icerik)
                    .id(anahtar)
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: 10)))
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.acikKart)
    }
}

extension OkuKarti where Icerik == TemaKarti {
    init(_ o: OkuBaglami) { self.init(o) { TemaKarti(k: $0) } }
}
#endif
