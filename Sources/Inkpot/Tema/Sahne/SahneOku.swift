#if os(macOS)
import InkpotCore
import SwiftUI

/// Sahne temasının Oku'su: sayfa cümle cümle okunur. Ortada resim dairesi, altında önceki cümle (soluk), şimdiki cümle
/// (büyük), sonraki cümle (soluk) ve kelimenin çipleri; solda ilerleme çizgileri, altta denetimler. ←/→ cümleden cümleye
/// gider, sayfanın sonunda sonraki sayfaya geçer; dinlerken sahne okunan cümleyi izler. "Bütün sayfa" sayfanın tamamını
/// kaydırılan bir panelde açar. Metnin son cümlesinden sonra bir durak daha vardır: alıştırma, "Okudum" ve sıradaki metin
/// (`SahneSonu`).
///
/// Çerçevelerin hepsi çekirdekten (`sahneDuzeni`); parçalar `SahneOkuParcalari.swift`, çipler `SahneCipleri.swift`.
struct SahneOku: TemaOkuDuzeni {
    let o: OkuBaglami
    @State private var konum = SahneKonumu()
    /// Son gezinmenin yönü: yeni cümlenin hangi yandan geleceği.
    @State private var yon = 1
    @State private var butunSayfa = false
    /// Son cümleden sonraki durak açık.
    @State private var sonda = Baslatma.simdiki.okuSonu
    /// Kendi metninde tekrara katılabilecek çift var: metnin sonunda söylenecek bir şey olur.
    @State private var kendiCiftiVar = false
    /// "Bütün sayfa"da kaydırılan yerin cümlesi: panel kapanınca sahne oradan sürer.
    @State private var panelKonumu: SahneKonumu?
    /// Kartın ayrıntı paneli (geniş pencerede). Ekran görüntüsünde "Daha fazla" açık istenmişse açık başlar.
    @State private var ayrinti = KelimeKarti.fazlaBaslar
    @State private var olcum = SahneOlcum()
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    init(o: OkuBaglami) { self.o = o }

    /// Baloncuklar sekmelerin üstüne çıkmaz.
    static var ustSinir: CGFloat { 82 }

    var body: some View {
        GeometryReader { g in
            sahne(olculer(g.size))
        }
        .okuYatayOk(o) { fark in butunSayfa ? false : git(fark) }
        .onChange(of: kaynak, initial: true) { tazele() }
        .background { SahneOkunanIzleyici(o: o, degisti: { okunaniIzle($0) }) }
        .onChange(of: o.seciliParca?.id) { _, yeni in secileneGit(yeni) }
        .onChange(of: yer, initial: true) { yeriBildir() }
        .onChange(of: gosterilen, initial: true) { gorulduBildir() }
        .task(id: SonuKaynagi(metin: o.metin.id, sonSayfa: o.sonSayfa, sozluk: o.durum.isaretSozlugu != nil)) {
            await kendiCiftineBak()
        }
        .onAppear {
            SahneKitaplik.sonMetin = o.metin.id
            o.model.ziyaret.olculeriBirak()
        }
        .onDisappear { o.durum.dinlemeBasi = nil }
    }

    // MARK: Yerleşim

    private func olculer(_ boyut: CGSize) -> SahneOkuOlcusu {
        SahneOkuOlcusu(o: o, konum: konum, pencere: boyut, butunSayfa: butunSayfa, sonda: sondaAcik, ayrinti: ayrinti,
                       olcum: olcum)
    }

    /// Metnin sonundaki durak görünüyor.
    private var sondaAcik: Bool { sonda && !butunSayfa && o.sonSayfa }
    /// Metnin son cümlesinden sonra gidilecek bir durak var.
    private var sonuVar: Bool { o.sonSayfa && (o.kayit != nil || kendiCiftiVar) }

    private struct SonuKaynagi: Equatable {
        let metin: UUID
        let sonSayfa: Bool
        let sozluk: Bool
    }

