#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık baloncuğun bağlı olduğu sözcük (Oku ekranı baloncuğu bunun üstüne koyar).
struct BaloncukCapasi: PreferenceKey {
    struct Deger {
        let parca: Int
        let capa: Anchor<CGRect>
        /// Sözcük kutusunun üst kenarından yukarıda resmin kapladığı yer; resimsiz biçimde 0.
        let resimPayi: CGFloat
    }

    static var defaultValue: Deger? { nil }
    static func reduce(value: inout Deger?, nextValue: () -> Deger?) {
        value = value ?? nextValue()
    }
}

extension EnvironmentValues {
    /// Çizilen okuma metninin ölçüleri: vurgu kutuları (fare, okunan sözcük, cümle) yazı tipinin boş payını buradan bilir.
    @Entry var okumaOlculeri = OkumaOlculeri(yazi: OkumaOlculeri.varsayilan)
}

/// Sesli okunan sözcüğün sınırları (Oku ekranı otomatik kaydırmayı buna göre yapar) ve kaydırma hedefi.
struct OkunanCapasi: PreferenceKey {
    /// Okunan sözcüğün arkasındaki işaretin kimliği (`ScrollViewReader.scrollTo`). Resimlerin `Int`
    /// kimlikleriyle karışmasın diye ayrı bir dize.
    static let kimlik = "okunan-sozcuk"
    static var defaultValue: Anchor<CGRect>? { nil }
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// Metindeki bir sözcük. Çözülmüş sözcük bir düğmedir: tıklayınca kartı açılır, fareyle üstüne
/// gelince yumuşak bir vurgu ve el imleci görünür; resimli sözcükte 0,6 sn beklenince cam baloncuk
/// açılır (baloncuğu Oku ekranı çizer). Sağ tık menüsü "Cümleyi çevir" ve "Buradan dinle" der.
///
/// Resim bu görünümün parçası değildir (`SozcukResmi`, düzen yerleştirir): sözcük ve satır resim
/// gelmeden önce de sonra da aynı yerdedir.
struct SozcukGorunumu: View {
    let parca: OkumaParcasi
    let olcu: OkumaOlculeri
    let bicim: OkuMetniBicimi
    /// VoiceOver etiketi (sondaki noktalama dahil).
    let etiket: String
    /// Fare sözcükte ya da resminde (sayfanın durumu).
    let etkin: Bool
    let baloncukAcik: Bool
    /// Sesli okunan sözcük: arkasında mavi yumuşak vurgu.
    let okunuyor: Bool
    /// Kartı yanda açık olan sözcük.
    let secili: Bool
    /// Fare olayları buraya gider; durum sayfadan gelir.
    let fare: OkumaFaresi
    let tikla: () -> Void
    /// Çeviri baloncuğu bu sözcüğe çapalı.
    var ceviriCapasi = false
    /// Sözcük açık çevirinin cümlesinde: cümle vurgusu (sayfa tek katmanda çizer) bu sözcüğü kapsar.
    var cumlede = false
    /// Sözcüğün arkasında eş/zıt izi var: seçiliyken üstüne ikinci bir ton binmez, izin çevresi çizilir (`CiftIzleri`).
    var izli = false
    /// Sağ tık menüsü; nil: menü yok (kart açık).
    var menu: SozcukMenusu? = nil

    /// Resmin çerçevesiyle birlikte dış ölçüsü; resimsiz sözcükte nil.
    static func resimBoyutu(_ parca: OkumaParcasi, _ olcu: OkumaOlculeri) -> CGFloat? {
        parca.resim == nil ? nil : olcu.resim(parca.resimBoyutu ?? 44) + 2 * olcu.cerceve
    }

