#if os(macOS)
import AppKit
import InkpotCore
import QuartzCore
import SwiftUI

/// Yürüyüşün yeri. Her kaydırma karesinde değişir: yalnız sahne okur, liste ve kart yeniden çizilmez.
@MainActor
@Observable
final class YolKamerasi {
    /// Listenin kamerası; sahneninki bunun `ondekiYol` gerisindedir.
    private(set) var yer = 0.0

    func koy(_ yeni: Double) {
        if yeni != yer { yer = yeni }
    }
}

/// Listenin kayması: küçük haritanın çerçevesi okur.
@MainActor
@Observable
final class YolKaymasi {
    fileprivate(set) var y = 0.0
    fileprivate(set) var gorunen = 0.0
}

/// Yeni okunan metnin lambası: `bas`ta tutuşur, 0,9 sn'de durulur.
struct LambaYanisi: Equatable {
    static let sure = 0.9
    let sira: Int
    let bas: Date

    /// Fitil tutuşur: bir an parlar, titrer, durulur.
    func guc(_ an: Date) -> Double {
        let t = an.timeIntervalSince(bas) / Self.sure
        if t <= 0 { return 0 }
        return t >= 1 ? 1 : min(1, t * 1.5) * (0.86 + 0.14 * sin(t * 26) * (1 - t))
    }
}

/// Sahnede üstünde durulan lambanın ipucu: lambanın başının üstü.
struct LambaIpucu: Equatable {
    let sira: Int
    let x: Double
    let y: Double
}

/// Yolun değişmeyen yanı: metinleri, durakları, listenin yerleşimi, yol boyundaki köyler. Liste başına bir kez kurulur.
@MainActor
final class YolHaritasi {
    enum Oge { case durak(Int), metin(Int) }

    let liste: [YolSatiri]
    let duzen: YolDuzeni
    let yerlesim: YolListeDuzeni
    let arama: YolArama
    let dunya: [YolEsyasi]
    /// Listenin öğeleri, yukarıdan aşağı.
    let ogeler: [(oge: Oge, y: Double)]
    private let siralar: [String: Int]

    init(_ liste: [YolSatiri]) {
        self.liste = liste
        duzen = YolDuzeni(liste)
        yerlesim = YolListeDuzeni(duzen.duraklar)
        arama = YolArama(liste)
        dunya = yolDunyasi(duzen)
        siralar = Dictionary(liste.enumerated().map { ($0.element.id, $0.offset) }, uniquingKeysWith: { ilk, _ in ilk })
        var ogeler: [(oge: Oge, y: Double)] = []
        for (i, d) in duzen.duraklar.enumerated() {
            ogeler.append((.durak(i), yerlesim.durakY[i]))
            for s in d.satirlar { ogeler.append((.metin(s), yerlesim.metinY[s])) }
        }
        self.ogeler = ogeler
    }

    func sira(_ id: String) -> Int? { siralar[id] }

    func durak(_ sira: Int) -> Int { duzen.duraklar.firstIndex { sira < $0.satirlar.upperBound } ?? 0 }

    /// Görünen öğeler ve iki yanda birkaç fazlası.
    func pencere(kayma: Double, gorunen: Double) -> Range<Int> {
        let bas = max(0, oge(kayma) - 3)
        return bas..<max(bas, min(ogeler.count, oge(kayma + gorunen) + 4))
    }

    /// `y`'yi içeren öğe.
    private func oge(_ y: Double) -> Int {
        var a = 0, b = max(ogeler.count - 1, 0)
        while a < b {
            let orta = (a + b + 1) / 2
            if ogeler[orta].y <= y { a = orta } else { b = orta - 1 }
        }
        return a
    }
}

/// Yolun kullanıcıya göre hâli: yanan lambalar, kaldığın yer, anlama yüzdeleri.
@MainActor
final class YolHali {
    /// Satır sırası → okundu mu.
    let okunan: [Bool]
    /// Durak → okunan metinlerinin oranı.
    let oranlar: [Double]
    /// Okunmamış ilk metnin sırası; hepsi okunduysa nil.
    let kalan: Int?
    /// Metnin kimliği → anlama yüzdesi; seviye bilinmiyorsa nil.
    let yuzdeler: [String: Int]?
    /// Durak → metinlerinin ortalama yüzdesi.
    let ortalamalar: [Int?]

