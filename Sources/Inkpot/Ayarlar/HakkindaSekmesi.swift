#if os(macOS)
import AppKit
import InkpotCore
import SwiftUI

/// Ayarlar'ın Hakkında sekmesi: sürüm; hazır metinlerin, sesin, kelime listelerinin ve yazı tiplerinin kaynakları ve
/// lisansları. Metinler bölümü metinlerin lisansı gereği buradadır. Satıra basınca kaynağın sayfası tarayıcıda açılır.
struct HakkindaSekmesi: View {
    @Environment(UygulamaDurumu.self) private var durum: UygulamaDurumu?
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @State private var kaynaklarAcik = false

    private var kaynaklar: [KaynakSayisi] {
        guard let durum else { return [] }
        return Self.kaynakSayilari(yol: durum.yolListesi, hazir: durum.hazirDizin?.liste ?? [])
    }

    var body: some View {
        let kaynaklar = self.kaynaklar
        return Form {
            kimlik
            Section {
                ForEach(Self.metinNotlari, id: \.self) { paragraf($0) }
                if durum?.ikizSayilari?.ornek == true { paragraf("Bu kopyada yalnız örnek metinler var.") }
                if !kaynaklar.isEmpty {
                    DisclosureGroup(isExpanded: $kaynaklarAcik) {
                        sayilar(kaynaklar)
                    } label: {
                        Text("Metin sayıları · \(kaynaklar.count) kaynak")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                }
            } header: {
                Text("Metinler")
            }
            Section {
                VStack(alignment: .leading, spacing: 2) {
                    ad("Mac'in sesleri", ek: "Apple")
                    aciklama("Kelimeleri ve Dinle'yi Mac'inde yüklü İngilizce sesler okur; ses bu Mac'te üretilir.")
                }
                .accessibilityElement(children: .combine)
            } header: {
                Text("Ses")
            }
            Section {
                ForEach(Self.listeler) { kaynakSatiri($0) }
            } header: {
                Text("Kelime listeleri")
            }
            Section {
                yazilar
            } header: {
                Text("Yazı tipleri")
            } footer: {
                Text("Hepsi SIL Open Font License 1.1 ile dağıtılır; telif hakkı her birinin proje yazarlarınındır.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .ayarSekmesi()
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: kaynaklarAcik)
        .task {
            await durum?.sayilariYukle()
            await durum?.ikizHazir()
            await durum?.hazirListeyiYukle()
        }
    }

    // MARK: Parçalar

    private var kimlik: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "Inkpot")
                    .font(Tema.Yazi.baslik(28))
                    .accessibilityAddTraits(.isHeader)
                Text("Kelimeleri okurken, resimleriyle öğreten İngilizce okuma uygulaması.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Sürüm \(UygulamaDurumu.uygulamaSurumu)")
                    .font(.system(size: 12))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            .padding(.vertical, 4)
        }
    }

