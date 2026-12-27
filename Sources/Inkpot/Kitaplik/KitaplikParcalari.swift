#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// Kitaplık'ın hazır parçaları: her tema bunları `KitaplikBaglami` ile çağırıp istediği yere koyar.

// MARK: - Metin getirme

/// Web bağlantısı alanı: 220 × 44 pt kapsül (köşe temadan; `genislik` nil ise alanı doldurur), beyaz %90 zemin, 1 pt mürekkep %18 kenar, 16 pt
/// yazı, `https://…` yer tutucu. ↩ sayfayı indirir. İndirilirken salt okunur ve sağında küçük ilerleme;
/// örnek kitaplıkta kapalı (soluk) ve altında 12 pt not.
struct KitaplikBaglantiAlani: View {
    let k: KitaplikBaglami
    var genislik: CGFloat? = 220
    var yukseklik: CGFloat = 44
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool
    @State private var uzerinde = false

    private var kapali: Bool { k.baglantiKapali }
    private var indiriliyor: Bool { k.indiriliyor }

    /// Kenar: odakta mavi, üstüne gelince biraz koyu, yoksa tuvaldeki mürekkep %18.
    private var kenar: Color {
        if odakta, !kapali { return Tema.Renk.de.opacity(0.7) }
        return Tema.Renk.murekkep.opacity(uzerinde && !kapali && !indiriliyor ? 0.3 : 0.18)
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, yukseklik / 2), style: .continuous)
        VStack(alignment: .leading, spacing: 5) {
            TextField("Web bağlantısı",
                      text: k.baglanti,
                      prompt: Text(verbatim: ""))
                .textFieldStyle(.plain)
                .font(Tema.Yazi.arayuz(16))
                .foregroundStyle(Tema.Renk.murekkep)
                .textContentType(.URL)
                .autocorrectionDisabled()
                .lineLimit(1)
                .focused($odakta)
                .onSubmit(k.baglantiGonder)
                .disabled(kapali || indiriliyor)
                // Yer tutucu alanın kendisinden değil: sistemin yer tutucusu paketteki yazılarda metinden birkaç nokta
                // yukarıda duruyor.
                .background(alignment: .leading) {
                    if k.baglanti.wrappedValue.isEmpty {
                        Text(verbatim: "https://…")
                            .font(Tema.Yazi.arayuz(16))
                            .foregroundStyle(Tema.Renk.soluk)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.leading, 16)
                .padding(.trailing, indiriliyor ? 40 : 16)
                .frame(width: genislik, height: yukseklik)
                .frame(maxWidth: genislik == nil ? .infinity : nil)
                .background(Tema.Renk.baglantiZemini, in: sekil)
                .overlay(sekil.strokeBorder(kenar, lineWidth: odakta && !kapali ? 1.5 : 1))
                .overlay(alignment: .trailing) {
                    if indiriliyor {
                        ProgressView()
                            .controlSize(.small)
                            .padding(.trailing, 14)
                            .accessibilityLabel("Sayfa indiriliyor")
                            .transition(.opacity)
                    }
                }
                .contentShape(sekil)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
                .animation(Tema.Hareket.uygun(hareketiAzalt), value: odakta)
                .opacity(kapali ? 0.5 : 1)
                .accessibilityLabel("Web bağlantısı")
                .help(kapali ? ornekKitaplikNotu : "Bir web sayfasının adresini yapıştır ve ↩'ye bas")
            if kapali {
                Text(ornekKitaplikNotu)
                    .font(Tema.Yazi.arayuz(12))
                    .foregroundStyle(Tema.Renk.soluk)
                    .padding(.leading, 16)
            }
        }
    }
}

/// "Yapıştır ⌘V": panodaki metni (ya da tek bir web adresini) ekler. Biçimi `.buttonStyle` ile.
struct KitaplikYapistirDugmesi: View {
    let k: KitaplikBaglami
    var etiket = "Yapıştır"
    var tusGorunur = true

