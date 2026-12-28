#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

// Kelime kartının konağı: kartın durumunu (`KartBaglami`) kurar ve temanın kartını (`TemaKarti`) yerine koyar.
//
// Dar pencerede kart kipsel cam katmandır: konak cam zemini, kaydırmayı, kapatma düğmesini, odağı ve yüksekliği verir
// (içerik gelince üst kenar yerinde kalır). Geniş pencerede kart sayfanın yanındadır ve odağı almaz; zeminini ve
// kaydırmasını tema verir. Esc iki yerde de kartı kapatır. Kararlar `KartMantigi`ndedir.

extension EnvironmentValues {
    /// Kartın ölçüleri (`kartOlcusuSec`, yalnız alandan; yandaki kartta `KartOlcu.yanda`): kart ve parçaları aynı ölçüyü
    /// okur. Tema kendi ölçüsünü `.environment(\.kartOlcu, …)` ile verebilir.
    @Entry var kartOlcu: KartOlcu = .normal
    /// Okuyucunun üstünde kipsel kart açık: sayfa ve araç çubuğu kendi içlerinde bulanıklaşır.
    @Entry var kartAcik: Bool = false
    /// Kipsel kartın en çok yüksekliği (pt); 0: ölçülmedi. Alanı tam dolduran kart (Afiş) boyunu bundan alır.
    @Entry var kartAlani: CGFloat = 0
}

// MARK: - Zemin

/// Kipsel kartın arkası: sıcak örtü (zeminin %30'u, üstüne mürekkep %18; koyuda siyah %36). Sayfanın ve
/// araç çubuğunun bulanıklığı kendi içlerindedir (`kartAcik`): SwiftUI `.blur` atadan AppKit tabanlı
/// kaydırma görünümüne ve cama ulaşmaz. Tıklanınca kart kapanır.
struct KartZemini: View {
    let kapat: () -> Void
    @Environment(\.colorScheme) private var renkDuzeni

    var body: some View {
        ZStack {
            Tema.Renk.zemin.opacity(0.30)
            renkDuzeni == .dark ? Color.black.opacity(0.36) : Color.black.opacity(0.16)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: kapat)
        .accessibilityHidden(true)
    }
}

// MARK: - Konak

/// Geniş pencerede sayfanın yanındaki kart. `icerik` verilmezse temanın kartı (`TemaKarti`).
struct YandakiKart<Icerik: View>: View {
    let anahtar: KelimeAnahtari
    let kapat: () -> Void
    @ViewBuilder let icerik: (KartBaglami) -> Icerik

    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var fazla = KelimeKarti.fazlaBaslar

    var body: some View {
        let k = KartBaglami(durum: durum, anahtar: anahtar, yer: .yanda, fazla: $fazla, kapat: kapat)
        icerik(k)
            .environment(\.kartOlcu, .yanda)
            .animation(hareketiAzalt ? Tema.Hareket.solma : Tema.Hareket.yay, value: k.yukleniyor)
            .animation(hareketiAzalt ? Tema.Hareket.solma : Tema.Hareket.yay, value: fazla)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Kelime kartı: \(k.lemma)"))
            .accessibilityAction(.escape, kapat)
    }
}

/// Dar pencerede okuyucunun üstündeki kipsel kart.
struct KelimeKarti: View {
    let anahtar: KelimeAnahtari
    /// Kartın açıldığı alanın yüksekliği: kartın üst kenarı buna göre yerleşir.
    let alanYuksekligi: CGFloat
    let kapat: () -> Void

    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var fazla = KelimeKarti.fazlaBaslar
    @State private var genislik: CGFloat = 0
    /// Kartın ölçülen yüksekliği ve üst kenarı: ilk ölçümde ortalanır, sonra içerik gelince üst kenar
    /// yerinde kalır, kart aşağı uzar (`KartOlcu.ustKonum`). nil: henüz ölçülmedi (ortada).
    @State private var kartYuksekligi: CGFloat = 0
    @State private var ust: CGFloat? = nil
    /// İçeriğin (kaydırma görünümünün içindeki) doğal yüksekliği; 0: henüz ölçülmedi. Kartın yüksekliği
    /// bunun alana kırpılmışıdır (`kartGovdeYuksekligi`).
    @State private var icerikYuksekligi: CGFloat = 0
    @FocusState private var odakta: Bool

    /// Ekran görüntüsü modunda kart "Daha fazla" açık başlayabilir.
    static var fazlaBaslar: Bool {
        let b = Baslatma.simdiki
        return b.ekranModu && (b.ekran?.kartFazlaAcik ?? false)
    }

