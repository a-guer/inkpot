#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının Kitaplık'ı: metinler yan yana büyük cam kartlardır; ortadaki açılır, yandakine tıklamak (ya da ←/→,
/// sürükleme, alttaki liste) onu ortaya getirir. Metinlerinin ardından aynı sırada hazır kitaplıktan öneriler gelir;
/// yeterince kart varken halka gibi döner: ortadakinin iki yanı hep doludur. Üstte bölümün sekmeleri, altta metin getirme
/// kapsülü. Çerçeveler çekirdekten (`sahneSekmeliKarusel`); kartlar `SahneKitapKarti.swift`, getirme `SahneGetirme.swift`.
struct SahneKitaplik: View {
    let k: KitaplikBaglami
    /// Ortadaki kartın sırası ve sürüklemenin yatay yolu.
    @State private var orta = 0
    @State private var kayma: CGFloat = 0
    @State private var baglantiAcik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Son ortada duran ya da okunan metin: Kitaplık'a dönünce o ortadadır.
    @MainActor static var sonMetin: UUID?

    /// Öneriler metinler yüklenmeden görünmez: sıra başta değişmesin.
    private var duraklar: SahneDuraklari {
        SahneDuraklari(metin: k.ogeler.count, bos: k.bos, oneri: k.yuklendi ? k.onerilenler.count : 0)
    }

    private static let bosKimligi = "bos"
    private static let oneriOnEki = "hazir:"

    private var kimlikler: [String] {
        let d = duraklar
        return (0..<d.sayi).map { i in
            switch d.durak(i) {
            case .metin(let m): k.ogeler[m].id.uuidString
            case .oneri(let o): Self.oneriOnEki + k.onerilenler[o].id
            case .bos, nil: Self.bosKimligi
            }
        }
    }

    private static func kendiSayisi(_ kimlikler: [String]) -> Int {
        kimlikler.prefix { $0 != bosKimligi && !$0.hasPrefix(oneriOnEki) }.count
    }

    /// İlk ortadaki kart: son okunan metin; yoksa en yenisi (listede ilk). Az kartta halka dönmez; o zaman en yeninin solu
    /// boş kalmasın diye ikinci metin ortadadır (üçten az metinde birinci).
    private func ilkSira(doner: Bool) -> Int {
        if let son = Self.sonMetin, let i = k.ogeler.firstIndex(where: { $0.id == son }) { return i }
        return !doner && k.ogeler.count > 2 ? 1 : 0
    }

