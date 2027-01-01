#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının kabuğu: içerik bütün pencereyi kaplar; üstünde sol üstte "Inkpot", ortada cam sekme kapsülü, sağ üstte
/// (söylenecek bir şey varsa) küçük not düğmesi yüzer. Zemin üç büyük daireli düz renktir. Gecede (Yol, Kasaba, Akşam
/// yürüyüşü) aynı üst sıra sahnenin üstünde durur, zemin konağındır.
struct SahneDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    /// Yalnız üst sıra örtülür: sekmelerin altı 74.
    static func gecePayi(_ pencere: CGSize) -> GecePayi { GecePayi(solu: 0, ust: 74, alt: 0) }

    /// Oku ve Kitaplık çerçevelerini bütün pencerede kendileri hesaplar, gece sahneleri `gecePayi`nden kaçar. Hikâye ortak
    /// ekrandır, kendi 26 pt payı vardır.
    private var icerikUstu: CGFloat { d.bolum == .hikaye ? 62 : 0 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if !d.gece {
                SahneZemini(pencere: d.pencere, kitaplik: d.bolum == .kitaplik)
                    .transition(.opacity)
            }
            icerik
                .padding(.top, icerikUstu)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Kipsel kartın örtüsü üst sırayı da kaplar.
                .zIndex(d.kipselKart ? 2 : 0)
            SahneUstSira(d: d)
                .kabukKapali(d, bulanik: true)
                .zIndex(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.sahneZemini, SahneZeminBilgisi(pencere: d.pencere, kitaplik: d.bolum == .kitaplik))
    }
}

// MARK: - Üst sıra

/// "Inkpot", sekmeler ve not düğmesi.
private struct SahneUstSira: View {
    let d: DuzenBaglami
    @State private var notlarAcik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        GeometryReader { g in
            let yer = sahneDuzeni(pencere: g.size, karakter: 0)
            ZStack(alignment: .topLeading) {
                if notlarAcik {
                    // Panelin dışına tıklamak onu kapatır.
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { ac(false) }
                        .accessibilityHidden(true)
                }
                // Dar pencerede beş sekmeye yer açılır.
                if g.size.width >= sahneDarSinir {
                    marka
                        .sahneYeri(yer.marka, .leading)
                }
                SahneSekmeleri(d: d)
                    .sahneYeri(yer.sekmeler)
                notDugmesi
                    .sahneYeri(yer.sagUst, .trailing)
                if notlarAcik, SahneNotu(d) != nil {
                    notlar(yer.sagUst)
                }
            }
        }
        .onChange(of: d.bolum) { ac(false) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Bölümler")
    }

    /// Trafik ışıklarının sağında, onlarla aynı sırada (taslakta x = 94). Işıkların yerini sistem koyar.
    private var marka: some View {
        Text("Inkpot")
            .sahneYazisi(22, 800, sikilik: -0.03)
            .foregroundStyle(Tema.Renk.zeminYazi)
            .lineLimit(1)
            .fixedSize()
            .padding(.leading, 70)
            .allowsHitTesting(false)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var notDugmesi: some View {
        if let not = SahneNotu(d) {
            Button { ac(!notlarAcik) } label: {
                HStack(spacing: 8) {
                    simge(not)
                        .foregroundStyle(not.uyari ? Tema.Renk.het : SahneRenk.vurgu)
                    Text(not.metin).monospacedDigit()
                }
            }
            .buttonStyle(SahneDugmesi(tur: .cam, yukseklik: 44, yatayPay: 16, yazi: 13))
            .fixedSize()
            .help(notlarAcik ? "Notu kapat" : "Notu göster")
            .accessibilityValue(Text(notlarAcik ? "açık" : "kapalı"))
            .transition(.opacity)
        }
    }

    @ViewBuilder
    private func simge(_ not: SahneNotu) -> some View {
        if let ad = not.simge { Image(systemName: ad) } else { CizgiSimge(.kasaba, 16) }
    }

    private func notlar(_ yer: CGRect) -> some View {
        let genislik: CGFloat = 236
        return KenarNotlari(d: d)
            .frame(width: genislik - 24)
            .padding(12)
            .sahneCam(RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .circular), .panel)
            .offset(x: yer.maxX - genislik, y: yer.maxY + 8)
            .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: -6)))
    }

    private func ac(_ acik: Bool) {
        guard acik != notlarAcik else { return }
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { notlarAcik = acik }
    }
}