    var body: some View {
        let k = KartBaglami(durum: durum, anahtar: anahtar, yer: .kipsel, fazla: $fazla, kapat: kapat)
        kart(k)
            // Ölçü seçimi kartın konumundan bağımsız: tüm alan eksi dış paylar. Kutunun üstü
            // `disPay`'de; ölçülünce kart üste hizalanır ve sabit üst kenara kaydırılır.
            .frame(maxHeight: alanYuksekligi > 0 ? max(alanYuksekligi - 2 * KartOlcu.disPay, 0) : .infinity,
                   alignment: ust == nil ? .center : .top)
            .offset(y: KartOlcu.ustKaydirmasi(ust: ust))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: alanYuksekligi) { _, alan in
                kartYuksekligi = kartGovdeYuksekligi
                ust = alan > 0 && kartYuksekligi > 0 ? KartOlcu.ustKonum(alan: alan, kart: kartYuksekligi) : nil
            }
    }

    private var dar: Bool { genislik > 0 && genislik < KartOlcu.darGenislik }

    /// Ölçü (12b düzeltme turu): yalnız alandan ve içerikten bağımsız tahminden; içerik gelince değişmez.
    private var olcuSecimi: KartOlcuSecimi {
        kartOlcusuSec(alan: Double(alanYuksekligi), normalYukseklik: Double(KartOlcu.normalTahmini(dar: dar)),
                      disPay: Double(KartOlcu.disPay))
    }

    private var olcu: KartOlcu { olcuSecimi == .normal ? KartOlcu.normal : KartOlcu.sikisik }

    /// Kartın yüksekliği: içeriğin doğal yüksekliği, alana kırpılmış (aşan kısım kaydırılır). Alan bilinmiyorsa sınır yok.
    private var kartGovdeYuksekligi: CGFloat {
        guard alanYuksekligi > 0 else { return icerikYuksekligi }
        return min(icerikYuksekligi, max(alanYuksekligi - 2 * KartOlcu.disPay, 0))
    }

    /// İçerik yeniden ölçüldü: kartın yüksekliği yayla değişir (ilk ölçümde animasyonsuz), üst kenar kurala göre.
    private func icerikDegisti(_ y: CGFloat) {
        if icerikYuksekligi > 0, y != icerikYuksekligi {
            withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { icerikYuksekligi = y }
        } else {
            icerikYuksekligi = y
        }
        yukseklikDegisti(kartGovdeYuksekligi)
    }

    private func yukseklikDegisti(_ y: CGFloat) {
        kartYuksekligi = y
        defer {
            if durum.ekranModu {
                FileHandle.standardError.write(Data(("ekran: kart yükseklik \(Int(y)) alan \(Int(alanYuksekligi)) "
                    + "üst \(ust.map { "\(Int($0))" } ?? "yok") ölçü \(olcuSecimi.rawValue) "
                    + "içerik \(Int(icerikYuksekligi))\n").utf8))
            }
        }
        guard alanYuksekligi > 0, y > 0 else { return }
        guard let onceki = ust else {
            ust = KartOlcu.ustKonum(alan: alanYuksekligi, kart: y)
            return
        }
        let yeni = KartOlcu.ustKonum(onceki: onceki, alan: alanYuksekligi, kart: y)
        if yeni != onceki {
            withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { ust = yeni }
        }
    }

    /// Cam kart: ölçü alandan bir kez seçilir (`kartOlcusuSec`); içerik her hâlde aynı kaydırma
    /// görünümünün içindedir, kart içeriğin yüksekliğini alana kırparak alır. İçerik gelince ya da "Daha
    /// fazla" açılınca dal değişmez (eski `ViewThatFits` bütün kartı yeni dalda kuruyor, kelime kayıyordu).
    private func kart(_ k: KartBaglami) -> some View {
        let sekil = RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous)
        return KartKaydirmaGovdesi(fazla: fazla, olculdu: icerikDegisti) {
            TemaKarti(k: k)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(height: kartGovdeYuksekligi)
        .environment(\.kartOlcu, olcu)
        .environment(\.kartAlani, max(alanYuksekligi - 2 * KartOlcu.disPay, 0))
        .frame(maxWidth: KartOlcu.enGenis)
        // Kartın boş yerine tıklamak arkadaki zemine geçip kartı kapatmasın.
        .contentShape(sekil)
        .camYuzey(sekil, ton: Tema.Renk.kartCami)
        .overlay {
            sekil.strokeBorder(Color.white.opacity(0.35), lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topTrailing) {
            KartKapatDugmesi(k: k)
                .padding(18)
        }
        .background {
            // Ses rehberi kartın üstündeyken Esc önce onu kapatır (rehber katmanı kendi Esc'ini alır).
            EscDugmesi(etkin: durum.sesRehberiYeri == nil, eylem: kapat)
        }
        .shadow(color: Color.black.opacity(0.22), radius: 45, y: 30)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { genislik = $0 }
        .animation(hareketiAzalt ? Tema.Hareket.solma : Tema.Hareket.yay, value: k.yukleniyor)
        .animation(hareketiAzalt ? Tema.Hareket.solma : Tema.Hareket.yay, value: fazla)
        // Odak kartın içinde: Esc kapatır; kapanınca okuyucu odağı geri alır (←/→).
        .focusable()
        .focusEffectDisabled()
        .focused($odakta)
        .focusSection()
        .onAppear { odakta = true }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Kelime kartı: \(k.lemma)"))
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, kapat)
    }
}

