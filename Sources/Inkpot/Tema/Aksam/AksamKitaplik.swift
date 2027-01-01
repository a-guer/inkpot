#if os(macOS)
import InkpotCore
import SwiftUI

/// Akşam yolu temasının Kitaplık'ı: her metin rıhtımda bir ev, anlaşılan yüzde kadar penceresi yanık; altında cam
/// levhada adı. Sokağın sonunda hazır kitaplığın kitapçısı. Yerler `AksamKitaplikYerlesimi`nden, manzara kabuktan
/// (`AksamLimani`). Evler pencereye sığmayınca sokak yatay kayar.
struct AksamKitaplik: View {
    let k: KitaplikBaglami
    /// Sokağın görünen kısmı; yalnız eve göre değişir (her kaydırma adımında değil).
    @State private var gorus: AksamSokakGorusu? = nil
    @State private var konum = ScrollPosition(idType: Int.self, x: 0)
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(k: KitaplikBaglami) { self.k = k }

    var body: some View {
        GeometryReader { g in
            sayfa(AksamKitaplikYerlesimi(metinSayisi: k.ogeler.count, boyut: g.size))
        }
    }

    private func sayfa(_ y: AksamKitaplikYerlesimi) -> some View {
        let s = y.sokak
        return ZStack(alignment: .topLeading) {
            if k.ogeler.isEmpty {
                if k.yuklendi {
                    kitapci(y, AksamSahnesi.kitaplik(sokak: s).rihtim.height)
                        .transition(.opacity)
                }
                AksamBosSokak(k: k, yer: y.davet ?? .zero)
                    .transition(.opacity)
            } else {
                sokak(y)
                    .transition(.opacity)
            }
            AksamKitaplikBasligi(k: k, sokak: s, aciklama: k.ogeler.isEmpty || !durumVar)
            if !k.ogeler.isEmpty {
                // Durum ve not açıklama satırının yerinde durur: altında çatılar ve resimler başlar.
                AksamKitaplikDurumu(k: k)
                    .frame(maxWidth: min(620, s.altBaslik.width - (s.kayar ? 100 : 0)), alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .offset(x: s.altBaslik.minX - 6, y: s.altBaslik.minY - 6)
            }
            if s.kayar { oklar(s) }
            AksamGetirme(k: k)
            if k.birakmaHedefi {
                AksamBirakma()
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var durumVar: Bool { AksamKitaplikDurumu.gorunur(k) || k.acilisNotu != nil }

    // MARK: Sokak

    private func sokak(_ y: AksamKitaplikYerlesimi) -> some View {
        let s = y.sokak
        let gorunen = gorunenAralik(y)
        let evler = gorunenler(y, gorunen.evler)
        let rihtim = AksamSahnesi.kitaplik(sokak: s).rihtim.height
        return ScrollView(.horizontal) {
            ZStack(alignment: .topLeading) {
                Color.clear
                    .frame(width: s.icerikGenisligi, height: s.boyut.height)
                    .accessibilityHidden(true)
                // Bütün yansımalar levhaların altında kalsın diye önce.
                ForEach(evler) { e in
                    AksamEvYansimasi(ev: e.ev, yuzde: e.oge.yuzde, taban: s.taban, rihtim: rihtim, alt: s.boyut.height)
                        .offset(x: e.ev.cerceve.minX - AksamEvYansimasi.yanPay, y: s.taban + rihtim)
                }
                // Kitapçı, evler gibi, iki ev öncesinden hazırdır.
                if k.yuklendi, gorunen.kitapci || gorunen.evler.upperBound + 2 > y.evler.count {
                    kitapci(y, rihtim)
                        .transition(.opacity)
                }
                ForEach(evler) { e in
                    AksamMetinEvi(oge: e.oge, ev: e.ev, olcek: s.olcek, baslikSatiri: s.levhaBaslikSatiri)
                        .offset(x: e.ev.cerceve.minX, y: e.ev.cerceve.minY)
                        .transition(.opacity)
                }
            }
        }
        .scrollIndicators(.never)
        .scrollDisabled(!s.kayar)
        .scrollPosition($konum)
        .onScrollGeometryChange(for: AksamSokakGorusu.self) { g in
            let r = y.gorunenler(kayma: g.contentOffset.x)
            return AksamSokakGorusu(
                sira: s.gorunenler(kayma: g.contentOffset.x), evler: r.evler, kitapci: r.kitapci, basta: g.contentOffset.x < 2,
                sonda: g.contentOffset.x + g.containerSize.width > g.contentSize.width - 2)
        } action: { _, yeni in
            gorus = yeni
        }
    }

    /// Dükkân ve sudaki yansıması.
    private func kitapci(_ y: AksamKitaplikYerlesimi, _ rihtim: CGFloat) -> some View {
        let d = y.kitapci, s = y.sokak
        return ZStack(alignment: .topLeading) {
            AksamKitapciYansimasi(d: d, taban: s.taban, rihtim: rihtim, alt: s.boyut.height)
                .offset(x: d.cerceve.minX - AksamKitapciYansimasi.yanPay, y: s.taban + rihtim)
            AksamKitapciDukkani(k: k, d: d, olcek: s.olcek)
                .offset(x: d.cerceve.minX, y: d.cerceve.minY)
        }
    }

    /// Penceredeki evler ve iki yanlarında ikişer komşu (kaydırırken hazır dursunlar).
    private func gorunenler(_ y: AksamKitaplikYerlesimi, _ r: Range<Int>) -> [AksamSokakOgesi] {
        let n = min(k.ogeler.count, y.evler.count)
        let bas = max(0, r.lowerBound - 2)
        let son = min(n, r.upperBound + 2)
        guard bas < son else { return [] }
        return (bas..<son).map { AksamSokakOgesi(oge: k.ogeler[$0], ev: y.evler[$0]) }
    }

    private func gorunenAralik(_ y: AksamKitaplikYerlesimi) -> (evler: Range<Int>, kitapci: Bool) {
        if y.sokak.kayar, let gorus { return (gorus.evler, gorus.kitapci) }
        return y.gorunenler(kayma: 0)
    }

    // MARK: Oklar

    /// Yalnız dikey tekerleği olan fareyle de sokağın sonuna gidilsin.
    private func oklar(_ s: AksamSokagi) -> some View {
        // Alçak pencerede başlık satırındaki sekmelere değmesin.
        let boy: CGFloat = s.boyut.height < 700 ? 30 : 36
        return HStack(spacing: 8) {
            Button { kaydir(-1, s) } label: {
                Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold))
            }
            .disabled(gorus?.basta ?? true)
            .help("Önceki evler")
            .accessibilityLabel(Text("Önceki evler"))
            Button { kaydir(1, s) } label: {
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
            }
            .disabled(gorus?.sonda ?? false)
            .help("Sonraki evler")
            .accessibilityLabel(Text("Sonraki evler"))
        }
        .buttonStyle(AksamDaireBicimi(boyut: boy))
        .padding(.trailing, 24)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .offset(y: s.altBaslik.midY - (boy == 30 ? 13 : 18))
    }

    private func kaydir(_ yon: Int, _ s: AksamSokagi) {
        let r = gorus?.sira ?? s.gorunenler(kayma: 0)
        let adim = max(1, r.count - 2)
        let hedef = min(max(0, r.lowerBound + yon * adim), s.evler.count - 1)
        guard s.evler.indices.contains(hedef) else { return }
        let sinir = max(0, s.icerikGenisligi - s.boyut.width)
        let x = hedef == 0 ? 0 : min(max(0, s.evler[hedef].govde.minX - s.evler[0].govde.minX), sinir)
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { konum.scrollTo(x: x) }
    }
}

/// Sokağın görünen kısmı.
private struct AksamSokakGorusu: Equatable {
    /// Sokaktaki ev yerleri; kitapçınınkiler de sayılır.
    var sira: Range<Int>
    var evler: Range<Int>
    var kitapci: Bool
    var basta: Bool
    var sonda: Bool
}

/// Bir metin ve evi. Kimlik metnindir: başa metin eklenince evler yer değiştirir, karışmaz.
@MainActor
private struct AksamSokakOgesi: Identifiable {
    nonisolated let id: UUID
    let oge: KitaplikBaglami.Oge
    let ev: AksamSokakEvi

    init(oge: KitaplikBaglami.Oge, ev: AksamSokakEvi) {
        id = oge.id
        self.oge = oge
        self.ev = ev
    }
}

// MARK: - Başlık

/// Sokağın başlığı ve açıklaması; başlığın sağında bölümün sekmeleri.
private struct AksamKitaplikBasligi: View {
    let k: KitaplikBaglami
    let sokak: AksamSokagi
    /// Yerinde bir durum ya da not varken açıklama görünmez.
    let aciklama: Bool
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        let s = sokak, bos = k.bos
        ZStack(alignment: .topLeading) {
            HStack(spacing: 20) {
                Text(bos ? "Sokağın henüz boş" : "Bu akşam hangi kapıyı çalalım?")
                    .font(Tema.Yazi.baslik(s.baslikPunto, agirlik: 700))
                    .tracking(-0.02 * s.baslikPunto)
                    .foregroundStyle(Tema.Renk.zeminYazi)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .allowsHitTesting(false)
                // "Hazır kitaplık" ve "Bağlantılar"daki yeriyle aynı (`KitaplikBasligi`).
                KitaplikSekmeleri(k: k, sik: s.baslikPunto < 34)
            }
            .frame(width: s.baslik.width, height: s.baslik.height)
            .offset(x: s.baslik.minX, y: s.baslik.minY)
            Text(bos ? "Getirdiğin her metin burada bir ev olur. Kelimelerini öğrendikçe pencereleri yanar."
                 : "Her ev bir metin. Ne kadar çok pencere yanıyorsa o kadar çok kelimesini biliyorsun.")
                .font(Tema.Yazi.arayuz(s.altBaslikPunto))
                .foregroundStyle(AksamTon.altBaslik)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                // Kayan sokakta sağda oklar durur.
                .frame(width: s.altBaslik.width - (s.kayar ? 100 : 0), height: s.altBaslik.height, alignment: .leading)
                .offset(x: s.altBaslik.minX, y: s.altBaslik.minY)
                .opacity(aciklama ? 1 : 0)
                .animation(Tema.Hareket.uygun(hareketiAzalt), value: aciklama)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Metin getirme

/// Üst satırın sağı: yapıştır, bağlantı, dosya.
private struct AksamGetirme: View {
    let k: KitaplikBaglami

    var body: some View {
        HStack(spacing: 20) {
            KitaplikYapistirDugmesi(k: k)
                .buttonStyle(AksamKapsulBicimi())
            AksamBaglantiDugmesi(k: k)
            Button(action: k.dosyaSec) {
                Label("Metin getir", cizgi: .arti)
            }
            .buttonStyle(AksamKapsulBicimi(yuzey: .sari))
            .help("Metin dosyası ya da e-kitap seç (.txt, .md, .epub); pencereye de bırakabilirsin")
        }
        .padding(.top, 18)
        .padding(.trailing, 24)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .accessibilityElement(children: .contain)
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }
}

/// Web bağlantısı alanı düğmenin altında açılır; sayfa inmeye başlayınca kapanır (durumu sokağın üstünde görünür).
private struct AksamBaglantiDugmesi: View {
    let k: KitaplikBaglami
    @State private var acik = false

    init(k: KitaplikBaglami) { self.k = k }

    var body: some View {
        Button { acik.toggle() } label: {
            Label("Bağlantı", cizgi: .baglanti)
        }
        .buttonStyle(AksamKapsulBicimi())
        .help("Bir web sayfasını adresinden getir")
        .popover(isPresented: $acik, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Web sayfası getir")
                    .font(Tema.Yazi.arayuz(14, .semibold))
                    .foregroundStyle(Tema.Renk.murekkep)
                KitaplikBaglantiAlani(k: k, genislik: 300)
                Text("Adresi yapıştır, ↩'ye bas.")
                    .font(Tema.Yazi.arayuz(12.5))
                    .foregroundStyle(Tema.Renk.soluk)
            }
            .padding(16)
        }
        .onChange(of: k.indiriliyor) { _, yeni in
            if yeni { acik = false }
        }
    }
}

/// Getirmenin durumu ve notu, geri yükleme şeridi; söylenecek bir şey yoksa boş.
private struct AksamKitaplikDurumu: View {
    let k: KitaplikBaglami

    static func gorunur(_ k: KitaplikBaglami) -> Bool { k.indiriliyor || k.kitapAciliyor || k.not != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            KitaplikAcilisSeridi(k: k)
            if Self.gorunur(k) {
                VStack(alignment: .leading, spacing: 4) {
                    KitaplikDurumSatiri(k: k, davet: nil, boyut: 14, renk: Tema.Renk.murekkep)
                    KitaplikNotSatiri(k: k)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(AksamTon.levha.opacity(0.95), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .transition(.opacity)
            }
        }
    }
}

/// Dosya sürüklenirken bütün pencere davet eder.
private struct AksamBirakma: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(AksamTon.sari, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .padding(10)
            .overlay {
                Label("Bırak, Kitaplık'a ekleyeyim", systemImage: "plus")
                    .font(Tema.Yazi.arayuz(17, .semibold))
                    .foregroundStyle(Tema.Renk.dugmeYazi)
                    .padding(.horizontal, 24)
                    .frame(height: 52)
                    .background(AksamTon.sari, in: Capsule())
            }
            .allowsHitTesting(false)
    }
}

/// Metin yokken: kitapçının yanında, başlıkla dock arasında ilk evi çağıran pano: metin nereden gelir ve nasıl
/// yapıştırılır.
private struct AksamBosSokak: View {
    let k: KitaplikBaglami
    let yer: CGRect

    var body: some View {
        VStack(spacing: 14) {
            // Yükleme bitmeden pano görünmez.
            if k.bos { davet.transition(.opacity) }
            AksamKitaplikDurumu(k: k)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: yer.width, height: max(0, yer.height))
        .offset(x: yer.minX, y: yer.minY)
    }

    private var davet: some View {
        VStack(spacing: 0) {
            CizgiSimge(.kasaba, 36)
                .foregroundStyle(AksamTon.sari)
                .frame(width: 76, height: 76)
                .background(AksamTon.sari.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            Text("İlk evi sen kur")
                .font(Tema.Yazi.baslik(26, agirlik: 700))
                .foregroundStyle(Tema.Renk.murekkep)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 16)
            Text("Okul mektubu, haber ya da ders kitabı sayfası:\nİngilizce bir metin getir, kapısı burada açılsın.")
                .font(Tema.Yazi.arayuz(16))
                .foregroundStyle(Tema.Renk.ikincil)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            HStack(spacing: 8) {
                Text("Kopyaladığın metni yapıştır")
                    .font(Tema.Yazi.arayuz(14, .medium))
                Text(verbatim: "⌘V")
                    .font(Tema.Yazi.arayuz(13, .semibold))
                    .padding(.horizontal, 9)
                    .frame(height: 26)
                    .background(AksamTon.kutu, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .foregroundStyle(Tema.Renk.murekkep)
            .padding(.top, 20)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Kopyaladığın metni yapıştır, Komut V"))
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .aksamCam(RoundedRectangle(cornerRadius: AksamOlcu.panelKosesi, style: .continuous), .panel)
        .background { AksamGolgesi(kose: AksamOlcu.panelKosesi) }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Kitapçı

/// Sokağın kitapçısı: vitrinindeki levhada hazır kitaplıktan birkaç metin. Metinler okunmadan levha sakin bir cümle taşır.
private struct AksamKitapciDukkani: View {
    let k: KitaplikBaglami
    let d: AksamKitapci
    let olcek: CGFloat

    var body: some View {
        let levha = d.levha.offsetBy(dx: -d.cerceve.minX, dy: -d.cerceve.minY)
        ZStack(alignment: .topLeading) {
            AksamKitapciCizimi(d: d)
            vitrin
                .frame(width: levha.width, height: levha.height, alignment: .top)
                .background(AksamTon.levha, in: sekil)
                .overlay { sekil.strokeBorder(Color.white.opacity(0.16), lineWidth: 1).allowsHitTesting(false) }
                .offset(x: levha.minX, y: levha.minY)
        }
        .frame(width: d.cerceve.width, height: d.cerceve.height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Sokağın kitapçısı"))
    }

    private var sekil: RoundedRectangle { RoundedRectangle(cornerRadius: 20 * olcek, style: .continuous) }

    private var vitrin: some View {
        let b = olcek
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12 * b) {
                Text("Hazır kitaplık")
                    .font(Tema.Yazi.baslik(20 * b, agirlik: 700))
                    .foregroundStyle(Tema.Renk.murekkep)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                HepsiniGor(k: k, yazi: Tema.Yazi.arayuz(14 * b, .semibold), renk: AksamTon.sari, simge: 13 * b)
            }
            .lineLimit(1)
            .padding(.horizontal, 12 * b)
            .frame(height: 40 * b)
            if k.onerilenler.isEmpty {
                Text("Kolaydan zora yüzlerce metin, okunmayı bekliyor.")
                    .font(Tema.Yazi.arayuz(14 * b))
                    .foregroundStyle(Tema.Renk.soluk)
                    .padding(.horizontal, 12 * b)
                    .padding(.vertical, 4 * b)
                    .transition(.opacity)
            } else {
                ForEach(k.onerilenler.prefix(d.satir)) { r in
                    AksamVitrinMetni(r: r, yuzde: k.hazirYuzde(r.id), aciliyor: k.acilan == r.id, olcek: b,
                                     boy: d.satirBoyu) { k.hazirAc(r.id) }
                        .transition(.opacity)
                }
            }
        }
        .padding(.top, 10 * b)
        .padding(.horizontal, 8 * b)
        .padding(.bottom, 8 * b)
    }
}

/// Vitrindeki metin: seviyesi, başlığı, yazarı ve uzunluğu, anlama yüzdesi.
private struct AksamVitrinMetni: View {
    let r: HazirSatir
    let yuzde: Int?
    let aciliyor: Bool
    let olcek: CGFloat
    let boy: CGFloat
    let ac: () -> Void

    private var alt: String { "\(r.au.isEmpty ? r.src : r.au) · \(r.sozcukSayisi)" }

    var body: some View {
        let b = olcek
        Button(action: ac) {
            HStack(spacing: 12 * b) {
                Group {
                    if aciliyor {
                        ProgressView().controlSize(.small).scaleEffect(0.8 * b)
                    } else {
                        Text(verbatim: r.lvl)
                            .font(Tema.Yazi.arayuz(12 * b, .bold))
                            .foregroundStyle(AksamTon.sari)
                    }
                }
                .frame(width: 34 * b, height: 26 * b)
                .background(AksamTon.sari.opacity(0.16), in: Capsule())
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: r.t)
                        .font(Tema.Yazi.baslik(15 * b, agirlik: 600))
                        .foregroundStyle(Tema.Renk.murekkep)
                        .environment(\.locale, ingilizceYerel)
                    Text(verbatim: alt)
                        .font(Tema.Yazi.arayuz(12.5 * b))
                        .foregroundStyle(Tema.Renk.soluk)
                }
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let yuzde {
                    Text(verbatim: "%\(yuzde)")
                        .font(Tema.Yazi.arayuz(15 * b, .bold))
                        .monospacedDigit()
                        .foregroundStyle(AksamTon.sari)
                        .fixedSize()
                }
            }
            .lineLimit(1)
            .padding(.horizontal, 12 * b)
            .frame(height: boy)
        }
        .buttonStyle(AksamVitrinBicimi(kose: 14 * b))
        .help(r.t)
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityValue(Text(verbatim: aciliyor ? "açılıyor" : ""))
    }

    private var etiket: String {
        let temel = "\(r.t), \(alt), \(r.lvl)"
        return yuzde.map { "\(temel), %\($0) anlıyorsun" } ?? temel
    }
}

private struct AksamVitrinBicimi: ButtonStyle {
    let kose: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        Govde(etiket: configuration.label, kose: kose, basili: configuration.isPressed)
    }

    private struct Govde: View {
        let etiket: ButtonStyleConfiguration.Label
        let kose: CGFloat
        let basili: Bool
        @State private var uzerinde = false

        var body: some View {
            let sekil = RoundedRectangle(cornerRadius: kose, style: .continuous)
            etiket
                .background(Color.white.opacity(basili ? 0.16 : (uzerinde ? 0.09 : 0)), in: sekil)
                .contentShape(sekil)
                .onHover { uzerinde = $0 }
                .animation(Tema.Hareket.dokunus, value: uzerinde)
        }
    }
}

// MARK: - Ev

/// Bir metnin evi: çatıda ilk resmi, pencereleri yüzdesi kadar yanık, kapısının önünde levhası. Bütünü metni açar; sürüm
/// seçimi levhada, düğmenin dışındadır.
private struct AksamMetinEvi: View {
    let oge: KitaplikBaglami.Oge
    let ev: AksamSokakEvi
    let olcek: CGFloat
    let baslikSatiri: Int

    var body: some View {
        let levha = ev.levha.offsetBy(dx: -ev.cerceve.minX, dy: -ev.cerceve.minY)
        ZStack(alignment: .topLeading) {
            KitaplikOgeDugmesi(oge) { etiket(levha) }
                .buttonStyle(AksamEvBicimi())
            if oge.kolayVar {
                secim
                    .frame(width: levha.width - 20 * olcek, height: levha.height - 20 * olcek, alignment: .bottomLeading)
                    .offset(x: levha.minX + 10 * olcek, y: levha.minY + 10 * olcek)
            }
        }
        .frame(width: ev.cerceve.width, height: ev.cerceve.height, alignment: .topLeading)
    }

    private func etiket(_ levha: CGRect) -> some View {
        let halka = 4 * ev.olcek
        let resim = ev.madalyon.offsetBy(dx: -ev.cerceve.minX, dy: -ev.cerceve.minY).insetBy(dx: -halka, dy: -halka)
        return ZStack(alignment: .topLeading) {
            AksamEvCizimi(ev: ev, yuzde: oge.yuzde)
            AksamMadalyon(oge: oge, cap: ev.madalyon.width, halka: halka)
                .offset(x: resim.minX, y: resim.minY)
            AksamLevha(oge: oge, olcek: olcek, baslikSatiri: baslikSatiri)
                .frame(width: levha.width, height: levha.height)
                .offset(x: levha.minX, y: levha.minY)
        }
        .frame(width: ev.cerceve.width, height: ev.cerceve.height, alignment: .topLeading)
        .contentShape(Rectangle())
    }

    /// Yüzde levhanın sağında, seçili sürümünkü: burada yalnız adlar.
    private var secim: some View {
        SurumSecimi(kolay: oge.kolaySecili, asilYuzde: nil, kolayYuzde: nil, hazirlaniyor: false, bicim: .arac,
                    sec: oge.surumSec)
            .frame(height: 30)
            .fixedSize(horizontal: true, vertical: false)
            .background(AksamTon.kutu, in: Capsule())
            // Küçük levhada yüzdeye değmesin.
            .scaleEffect(min(1, olcek), anchor: .bottomLeading)
    }
}

/// Üstüne gelince ev biraz aydınlanır, basınca hafifçe çöker.
private struct AksamEvBicimi: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        AksamEvGovdesi(etiket: configuration.label, basili: configuration.isPressed)
    }
}

private struct AksamEvGovdesi<Etiket: View>: View {
    let etiket: Etiket
    let basili: Bool
    @State private var uzerinde = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        etiket
            .brightness(basili ? -0.03 : (uzerinde ? 0.06 : 0))
            .scaleEffect(basili && !hareketiAzalt ? 0.985 : 1, anchor: .bottom)
            .onHover { uzerinde = $0 }
            .animation(Tema.Hareket.dokunus, value: uzerinde)
            .animation(Tema.Hareket.dokunus, value: basili)
    }
}

/// Çatıdaki yuvarlak resim: metnin ilk resmi; resimsiz metinde başlığın ilk harfi.
private struct AksamMadalyon: View {
    let oge: KitaplikBaglami.Oge
    let cap: CGFloat
    let halka: CGFloat