/// Not düğmesinin yazısı: en gerekli olan önce (bağlantı), sonra sayaç, sonra örnek kitaplık. Söylenecek bir şey yoksa nil.
@MainActor
private struct SahneNotu {
    let metin: String
    /// SF Symbol; nil: Kasaba'nın simgesi.
    let simge: String?
    let uyari: Bool

    init?(_ d: DuzenBaglami) {
        let notVar = KenarNotu.gorunur(d)
        if notVar, !d.durum.ornekModu {
            self.init("Bağlantı gerekli", d.durum.anahtarErisimiYok ? "lock.fill" : "paintbrush.pointed", uyari: true)
        } else if d.kasabada {
            let toplam = kasabaToplami(kasaba: d.durum.kasaba, sehir: d.durum.kasabaSehir)
            self.init("\(binlik(toplam)) kelime", nil)
        } else if !d.durum.oturumKelimeleri.isEmpty {
            self.init("\(d.durum.oturumKelimeleri.count) yeni ev", nil)
        } else if notVar {
            self.init("Örnek kitaplık", "sparkles")
        } else {
            return nil
        }
    }

    private init(_ metin: String, _ simge: String?, uyari: Bool = false) {
        self.metin = metin
        self.simge = simge
        self.uyari = uyari
    }
}

// MARK: - Sekmeler

/// Cam sekme kapsülü; seçili sekme koyu dolgulu, seçim sekmeler arasında kayar.
private struct SahneSekmeleri: View {
    let d: DuzenBaglami
    @Namespace private var secim
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(d: DuzenBaglami) { self.d = d }

    private var dar: Bool { d.pencere.width < sahneDarSinir }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(d.satirlar) { s in
                BolumDugmesi(s) { SahneSekmesi(satir: s, dar: dar) }
                    .buttonStyle(SahneSekmeBicimi(secili: s.secili, dar: dar, alan: secim, hareketiAzalt: hareketiAzalt))
                    .overlay(alignment: .topTrailing) { isaret(s) }
            }
        }
        .padding(6)
        .fixedSize()
        .sahneCam(Capsule(style: .circular))
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.bolum)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.kasaba).rozet)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: d.satir(.hikaye).nokta)
    }

    /// Rozet ve nokta sekmenin köşesinde: sekmelerin eni değişmez.
    @ViewBuilder
    private func isaret(_ s: DuzenBaglami.Satir) -> some View {
        if let n = s.rozet {
            AmberRozet(sayi: n)
                .offset(x: 2, y: -5)
                .allowsHitTesting(false)
                .transition(.opacity)
        } else if s.nokta {
            AmberNokta()
                .offset(x: 0, y: 7)
                .allowsHitTesting(false)
                .transition(.opacity)
        }
    }
}

private struct SahneSekmesi: View {
    let satir: DuzenBaglami.Satir
    let dar: Bool

    var body: some View {
        HStack(spacing: dar ? 7 : 10) {
            CizgiSimge(CizgiSimgesi(satir.id))
            Text(satir.ad)
                .font(Tema.yazi(.onest, 15, [.wght: 600]))
                .lineLimit(1)
        }
    }
}

private struct SahneSekmeBicimi: ButtonStyle {
    let secili: Bool
    let dar: Bool
    let alan: Namespace.ID
    let hareketiAzalt: Bool

    func makeBody(configuration: Configuration) -> some View {
        SahneSekmeGovdesi(b: self, etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct SahneSekmeGovdesi<Etiket: View>: View {
    let b: SahneSekmeBicimi
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false

    var body: some View {
        etiket
            .foregroundStyle(b.secili ? Tema.Renk.dugmeYazi : Tema.Renk.murekkep)
            .padding(.horizontal, b.dar ? 15 : 20)
            .frame(height: 44)
            .background { zemin }
            .contentShape(Capsule(style: .circular))
            .scaleEffect(basili && !b.hareketiAzalt ? 0.97 : 1)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }

    @ViewBuilder
    private var zemin: some View {
        if b.secili, b.hareketiAzalt {
            Capsule(style: .circular).fill(Tema.Renk.dugme)
        } else if b.secili {
            Capsule(style: .circular).fill(Tema.Renk.dugme)
                .matchedGeometryEffect(id: "secili", in: b.alan)
        } else {
            Capsule(style: .circular).fill(Tema.Renk.murekkep.opacity(basili ? 0.12 : (uzerinde ? 0.06 : 0)))
        }
    }
}
#endif