    var body: some View {
        // Çözüm gelmeden de her sözcük tıklanır (kart yüzey biçiminden açılır).
        Group {
            if parca.kartAnahtari == nil {
                yazi.accessibilityLabel(Text(etiket))
            } else {
                dugme
            }
        }
        .background { OkunanVurgusu(gorunur: okunuyor) }
        .anchorPreference(key: OkunanCapasi.self, value: .bounds) { okunuyor ? $0 : nil }
        .anchorPreference(key: CeviriCapasi.self, value: .bounds) { ceviriCapasi ? $0 : nil }
        .anchorPreference(key: CumleVurgusuCapalari.self, value: .bounds) { cumlede ? [$0] : [] }
        // Menü yalnız sözcükte; boş içerik menüyü kapatır.
        .contextMenu {
            if let menu, parca.kelimeMi {
                Button(action: menu.cevir) { Label("Cümleyi çevir", systemImage: "translate") }
                Button(action: menu.dinle) { Label("Buradan dinle", systemImage: "speaker.wave.2") }
            }
        }
        // VoiceOver: aynı iki eylem sözcüğün eylemleri arasında.
        .accessibilityActions {
            if let menu, parca.kelimeMi {
                Button("Cümleyi çevir", action: menu.cevir)
                Button("Buradan dinle", action: menu.dinle)
            }
        }
    }

    private var yazi: some View {
        Text(parca.metin)
            .font(Tema.Yazi.okuma(olcu.yazi, agirlik: bicim.agirlik))
            .tracking(bicim.harfAraligi * olcu.yazi)
            .foregroundStyle((secili ? bicim.secili?.yazi : nil) ?? bicim.renk ?? Tema.Renk.murekkep)
            .lineLimit(1)
            .fixedSize()
    }

    /// Resimli sözcüğün altındaki ince çizgi (resmi satırda değil kenarda duran biçimlerde), sözcüğün renginde.
    private var altCizgi: CGFloat? {
        parca.resim != nil && (!secili || bicim.secili?.altCizgi ?? true) ? bicim.altCizgi : nil
    }

    private var dugme: some View {
        Button {
            fare.tiklandi(parca.id)
            tikla()
        } label: {
            yazi
                .contentShape(Rectangle())
                .overlay(alignment: .bottom) {
                    if let altCizgi {
                        Rectangle()
                            .fill(Tema.Renk.halkaDolgusu(SozcukGorunumu.halka(parca)))
                            .frame(height: altCizgi)
                            .offset(y: -max(olcu.altBosluk - 1, 0))
                            .accessibilityHidden(true)
                    }
                    if parca.ayrikParcacik {
                        NoktaliCizgi()
                            .stroke(Tema.Renk.notr, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0, 4.5]))
                            .frame(height: 2)
                            .padding(.horizontal, 2)
                            .offset(y: 1)
                            .accessibilityHidden(true)
                    }
                }
        }
        .buttonStyle(SozcukDugmesi(vurgu: SozcukGorunumu.vurguRengi(parca), etkin: etkin || baloncukAcik,
                                   secili: secili && !(izli && bicim.secili == nil), bicim: bicim.secili))
        .onHover { fare.sozcuk(parca.id, $0, resimli: parca.resim != nil) }
        .pointerStyle(.link)
        .anchorPreference(key: BaloncukCapasi.self, value: .bounds) {
            baloncukAcik ? BaloncukCapasi.Deger(parca: parca.id, capa: $0, resimPayi: resimPayi) : nil
        }
        .accessibilityAddTraits(secili ? .isSelected : [])
        .accessibilityLabel(Text(etiket))
        .accessibilityHint(Text(parca.resim == nil ? "" : "resimli kelime"))
    }

    private var resimPayi: CGFloat {
        guard bicim.resim != .yok, let b = SozcukGorunumu.resimBoyutu(parca, olcu) else { return 0 }
        return max(b - olcu.resimAltKenari, 0)
    }

    /// Fare vurgusunun rengi: halka renginin tek tonu (`halkaRengi`); nötr sözcükte mürekkep.
    static func vurguRengi(_ parca: OkumaParcasi) -> Color {
        let halka = SozcukGorunumu.halka(parca)
        return halka == .notr ? Tema.Renk.murekkep : Tema.Renk.halkaTonu(halka)
    }

    /// Sözcüğün renk dili (§5.4): kartla, baloncukla ve kasabayla aynı karar; sayılabilirlik kart varsa
    /// kartındır (`resimliMetin`).
    static func halka(_ parca: OkumaParcasi) -> HalkaRengi {
        halkaRengi(sayilabilirlik: parca.sayilabilirlik, duzensiz: parca.duzensiz, tur: parca.tur)
    }
}