    private var harf: String {
        oge.baslik.first { $0.isLetter || $0.isNumber }.map { String($0).uppercased() } ?? "…"
    }

    var body: some View {
        KitaplikResimleri(oge, enFazla: 1) { yollar in
            ZStack {
                Circle().fill(AksamTon.krem)
                Circle().fill(Tema.Renk.resimKagidi).padding(halka)
                if let yol = yollar?.first {
                    SVGResmi(yol, boyut: cap, cerceve: false, solarak: true)
                } else if yollar != nil {
                    Text(verbatim: harf)
                        .font(Tema.Yazi.baslik((cap * 0.46).rounded(), agirlik: 700))
                        .foregroundStyle(Tema.Renk.sabit(AksamBoya.cati))
                }
            }
            .frame(width: cap + 2 * halka, height: cap + 2 * halka)
        }
        .compositingGroup()
        .shadow(color: Color.black.opacity(0.35), radius: 10, y: 8)
        .accessibilityHidden(true)
    }
}

/// Kapının önündeki levha: başlık, sayfa, yüzde.
private struct AksamLevha: View {
    let oge: KitaplikBaglami.Oge
    let olcek: CGFloat
    let baslikSatiri: Int

    /// Seçimli ve notlu levhada alt satır yüksektir: başlığa iki satır kalır.
    private var satir: Int { oge.kolayVar || oge.yuzdeNotu != nil ? min(baslikSatiri, 2) : baslikSatiri }