    private func kendiCiftineBak() async {
        guard o.metin.ikizId == nil, o.sonSayfa else {
            kendiCiftiVar = false
            return
        }
        let ciftler = await o.durum.kendiCiftleri(o.metin)
        guard !Task.isCancelled else { return }
        kendiCiftiVar = !o.durum.ciftAnligi.tekrardaOlmayanlar(ciftler).isEmpty
    }

    private func sahne(_ s: SahneOkuOlcusu) -> some View {
        ZStack(alignment: .topLeading) {
            // Boş yere tıklamak açık çeviriyi kapatır.
            Color.clear
                .okuBosTiklama(o)
                .accessibilityHidden(true)
            if butunSayfa {
                SahneSayfaPaneli(o: o, gorundu: { panelGorundu(bas: $0, son: $1) })
                    .sahneYeri(s.sayfaPaneli)
                    .transition(.opacity)
            } else if sondaAcik {
                SahneSonu(o: o, geri: { git(-1) })
                    .sahneYeri(s.sayfaPaneli)
                    .transition(hareketiAzalt ? .opacity : .asymmetric(insertion: .offset(x: 36).combined(with: .opacity),
                                                                       removal: .opacity))
            } else {
                SahneOrta(o: o, s: s, konum: konum, yon: yon, sonuVar: sonuVar, ayrinti: $ayrinti, git: { git($0) })
                    .transition(.opacity)
            }
            SahneCizgiSutunu(konum: konum, bitti: sondaAcik, yukseklik: s.d.cizgiler.height, git: { siraya($0) })
                .opacity(butunSayfa ? 0 : 1)
                .disabled(butunSayfa)
                .accessibilityHidden(butunSayfa)
                .sahneYeri(s.d.cizgiler, .topLeading)
            SahneAltSira(o: o, s: s, konum: konum, butunSayfa: butunSayfa, sonda: sondaAcik, sonuVar: sonuVar,
                         git: { ok($0) }, panel: { sayfaPaneliniCevir() })
            if let r = s.ayrintiPaneli {
                OkuKarti(o)
                    .sahneYeri(r)
                    .transition(hareketiAzalt ? .opacity : .opacity.combined(with: .offset(x: 24)))
            }
        }
        .frame(width: s.pencere.width, height: s.pencere.height, alignment: .topLeading)
        .animation(Tema.Hareket.uygun(hareketiAzalt), value: s.ayrintiPaneli == nil)
    }

    // MARK: Gezinme

    /// Alt sıradaki oklar: sahnede cümle, "Bütün sayfa"da sayfa çevirir.
    private func ok(_ fark: Int) {
        if butunSayfa { _ = o.cevir(fark) } else { git(fark) }
    }

    /// Cümle ileri ya da geri; sayfanın ucunda sayfa çevirir, metnin sonunda son durağa geçer. Gidecek yer yoksa false.
    @discardableResult
    private func git(_ fark: Int) -> Bool {
        var yeni = konum
        if sondaAcik {
            guard fark < 0 else { return false }
            degistir(yeni, yon: -1)
            return true
        }
        let istek = fark > 0 ? yeni.ileri() : yeni.geri()
        switch istek {
        case .kal:
            guard fark > 0, sonuVar else { return false }
            if o.dinleme == .duraklatildi { o.durum.seslendirici.durdur() }
            withAnimation(Tema.Hareket.uygun(hareketiAzalt)) { sonda = true }
        case .cumle:
            degistir(yeni, yon: fark)
            dinlemeyiTasi(yeni)
        case .sayfa(let n):
            konum = yeni
            yon = fark
            o.sayfayaGit(n)
        }
        kartiBirak()
        return true
    }

    private func siraya(_ sira: Int) {
        guard sira != konum.sira || sondaAcik else { return }
        var yeni = konum
        yeni.sirayaGit(sira)
        degistir(yeni, yon: yeni.sira > konum.sira ? 1 : -1)
        dinlemeyiTasi(yeni)
        kartiBirak()
    }

