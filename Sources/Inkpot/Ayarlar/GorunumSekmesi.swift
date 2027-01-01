#if os(macOS)
import InkpotCore
import SwiftUI

/// Ayarlar'ın Görünüm sekmesi: beş temanın küçük canlı önizlemesi, adı ve tek cümlelik açıklaması. Tıklanan tema bütün
/// pencerelerde hemen değişir (0,25 sn çapraz solma) ve saklanır; aynı seçim "Görünüm" menüsündedir. Izgara odaktayken
/// ok tuşları seçimi gezdirir. Örnek kitaplıkta seçim yalnız bellektedir (`TemaDeposu`). Altında metindeki eş ve zıt
/// kelimelerin izleri (⌘E'nin aynısı).
struct GorunumSekmesi: View {
    @Environment(UygulamaDurumu.self) private var durum: UygulamaDurumu?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @FocusState private var odakta: Bool

    private static let sutunSayisi = 3
    private let sutunlar = Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: Self.sutunSayisi)

    var body: some View {
        let secili = TemaDeposu.ortak.secili
        Form {
            Section {
                LazyVGrid(columns: sutunlar, alignment: .leading, spacing: 16) {
                    ForEach(TemaKimligi.allCases) { t in
                        TemaKutusu(tema: t, secili: t == secili) { sec(t) }
                    }
                }
                .padding(.vertical, 8)
                .focusable()
                .focused($odakta)
                .focusEffectDisabled()
                .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { tus in
                    guard let yeni = temaKomsusu(secili, yon: Self.yon(tus.key), sutun: Self.sutunSayisi) else {
                        return .ignored
                    }
                    sec(yeni)
                    return .handled
                }
                .animation(Tema.Hareket.uygun(hareketiAzalt), value: secili)
            } header: {
                Text("Tema")
            } footer: {
                Text("Kasaba ve Akşam yürüyüşü her temada gecedir. Akşam teması açık görünümde de koyu kalır; öbürleri "
                     + "sistemin açık ve koyu görünümünü izler.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let durum {
                Section {
                    Toggle(isOn: Binding(get: { durum.ciftlerGorunur }, set: { durum.ciftlerGorunur = $0 })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Eş ve zıt kelimeler")
                            Text("Metinde birbirinin eşi ya da zıttı olan kelimeleri işaretler. Okurken ⌘E.")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .toggleStyle(.switch)
                } header: {
                    Text("Okuma")
                }
            }
        }
        .ayarSekmesi()
        .onAppear { odakta = true }
    }

    private func sec(_ t: TemaKimligi) { TemaDeposu.ortak.sec(t) }

    private static func yon(_ tus: KeyEquivalent) -> TemaYonu {
        switch tus {
        case .leftArrow: .sol
        case .upArrow: .yukari
        case .downArrow: .asagi
        default: .sag
        }
    }
}

enum TemaYonu: Sendable { case sol, sag, yukari, asagi }

/// Izgarada ok tuşuyla gidilen tema; kenarda nil.
func temaKomsusu(_ t: TemaKimligi, yon: TemaYonu, sutun: Int) -> TemaKimligi? {
    let hepsi = TemaKimligi.allCases
    guard let i = hepsi.firstIndex(of: t) else { return nil }
    let hedef = switch yon {
    case .sol: i - 1
    case .sag: i + 1
    case .yukari: i - sutun
    case .asagi: i + sutun
    }
    return hepsi.indices.contains(hedef) ? hepsi[hedef] : nil
}

/// Önizleme, ad ve açıklama. Seçili kutuda 3 pt vurgu halkası ve onay imi (yalnız renkle anlatılmaz).
private struct TemaKutusu: View {
    let tema: TemaKimligi
    let secili: Bool
    let sec: () -> Void
    @State private var uzerinde = false

    var body: some View {
        Button(action: sec) {
            VStack(alignment: .leading, spacing: 7) {
                TemaOnizleme(tema: tema)
                    .frame(height: 92)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(uzerinde ? 0.28 : 0.12), lineWidth: 1)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Color.accentColor, lineWidth: 3)
                            .padding(-4)
                            .opacity(secili ? 1 : 0)
                    }
                    .padding(.bottom, 3)
                HStack(spacing: 5) {
                    Text(tema.ad)
                        .font(.system(size: 13, weight: .semibold))
                    if secili {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.accentColor)
                            .transition(.opacity)
                    }
                }
                Text(tema.aciklama)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(TemaKutusuBicimi())
        .onHover { u in withAnimation(Tema.Hareket.dokunus) { uzerinde = u } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(tema.ad))
        .accessibilityHint(Text(tema.aciklama))
        .accessibilityAddTraits(secili ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, sec)
    }
}

private struct TemaKutusuBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(Tema.Hareket.dokunus, value: configuration.isPressed)
    }
}
#endif