/// Sesli okunan sözcüğün vurgusu: mavi (`Tema.Renk.de`) %14 (koyuda %24) dolgu, 6 pt köşe, yatayda 3 pt taşar
/// (fare vurgusuyla aynı kutu). Yay ile gelir ve gider (`response 0.18`); "Hareketi azalt"ta animasyonsuz.
/// Okunan sözcükte kaydırma hedefi işaretini de taşır. Hikâye altyazısı da aynı vurguyu kullanır.
struct OkunanVurgusu: View {
    let gorunur: Bool
    /// Yazı kâğıtta değil pencere zemininde (Hikâye altyazısı): vurgu zemin yazısının renginde.
    var zeminde = false
    @Environment(\.okumaOlculeri) private var olcu
    @Environment(\.colorScheme) private var renkDuzeni
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(zeminde ? Tema.Renk.zeminYazi.opacity(0.16)
                  : Tema.Renk.de.opacity(renkDuzeni == .dark ? 0.24 : 0.14))
            .padding(.horizontal, -3)
            .padding(.top, olcu.vurguUst)
            .padding(.bottom, olcu.vurguAlt)
            .opacity(gorunur ? 1 : 0)
            .animation(hareketiAzalt ? nil : Animation.spring(response: 0.18), value: gorunur)
            .overlay {
                if gorunur { Color.clear.id(OkunanCapasi.kimlik) }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Sözcüğün üstündeki yuvarlak resim. `AkisDuzeni` yerleştirir ve boyutunu önerir (çakışmada
/// küçülebilir; sıfır önerilirse gizlidir). Tıklama ve fare sözcükle aynıdır; tek tıklama hedefi.
/// Saydamlık kelimenin durumundan (`resimSaydamligi`, K2: oturan kelimede 0,55); değişim yay ile,
/// "Hareketi azalt"ta solma.
struct SozcukResmi: View {
    let parca: OkumaParcasi
    let bicim: OkuMetniBicimi.Resim
    /// Çerçeveli resmin kâğıdı; nil: krem.
    var kagit: Color? = nil
    var golge = true
    let fare: OkumaFaresi
    let tikla: () -> Void
    @State private var geldi = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        GeometryReader { g in
            let dis = g.size.width.rounded()
            let boyut = dis - 2 * bicim.cerceve
            if boyut >= 8 {
                resim(boyut)
                    .frame(width: dis, height: dis)
                    .contentShape(bicim.sekil.sekil())
                    .onHover { fare.resim(parca.id, $0) }
                    .onTapGesture {
                        fare.tiklandi(parca.id)
                        tikla()
                    }
                    .pointerStyle(.link)
            }
        }
        .opacity(parca.resimSaydamligi)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: parca.resimSaydamligi)
        .accessibilityHidden(true)
    }

    /// Resim ve çevresinde sözcüğün renginde halka ya da çerçeve. Çerçeve resimle birlikte görünür: resmi (henüz)
    /// diskte olmayan sözcüğün üstünde boş halka durmaz.
    @ViewBuilder
    private func resim(_ boyut: CGFloat) -> some View {
        switch bicim {
        case .daire(let halka) where halka <= 0:
            SVGResmi(parca.resim, boyut: boyut, yerTutucu: false)
        case .daire, .kare, .yok:
            SVGResmi(parca.resim, boyut: boyut, cerceve: false, yerTutucu: false, sekil: bicim.sekil,
                     kagit: kagit, bitti: { geldi = $0 })
                .background {
                    if geldi {
                        bicim.sekil.sekil(pay: bicim.cerceve)
                            .fill(Tema.Renk.resimHalkasi(SozcukGorunumu.halka(parca)))
                            .padding(-bicim.cerceve)
                            .shadow(color: Color.black.opacity(golge ? 0.12 : 0), radius: 2, y: 1)
                            .transition(.opacity)
                    }
                }
        }
    }
}

/// Sözcük düğmesi: tuvaldeki yumuşak vurgu (halka renginde %10, köşe 6), basılınca koyulaşır.
/// Vurgu yazı kutusunun 4 pt üstünden başlar ve 3 pt yanlara taşar; düzeni etkilemez.
private struct SozcukDugmesi: ButtonStyle {
    let vurgu: Color
    let etkin: Bool
    let secili: Bool
    let bicim: OkuMetniBicimi.Secili?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background { Zemin(b: self, basili: configuration.isPressed) }
            .animation(Tema.Hareket.dokunus, value: etkin)
            .animation(Tema.Hareket.solma, value: secili)
            .animation(Tema.Hareket.dokunus, value: configuration.isPressed)
    }
}