    private func degistir(_ yeni: SahneKonumu, yon: Int) {
        self.yon = yon
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
            konum = yeni
            sonda = false
        }
    }

    /// Okur dinlerken kendisi ilerlerse ses de yeni cümleden sürer; duraklatılmışsa bırakılır, Dinle bu cümleden başlar.
    private func dinlemeyiTasi(_ k: SahneKonumu) {
        guard let c = k.cumle else { return }
        switch o.dinleme {
        case .okunuyor: o.durum.seslendirici.sayfayiOku(o.belirtecler, baslangic: c.aralik.lowerBound)
        case .duraklatildi: o.durum.seslendirici.durdur()
        case .durgun: break
        }
    }

    /// Çipler ve daire sahnedeki cümlenindir: cümle değişince yandaki kart kapanır.
    private func kartiBirak() {
        if o.kartYanda { o.kartKapat() }
    }

    private func sayfaPaneliniCevir() {
        withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
            if butunSayfa, let panelKonumu { konum = panelKonumu }
            panelKonumu = nil
            sonda = false
            butunSayfa.toggle()
        }
    }

    /// Panelin görünen kısmı (0…1). Sahnedeki cümle hâlâ görünüyorsa yer değişmez; Dinle de aynı cümleden başlar.
    private func panelGorundu(bas: Double, son: Double) {
        guard butunSayfa, konum.sayfa == o.sayfa else { return }
        var yeni = konum
        let degisti = yeni.gorunenYereGit(bas: bas, son: son, sayi: o.belirtecler.count)
        panelKonumu = degisti ? yeni : nil
        dinlemeBasiYaz(yeni)
    }

    private func dinlemeBasiYaz(_ k: SahneKonumu) {
        o.durum.dinlemeBasi = k.sira > 0 ? k.cumle?.aralik.lowerBound : nil
    }

    // MARK: İzleme

    /// Sahnenin cümleleri nereden geliyor: değişince yeniden bölünür.
    private struct Kaynak: Equatable {
        let metin: UUID
        let sayfa: Int
        let toplam: Int
        let kimlik: UInt64
    }

    private var kaynak: Kaynak {
        Kaynak(metin: o.metin.id, sayfa: o.sayfa, toplam: o.toplam, kimlik: o.icerik.kimlik)
    }

    /// Sahne açık sayfayı gösteriyor; sayfa dışarıdan değişince `tazele`ye dek değil.
    private var sayfada: Bool { konum.metin == o.metin.id.uuidString && konum.sayfa == o.sayfa }

    private func tazele() {
        var yeni = konum
        let ilk = konum.metin.isEmpty
        let baskaSayfa = !ilk && !sayfada
        let cumleler = sahneCumleleri(belirtecler: o.belirtecler, baslik: o.sayfa == 0 ? o.baslik : nil)
        yeni.goster(metin: o.metin.id.uuidString, sayfa: o.sayfa, sayfaSayisi: o.toplam, cumleler: cumleler)
        // Sahne okurken seçildiyse (tema değişti) okurun bıraktığı yerden açılır.
        let birakilan = ilk ? OkumaYeri.belirtec(oran: o.model.yer, sayi: o.belirtecler.count) : nil
        // Başka sayfa (bölüm listesi, sonraki sayfa düğmesi) kendi cümlesinden başlar: okunan sözcük ve yandaki kart önceki
        // sayfanındır. "Bütün sayfa"da kart açık kalır, sahne onun cümlesini izler.
        let hedef = baskaSayfa ? (butunSayfa ? o.seciliParca?.id : nil) : o.okunan ?? o.seciliParca?.id ?? birakilan
        if let hedef { yeni.belirteceGit(hedef) }
        if let sira = Baslatma.simdiki.sahneSirasi(yeni.cumleler.count) { yeni.sirayaGit(sira) }
        konum = yeni
        panelKonumu = nil
        if baskaSayfa { sonda = false }
        if baskaSayfa, !butunSayfa { kartiBirak() }
    }

    private func okunaniIzle(_ belirtec: Int?) {
        guard let belirtec else { return }
        var yeni = konum
        let degisti = yeni.belirteceGit(belirtec)
        guard degisti || sondaAcik else { return }
        degistir(yeni, yon: yeni.sira > konum.sira ? 1 : -1)
        if !butunSayfa { kartiBirak() }
    }

    /// Kart başka bir cümlenin sözcüğü için açıldıysa ("Bütün sayfa"dan) sahne o cümleye gelir.
    /// Sayfa değişirken seçili geçiş de değişir: o yeri `tazele` seçer, bıraktığı kart sahneyi götürmez.
    private func secileneGit(_ belirtec: Int?) {
        guard let belirtec, sayfada, o.durum.acikKart != nil else { return }
        var yeni = konum
        guard yeni.belirteceGit(belirtec) else { return }
        degistir(yeni, yon: yeni.sira > konum.sira ? 1 : -1)
    }

    private struct Yer: Equatable {
        let sayfa: Int
        let sira: Int
        let sayi: Int
        let kimlik: UInt64
    }

    private var yer: Yer {
        Yer(sayfa: konum.sayfa, sira: konum.sira, sayi: konum.cumleler.count, kimlik: o.icerik.kimlik)
    }

    /// Sahnede duran cümle; "Bütün sayfa" açıkken nil (panel görünen sözcükleri kendisi bildirir).
    private var gosterilen: Yer? { butunSayfa ? nil : yer }

    /// Okurun yeri ve Dinle'nin başlayacağı yer.
    private func yeriBildir() {
        dinlemeBasiYaz(konum)
        guard konum.sayfa == o.sayfa, let c = konum.cumle else { return }
        o.model.yer = OkumaYeri.oran(belirtec: cumleBasi(c), sayi: o.belirtecler.count)
    }

    /// İlk cümle sayfanın başından sayılır: gövdeden önceki gizli başlık da görülmüştür (öbür temalardaki gibi).
    private func cumleBasi(_ c: SahneCumlesi) -> Int { konum.sira > 0 ? c.aralik.lowerBound : 0 }

    /// Görülen cümle (okuma ilerlemesi).
    private func gorulduBildir() {
        guard !butunSayfa, konum.sayfa == o.sayfa, let c = konum.cumle else { return }
        let bas = cumleBasi(c), o = self.o
        // Asıl ↔ Kolay geçişinde ziyaret aynı adımda sıfırlanır: cümle sonraki adımda, yeni ziyarete yazılır.
        Task { @MainActor in o.goruldu(belirtecler: min(bas, c.aralik.upperBound)...c.aralik.upperBound) }
    }
}

