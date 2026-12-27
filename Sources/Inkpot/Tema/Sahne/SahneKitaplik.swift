#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının Kitaplık'ı: metinler yan yana büyük cam kartlardır; ortadaki açılır, yandakine tıklamak (ya da ←/→,
/// sürükleme, alttaki liste) onu ortaya getirir. Yeterince metin varken halka gibi döner: ortadakinin iki yanı hep
/// doludur. Altta metin getirme kapsülü. Çerçeveler çekirdekten (`sahneKaruseli`); kartlar `SahneKitapKarti.swift`,
/// getirme `SahneGetirme.swift`.
struct SahneKitaplik: View {
    let k: KitaplikBaglami
    /// Ortadaki kartın sırası ve sürüklemenin yatay yolu.
    @State private var orta = 0
    @State private var kayma: CGFloat = 0
    @State private var baglantiAcik = false
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    /// Son ortada duran ya da okunan metin: Kitaplık'a dönünce o ortadadır.
    @MainActor static var sonMetin: UUID?

    private var kimlikler: [UUID] { k.ogeler.map(\.id) }

    /// İlk ortadaki kart: son okunan metin; yoksa en yenisi (listede ilk). Az metinde halka dönmez; o zaman en yeninin solu
    /// boş kalmasın diye ikinci metin ortadadır (üçten az metinde birinci).
    private func ilkSira(_ kimlikler: [UUID], doner: Bool) -> Int {
        if let son = Self.sonMetin, let i = kimlikler.firstIndex(of: son) { return i }
        return !doner && kimlikler.count > 2 ? 1 : 0
    }

    var body: some View {
        GeometryReader { g in
            let s = karusel(g.size)
            sahne(g.size, s)
                .onAppear { orta = ilkSira(kimlikler, doner: s.doner) }
                .onChange(of: kimlikler) { eski, yeni in
                    orta = eski.isEmpty ? ilkSira(yeni, doner: s.doner)
                        : sahneKaruselSirasi(eski: eski, yeni: yeni, orta: orta)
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
        let durgun = sahneKaruseli(pencere: pencere, sayi: k.ogeler.count, konum: CGFloat(orta), halka: true)
        guard kayma != 0 else { return durgun }
        let konum = sahneKaruselKonumu(baslangic: orta, kayma: kayma, adim: durgun.adim, sayi: k.ogeler.count,
                                       doner: durgun.doner)
        return sahneKaruseli(pencere: pencere, sayi: k.ogeler.count, konum: konum, halka: true)
    }

    private func sahne(_ pencere: CGSize, _ s: SahneKaruseli) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            if k.bos {
                SahneBosKarti(olcek: s.olcek, boyut: s.merkez.size)
                    .sahneYeri(s.merkez)
                    .transition(.opacity)
            }
            kartlar(s)
            altSira(pencere, s)
            SahneGetirPaneli(k: k, acik: $baglantiAcik)
                .sahneYeri(CGRect(x: s.eylemler.midX - 240, y: 90, width: 480, height: s.eylemler.minY - 12 - 90), .bottom)
            KitaplikAcilisSeridi(k: k)
                .frame(maxWidth: 640)
                .sahneYeri(CGRect(x: 24, y: 84, width: pencere.width - 48, height: 60), .top)
            if k.birakmaHedefi {
                SahneBirakma()
                    .transition(.opacity)
            }
        }
        .frame(width: pencere.width, height: pencere.height, alignment: .topLeading)
    }

    // MARK: Kartlar

    /// Karuselde görünen metin.
    private struct Kitap: Identifiable {
        let id: UUID
        let oge: KitaplikBaglami.Oge
        let kart: SahneKarti
    }

    private func kitaplar(_ s: SahneKaruseli) -> [Kitap] {
        s.kartlar.compactMap { kart in
            guard k.ogeler.indices.contains(kart.sira) else { return nil }
            let oge = k.ogeler[kart.sira]
            return Kitap(id: oge.id, oge: oge, kart: kart)
        }
    }