    private var sayfa: String {
        oge.kalinanSayfa > 1 ? "Sayfa \(oge.kalinanSayfa) / \(oge.sayfaSayisi)" : "\(oge.sayfaSayisi) sayfa"
    }

    var body: some View {
        let sekil = RoundedRectangle(cornerRadius: 20 * olcek, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: oge.baslik)
                .font(Tema.Yazi.baslik(17 * olcek, agirlik: 600))
                .foregroundStyle(Tema.Renk.murekkep)
                .multilineTextAlignment(.leading)
                // Literata'nın satırı yüksektir; taslakta 1,25 punto.
                .lineSpacing(-3.5 * olcek)
                .lineLimit(satir)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, -2 * olcek)
                .environment(\.locale, ingilizceYerel)
            Spacer(minLength: 0)
            altSatir
        }
        .padding(.horizontal, 16 * olcek)
        .padding(.vertical, 14 * olcek)
        .background(AksamTon.levha, in: sekil)
        .overlay { sekil.strokeBorder(Color.white.opacity(0.16), lineWidth: 1) }
    }

    private var altSatir: some View {
        HStack(alignment: .lastTextBaseline, spacing: 6) {
            if !oge.kolayVar { sayfaSatiri }
            Spacer(minLength: 0)
            if let yuzde = oge.yuzde {
                Text(verbatim: "%\(yuzde)")
                    .font(Tema.Yazi.arayuz(17 * olcek, .bold))
                    .monospacedDigit()
                    .foregroundStyle(AksamTon.sari)
                    .contentTransition(.numericText(value: Double(yuzde)))
                    .fixedSize()
            }
        }
    }

    private var sayfaSatiri: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: sayfa)
                .font(Tema.Yazi.arayuz(14 * olcek))
                .monospacedDigit()
            if let not = oge.yuzdeNotu, oge.yuzde != nil {
                Text(verbatim: not)
                    .font(Tema.Yazi.arayuz(11 * olcek))
            }
        }
        .foregroundStyle(Tema.Renk.soluk)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}
#endif
