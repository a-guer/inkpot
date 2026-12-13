#if os(macOS)
import InkpotCore
import SwiftUI

/// Ayarlar'ın Ses sekmesi: ölçün (İngiliz / Amerikan), İngilizce ses (ad ve kalite), okuma hızı (Yavaş / Normal, K9) ve "Dene".
/// İngilizce ses yoksa ya da yalnız basit ses varsa sekmenin altında satır içi ses rehberi. Örnek ve ekran
/// modunda da gösterilir; değişiklikler yalnız bellekte kalır (`Seslendirici`).
struct SesSekmesi: View {
    @Environment(UygulamaDurumu.self) private var durum: UygulamaDurumu?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        Form {
            if durum?.ornekModu ?? false {
                OrnekNotu(ek: "Ses ve hız burada denenebilir; bu açılışta kaydedilmez.")
            }
            if let s = durum?.seslendirici {
                sesBolumu(s)
                if let rehber = s.rehber {
                    Section {
                        SesRehberiGorunumu(rehber: rehber, olcun: s.olcun, satirIci: true)
                    }
                    .transition(.opacity)
                }
            }
        }
        .ayarSekmesi()
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum?.seslendirici.rehber)
    }

    private func sesBolumu(_ s: Seslendirici) -> some View {
        let liste = s.ingilizceSesler
        return Section {
            Picker("Ölçün", selection: Binding(get: { s.olcun }, set: { s.olcun = $0 })) {
                ForEach([Olcun.gb, Olcun.us], id: \.self) { o in
                    Text(o.ad).tag(o)
                }
            }
            .pickerStyle(.segmented)
            if liste.isEmpty {
                LabeledContent("İngilizce ses") {
                    Text("Yüklü değil")
                        .foregroundStyle(.secondary)
                }
            } else {
                Picker("İngilizce ses", selection: Binding(get: { s.seciliSes?.id ?? "" },
                                                            set: { s.sesTercihi = $0 })) {
                    ForEach(liste) { ses in
                        Text(verbatim: "\(ses.ad) · \(ses.kalite.ad)").tag(ses.id)
                    }
                }
            }
            Picker("Okuma hızı", selection: Binding(get: { s.hiz }, set: { s.hiz = $0 })) {
                ForEach(KonusmaHizi.allCases, id: \.self) { h in
                    Text(h.ad).tag(h)
                }
            }
            .pickerStyle(.segmented)
            HStack(spacing: 10) {
                Spacer(minLength: 8)
                Button {
                    s.dene()
                } label: {
                    Label("Dene", systemImage: "speaker.wave.2")
                        .symbolEffect(.variableColor.iterative, isActive: s.kelimeOkunuyor && !hareketiAzalt)
                }
                .buttonStyle(.glass)
                .disabled(liste.isEmpty)
                .help("Seçili ses ve hızla kısa bir İngilizce cümle okur")
            }
            .frame(minHeight: 30)
        } header: {
            Text("Ses")
        } footer: {
            Text("Dinle, okuduğun sayfayı bu sesle okur. Yavaş, öğrenirken her sözcüğü duymanı kolaylaştırır.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
#endif
