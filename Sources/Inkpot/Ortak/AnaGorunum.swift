#if os(macOS)
import AppKit
import Combine
import InkpotCore
import SwiftUI

/// Ana pencere: temanın kabuğu (`TemaKabugu`) ve içinde seçili bölüm. Kasaba, Akşam yürüyüşü ve Yol her temada
/// gecedir: kabuk ve içerik koyu görünümle, zemin tam pencere gece sahnesiyle çizilir.
/// Tarama bekliyorsa (ya da ekran modunda `ilk-*`) yerine tam pencere İlk açılış gelir.
struct AnaGorunum: View {
    /// Ekran görüntüsünün ayrı büyük penceresi (`EkranGoruntusu.buyukPencere`): açılış işleri asıl penceredekinde.
    var ekranPenceresi = false
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt
    @Environment(\.openSettings) private var ayarlariAc
    @Environment(\.colorScheme) private var renkDuzeni
    /// Pencerenin boyu: kartın yanda mı kipsel mi duracağı (`kartKipi`) ve temaların yerleşimi.
    @State private var pencere: CGSize = .zero
    /// Bölümlerin tema değişince de süren durumu.
    @State private var oturum = BolumOturumu()

    var body: some View {
        ZStack {
            if !durum.yuklendi || bosKalir {
                // Yükleme bitene dek yalnız yansız zemin (R2-34): ana düzen İlk açılıştan önce bir an
                // görünmesin. `yuklendi` ile İlk açılış kararı aynı adımda kurulur; doğru ekrana doğrudan
                // geçilir.
                Tema.Renk.zemin
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
                    .transition(.opacity)
            } else if durum.ilkAcilisGorunur {
                // İlk açılış: kenar çubuğu olmadan tam pencere; bitince yay ile solarak ana düzene geçilir.
                IlkAcilisGorunumu()
                    // Hep koyu temada cam ilk karede de koyu olsun (pencerenin koyuluğu bir an sonra gelir).
                    .environment(\.colorScheme, TemaDeposu.ortak.secili.hepKoyu ? .dark : renkDuzeni)
                    .transition(.opacity)
            } else {
                anaDuzen
                    .transition(gecis)
            }
        }
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.yuklendi)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: durum.ilkAcilisGorunur)
        .background(PencereAyari(koyu: TemaDeposu.ortak.secili.hepKoyu))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { pencere = $0 }
        .ignoresSafeArea()
        .frame(minWidth: 900, minHeight: 600)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) {
            PencereAyari.tamEkranaGeciyor($0)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)) {
            PencereAyari.tamEkrandanCikti($0)
        }
        // Gün sınırı (04:00) uygulama açıkken geçebilir: öne gelince akşam bugüne göre yenilenir; saat,
        // saat dilimi ya da takvim günü değişince sınır zamanlayıcısı yeniden kurulur (I1). Bu üç bildirim
        // ana iş parçacığı dışında gelebilir: `saatDegisti()` ana aktörde olduğundan ana kuyruğa alınır (R2-35).
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await durum.gunuYenile() }
            // Sistem Ayarları'ndan İngilizce ses indirilip dönüldüyse ses kendiliğinden bulunur.
            durum.seslendirici.sesleriYenile()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemClockDidChange).receive(on: DispatchQueue.main)) { _ in
            durum.saatDegisti()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange).receive(on: DispatchQueue.main)) { _ in
            durum.saatDegisti()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
            durum.saatDegisti()
        }
        .task {
            guard !ekranPenceresi else { return }
            let b = Baslatma.simdiki
            if let klasor = b.svgOlcum, let cikti = b.cikti {
                exit(await SVGOlcum.calistir(klasor: klasor, cikti: cikti))
            }
            await durum.baslat()
            if durum.ekranModu && b.anahtarReddi { durum.anahtarErisimiYok = true }
            if let ekran = b.ekran, let cikti = b.cikti {
                await EkranGoruntusu.al(ekran, cikti: cikti, durum: durum) { ayarlariAc() }
            }
        }
    }

    /// Görüntü ayrı büyük pencereden alınacak: asıl pencere boş kalır (iki okuyucu aynı durumu sürmesin).
    private var bosKalir: Bool { !ekranPenceresi && Baslatma.simdiki.buyukPencere != nil }

    /// Temanın kabuğu ve seçili bölüm; gecede (Kasaba, Akşam yürüyüşü, Yol) arkada tam pencere sahne.
    private var anaDuzen: some View {
        let d = DuzenBaglami(durum: durum, pencere: pencere, hareketiAzalt: hareketiAzalt, ciftAcik: oturum.yol.acikCift != nil)
        let pay = TemaKabugu<EmptyView>.gecePayi(pencere)
        return TemaKabugu(d: d) {
            icerik(d, pay)
                // Boş araç çubuğu yalnız trafik ışıklarını konumlar; içerik üstünde kenar bulanıklığı olmaz.
                .scrollEdgeEffectHidden(true, for: .top)
        }
        .overlay { if d.bolum == .yol { YolKatmani(d: d) } }
        // Kabuğun dışında: tema değişince yalnız görünüm yenilenir, bölümün işleri sürer.
        .background { BolumSurucusu() }
        .environment(oturum)
        .environment(\.kartKipi, d.genis ? .yanda : .kipsel)
        .environment(\.gecePayi, pay)
        .environment(\.geceSahnesi, d.gece)
        .environment(\.colorScheme, d.gece || TemaDeposu.ortak.secili.hepKoyu ? .dark : renkDuzeni)
        // Arka plan yukarıdaki ortamı görmez: ayın yeri için kabuğun payı ayrıca verilir.
        .background { zemin(pay).environment(\.gecePayi, pay).ignoresSafeArea() }
    }

    /// Pencerenin en arkası: temanın düz zemini; üstünde Kasaba'nın ya da yürüyüşün gece sahnesi (kabuğun arkası dahil,
    /// tuvaldeki gibi). Yol sahnesini kendisi çizer: kaydırılan listeyle birlikte yürür.
    private func zemin(_ pay: GecePayi) -> some View {
        ZStack {
            Tema.Renk.zemin
                .accessibilityHidden(true)
            switch durum.bolum {
            case .kasaba:
                KasabaSahnesi(icerikSolu: pay.solu, yananPencere: Sehir.yananSayi(bilinen: durum.kasabaSehir),
                              karanlik: durum.kasabaKaranlik)
                    .transition(.opacity)
            case .yuruyus:
                YuruyusSahnesi(icerikSolu: pay.solu, yananPencere: Sehir.yananSayi(bilinen: durum.kasabaSehir))
                    .transition(.opacity)
            case .oku, .yol, .kitaplik, .hikaye:
                EmptyView()
            }
        }
    }

    /// Ortak kenar çubuğunun (`StandartDuzen`) pencere kenarlarına uzaklığı (trafik ışıkları çubuğun içinde kalsın diye).
    static let kenarPayi: CGFloat = 10
    /// Ortak kabukta içerik alanının pencere solundan uzaklığı: kenar çubuğu ve iki yanındaki pay.
    static let icerikSolu: CGFloat = KenarCubugu.genislik + 2 * kenarPayi

    private func icerik(_ d: DuzenBaglami, _ pay: GecePayi) -> some View {
        ZStack {
            switch durum.bolum {
            case .kitaplik:
                KitaplikGorunumu()
                    .transition(gecis)
            case .oku(let id):
                OkuGorunumu(metinID: id)
                    .id(id)
                    .transition(gecis)
            case .yol:
                YolGorunumu(pay: pay)
                    .transition(gecis)
            case .kasaba:
                KasabaGorunumu(kasaba: durum.kasaba, baslangic: oturum.kasabaYuruyus, yolSonu: pay.yolSonu)
                    .transition(gecis)
            case .yuruyus:
                YuruyusGorunumu()
                    .padding(.top, pay.ust)
                    .padding(.bottom, pay.alt)
                    .transition(gecis)
            case .hikaye:
                HikayeGorunumu()
                    .transition(gecis)
            }
        }
    }

    private var gecis: AnyTransition {
        hareketiAzalt ? .opacity : .opacity.combined(with: .scale(scale: 0.985))
    }
}

