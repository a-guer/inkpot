#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Sokağın sonundaki kitapçı: iki ev eninde, tenteli, kornişli dükkân. Vitrininin yerinde hazır kitaplıktan metinlerin
/// durduğu levha vardır. Çizim sırası: çatı, `govde`, saçak bandı, pencereler, tente; kapısı ve vitrini çizilmez.
/// `x`'ler kayan içeriğin, `y`'ler pencerenin koordinatındadır.
public struct AksamKitapci: Equatable, Sendable {
    /// Duvarın tamamı; `ev.govde` yalnız pencere katıdır.
    public let govde: CGRect
    /// Çatı, saçak bandı ve pencereler.
    public let ev: AksamEvi
    /// Duvar rengi (`0xRRGGBB`).
    public let renk: UInt32
    public let cati: CGRect
    public let tente: [AksamEvi.TenteSeridi]
    /// Metinlerin levhası; rıhtım çubuğunun 4 üstünde biter.
    public let levha: CGRect
    /// Levhaya sığan metin (2–4) ve bir metnin yüksekliği.
    public let satir: Int
    public let satirBoyu: CGFloat
    /// Çatı, tente ve levha dahil bütün dükkân.
    public let cerceve: CGRect

    init(sokak s: AksamSokagi, x: CGFloat, en: CGFloat) {
        let k = s.dikeyOlcek, b = s.olcek
        let boy = 330 * k, ust = s.taban - boy
        let alt = AksamKabuk(boyut: s.boyut).dock.minY - 4
        satirBoyu = (min(56, 46 + 10 * (s.boyut.height - 600) / 300) * b).rounded()
        // Levhanın başlığı ve payları.
        let ekler = 62 * b
        satir = min(max(Int(((alt - ust - 92 * k - ekler) / satirBoyu).rounded(.down)), 2), 4)
        let levhaBoyu = ekler + CGFloat(satir) * satirBoyu
        let levha = CGRect(x: x, y: alt - levhaBoyu, width: en, height: levhaBoyu)

        let tenteAlti = levha.minY + k
        let serit = 2 * Int((en / (44 * k)).rounded()) + 1
        let q = (en + 12 * k) / CGFloat(serit)
        tente = (0..<serit).map { i in
            AksamEvi.TenteSeridi(duz: CGRect(x: x - 6 * k + CGFloat(i) * q, y: tenteAlti - 28 * k, width: q, height: 18 * k),
                                 sarkma: min(q / 2, 11 * k), kirmizi: i % 2 == 0)
        }
        // Pencere katı tentenin üstünde kalan duvardır; `AksamEvi` kapı katı için 100 pay bırakır.
        let duvar = tenteAlti - 30 * k - ust
        ev = AksamEvi(govde: CGRect(x: x, y: ust, width: en, height: max(duvar + 100 * k, 120 * k)), cati: .duz, kat: 1,
                      sutun: max(4, Int((en / (64 * k)).rounded())), yanan: nil, olcek: k, tohum: 7)
        govde = CGRect(x: x, y: ust, width: en, height: boy)
        let catiBoyu = AksamEvi.catiBoyu(.duz) * k
        cati = CGRect(x: x, y: ust - catiBoyu, width: en, height: catiBoyu)
        renk = AksamBoya.duvarlar[3]
        self.levha = levha
        cerceve = CGRect(x: x - 8 * k, y: ust - catiBoyu, width: en + 16 * k, height: levha.maxY - ust + catiBoyu)
    }
}

/// Akşam'ın Kitaplık'ı: metinlerin evleri, sonunda kitapçı. Metin yokken sokağın ortasında davet panosu ve yanında kitapçı.
public struct AksamKitaplikYerlesimi: Equatable, Sendable {
    /// Başlıklar, taban ve yatay kayma; kitapçının iki evlik yeri de sokağın içindedir.
    public let sokak: AksamSokagi
    /// Metinlerin evleri, metin sırasıyla.
    public let evler: [AksamSokakEvi]
    public let kitapci: AksamKitapci
    /// "İlk evi sen kur" panosunun yeri; yalnız metin yokken.
    public let davet: CGRect?

    public init(metinSayisi: Int, boyut: CGSize) {
        let n = max(0, metinSayisi)
        guard n == 0 else {
            sokak = AksamSokagi(metinSayisi: n + 2, boyut: boyut)
            evler = Array(sokak.evler.prefix(n))
            let bas = sokak.evler[n].govde, son = sokak.evler[n + 1].govde
            kitapci = AksamKitapci(sokak: sokak, x: bas.minX, en: son.maxX - bas.minX)
            davet = nil
            return
        }
        let s = AksamSokagi(metinSayisi: 0, boyut: boyut)
        let g = s.boyut.width, ara: CGFloat = g < 1100 ? 24 : 36, ikiEv = 426 * s.olcek
        let sigan = min(g - 48, 480 * s.olcek + ara + ikiEv)
        let en = min(ikiEv, (sigan - ara) * 0.47), davetEni = sigan - ara - en, x = (g - sigan) / 2
        let ust = s.altBaslik.maxY + 8, alt = AksamKabuk(boyut: boyut).dock.minY - 8
        sokak = s
        evler = []
        kitapci = AksamKitapci(sokak: s, x: x + davetEni + ara, en: en)
        davet = CGRect(x: x, y: ust, width: davetEni, height: alt - ust)
    }

    /// Yatay kayma `kayma` iken penceredeki evler (`AksamSokagi.gorunenler`) ve kitapçı.
    public func gorunenler(kayma: CGFloat) -> (evler: Range<Int>, kitapci: Bool) {
        guard !evler.isEmpty else { return (0..<0, true) }
        let r = sokak.gorunenler(kayma: kayma), n = evler.count
        return (min(r.lowerBound, n)..<min(r.upperBound, n), r.upperBound > n)
    }
}