/// Görünmeyen Esc düğmesi: odak nerede olursa olsun çalışır.
struct EscDugmesi: View {
    let etkin: Bool
    let eylem: () -> Void

    var body: some View {
        Button("Kapat", action: eylem)
            .keyboardShortcut(etkin ? KeyboardShortcut.cancelAction : nil)
            .buttonStyle(.plain)
            .focusable(false)
            .opacity(0)
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Kaydırma

/// Kartın içeriğini kaydırır: çubuk yerine üstte ve altta solma ipucu, "Daha fazla" açılınca bölümün başına kayma
/// (`.kartFazlaBasi()` işareti). Yandaki kartta tema kullanır; kipsel kartta kaydırma konağındır, içerik olduğu gibi
/// geçer.
struct KartKaydirma<Icerik: View>: View {
    let k: KartBaglami
    @ViewBuilder let icerik: Icerik

    init(_ k: KartBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.k = k
        self.icerik = icerik()
    }

    var body: some View {
        if k.yer == .kipsel {
            icerik
        } else {
            KartKaydirmaGovdesi(fazla: k.fazla.wrappedValue) { icerik }
        }
    }
}

private struct KartKaydirmaGovdesi<Icerik: View>: View {
    let fazla: Bool
    var olculdu: ((CGFloat) -> Void)? = nil
    @ViewBuilder let icerik: Icerik
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var yukaridaVar = false
    @State private var asagidaVar = false

    private struct Kenarlar: Equatable {
        var ust = false
        var alt = false
    }

    private static var solmaYuksekligi: CGFloat { 48 }

    /// Sığıyorsa kaydırılmaz (`basedOnSize`).
    var body: some View {
        ScrollViewReader { kaydirma in
            ScrollView {
                icerik
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { olculdu?($0) }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.never)
            // Kaydırma her kartta: sistemin kenar efekti değil, aşağıdaki kendi solma ipucumuz.
            .scrollEdgeEffectHidden(true, for: .all)
            .onScrollGeometryChange(for: Kenarlar.self) { g in
                Kenarlar(ust: g.visibleRect.minY > 2, alt: g.visibleRect.maxY < g.contentSize.height - 2)
            } action: { _, yeni in
                withAnimation(Tema.Hareket.solma) {
                    yukaridaVar = yeni.ust
                    asagidaVar = yeni.alt
                }
            }
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: yukaridaVar ? Self.solmaYuksekligi : 0)
                    Rectangle()
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: asagidaVar ? Self.solmaYuksekligi : 0)
                }
            }
            .task {
                // Açık başlayan "Daha fazla": düzen oturunca bölüme kay.
                guard fazla else { return }
                try? await Task.sleep(for: .milliseconds(300))
                kaydirma.scrollTo(KartFazlaBasi.kimlik, anchor: .top)
            }
            .onChange(of: fazla) { _, acik in
                guard acik else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(60))
                    withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
                        kaydirma.scrollTo(KartFazlaBasi.kimlik, anchor: .top)
                    }
                }
            }
        }
    }
}

/// "Daha fazla" bölümünün başının üstündeki işaret: kaydırınca bölüm üst solmanın altında başlar.
private struct KartFazlaBasi: ViewModifier {
    static let kimlik = "dahaFazla"

    func body(content: Content) -> some View {
        content.background(alignment: .top) {
            Color.clear
                .frame(height: 64)
                .alignmentGuide(.top) { d in d[.bottom] }
                .id(Self.kimlik)
        }
    }
}

extension View {
    /// `DahaFazlaBolumu`na konur: "Daha fazla" açılınca kart buraya kayar.
    func kartFazlaBasi() -> some View { modifier(KartFazlaBasi()) }
}
#endif
