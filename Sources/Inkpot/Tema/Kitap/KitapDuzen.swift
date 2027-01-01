#if os(macOS)
import InkpotCore
import SwiftUI

/// Açık kitap temasının kabuğu: bordo masada açık bir kitap, sağ kenarında kurdele sekmeler (gezinme), üstte uygulamanın
/// adı ve küçük notlar. Oku ve Kitaplık kitabın sayfalarına yazar (`kitapDuzeni`); Hikâye, hazır kitaplık ve
/// bağlantılar doğrudan masada, Yol, Kasaba ve Akşam yürüyüşü gece sahnesinde durur: orada sekmeler pencerenin sağ kenarından sarkar.
struct KitapDuzen<Icerik: View>: TemaDuzeni {
    let d: DuzenBaglami
    @ViewBuilder let icerik: Icerik
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(BolumOturumu.self) private var oturum

    init(d: DuzenBaglami, @ViewBuilder icerik: () -> Icerik) {
        self.d = d
        self.icerik = icerik()
    }

    /// Üstte ad satırı örtülür; sekmeler sağda çiplerin altında kalır.
    static func gecePayi(_ pencere: CGSize) -> GecePayi { GecePayi(solu: 0, ust: 44, alt: 0) }

    /// Kitap yalnız üstüne yazılacak bir sayfa varken çizilir: silinmiş metnin notu masanın üstünde durur (yazısı
    /// açık renk), hazır kitaplığın kapakları ve bağlantılar masaya serilir.
    private var kitapAcik: Bool {
        switch d.bolum {
        case .kitaplik: oturum.kitaplik.sekme == .metinlerin
        case .oku(let id): d.durum.metinler.contains { $0.id == id }
        case .yol, .kasaba, .yuruyus, .hikaye: false
        }
    }

    var body: some View {
        GeometryReader { g in
            let duzen = KitapDuzeni(pencere: g.size, sekmeSayisi: d.satirlar.count,
                                    seciliSekme: d.satirlar.firstIndex { $0.secili })
            katmanlar(duzen, g.size)
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                .environment(\.kitapDuzeni, duzen)
        }
    }

    private func katmanlar(_ duzen: KitapDuzeni, _ pencere: CGSize) -> some View {
        let hikaye: Bool = d.bolum == .hikaye
        return ZStack(alignment: .topLeading) {
            if kitapAcik {
                KitapYigini(duzen: duzen)
                    .transition(.opacity)
            }
            icerik
                .padding(.top, hikaye ? 40 : 0)
                .padding(.trailing, hikaye ? 64 : 0)
                // Fareyle hep görünen sistem çubuğu masada, sekmelerin arkasından çıkan kara bir şerit olur.
                .scrollIndicators(d.oku ? .automatic : .never)
                .frame(width: pencere.width, height: pencere.height)
                // Kipsel kartın örtüsü sekmelerin de üstüne çıkar.
                .zIndex(d.kipselKart ? 3 : 1)
            KitapUstSatir(d: d)
                .kitapYeri(duzen.ustSatir, .leading)
                .kabukKapali(d, bulanik: true)
                .zIndex(2)
            KitapSekmeleri(d: d, duzen: duzen, kitapta: kitapAcik, pencere: pencere)
                .kabukKapali(d)
                .zIndex(2)
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: kitapAcik)
    }
}
#endif