    private func paragraf(_ metin: String) -> some View {
        Text(verbatim: metin)
            .font(.system(size: 12.5))
            .lineSpacing(2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Kaynaklar çoktan aza, iki sütun.
    private func sayilar(_ kaynaklar: [KaynakSayisi]) -> some View {
        let sutun = GridItem(.flexible(), spacing: 28, alignment: .topLeading)
        return LazyVGrid(columns: [sutun, sutun], alignment: .leading, spacing: 6) {
            ForEach(kaynaklar) { k in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: k.ad)
                        .fixedSize(horizontal: false, vertical: true)
                        .environment(\.locale, Locale(identifier: "en"))
                    Spacer(minLength: 0)
                    Text(verbatim: binlik(k.sayi))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .font(.system(size: 12))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 4)
    }

    private func kaynakSatiri(_ k: Kaynak) -> some View {
        Button {
            guard !(durum?.ekranModu ?? false), let url = URL(string: k.adres) else { return }
            NSWorkspace.shared.open(url)
        } label: {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    ad(k.ad, ek: k.ek)
                    aciklama(k.metin)
                }
                Spacer(minLength: 0)
                CizgiSimge(.disari, 15)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Text(verbatim: k.adres))
        .accessibilityLabel(Text(verbatim: "\(k.ad), \(k.ek). \(k.metin)"))
        .accessibilityHint(Text("Kaynağın sayfası tarayıcıda açılır"))
        .accessibilityAddTraits(.isLink)
    }

    private func ad(_ metin: String, ek: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(verbatim: metin)
                .font(.system(size: 13, weight: .semibold))
            Text(verbatim: ek)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
    }

    private func aciklama(_ metin: String) -> some View {
        Text(verbatim: metin)
            .font(.system(size: 11.5))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Her ad kendi yazısıyla.
    private var yazilar: some View {
        let sutun = GridItem(.flexible(), spacing: 28, alignment: .leading)
        return LazyVGrid(columns: [sutun, sutun], alignment: .leading, spacing: 8) {
            ForEach(Self.yaziTipleri) { y in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(verbatim: y.ad)
                        .font(y.yazi)
                    Spacer(minLength: 0)
                    Text(verbatim: "© \(y.yil)")
                        .font(.system(size: 11.5))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: İçerik

    struct KaynakSayisi: Identifiable, Equatable {
        let ad: String
        let sayi: Int
        var id: String { ad }
    }

    /// Hazır metinlerin kaynakları ve sayıları, çoktan aza. İki listede de olan metin bir kez sayılır; bu uygulama için
    /// yazılanlar sayılmaz.
    static func kaynakSayilari(yol: [YolSatiri], hazir: [HazirSatir]) -> [KaynakSayisi] {
        var gorulen: Set<String> = [], sayac: [String: Int] = [:]
        for (id, kaynak, kendi) in yol.map({ ($0.id, $0.src, $0.kendi) }) + hazir.map({ ($0.id, $0.src, false) })
        where gorulen.insert(id).inserted && !kaynak.isEmpty && !kendi {
            sayac[kaynak, default: 0] += 1
        }
        return sayac.map { KaynakSayisi(ad: $0.key, sayi: $0.value) }
            .sorted { $0.sayi != $1.sayi ? $0.sayi > $1.sayi : $0.ad.localizedStandardCompare($1.ad) == .orderedAscending }
    }

    private struct Kaynak: Identifiable {
        let ad: String
        let ek: String
        let adres: String
        let metin: String
        var id: String { ad }
    }

    private struct YaziTipi: Identifiable {
        let ad: String
        let yil: Int
        let yazi: Font
        var id: String { ad }
    }

    private static let metinNotlari = [
        "Her metnin altında yazarı, kaynağı ve lisansı yazar. Metinler üç türdendir: telif süresi dolmuş eski metinler, ABD kamu "
            + "kurumlarının metinleri ve yazarının Creative Commons ile paylaşıma açtığı metinler.",
        "CC BY-NC-SA lisanslı metinler yalnız ticari olmayan kullanım içindir ve aynı lisansla paylaşılır; o metinlere eklenen "
            + "işaretler, Türkçeler ve alıştırmalar da aynı lisansla kullanılabilir. Metinlere eş ve zıt kelime işaretleri eklendi, "
            + "sayfa numarası gibi artıklar silindi ve birkaç yazım hatası düzeltildi; başka bir şey değiştirilmedi.",
        "Türkçe karşılıkları, seviyeleri ve alıştırmaları Claude hazırladı. Seviyeler tahmindir, resmî bir sınavdan gelmez.",
    ]

    private static let listeler = [
        Kaynak(ad: "FrequencyWords", ek: "CC BY-SA 4.0", adres: "https://github.com/hermitdave/FrequencyWords",
               metin: "Hermit Dave; OpenSubtitles 2018 altyazılarından kelime sıklıkları."),
        Kaynak(ad: "SCOWL ve 12dicts", ek: "Serbest kullanım", adres: "http://wordlist.aspell.net/",
               metin: "Kevin Atkinson ve Alan Beale; listeyi süzen sözlükler ve kelimelerin kök biçimleri."),
    ]

    /// Değişken yazılarda bütün eksenler yazılır: varsayılanları normal ağırlık değildir. Fraunces pakettedir ama hiçbir tema
    /// kullanmaz, kaydı yoktur.
    private static var yaziTipleri: [YaziTipi] {
        let b: CGFloat = 16
        return [
            YaziTipi(ad: "Alegreya Sans", yil: 2013, yazi: Tema.yazi(.alegreya, b)),
            YaziTipi(ad: "Archivo", yil: 2020, yazi: Tema.yazi(.archivo, b, [.wght: 400, .wdth: 100])),
            YaziTipi(ad: "Bricolage Grotesque", yil: 2022, yazi: Tema.yazi(.bricolage, b, [.wght: 400, .opsz: b, .wdth: 100])),
            YaziTipi(ad: "EB Garamond", yil: 2017, yazi: Tema.yazi(.garamond, b, [.wght: 400])),
            YaziTipi(ad: "Figtree", yil: 2022, yazi: Tema.yazi(.figtree, b, [.wght: 400])),
            YaziTipi(ad: "Fraunces", yil: 2018, yazi: .system(size: b, design: .serif)),
            YaziTipi(ad: "Literata", yil: 2017, yazi: Tema.yazi(.literata, b, [.wght: 400, .opsz: b])),
            YaziTipi(ad: "Newsreader", yil: 2020, yazi: Tema.yazi(.newsreader, b, [.wght: 400, .opsz: b])),
            YaziTipi(ad: "Onest", yil: 2021, yazi: Tema.yazi(.onest, b, [.wght: 400])),
            YaziTipi(ad: "Source Serif 4", yil: 2014, yazi: Tema.yazi(.sourceSerif, b, [.wght: 400, .opsz: b])),
        ]
    }
}
#endif