    var body: some View {
        Button(action: k.yapistir) {
            HStack(spacing: 8) {
                Label(etiket, systemImage: "doc.on.clipboard")
                if tusGorunur {
                    Text("⌘V")
                        .opacity(0.65)
                        .accessibilityHidden(true)
                }
            }
        }
        .help("Panodaki metni Kitaplık'a ekle (⌘V)")
    }
}

/// "Dosya seç": .txt, .md ve .epub için sistem penceresi. Aynı dosyalar pencereye de bırakılabilir.
struct KitaplikDosyaDugmesi: View {
    let k: KitaplikBaglami
    var etiket = "Dosya seç"

    var body: some View {
        Button(action: k.dosyaSec) { Label(etiket, systemImage: "doc.badge.plus") }
            .help("Metin dosyası ya da e-kitap seç (.txt, .md, .epub); pencereye de bırakabilirsin")
    }
}

/// Getirmenin durumu: "E-kitap açılıyor…", "Sayfa indiriliyor…" ya da davet cümlesi (`davet`; nil ise boş).
struct KitaplikDurumSatiri: View {
    let k: KitaplikBaglami
    var davet: String? = KitaplikDurumSatiri.varsayilanDavet
    var boyut: CGFloat = 14
    var renk: Color? = nil

    static let varsayilanDavet = "Metni yapıştır, dosyayı buraya bırak ya da bir web bağlantısı ver. Okul mektubu, haber, ders kitabı sayfası, ne olursa."

    private var metin: String? {
        if k.kitapAciliyor { return KitaplikMetni.epubAciliyor }
        if k.indiriliyor { return "Sayfa indiriliyor…" }
        return davet
    }

    var body: some View {
        if let metin {
            HStack(alignment: .center, spacing: 8) {
                if k.kitapAciliyor {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
                Text(metin)
                    .font(Tema.Yazi.arayuz(boyut))
                    .foregroundStyle(renk ?? Tema.Renk.ikincil)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
        }
    }
}

/// Getirmenin satır içi notu: hata (ünlem) ya da sakin bağlantı notu; not yoksa boş. Renkler kâğıt / cam üstü içindir.
struct KitaplikNotSatiri: View {
    let k: KitaplikBaglami

    var body: some View {
        if let not = k.not {
            Label {
                Text(not.metin)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: not.sakin ? "wifi.slash" : "exclamationmark.circle.fill")
                    .symbolRenderingMode(.hierarchical)
            }
            .font(Tema.Yazi.arayuz(13))
            .foregroundStyle(not.sakin ? Tema.Renk.ikincil : Tema.Renk.het)
            .transition(.opacity)
        }
    }
}

/// Geri yüklemenin açılış şeridi: sakin cam satır, "Finder'da göster" (güvenlik yedeği) ve kapatma düğmesi.
/// Metin ve simge çekirdekten (`acilisNotu`); not yoksa boş. Bu açılışta bir kez görünür (R3-2). Ekran modunda düğmeler bir şey yapmaz.
struct KitaplikAcilisSeridi: View {
    let k: KitaplikBaglami
    @State private var kapatUstunde = false

    var body: some View {
        if let not = k.acilisNotu { serit(not.metin, not.simge, not.finder) }
    }

    private func serit(_ metin: String, _ simge: String, _ finder: URL?) -> some View {
        HStack(spacing: 10) {
            Image(systemName: simge)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Tema.Renk.de)
                .font(.system(size: 15, weight: .medium))
                .accessibilityHidden(true)
            Text(metin)
                .font(Tema.Yazi.arayuz(13.5))
                .foregroundStyle(Tema.Renk.murekkep)
                .fixedSize(horizontal: false, vertical: true)
            if let finder {
                Button("Finder'da göster") {
                    guard !k.durum.ekranModu else { return }
                    NSWorkspace.shared.activateFileViewerSelecting([finder])
                }
                .buttonStyle(.link)
                .font(Tema.Yazi.arayuz(13.5, .medium))
                .help("Güvenlik yedeğini Finder'da göster")
            }
            Spacer(minLength: 8)
            Button(action: k.acilisNotunuKapat) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(kapatUstunde ? Tema.Renk.murekkep : Tema.Renk.soluk)
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Tema.Renk.murekkep.opacity(kapatUstunde ? 0.08 : 0)))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .onHover { ustunde in withAnimation(Tema.Hareket.dokunus) { kapatUstunde = ustunde } }
            .accessibilityLabel("Notu kapat")
            .help("Notu kapat")
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .padding(.vertical, 11)
        .camYuzey(RoundedRectangle(cornerRadius: Tema.Kose.satir, style: .continuous))
        .accessibilityElement(children: .contain)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

/// Metin yokken: "Rafların seni bekliyor". Yükleme bitmeden ve metin varken boş.
struct KitaplikBosDurumu: View {
    let k: KitaplikBaglami

