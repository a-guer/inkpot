#if os(macOS)
import Foundation
import InkpotCore
import SwiftUI

// Açık bölümün temadan bağımsız ömrü. Her temanın kabuğu ayrı bir görünüm türüdür: tema değişince içindeki bölüm yeniden
// kurulur, `@State`'i silinir, `onAppear` ve `onDisappear`'ı çalışır. Bölüme gerçekten girip çıkınca olması gerekenler
// (sayfa ziyareti, sesin durması, ziyaret tarihi) ve kaybolmaması gerekenler (sayfanın modeli, okuma yeri, yürüyüşün
// kartı) bu yüzden kabuğun dışında, buradadır.

/// Bölümlerin tema değişince de süren durumu. `AnaGorunum` tutar, ortamdan okunur.
@MainActor
@Observable
final class BolumOturumu {
    // Oku

    /// Metin başına açık sayfanın modeli, en çok iki metin: metinden metne geçerken solan görünüm kendi modelini çizer.
    @ObservationIgnored private var modeller: [SayfaModeli] = []

    /// Açık sayfanın modeli; sayfa değişince yenisi kurulur. Görünümün gövdesinden çağrılır, çizimi tetiklemez.
    func model(_ metin: Metin, sayfa: Int, durum: UygulamaDurumu) -> SayfaModeli {
        if let m = modeller.first(where: { $0.metinID == metin.id && $0.sayfa == sayfa }) { return m }
        let yeni = SayfaModeli(metin: metin, sayfa: sayfa, durum: durum)
        modeller.removeAll { $0.metinID == metin.id }
        modeller = Array(modeller.suffix(1)) + [yeni]
        return yeni
    }

    // Hikâye

    /// "Türkçesini göster" açık mı: her girişte kapalı başlar, diske yazılmaz. Ekran görüntüsü `hikaye-turkce` açık başlar.
    var hikayeTurkce = BolumOturumu.hikayeTurkceBasi

    fileprivate static var hikayeTurkceBasi: Bool { Baslatma.simdiki.hikayeZorlamasi == .turkce }

    // Akşam yürüyüşü

    /// Her cevapta artar: kartın kimliği. Aynı kart hemen yeniden gelse de (tek kart kaldıysa) giden kart kayarak çıkar,
    /// gelen sağdan girer.
    var kartSirasi = 0
    /// Son "Göster"in anı (sistem çalışma süresi): hemen ardından gelen düğme cevabı yok sayılır.
    @ObservationIgnored var gosterimAni: TimeInterval? = nil
    /// Sesten yönünde kelimesi kendiliğinden çalınmış son kart (`kartSirasi`). Düzen değişmesi (`ViewThatFits`, tema) aynı
    /// kartı yeniden çaldırmaz; kart yeniden gelirse (yeni sıra) yine çalar.
    @ObservationIgnored var calinanKart: Int? = nil

    fileprivate func yuruyustenCikildi() {
        gosterimAni = nil
        calinanKart = nil
    }

    // Kasaba

    /// Caddede yürünen yer.
    @ObservationIgnored var kasabaYuruyus = 0.0
    /// Bu girişte yeni evler yerleşti (bir kez).
    @ObservationIgnored var kasabaYerlesti = false

    fileprivate func kasabadanCikildi() {
        kasabaYuruyus = 0
        kasabaYerlesti = false
    }
}

/// Açık bölümün görünmez sürücüsü: `TemaKabugu`nun yanında durur, yalnız bölüm (ya da metin) gerçekten değişince ya da ana
/// düzen kalkınca (İlk açılış) yenilenir.
struct BolumSurucusu: View {
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum

    var body: some View {
        ZStack {
            switch durum.bolum {
            case .oku(let id):
                if let metin = durum.metinler.first(where: { $0.id == id }) {
                    OkumaSurucusu(metin: metin)
                        .id(id)
                        .transition(.identity)
                }
            case .hikaye:
                Bekci(girince: { oturum.hikayeTurkce = BolumOturumu.hikayeTurkceBasi }, cikinca: hikayedenCik)
                    .transition(.identity)
            case .yuruyus:
                // Yürüyüş başka yoldan kapanırsa (kenar çubuğu, menü) kart sesi taşmaz.
                Bekci(cikinca: {
                    durum.seslendirici.kelimeyiDurdur()
                    oturum.yuruyustenCikildi()
                })
                .transition(.identity)
            case .kasaba:
                Bekci(cikinca: {
                    KasabaGorunumu.ziyaretiYaz(durum)
                    oturum.kasabadanCikildi()
                })
                .transition(.identity)
            case .kitaplik:
                EmptyView()
            }
        }
        .frame(width: 0, height: 0)
        .accessibilityHidden(true)
    }

    /// Bölümden çıkınca okuma durur ve rehber kapanır.
    private func hikayedenCik() {
        durum.seslendirici.durdur()
        if durum.sesRehberiYeri != nil { durum.sesRehberiYeri = nil }
    }

    private struct Bekci: View {
        var girince: () -> Void = {}
        let cikinca: () -> Void

        var body: some View {
            Color.clear
                .onAppear(perform: girince)
                .onDisappear(perform: cikinca)
        }
    }
}
#endif