    var body: some View {
        GeometryReader { g in
            let s = karusel(g.size)
            sahne(g.size, s)
                .onAppear { orta = ilkSira(doner: s.doner) }
                .onChange(of: kimlikler) { eski, yeni in
                    orta = sahneDurakSirasi(eski: eski, eskiKendi: Self.kendiSayisi(eski), yeni: yeni,
                                            kendi: k.ogeler.count, orta: orta, ilk: ilkSira(doner: s.doner))
                }
        }
        .onChange(of: orta) { _, yeni in
            if k.ogeler.indices.contains(yeni) { Self.sonMetin = k.ogeler[yeni].id }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Kitaplık"))
        .accessibilityHint(KitaplikMetni.erisimIpucu)
    }

    private func karusel(_ pencere: CGSize) -> SahneKaruseli {
        let sayi = duraklar.sayi
        // Açılış şeridi görünürken kartlar ona yer açar.
        let ek: CGFloat = k.acilisNotu == nil ? 0 : 62
        let durgun = sahneSekmeliKarusel(pencere: pencere, sayi: sayi, konum: CGFloat(orta), ek: ek)
        guard kayma != 0 else { return durgun }
        let konum = sahneKaruselKonumu(baslangic: orta, kayma: kayma, adim: durgun.adim, sayi: sayi, doner: durgun.doner)
        return sahneSekmeliKarusel(pencere: pencere, sayi: sayi, konum: konum, ek: ek)
    }

    private func sahne(_ pencere: CGSize, _ s: SahneKaruseli) -> some View {
        let alti = sahneSekmelerininAlti
        return ZStack(alignment: .topLeading) {
            Color.clear
            kartlar(s)
            KitaplikSekmeleri(k: k)
                .sahneYeri(CGRect(x: 24, y: alti - 42, width: pencere.width - 48, height: 42))
            altSira(pencere, s)
            SahneGetirPaneli(k: k, acik: $baglantiAcik)
                .sahneYeri(CGRect(x: s.eylemler.midX - 240, y: alti + 8, width: 480,
                                  height: max(s.eylemler.minY - 12 - alti - 8, 0)), .bottom)
            KitaplikAcilisSeridi(k: k)
                .frame(maxWidth: 640)
                .sahneYeri(CGRect(x: 24, y: alti + 10, width: pencere.width - 48, height: 60), .top)
            if k.birakmaHedefi {
                SahneBirakma()
                    .transition(.opacity)
            }
        }
        .frame(width: pencere.width, height: pencere.height, alignment: .topLeading)
    }

    // MARK: Kartlar

    /// Karuselde görünen durak.
    private struct Durak: Identifiable {
        let id: String
        let durak: SahneDuragi
        let kart: SahneKarti
    }

    private func gorunenDuraklar(_ s: SahneKaruseli) -> [Durak] {
        let d = duraklar, kimlikler = self.kimlikler
        return s.kartlar.compactMap { kart in
            d.durak(kart.sira).map { Durak(id: kimlikler[kart.sira], durak: $0, kart: kart) }
        }
    }

    private func kartlar(_ s: SahneKaruseli) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(gorunenDuraklar(s)) { d in
                durakKarti(d, s.olcek)
                    .sahneYeri(d.kart.cerceve)
                    .zIndex(Double(d.kart.yakinlik))
                    .transition(.opacity)
            }
        }
        // Önce sürükleme: 12 pt'den az kıpırdayan basış kartın düğmesine kalır, sürüklerken metin açılmaz.
        .highPriorityGesture(surukleme(s.adim, doner: s.doner))
    }

    @ViewBuilder
    private func durakKarti(_ d: Durak, _ olcek: CGFloat) -> some View {
        let sira = d.kart.sira
        let kisayol = kisayolAcik && sira == orta
        switch d.durak {
        case .metin(let i):
            SahneKitapKarti(oge: k.ogeler[i], kart: d.kart, olcek: olcek, kisayol: kisayol, ortala: { ortala(sira) })
        case .bos:
            SahneBosKarti(kart: d.kart, olcek: olcek, ortala: { ortala(sira) })
        case .oneri(let i):
            SahneOneriKarti(oneri: k.sahneOnerisi(k.onerilenler[i]), kart: d.kart, olcek: olcek, kisayol: kisayol,
                            ortala: { ortala(sira) })
        }
    }

    private func surukleme(_ adim: CGFloat, doner: Bool) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { d in kayma = d.translation.width }
            .onEnded { d in
                let hedef = sahneKaruselHedefi(baslangic: orta, kayma: d.translation.width, adim: adim,
                                               sayi: duraklar.sayi, doner: doner)
                withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
                    orta = hedef
                    kayma = 0
                }
            }
    }

    private func ortala(_ sira: Int) {
        guard duraklar.durak(sira) != nil, sira != orta else { return }
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { orta = sira }
    }

    // MARK: Alt sıra

    /// Bağlantı alanına yazılırken oklar ve ↩ alanındır.
    private var kisayolAcik: Bool {
        !baglantiAcik && k.baglanti.wrappedValue.isEmpty && !k.durum.ilkAcilisGorunur
    }

    private func altSira(_ pencere: CGSize, _ s: SahneKaruseli) -> some View {
        let y = s.eylemler.midY - 24
        let en = s.eylemler.minX - 24 - 12
        return ZStack(alignment: .topLeading) {
            if duraklar.sayi > 1 {
                SahneKitapListesi(k: k, duraklar: duraklar, orta: orta, sec: { ortala($0) })
                    .sahneYeri(CGRect(x: 24, y: y, width: en, height: 48), .leading)
                SahneKitapOklari(orta: orta, sayi: duraklar.sayi, doner: s.doner, kisayol: kisayolAcik, sec: { ortala($0) })
                    .sahneYeri(CGRect(x: s.eylemler.maxX + 12, y: y, width: en, height: 48), .trailing)
            }
            SahneGetirKapsulu(k: k, baglantiAcik: $baglantiAcik)
                .sahneYeri(s.eylemler)
        }
    }
}

extension KitaplikBaglami {
    fileprivate func sahneOnerisi(_ r: HazirSatir) -> SahneOnerisi {
        SahneOnerisi(r: r, yuzde: hazirYuzde(r.id), aciliyor: acilan == r.id, ac: { hazirAc(r.id) })
    }
}

/// "3 / 8": tıklanınca bütün metinlerin, ardından önerilerin listesi; önerilerde "Öneri 2 / 8".
private struct SahneKitapListesi: View {
    let k: KitaplikBaglami
    let duraklar: SahneDuraklari
    let orta: Int
    let sec: (Int) -> Void
    @State private var acik = false

    private var oneriler: [HazirSatir] { Array(k.onerilenler.prefix(duraklar.oneri)) }
    private var ikiBolum: Bool { !k.ogeler.isEmpty && duraklar.oneri > 0 }
    private var listeBoyu: CGFloat {
        let satir = CGFloat(k.ogeler.count + duraklar.oneri) * 42
        return min(satir + (ikiBolum ? 32 : 0) + (duraklar.oneri > 0 ? 38 : 0) + 16, 420)
    }

