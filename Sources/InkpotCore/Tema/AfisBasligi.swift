#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// Afişteki başlığın satırları.
public struct AfisBasligi: Equatable, Sendable {
    /// Satır satır sözcük sıraları; boşluksuz ve sırayla bütün sözcükler.
    public let satirlar: [Range<Int>]
    /// Yazının küçülmesi (1…0,75).
    public let olcek: CGFloat
}

/// Başlığı en çok `enCokSatir` satıra böler. Satırlar sırayla dolar (taslaktaki gibi); son satır kısa kalırsa (tek sözcük
/// ya da en geniş satırın yarısından dar) aynı sayıda satır dengelenir: en geniş satır olabildiğince dar, sonra satırlar
/// birbirine olabildiğince yakın. Sığmazsa yazı %75'e kadar küçülür; yine sığmazsa nil (başlık kısaltılacak).
/// `sozcukEnleri`, `boslukEni` ve `genislik` aynı birimde, ölçek 1'de.
public func afisBasligi(sozcukEnleri: [CGFloat], boslukEni: CGFloat, genislik: CGFloat,
                        enCokSatir: Int) -> AfisBasligi? {
    guard !sozcukEnleri.isEmpty, enCokSatir > 0, genislik.isFinite, genislik > 0,
          boslukEni.isFinite, sozcukEnleri.allSatisfy({ $0.isFinite && $0 >= 0 }) else { return nil }
    for adim in 0...5 {
        let olcek = 1 - CGFloat(adim) * 0.05
        let sirali = siraliSatirlar(sozcukEnleri, boslukEni, genislik / olcek)
        guard let sirali, sirali.count <= enCokSatir else { continue }
        return AfisBasligi(satirlar: dengele(sirali, sozcukEnleri, boslukEni), olcek: olcek)
    }
    return nil
}

private func satirEni(_ r: Range<Int>, _ enler: [CGFloat], _ bosluk: CGFloat) -> CGFloat {
    enler[r].reduce(0, +) + CGFloat(max(r.count - 1, 0)) * bosluk
}

/// Her satıra sığdığı kadar sözcük; tek başına sığmayan sözcük varsa nil.
private func siraliSatirlar(_ enler: [CGFloat], _ bosluk: CGFloat, _ genislik: CGFloat) -> [Range<Int>]? {
    var satirlar: [Range<Int>] = []
    var bas = 0
    for i in enler.indices {
        guard enler[i] <= genislik else { return nil }
        if i > bas, satirEni(bas..<(i + 1), enler, bosluk) > genislik {
            satirlar.append(bas..<i)
            bas = i
        }
    }
    satirlar.append(bas..<enler.count)
    return satirlar
}

private func dengele(_ sirali: [Range<Int>], _ enler: [CGFloat], _ bosluk: CGFloat) -> [Range<Int>] {
    guard sirali.count > 1, let son = sirali.last else { return sirali }
    let enGenis = sirali.map { satirEni($0, enler, bosluk) }.max() ?? 0
    guard son.count == 1 || satirEni(son, enler, bosluk) < enGenis / 2 else { return sirali }
    let n = enler.count, k = sirali.count
    // enDar[i]: ilk i sözcüğün, o turdaki satır sayısıyla, en geniş satırının en dar hâli.
    var enDar = (0...n).map { $0 == 0 ? CGFloat.zero : .infinity }
    for _ in 0..<k {
        var yeni = Array(repeating: CGFloat.infinity, count: n + 1)
        for i in 1...n {
            for j in 0..<i { yeni[i] = min(yeni[i], max(enDar[j], satirEni(j..<i, enler, bosluk))) }
        }
        enDar = yeni
    }
    let sinir = enDar[n] + 0.0001
    // O enin içinde satırlar birbirine en yakın olsun: enlerin kareleri toplamı en küçük.
    var kare = (0...n).map { $0 == 0 ? CGFloat.zero : .infinity }
    var secim: [[Int]] = []
    for _ in 0..<k {
        var yeni = Array(repeating: CGFloat.infinity, count: n + 1), bas = Array(repeating: 0, count: n + 1)
        for i in 1...n {
            for j in 0..<i {
                let en = satirEni(j..<i, enler, bosluk)
                guard en <= sinir, kare[j] + en * en < yeni[i] else { continue }
                yeni[i] = kare[j] + en * en
                bas[i] = j
            }
        }
        kare = yeni
        secim.append(bas)
    }
    var satirlar: [Range<Int>] = []
    var i = n
    for bas in secim.reversed() {
        satirlar.append(bas[i]..<i)
        i = bas[i]
    }
    return satirlar.reversed()
}