    init(_ h: YolHaritasi, _ durum: UygulamaDurumu) {
        let anlik = durum.ciftAnligi
        let okunan = h.liste.map { anlik.okunduMu($0.id) }
        self.okunan = okunan
        oranlar = h.duzen.duraklar.map { d in Double(d.satirlar.count(where: { okunan[$0] })) / Double(max(d.satirlar.count, 1)) }
        kalan = okunan.firstIndex(of: false)
        yuzdeler = durum.hazirYuzdeler()
        ortalamalar = h.duzen.duraklar.map { d in durum.hazirOrtalama(d.satirlar.map { h.liste[$0].id }) }
    }
}

/// Harita ve hâl bir kez kurulur, girdileri değişince yenilenir. Görünüm gövdesinden sorulur, gözlemlenmez.
@MainActor
final class YolBellegi {
    private struct Anahtar: Equatable {
        let cift, ogrenme, kelime: Int
        let siklikVar, hazir: Bool
        let anlayislar: [UUID: MetinAnlayisi]
    }

    private var harita: YolHaritasi?
    private var hal: (anahtar: Anahtar, hal: YolHali)?

    func al(_ durum: UygulamaDurumu, _ oturum: YolOturumu) -> (YolHaritasi, YolHali) {
        let anahtar = Anahtar(cift: durum.ciftSurumu, ogrenme: durum.ogrenmeSurumu, kelime: durum.kelimelerSurumu,
                              siklikVar: durum.siklik != nil, hazir: durum.yolDurumu == .hazir, anlayislar: durum.metinAnlayislari)
        let h: YolHaritasi
        if let harita, harita.liste == durum.yolListesi {
            h = harita
        } else {
            h = YolHaritasi(durum.yolListesi)
            harita = h
            hal = nil
        }
        if let hal, hal.anahtar == anahtar { return (h, hal.hal) }
        let yeni = YolHali(h, durum)
        hal = (anahtar, yeni)
        // İlerlediyse liste bırakıldığı yerde değil, yeni kaldığın yerde açılır. Çift defteri gelmeden kaldığın yer bilinmez.
        if durum.yolDurumu == .hazir, !h.liste.isEmpty { oturum.kalanId = yeni.kalan.map { h.liste[$0].id } }
        return (h, yeni)
    }
}

/// Yolda gezinme: liste, sahne ve kart aynı yürüyüşü buradan sürer. Listenin kayması yürüyüşün kendisidir.
@MainActor
@Observable
final class YolGezintisi {
    /// Listenin kaydırma yeri.
    var konum = ScrollPosition(idType: Int.self)
    /// Klavyenin durduğu satır.
    var etkin = 0
    /// Listede üstünde durulan satır; lambası sahnede halkalanır.
    var vurgu: Int? = nil
    var ipucu: LambaIpucu? = nil
    var yanis: LambaYanisi? = nil
    /// Görünen öğeler (`YolHaritasi.ogeler`).
    private(set) var pencere = 0..<0
    /// Şeritte seçili durak.
    private(set) var durak = 0
    private(set) var kalanGorunur = true

    @ObservationIgnored let kamera = YolKamerasi()
    @ObservationIgnored let kayma = YolKaymasi()
    @ObservationIgnored private var harita: YolHaritasi?
    /// Aramadan çıkınca listenin açılacağı yer.
    @ObservationIgnored private var bekleyen: Double?
    @ObservationIgnored private var yuruyen: YolYuruyeni?

    /// Liste ekrana geldi: yeni yanacak lambanın önünde, yoksa bırakıldığı yerde, o da yoksa kaldığın lambanın önünde açılır.
    func yerles(_ h: YolHaritasi, kalan: Int?, gorunen: Double, oturum: YolOturumu) {
        let ilk = harita == nil
        dur()
        harita = h
        let onunde = { h.yerlesim.kayma(sira: $0, gorunen: gorunen) }
        let y = bekleyen ?? yanis.map { onunde($0.sira) } ?? oturum.kayma.map(Double.init) ?? onunde(kalan ?? h.liste.count - 1)
        if ilk { etkin = kalan ?? h.liste.count - 1 }
        bekleyen = nil
        konum = ScrollPosition(idType: Int.self, y: y)
        kaydi(y, gorunen: gorunen, kalan: kalan, oturum: oturum)
    }