private struct Zemin: View {
    let b: SozcukDugmesi
    let basili: Bool
    @Environment(\.okumaOlculeri) private var olcu

    private var ton: Color {
        if b.secili { return b.bicim?.zemin ?? b.vurgu.opacity(0.20) }
        return b.vurgu.opacity(basili ? 0.18 : (b.etkin ? 0.10 : 0))
    }

    var body: some View {
        let bicim = b.secili ? b.bicim : nil
        RoundedRectangle(cornerRadius: bicim?.kose ?? 6, style: .continuous)
            .fill(ton)
            .padding(.horizontal, -(bicim?.pay ?? 3))
            .padding(.top, olcu.vurguUst - (bicim?.ust ?? 0))
            .padding(.bottom, olcu.vurguAlt - (bicim?.alt ?? 0))
    }
}

/// Ayrık parçacığın altındaki noktalı çizgi: dikdörtgenin ortasından geçen yatay çizgi (Oku ve Hikâye altyazısı).
struct NoktaliCizgi: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + 1, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX - 1, y: rect.midY))
        return p
    }
}

/// Resimli sözcüğün üstünde 0,6 sn beklenince açılan cam baloncuk (tuvaldeki baloncuk; Kart'la
/// uyumlu): 150 pt resim, halka renginde (`halkaRengi`; iki türlüde ikiye bölünmüş) 4 pt halka, İngilizce
/// sözcük ve yanında "a/an" / "some" / "≠" işareti, "Hatırladın mı?". Türkçe anlam yoktur.
struct BaloncukGorunumu: View {
    let parca: OkumaParcasi

    static let genislik: CGFloat = 188
    /// Yerleşim kararı için tahmini yükseklik (resim + halka + iki satır + iç boşluk).
    static let tahminiYukseklik: CGFloat = 256

    private var halka: HalkaRengi { SozcukGorunumu.halka(parca) }

    var body: some View {
        VStack(spacing: 8) {
            SVGResmi(parca.resim, boyut: 150, cerceve: false)
                .padding(4)
                .background(Circle().fill(Tema.Renk.halkaDolgusu(halka)))
                .shadow(color: Tema.Renk.halkaTonu(halka).opacity(0.22), radius: 10, y: 6)
            VStack(spacing: 3) {
                baslik
                // Dar baloncukta iki dengeli satır (tek satıra sığmaz; kendiliğinden bölünse
                // ikinci satırda yalnız iki sözcük kalırdı).
                Text("Hatırladın mı?\nTıkla, kart açılsın.")
                    .font(Tema.Yazi.arayuz(12))
                    .foregroundStyle(Tema.Renk.soluk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(1)
                    .fixedSize()
            }
        }
        .padding(.top, 15)
        .padding(.horizontal, 12)
        .padding(.bottom, 14)
        .frame(width: Self.genislik)
        .camYuzey(RoundedRectangle(cornerRadius: Tema.Kose.yuzey, style: .continuous))
        .shadow(color: Color.black.opacity(0.16), radius: 24, y: 12)
        .accessibilityElement(children: .combine)
    }

    /// İngilizce sözcük (Fraunces 19) ve renkliyse yanında yazılı işaret (renk körlüğü).
    private var baslik: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(parca.anahtar?.lemma ?? parca.metin)
                .font(Tema.Yazi.baslik(19, agirlik: 600))
                .foregroundStyle(Tema.Renk.murekkep)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .environment(\.locale, Locale(identifier: "en"))
            if halka != .notr {
                HalkaIsareti(halka: halka, boyut: 12)
                    .layoutPriority(1)
            }
        }
    }
}
#endif