    var body: some View {
        let sayac = duraklar.sayac(orta)
        Button { acik.toggle() } label: {
            HStack(spacing: 10) {
                CizgiSimge(.kitaplik)
                Text(verbatim: sayac).monospacedDigit()
            }
        }
        .buttonStyle(SahneDugmesi(tur: .cam))
        .fixedSize()
        .help("Bütün metinler")
        .accessibilityLabel(Text("Bütün metinler"))
        .accessibilityValue(Text(verbatim: sayac))
        .popover(isPresented: $acik, arrowEdge: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if ikiBolum { ad("Metinlerin").frame(height: 30) }
                    ForEach(Array(k.ogeler.enumerated()), id: \.element.id) { i, oge in
                        satir(oge.baslik, oge.yuzde.map { "%\($0)" }, oge.erisimEtiketi, i)
                    }
                    if duraklar.oneri > 0 {
                        HStack(spacing: 8) {
                            ad("Hazır kitaplık")
                            Spacer(minLength: 0)
                            HepsiniGor(k: k, yazi: Tema.yazi(.onest, 13, [.wght: 600]), renk: SahneRenk.vurgu, simge: 12)
                                .padding(.trailing, 12)
                        }
                        .frame(height: 36)
                        ForEach(Array(oneriler.enumerated()), id: \.element.id) { i, r in
                            let o = k.sahneOnerisi(r)
                            satir(r.t, o.kisaBilgi, o.etiket, duraklar.ilkOneri + i)
                        }
                    }
                }
                .padding(8)
            }
            .frame(width: 340, height: listeBoyu)
        }
    }

    private func ad(_ s: String) -> some View {
        Text(verbatim: s)
            .font(Tema.yazi(.onest, 13, [.wght: 700]))
            .foregroundStyle(Tema.Renk.ikincil)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .accessibilityAddTraits(.isHeader)
    }

    private func satir(_ baslik: String, _ bilgi: String?, _ etiket: String, _ i: Int) -> some View {
        SahneListeSatiri(baslik: baslik, bilgi: bilgi, etiket: etiket, secili: i == orta) {
            acik = false
            sec(i)
        }
    }
}

private struct SahneListeSatiri: View {
    let baslik: String
    let bilgi: String?
    let etiket: String
    let secili: Bool
    let sec: () -> Void
    @State private var uzerinde = false

    var body: some View {
        Button(action: sec) {
            HStack(spacing: 10) {
                Text(verbatim: baslik)
                    .font(Tema.yazi(.onest, 14, [.wght: secili ? 700 : 500]))
                    .environment(\.locale, ingilizceYerel)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let bilgi {
                    Text(verbatim: bilgi)
                        .font(Tema.yazi(.onest, 13, [.wght: 500]))
                        .monospacedDigit()
                        .foregroundStyle(Tema.Renk.ikincil)
                }
            }
            .lineLimit(1)
            .foregroundStyle(Tema.Renk.murekkep)
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(Tema.Renk.murekkep.opacity(secili ? 0.10 : (uzerinde ? 0.05 : 0)), in: Capsule(style: .circular))
            .contentShape(Capsule(style: .circular))
        }
        .buttonStyle(.plain)
        .onHover { uzerinde = $0 }
        .accessibilityLabel(Text(verbatim: etiket))
        .accessibilityAddTraits(secili ? .isSelected : [])
    }
}

private struct SahneKitapOklari: View {
    let orta: Int
    let sayi: Int
    /// Halka: uçlarda durmaz, başa sarar.
    let doner: Bool
    let kisayol: Bool
    let sec: (Int) -> Void

    var body: some View {
        HStack(spacing: 10) {
            ok(.sol, "Önceki metin (sol ok)", "Önceki metin", .leftArrow, -1)
                .disabled(!doner && orta <= 0)
            ok(.sag, "Sonraki metin (sağ ok)", "Sonraki metin", .rightArrow, 1)
                .disabled(!doner && orta >= sayi - 1)
        }
    }

    private func ok(_ simge: CizgiSimgesi, _ ipucu: String, _ ad: String, _ tus: KeyEquivalent, _ fark: Int) -> some View {
        Button { sec(doner ? (orta + fark + sayi) % max(sayi, 1) : orta + fark) } label: {
            CizgiSimge(simge, 20)
        }
        .buttonStyle(SahneDugmesi(tur: .cam, daire: true))
        .keyboardShortcut(kisayol ? KeyboardShortcut(tus, modifiers: []) : nil)
        .help(ipucu)
        .accessibilityLabel(Text(ad))
    }
}
#endif
