#if os(macOS)
import Accessibility
import InkpotCore
import SwiftUI

/// Alıştırmanın renkleri ve boyu; varsayılanı temanın kâğıdınındır.
struct AlistirmaBicimi {
    var baslik: CGFloat = 22
    /// Başlığın harf aralığı, puntonun katı.
    var baslikAraligi: CGFloat = 0
    var secenek: Color = .clear
    var secenekKenari: Color = Tema.Renk.murekkep.opacity(0.20)
    /// Doğru yanıtın halkası ve dolgusu.
    var dogru: Color = Tema.Renk.sayilabilir
    var dogruZemin: Color = Tema.Renk.sayilabilir.opacity(0.14)
    /// Seçilen yanlış yanıt: kırmızı değildir.
    var secilen: Color = Tema.Renk.murekkep.opacity(0.45)
    /// Açıklamanın yazısı.
    var aciklama: Font = Tema.Yazi.arayuz(14)
}

/// Metnin sonundaki sorular: yanıt seçilince doğrusu ve kısa açıklaması görünür. Puan yoktur, yanlış kırmızı değildir;
/// seçilen yanıt değişmez. `secimler`: soru no → seçilen yanıt.
struct AlistirmaGorunumu: View {
    let sorular: [AlistirmaSorusu]
    let secimler: [Int: String]
    var bicim = AlistirmaBicimi()
    let sec: (Int, String) -> Void

    var body: some View {
        if !sorular.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                Text(verbatim: "Alıştırma")
                    .font(Tema.Yazi.baslik(bicim.baslik))
                    .tracking(bicim.baslikAraligi * bicim.baslik)
                    .foregroundStyle(Tema.Renk.murekkep)
                    .accessibilityAddTraits(.isHeader)
                    .sonuParcasi()
                VStack(alignment: .leading, spacing: 26) {
                    ForEach(sorular) { s in
                        Soru(soru: s, secim: secimler[s.no], bicim: bicim) { sec(s.no, $0) }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: "Alıştırma"))
        }
    }
}

private struct Soru: View {
    let soru: AlistirmaSorusu
    let secim: String?
    let bicim: AlistirmaBicimi
    let sec: (String) -> Void
    /// Klavyeyle gezilen seçenek.
    @FocusState private var odak: Int?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let sonuc = secim.map { Alistirma.denetle(soru, yanit: $0) }
        VStack(alignment: .leading, spacing: 11) {
            SoruMetni(soru: soru, dolu: sonuc != nil, cizgi: bicim.dogru)
                .sonuParcasi()
            SarmaDuzeni(yatay: 8, dikey: 8) {
                ForEach(Array(soru.secenekler.enumerated()), id: \.offset) { i, s in
                    Button { if secim == nil { sec(s) } } label: { Text(verbatim: s) }
                        .buttonStyle(SecenekBicimi(hal: hal(s), b: bicim))
                        .focused($odak, equals: i)
                        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { tus in
                            guard sonuc == nil, tus.modifiers.isDisjoint(with: [.command, .option, .control, .shift]) else {
                                return .ignored
                            }
                            let yon = tus.key == .leftArrow || tus.key == .upArrow ? -1 : 1
                            odak = (i + yon + soru.secenekler.count) % soru.secenekler.count
                            return .handled
                        }
                        .accessibilityLabel(Text(verbatim: hal(s) == .dogru ? "\(s), doğru yanıt" : s))
                        .accessibilityAddTraits(s == secim ? .isSelected : [])
                        .sonuParcasi()
                }
            }
            .environment(\.locale, ingilizceYerel)
            if let sonuc {
                Text(verbatim: sonuc.metin)
                    .font(bicim.aciklama)
                    .lineSpacing(3)
                    .foregroundStyle(Tema.Renk.ikincil)
                    .fixedSize(horizontal: false, vertical: true)
                    .sonuParcasi()
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(y: 6)))
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: secim)
        .onChange(of: secim) { _, yeni in
            if let yeni { AccessibilityNotification.Announcement(AttributedString(Alistirma.denetle(soru, yanit: yeni).metin)).post() }
        }
        .accessibilityElement(children: .contain)
    }

    private func hal(_ s: String) -> SecenekBicimi.Hal {
        guard let secim else { return .acik }
        if s == soru.dogru { return .dogru }
        return s == secim ? .secilen : .kapali
    }
}