    var body: some View {
        if k.bos {
            BosDurum(simge: "books.vertical",
                     baslik: "Rafların seni bekliyor",
                     aciklama: "Okul mektubu, haber ya da ders kitabı sayfası:\ngetirdiğin her metin burada bir kapakla durur\nve kaldığın yerden açılır.") {
                YapistirIpucu()
            }
            .frame(maxWidth: .infinity)
            .transition(.opacity)
        }
    }
}

/// Boş durumun altındaki ipucu: "Bir İngilizce metin yapıştır (⌘V)", tuş çipiyle.
private struct YapistirIpucu: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard")
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 13))
            Text("Bir İngilizce metin yapıştır")
                .font(Tema.Yazi.arayuz(13, .medium))
            Text("⌘V")
                .font(Tema.Yazi.arayuz(12, .semibold))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Tema.Renk.zeminYazi.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Tema.Kose.cip, style: .continuous)
                    .strokeBorder(Tema.Renk.zeminYazi.opacity(0.14), lineWidth: 0.5))
        }
        .foregroundStyle(Tema.Renk.zeminIkincil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bir İngilizce metin yapıştır, Komut V")
    }
}

// MARK: - Metin

/// Metnin ilk sayfasındaki ilk resimler (`kapakResimleri`), yüklenince. `icerik`: nil yükleniyor, boş dizi resim yok.
/// Her resim diskteki yoldur (`SVGResmi`).
struct KitaplikResimleri<Icerik: View>: View {
    let oge: KitaplikBaglami.Oge
    var enFazla = 3
    @ViewBuilder let icerik: ([String]?) -> Icerik
    @Environment(UygulamaDurumu.self) private var durum
    @State private var ilkSayfa: IlkSayfa? = nil

    private struct IlkSayfa {
        let belirtecler: [Belirtec]
        let cozum: SayfaCozumu?
    }

    init(_ oge: KitaplikBaglami.Oge, enFazla: Int = 3, @ViewBuilder icerik: @escaping ([String]?) -> Icerik) {
        self.oge = oge
        self.enFazla = enFazla
        self.icerik = icerik
    }

    var body: some View {
        icerik(ilkSayfa.map {
            kapakResimleri(belirtecler: $0.belirtecler, cozum: $0.cozum, kelimeler: durum.kelimeler, enFazla: enFazla)
        })
        .task(id: oge.id) {
            guard let ilk = oge.metin.sayfalar.first else {
                ilkSayfa = IlkSayfa(belirtecler: [], cozum: nil)
                return
            }
            let veri = await durum.depo.cozum(metin: oge.id, sayfa: 0)
            ilkSayfa = IlkSayfa(belirtecler: belirtecle(ilk), cozum: sayfaCozumu(veri))
        }
    }
}

/// Metni açan düğme: içeriği tema çizer; açma, VoiceOver etiketi, "Kaynağı aç" ve "Sil" eylemleri, sağ tık menüsü ve
/// kaynağın ipucu hazırdır. Görünüşü `.buttonStyle` ile (varsayılan biçim yalnız basılınca solar).
struct KitaplikOgeDugmesi<Etiket: View>: View {
    let oge: KitaplikBaglami.Oge
    @ViewBuilder let etiket: Etiket