/// R3-39: veri klasörü yok, bir geri yüklemenin izi var ve doğrulanmış güvenlik yedeğine dönülemedi. Boş
/// kitaplık açılmaz, hiçbir şey silinmez. Sakin not (`kurtarmaNotu`), "Finder'da göster" (güvenlik yedekleri,
/// yoksa eski klasör ya da hazırlık) ve "Yeniden dene": yeni süreç, bu süreç çıktıktan sonra yeniden dener.
struct KurtarmaGorunumu: View {
    let not: (baslik: String, metin: String)
    let kok: URL
    @State private var aciliyor = false
    @State private var acilamadi = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Finder'da gösterilecek ilk var olan iz; hiçbiri yoksa kökün bulunduğu klasör.
    private var gosterilecek: URL {
        let izler = [GeriYukleme.guvenlikKlasoru(kok: kok), GeriYukleme.eski(kok: kok), GeriYukleme.hazirlik(kok: kok)]
        return izler.first { FileManager.default.fileExists(atPath: $0.path) } ?? kok.deletingLastPathComponent()
    }

    var body: some View {
        BosDurum(simge: "clock.arrow.circlepath", baslik: not.baslik, aciklama: not.metin) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([gosterilecek])
                    } label: {
                        Label("Finder'da göster", systemImage: "folder")
                    }
                    .buttonStyle(.tema(.cam(), zeminde: true, yukseklik: 36, yazi: 13))
                    Button(action: yenidenDene) {
                        HStack(spacing: 8) {
                            if aciliyor { ProgressView().controlSize(.small) }
                            Text("Yeniden dene")
                        }
                    }
                    .buttonStyle(.tema(.dolu, zeminde: true, yukseklik: 36, yazi: 13))
                    .keyboardShortcut(.defaultAction)
                    .disabled(aciliyor)
                    .help("Inkpot kapanıp yeniden açılır ve güvenlik yedeğine dönmeyi yeniden dener")
                }
                if acilamadi {
                    Text("Inkpot kendini yeniden açamadı. Kapatıp açınca yeniden dener.")
                        .font(Tema.Yazi.arayuz(12.5))
                        .foregroundStyle(Tema.Renk.zeminIkincil)
                        .transition(.opacity)
                }
            }
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: acilamadi)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ArkaPlan().ignoresSafeArea() }
        .ignoresSafeArea()
        .frame(minWidth: 900, minHeight: 600)
    }

    private func yenidenDene() {
        aciliyor = true
        acilamadi = false
        Task {
            if await UygulamaDurumu.yenidenAc(veriKoku: Baslatma.simdiki.veriKoku) {
                NSApplication.shared.terminate(nil)
            } else {
                aciliyor = false
                acilamadi = true
            }
        }
    }
}