/// Okunan sözcüğü sahnenin gövdesi dışında izler: her sözcükte bütün sahne yeniden kurulmaz.
private struct SahneOkunanIzleyici: View {
    let o: OkuBaglami
    let degisti: (Int?) -> Void

    var body: some View {
        Color.clear
            .onChange(of: o.okunan) { _, yeni in degisti(yeni) }
            .accessibilityHidden(true)
    }
}

// MARK: - Ölçüler

/// Bir çizimin bütün çerçeveleri.
@MainActor
struct SahneOkuOlcusu {
    let pencere: CGSize
    let d: SahneDuzeni
    /// Sahnedeki cümlenin parçaları ve ölçülen yazısı.
    let parcalar: [OkumaParcasi]
    let yazi: SahneMetinOlcusu
    /// "Bütün sayfa" panelinin ve metnin sonundaki durağın yeri.
    let sayfaPaneli: CGRect
    /// Ayrıntı paneli açıksa yeri. Geniş pencerede sahne onun soluna çekilir; darca pencerede üstüne gelir.
    let ayrintiPaneli: CGRect?
    /// Sağ alttaki dört düğme; adlarıyla ancak geniş yerde sığar, yoksa yalnız simgeleri kalır (`kisa`).
    let sagDugmeler: CGRect
    let kisa: Bool