/// Soru; boşluğu çizgi olarak görünür, VoiceOver'a "boşluk" denir. Yanıtlanınca doğru sözcük içine yazılır.
private struct SoruMetni: View {
    let soru: AlistirmaSorusu
    let dolu: Bool
    let cizgi: Color

    private static let boyut: CGFloat = 19

    /// Sorunun boşluktan önceki ve sonraki parçaları; boşluk iki ya da daha çok alt çizgidir.
    private var parcalar: [String] {
        soru.soru.split(separator: #/_{2,}/#, omittingEmptySubsequences: false).map(String.init)
    }

    var body: some View {
        let p = parcalar
        p.dropFirst().reduce(Text(verbatim: p.first ?? "")) { Text("\($0)\(bosluk)\(Text(verbatim: $1))") }
            .font(Tema.Yazi.okuma(Self.boyut))
            .lineSpacing(5)
            .foregroundStyle(Tema.Renk.murekkep)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.locale, ingilizceYerel)
            .accessibilityLabel(Text(verbatim: p.joined(separator: dolu ? soru.dogru : " boşluk ")))
    }

    /// Boşluk en az 64 pt: kırılmayan rakam boşlukları. Enleri yazıdan yazıya iki kat değişir, kaç tane olacağı ölçülür.
    private var boslukSayisi: Int {
        let en = Tema.Yazi.en("\u{2007}", Tema.Yazi.okumaCT(Self.boyut), boyut: Self.boyut)
        return InkpotCore.boslukSayisi(enAz: 64, birim: Double(en))
    }

    private var bosluk: Text {
        dolu ? Text(verbatim: soru.dogru).font(Tema.Yazi.okuma(Self.boyut, agirlik: 600)).underline(true, color: cizgi)
            : Text(verbatim: String(repeating: "\u{2007}", count: boslukSayisi)).underline(true, color: Tema.Renk.murekkep.opacity(0.4))
    }
}

/// Seçenek: kapsül (Afiş'te köşeli). Yanıtlanınca doğrusu halkalı ve onaylı, öbürleri soluk.
private struct SecenekBicimi: ButtonStyle {
    enum Hal { case acik, dogru, secilen, kapali }
    let hal: Hal
    let b: AlistirmaBicimi

    func makeBody(configuration: Configuration) -> some View {
        Govde(hal: hal, b: b, etiket: configuration.label, basili: configuration.isPressed)
    }

    private struct Govde<Etiket: View>: View {
        let hal: Hal
        let b: AlistirmaBicimi
        let etiket: Etiket
        let basili: Bool
        @State private var uzerinde = false
        @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

        private var kenar: (renk: Color, en: CGFloat) {
            switch hal {
            case .acik, .kapali: (b.secenekKenari, 1)
            case .dogru: (b.dogru, 1.5)
            case .secilen: (b.secilen, 1.5)
            }
        }

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: min(Tema.Kose.dugme, 19), style: .continuous)
            HStack(spacing: 7) {
                if hal == .dogru {
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
                etiket.multilineTextAlignment(.leading)
            }
            .font(Tema.Yazi.okuma(15.5, agirlik: 500))
            .foregroundStyle(Tema.Renk.murekkep)
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .frame(minHeight: 38)
            .background(hal == .dogru ? b.dogruZemin : b.secenek, in: sekil)
            .background(Tema.Renk.murekkep.opacity(hal == .acik && uzerinde ? 0.06 : 0), in: sekil)
            .overlay(sekil.strokeBorder(kenar.renk, lineWidth: kenar.en).allowsHitTesting(false))
            .contentShape(sekil)
            .opacity(hal == .kapali ? 0.5 : 1)
            .scaleEffect(basili && hal == .acik && !hareketiAzalt ? 0.98 : 1)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
        }
    }
}
#endif