    private func kartlar(_ s: SahneKaruseli) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(kitaplar(s)) { kitap in
                SahneKitapKarti(oge: kitap.oge, kart: kitap.kart, olcek: s.olcek,
                                kisayol: kisayolAcik && kitap.kart.sira == orta,
                                ortala: { ortala(kitap.kart.sira) })
                    .sahneYeri(kitap.kart.cerceve)
                    .zIndex(Double(kitap.kart.yakinlik))
                    .transition(.opacity)
            }
        }
        // Önce sürükleme: 12 pt'den az kıpırdayan basış kartın düğmesine kalır, sürüklerken metin açılmaz.
        .highPriorityGesture(surukleme(s.adim, doner: s.doner))
    }

    private func surukleme(_ adim: CGFloat, doner: Bool) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { d in kayma = d.translation.width }
            .onEnded { d in
                let hedef = sahneKaruselHedefi(baslangic: orta, kayma: d.translation.width, adim: adim,
                                               sayi: k.ogeler.count, doner: doner)
                withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
                    orta = hedef
                    kayma = 0
                }
            }
    }

    private func ortala(_ sira: Int) {
        guard k.ogeler.indices.contains(sira), sira != orta else { return }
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
            if k.ogeler.count > 1 {
                SahneKitapListesi(ogeler: k.ogeler, orta: orta, sec: { ortala($0) })
                    .sahneYeri(CGRect(x: 24, y: y, width: en, height: 48), .leading)
                SahneKitapOklari(orta: orta, sayi: k.ogeler.count, doner: s.doner, kisayol: kisayolAcik, sec: { ortala($0) })
                    .sahneYeri(CGRect(x: s.eylemler.maxX + 12, y: y, width: en, height: 48), .trailing)
            }
            SahneGetirKapsulu(k: k, baglantiAcik: $baglantiAcik)
                .sahneYeri(s.eylemler)
        }
    }
}

/// "3 / 8": tıklanınca bütün metinlerin listesi.
private struct SahneKitapListesi: View {
    let ogeler: [KitaplikBaglami.Oge]
    let orta: Int
    let sec: (Int) -> Void
    @State private var acik = false

    var body: some View {
        Button { acik.toggle() } label: {
            HStack(spacing: 10) {
                SahneSimge(.kitaplik)
                Text(verbatim: "\(min(orta + 1, ogeler.count)) / \(ogeler.count)").monospacedDigit()
            }
        }
        .buttonStyle(SahneDugmesi(tur: .cam))
        .fixedSize()
        .help("Bütün metinler")
        .accessibilityLabel(Text("Bütün metinler"))
        .accessibilityValue(Text(verbatim: "\(min(orta + 1, ogeler.count)) / \(ogeler.count)"))
        .popover(isPresented: $acik, arrowEdge: .top) {
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(Array(ogeler.enumerated()), id: \.element.id) { i, oge in
                        SahneListeSatiri(oge: oge, secili: i == orta) {
                            acik = false
                            sec(i)
                        }
                    }
                }
                .padding(8)
            }
            .frame(width: 340, height: min(CGFloat(ogeler.count) * 42 + 16, 420))
        }
    }
}

private struct SahneListeSatiri: View {
    let oge: KitaplikBaglami.Oge
    let secili: Bool
    let sec: () -> Void
    @State private var uzerinde = false

    var body: some View {
        Button(action: sec) {
            HStack(spacing: 10) {
                Text(verbatim: oge.baslik)
                    .font(Tema.yazi(.onest, 14, [.wght: secili ? 700 : 500]))
                    .environment(\.locale, ingilizceYerel)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let y = oge.yuzde {
                    Text(verbatim: "%\(y)")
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
        .accessibilityLabel(Text(verbatim: oge.erisimEtiketi))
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

    private func ok(_ simge: SahneSimgesi, _ ipucu: String, _ ad: String, _ tus: KeyEquivalent, _ fark: Int) -> some View {
        Button { sec(doner ? (orta + fark + sayi) % max(sayi, 1) : orta + fark) } label: {
            SahneSimge(simge, 20)
        }
        .buttonStyle(SahneDugmesi(tur: .cam, daire: true))
        .keyboardShortcut(kisayol ? KeyboardShortcut(tus, modifiers: []) : nil)
        .help(ipucu)
        .accessibilityLabel(Text(ad))
    }
}
#endif