    init(_ oge: KitaplikBaglami.Oge, @ViewBuilder etiket: () -> Etiket) {
        self.oge = oge
        self.etiket = etiket()
    }

    var body: some View {
        Button(action: oge.ac) { etiket }
            .kitaplikOgesi(oge)
            .kitaplikMenusu(oge)
    }
}

extension View {
    /// Metni açan düğmenin erişilebilirliği: etiket, ipucu ve eylemler; web metninde fare ipucu kaynağın sunucusu.
    func kitaplikOgesi(_ oge: KitaplikBaglami.Oge) -> some View {
        accessibilityLabel(oge.erisimEtiketi)
            .accessibilityHint("Okumak için aç")
            .accessibilityActions {
                if let kaynak = oge.kaynak {
                    Button("Kaynağı aç") { NSWorkspace.shared.open(kaynak) }
                }
                Button("Sil", action: oge.sil)
            }
            .modifier(KaynakIpucu(sunucu: oge.kaynak?.host()))
    }

    /// Metnin sağ tık menüsü: Aç, Kaynağı aç, Sil.
    func kitaplikMenusu(_ oge: KitaplikBaglami.Oge) -> some View {
        contextMenu {
            Button("Aç", systemImage: "book.pages", action: oge.ac)
            if let kaynak = oge.kaynak {
                Button("Kaynağı aç", systemImage: "safari") { NSWorkspace.shared.open(kaynak) }
            }
            Divider()
            Button("Sil", systemImage: "trash", role: .destructive, action: oge.sil)
        }
    }
}

/// "Asıl · %71 / Kolay · %88" seçimi; metnin kolay sayfası yoksa boş. Metni açmaz, yalnız sürümü değiştirir.
struct KitaplikSurumSecimi: View {
    let oge: KitaplikBaglami.Oge

    var body: some View {
        if oge.kolayVar {
            SurumSecimi(kolay: oge.kolaySecili, asilYuzde: oge.asilYuzde, kolayYuzde: oge.kolayYuzde,
                        hazirlaniyor: false, bicim: .kart, sec: oge.surumSec)
                .transition(.opacity)
        }
    }
}

/// Kaynak sunucusunun ipucu (`.help`); adressiz metinde ipucu yok.
private struct KaynakIpucu: ViewModifier {
    let sunucu: String?

    func body(content: Content) -> some View {
        if let sunucu {
            content.help(Text(verbatim: sunucu))
        } else {
            content
        }
    }
}

/// Tuvaldeki çubuk: 8 pt yükseklik, 4 pt köşe, iz mürekkep %8, dolgu tarama yeşili; sağda 13 pt yarı
/// kalın "%x anlıyorsun". Dolgu ilk görünüşte yay ile 0'dan büyür; "Hareketi azalt"ta yalnız belirir.
struct AnlayisCubugu: View {
    let yuzde: Int
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var gorundu = false

    /// Tarama yeşili `#4F9D69` (iki görünümde de aynı).
    private static let dolgu = Color(nsColor: NSColor(onaltilik: 0x4F9D69))
    private let sekil = RoundedRectangle(cornerRadius: 4, style: .continuous)

    var body: some View {
        HStack(spacing: 10) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    sekil.fill(Tema.Renk.ayirici)
                    sekil.fill(Self.dolgu)
                        .frame(width: g.size.width * CGFloat(gorundu || hareketiAzalt ? min(max(yuzde, 0), 100) : 0) / 100)
                        .opacity(gorundu ? 1 : 0)
                }
            }
            .frame(height: 8)
            Text(verbatim: "%\(yuzde) anlıyorsun")
                .font(Tema.Yazi.arayuz(13, .semibold))
                .monospacedDigit()
                .foregroundStyle(Tema.Renk.murekkep)
                .contentTransition(.numericText(value: Double(yuzde)))
                .lineLimit(1)
                .fixedSize()
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: yuzde)
        .onAppear {
            withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { gorundu = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "%\(yuzde) anlıyorsun"))
    }
}
#endif