    static let panelGenisligi: CGFloat = 392

    init(o: OkuBaglami, konum: SahneKonumu, pencere: CGSize, butunSayfa: Bool, sonda: Bool, ayrinti: Bool,
         olcum: SahneOlcum) {
        self.pencere = pencere
        let panelAcik = o.kartYanda && (butunSayfa || ayrinti) && !sonda
        let panel = Self.panelGenisligi
        let cekilir = panelAcik && !butunSayfa && pencere.width - panel - 32 >= 900
        let alan = CGSize(width: cekilir ? pencere.width - panel - 32 : pencere.width, height: pencere.height)

        let cumle = konum.cumle
        let parcalar = cumle.map { c in o.dilim(c.parcalar.map { (belirtec: $0.belirtec, metin: $0.metin) }) } ?? []
        let karakter = cumle?.metin.count ?? 0
        let ilk = sahneDuzeni(pencere: alan, karakter: karakter)
        let yazi = olcum.olc(parcalar, secili: o.kartYanda ? o.seciliParca?.id : nil, boy: ilk.yazi.boy, okur: o.yaziBoyutu, enGenis: ilk.cumle.width)
        let d = sahneDuzeni(pencere: alan, karakter: karakter, olculenYukseklik: yazi.yukseklik)
        self.parcalar = parcalar
        self.yazi = yazi
        self.d = d
        let sag = min(d.denetimler.minX - 40, 480)
        sagDugmeler = CGRect(x: alan.width - 24 - sag, y: d.sagDugmeler.minY, width: sag, height: 48)
        kisa = sag < 450

        let ust = d.butunSayfa.minY
        let alt = d.sagDugmeler.minY - 16
        if panelAcik {
            let r = CGRect(x: pencere.width - 24 - panel, y: ust, width: panel,
                           height: (cekilir ? pencere.height - 24 : alt) - ust)
            ayrintiPaneli = r
            let en = min(r.minX - 16 - 24, 900)
            sayfaPaneli = CGRect(x: 24 + (r.minX - 40 - en) / 2, y: ust, width: en, height: d.butunSayfa.height)
        } else {
            ayrintiPaneli = nil
            sayfaPaneli = d.butunSayfa
        }
    }
}

// MARK: - Orta

/// Resim dairesi, üç cümle ve çipler.
private struct SahneOrta: View {
    let o: OkuBaglami
    let s: SahneOkuOlcusu
    let konum: SahneKonumu
    let yon: Int
    /// Son cümleden sonra metnin sonundaki durak var.
    let sonuVar: Bool
    let ayrinti: Binding<Bool>
    let git: (Int) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            SahneIsigi(o: o, parcalar: s.parcalar, konum: konum, cap: s.d.daire.width)
                .sahneYeri(s.d.halka)
            if o.kartYanda {
                SahneKartAraclari(o: o, ayrinti: ayrinti)
                    .sahneYeri(CGRect(x: s.d.halka.maxX + 14, y: s.d.halka.midY - 60, width: 150, height: 120), .leading)
                    .transition(.opacity)
            }
            if let r = s.d.oncekiCumle, let c = konum.onceki {
                SahneKomsuCumle(metin: c.metin, ileri: false, git: { git(-1) })
                    .opacity(o.model.metinGizli ? 0 : 1)
                    .sahneYeri(r)
                    .transition(.opacity)
            }
            SahneCumlesiGorunumu(o: o, s: s, konum: konum, yon: yon)
                .sahneYeri(s.d.cumle, .top)
            if let r = s.d.sonrakiCumle {
                sonraki
                    .opacity(o.model.metinGizli ? 0 : 1)
                    .sahneYeri(r)
            }
            SahneCipSirasi(o: o, parcalar: s.parcalar, boyut: s.d.cipler.size)
                .sahneYeri(s.d.cipler)
        }
    }

    /// Sonraki cümle; sayfanın son cümlesinde sonraki sayfa, metnin sonunda son durak ya da dönüş.
    @ViewBuilder
    private var sonraki: some View {
        if let c = konum.sonraki {
            SahneKomsuCumle(metin: c.metin, ileri: true, git: { git(1) })
        } else if sonuVar {
            Button { git(1) } label: {
                HStack(spacing: 7) {
                    Text(verbatim: "Metnin sonu")
                    Image(systemName: "chevron.right")
                }
            }
            .buttonStyle(SahneKomsuBicimi())
            .help("Metnin sonu (sağ ok)")
            .accessibilityLabel(Text(verbatim: "Metnin sonu"))
        } else if konum.sayfaSayisi > 0 {
            OkuSonrakiDugmesi(o: o)
                .buttonStyle(SahneKomsuBicimi())
        }
    }
}