    /// Liste kaydı: kamera yürür; görünen öğeler, seçili durak ve "dön" düğmesi yalnız değişince yazılır.
    func kaydi(_ y: Double, gorunen: Double, kalan: Int?, oturum: YolOturumu) {
        guard let h = harita, gorunen > 0 else { return }
        if y != kayma.y { kayma.y = y }
        if gorunen != kayma.gorunen { kayma.gorunen = gorunen }
        oturum.kayma = y
        kamera.koy(h.yerlesim.kamera(yerler: h.duzen.yerler, kayma: y, gorunen: gorunen))
        if ipucu != nil { ipucu = nil }
        let pencere = h.pencere(kayma: y, gorunen: gorunen), durak = h.yerlesim.durak(kayma: y)
        if pencere != self.pencere { self.pencere = pencere }
        if durak != self.durak { self.durak = durak }
        let gorunur = kalan.map { h.yerlesim.metinY[$0] + YolListeDuzeni.metinBoyu > y + 30 && h.yerlesim.metinY[$0] < y + gorunen - 30 } ?? true
        if gorunur != kalanGorunur { kalanGorunur = gorunur }
    }

    /// O satırın lambasına yürür. Arama açıksa çağıran onu kapatır, liste o yerde açılır.
    func git(_ sira: Int, aramada: Bool = false, hemen: Bool) {
        guard let h = harita, h.liste.indices.contains(sira) else { return }
        etkin = sira
        yuru(h.yerlesim.kayma(sira: sira, gorunen: kayma.gorunen), aramada: aramada, hemen: hemen)
    }

    func duraga(_ i: Int, aramada: Bool = false, hemen: Bool) {
        guard let h = harita, h.yerlesim.durakY.indices.contains(i) else { return }
        etkin = h.duzen.duraklar[i].satirlar.lowerBound
        yuru(h.yerlesim.durakY[i], aramada: aramada, hemen: hemen)
    }

    /// Sahnenin üstündeki iki parmak ya da tekerlek.
    func kaydir(_ fark: Double) {
        ipucu = nil
        atla(kayma.y + fark)
    }

    func atla(_ y: Double) {
        dur()
        koy(y)
    }

    /// Klavyeyle etkin satır değişti; görünmüyorsa (ya da `ortala`) liste ona kayar.
    func etkinlestir(_ sira: Int, ortala: Bool) {
        guard let h = harita, h.liste.indices.contains(sira) else { return }
        etkin = sira
        let y = h.yerlesim.metinY[sira]
        if ortala || y < kayma.y + 8 || y + YolListeDuzeni.metinBoyu > kayma.y + kayma.gorunen - 8 {
            atla(h.yerlesim.kayma(sira: sira, gorunen: kayma.gorunen))
        }
    }

    /// Kullanıcı kaydırınca ya da liste gidince yürüyüş durur.
    func dur() {
        yuruyen?.dur()
        yuruyen = nil
    }

    private func sinirla(_ y: Double) -> Double { min(max(y, 0), max(0, (harita?.yerlesim.boy ?? 0) - kayma.gorunen)) }

    private func koy(_ y: Double) {
        let y = sinirla(y)
        // Ölçü bir kare sonra gelir: art arda gelen küçük kaymalar birikir.
        kayma.y = y
        konum.scrollTo(y: y)
    }

    private func yuru(_ hedef: Double, aramada: Bool, hemen: Bool) {
        dur()
        if aramada {
            bekleyen = hedef
            return
        }
        let bas = kayma.y, fark = sinirla(hedef) - bas
        guard !hemen, abs(fark) >= 2 else { return koy(hedef) }
        // Uzağa giderken de bir saniyeyi geçmez.
        yuruyen = YolYuruyeni(sure: min(0.95, 0.32 + abs(fark) * 0.00012)) { [weak self] p in
            let e = p < 0.5 ? 4 * p * p * p : 1 - pow(2 - 2 * p, 3) / 2
            self?.koy(bas + fark * e)
        }
    }
}

/// Ekranın her karesinde bir adım atan saat; süresi dolunca kendiliğinden durur.
@MainActor
private final class YolYuruyeni: NSObject {
    private let sure: Double
    private let adim: (Double) -> Void
    private var bas: CFTimeInterval?
    private var saat: CADisplayLink?

    /// `adim`: 0…1 arası ilerleme.
    init(sure: Double, adim: @escaping (Double) -> Void) {
        self.sure = sure
        self.adim = adim
        super.init()
        guard let ekran = NSApp.keyWindow?.screen ?? NSScreen.main else {
            adim(1)
            return
        }
        saat = ekran.displayLink(target: self, selector: #selector(kare))
        saat?.add(to: .main, forMode: .common)
    }

    func dur() {
        saat?.invalidate()
        saat = nil
    }

    @objc private func kare(_ s: CADisplayLink) {
        let ilk = bas ?? s.timestamp
        bas = ilk
        let p = min(1, (s.timestamp - ilk) / sure)
        adim(p)
        if p >= 1 { dur() }
    }
}
#endif