/// R3-41: geri yükleme onaylandı ama önceki süreç beklenen sürede çıkmadı. Kitaplık açılmaz (iki süreç aynı
/// klasöre yazmasın, onaylanan yükleme sessizce ertelenmesin). "Yeniden dene" eski süreci yeniden bekler ve
/// takası yapar; "Yüklemeden vazgeç" bekleyen yüklemeyi kaldırıp şimdiki kitaplığı açar. Metinler çekirdekten.
struct EskiSurecBeklemeGorunumu: View {
    let yenidenDene: @MainActor () async -> Void
    let vazgec: @MainActor () async -> Bool
    @State private var calisiyor = false
    @State private var vazgecilemedi = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        BosDurum(simge: "hourglass", baslik: eskiSurecBekleniyorNotu.baslik, aciklama: eskiSurecBekleniyorNotu.metin) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Button("Yüklemeden vazgeç") {
                        calis { vazgecilemedi = !(await vazgec()) }
                    }
                    .buttonStyle(.tema(.cam(), zeminde: true, yukseklik: 36, yazi: 13))
                    .disabled(calisiyor)
                    .help("Bekleyen yüklemeyi kaldırır ve şimdiki kitaplığını açar")
                    Button {
                        calis { await yenidenDene() }
                    } label: {
                        HStack(spacing: 8) {
                            if calisiyor { ProgressView().controlSize(.small) }
                            Text("Yeniden dene")
                        }
                    }
                    .buttonStyle(.tema(.dolu, zeminde: true, yukseklik: 36, yazi: 13))
                    .keyboardShortcut(.defaultAction)
                    .disabled(calisiyor)
                    .help("Önceki Inkpot'un kapanmasını yeniden bekler, sonra yedeği yükler")
                }
                if vazgecilemedi {
                    Text(yuklemedenVazgecilemediNotu)
                        .font(Tema.Yazi.arayuz(12.5))
                        .foregroundStyle(Tema.Renk.zeminIkincil)
                        .transition(.opacity)
                }
            }
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: vazgecilemedi)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ArkaPlan().ignoresSafeArea() }
        .ignoresSafeArea()
        .frame(minWidth: 900, minHeight: 600)
    }

    private func calis(_ is_: @escaping @MainActor () async -> Void) {
        guard !calisiyor else { return }
        calisiyor = true
        vazgecilemedi = false
        Task {
            await is_()
            calisiyor = false
        }
    }
}

/// Veri klasörü açılamazsa gösterilen tasarlanmış hata ekranı.
struct AcilisHatasiGorunumu: View {
    let klasor: String

    var body: some View {
        BosDurum(simge: "externaldrive.badge.exclamationmark",
                 baslik: "Veri klasörü açılamadı",
                 aciklama: "Inkpot metinlerini ve resimlerini şu klasörde saklar:\n\(klasor)\nKlasörün yazılabilir olduğundan emin olup uygulamayı yeniden aç.") {
            Button("Çık") { NSApplication.shared.terminate(nil) }
                .buttonStyle(.tema(.cam(), zeminde: true, yukseklik: 36, yazi: 13))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { ArkaPlan().ignoresSafeArea() }
        .ignoresSafeArea()
        .frame(minWidth: 900, minHeight: 600)
    }
}
#endif