/// Şimdiki cümle. Sığmayan cümle kendi alanında kayar; dinlerken okunan sözcük görünür tutulur.
private struct SahneCumlesiGorunumu: View {
    let o: OkuBaglami
    let s: SahneOkuOlcusu
    let konum: SahneKonumu
    let yon: Int
    @Environment(\.accessibilityReduceMotion) private var hareketiAzalt

    var body: some View {
        ZStack(alignment: .top) {
            if konum.cumle != nil {
                metin
                    .id("\(konum.sayfa)-\(konum.sira)-\(o.icerik.kimlik)")
                    .transition(gecis)
            } else if konum.sayfaSayisi > 0 {
                Text("Bu sayfada okunacak metin yok")
                    .sahneYazisi(26, 600, sikilik: -0.02)
                    .foregroundStyle(Tema.Renk.zeminIkincil)
                    .transition(.opacity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Cümle \(konum.sira + 1) / \(max(konum.cumleler.count, 1))"))
    }

    @ViewBuilder
    private var metin: some View {
        let satirlar = OkuMetni(o, bicim: bicim, parcalar: s.parcalar)
            .frame(width: s.yazi.genislik)
            // Hap açılıp kapanırken sözcükler yana kayar, sıçramaz.
            .animation(Tema.Hareket.uygun(hareketiAzalt), value: o.kartYanda ? o.seciliParca?.id : nil)
        if s.d.kayar {
            ScrollViewReader { kaydirma in
                ScrollView(.vertical) {
                    satirlar
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .onChange(of: o.okunan) { _, yeni in
                    guard yeni != nil else { return }
                    withAnimation(Tema.Hareket.uygun(hareketiAzalt)) {
                        kaydirma.scrollTo(OkunanCapasi.kimlik, anchor: .center)
                    }
                }
            }
        } else {
            satirlar.fixedSize(horizontal: false, vertical: true)
        }
    }

    private var bicim: OkuMetniBicimi {
        OkuMetniBicimi(katsayi: s.yazi.katsayi, satirKati: SahneOlcum.satirKati, paragrafKati: 0,
                       enGenis: max(s.yazi.genislik, 1), ortala: true, agirlik: SahneOlcum.agirlik,
                       harfAraligi: SahneOlcum.harfAraligi, renk: Tema.Renk.zeminYazi, resim: .yok,
                       secili: secili)
    }

    /// Kartı açık sözcüğün hapı (taslakta 50 puntoda köşe 16, yanlarda 14, 68 yüksek): satırda kendi yerini açar.
    private var secili: OkuMetniBicimi.Secili {
        let p = s.yazi.punto
        return OkuMetniBicimi.Secili(zemin: SahneRenk.vurgu, yazi: SahneRenk.vurguYazi, kose: (p * 0.32).rounded(),
                                     pay: s.yazi.pay, yer: s.yazi.yer, ust: (p * 0.2).rounded(), alt: (p * 0.14).rounded())
    }

    /// Yeni cümle gidiş yönünden gelir, eskisi yerinde solar.
    private var gecis: AnyTransition {
        if hareketiAzalt { return .opacity }
        return .asymmetric(insertion: .offset(x: 36 * CGFloat(yon)).combined(with: .opacity), removal: .opacity)
    }
}
#endif
