import Foundation

/// `SahneKonumu.ileri()` / `geri()`'nin sonucu.
public enum SahneIstegi: Equatable, Sendable {
    /// Gidecek yer yok (metnin başı ya da sonu, metin yok).
    case kal
    /// Aynı sayfada bu cümleye geçildi.
    case cumle(Int)
    /// Bu sayfa (0'dan) açılmalı. Konum, sayfa `goster` ile gelene dek değişmez.
    case sayfa(Int)
}

/// Sahnedeki yer: hangi sayfanın hangi cümlesi. Görünüm sayfa, metin ya da belirteç değişince `goster`'i çağırır;
/// sayfayı kendisi açar, konum yalnız ister.
public struct SahneKonumu: Equatable, Sendable {
    private struct Bekleyen: Equatable, Sendable {
        let sayfa: Int
        let sondan: Bool
    }

    /// Gösterilen metnin kimliği.
    public private(set) var metin = ""
    /// 0'dan sayfa sırası.
    public private(set) var sayfa = 0
    public private(set) var sayfaSayisi = 0
    public private(set) var cumleler: [SahneCumlesi] = []
    /// Şimdiki cümlenin sırası; cümle yoksa 0.
    public private(set) var sira = 0
    /// `ileri`/`geri`'nin istediği sayfa; sayfa gelince de durur, sayfa içinde kıpırdayınca ya da başka sayfada düşer.
    private var bekleyen: Bekleyen?

    /// Boş sahne: ileri ve geri `.kal` verir.
    public init() {}

    /// Şimdiki cümle; sayfada cümle yoksa nil.
    public var cumle: SahneCumlesi? { cumleler.indices.contains(sira) ? cumleler[sira] : nil }
    /// Aynı sayfadaki önceki cümle; sayfanın ilk cümlesinde nil.
    public var onceki: SahneCumlesi? { cumleler.indices.contains(sira - 1) ? cumleler[sira - 1] : nil }
    /// Aynı sayfadaki sonraki cümle; sayfanın son cümlesinde nil.
    public var sonraki: SahneCumlesi? { cumleler.indices.contains(sira + 1) ? cumleler[sira + 1] : nil }
    /// İleri düğmesi açık mı (sonraki cümle ya da sayfa var).
    public var ileriVar: Bool { sonraki != nil || sayfa + 1 < sayfaSayisi }
    /// Geri düğmesi açık mı (önceki cümle ya da sayfa var).
    public var geriVar: Bool { onceki != nil || (sayfa > 0 && sayfaSayisi > 0) }

    /// Gösterilen sayfayı bildirir; aynı girdiyle yinelenmesi bir şey değiştirmez.
    /// - Aynı metnin aynı sayfası (Asıl ↔ Kolay, yeni çözüm): sıra korunur, yeni cümle sayısına sığdırılır.
    /// - `ileri`/`geri`'nin istediği sayfa: ilk ya da son cümlesi. İstek okur sayfada kıpırdayana dek geçerlidir: sayfa
    ///   önce boş ya da asıl metinle gelip sonra değişirse (diskten gelen kolay sürüm) yer yine ilk ya da son cümledir.
    /// - Başka sayfa ya da metin: ilk cümle.
    public mutating func goster(metin: String, sayfa: Int, sayfaSayisi: Int, cumleler: [SahneCumlesi]) {
        let sayi = max(sayfaSayisi, 0)
        let yeni = min(max(sayfa, 0), max(sayi - 1, 0))
        let ayniMetin = metin == self.metin
        let ayniYer = ayniMetin && yeni == self.sayfa
        self.metin = metin
        self.sayfa = yeni
        self.sayfaSayisi = sayi
        self.cumleler = cumleler
        let son = max(cumleler.count - 1, 0)
        if ayniMetin, let b = bekleyen, b.sayfa == yeni {
            sira = b.sondan ? son : 0
        } else if ayniYer {
            sira = min(sira, son)
        } else {
            sira = 0
            bekleyen = nil
        }
    }

    /// Sonraki cümle; sayfanın son cümlesinde (ya da cümlesiz sayfada) sonraki sayfa ilk cümlesiyle istenir.
    public mutating func ileri() -> SahneIstegi {
        if sonraki != nil {
            sirayaGit(sira + 1)
            return .cumle(sira)
        }
        guard ileriVar else { return .kal }
        bekleyen = Bekleyen(sayfa: sayfa + 1, sondan: false)
        return .sayfa(sayfa + 1)
    }

    /// Önceki cümle; sayfanın ilk cümlesinde (ya da cümlesiz sayfada) önceki sayfa son cümlesiyle istenir.
    public mutating func geri() -> SahneIstegi {
        if onceki != nil {
            sirayaGit(sira - 1)
            return .cumle(sira)
        }
        guard geriVar else { return .kal }
        bekleyen = Bekleyen(sayfa: sayfa - 1, sondan: true)
        return .sayfa(sayfa - 1)
    }

    /// `yeni` sıradaki cümleye gider (ilerleme çizgisine basınca); aralık dışı sıra sığdırılır. Bekleyen sayfa isteği düşer.
    public mutating func sirayaGit(_ yeni: Int) {
        sira = min(max(yeni, 0), max(cumleler.count - 1, 0))
        bekleyen = nil
    }

    /// "Bütün sayfa"dan dönüş: panelde sayfanın `bas`…`son` kısmı (0…1) görünüyor. Şimdiki cümle orada başlıyorsa kalır;
    /// değilse görünen kısmın başındaki cümleye gider ve true döner. `sayi`: sayfanın belirteç sayısı.
    @discardableResult
    public mutating func gorunenYereGit(bas: Double, son: Double, sayi: Int) -> Bool {
        guard let c = cumle, bas.isFinite, son.isFinite, sayi > 0 else { return false }
        // Panelin yeri yükseklikten, cümleninki belirteçten: küçük fark cümleyi değiştirmesin.
        let pay = 0.02, yer = OkumaYeri.oran(belirtec: sira == 0 ? 0 : c.aralik.lowerBound, sayi: sayi)
        guard yer < bas - pay || yer > son + pay else { return false }
        return belirteceGit(OkumaYeri.belirtec(oran: bas, sayi: sayi) ?? 0)
    }

    /// `belirtec`'i içeren cümleye gider (`sahneCumleSirasi`); dinleme okunan sözcükle, "Bütün sayfa" dokunulan
    /// kelimeyle çağırır. Cümle değiştiyse true; geçersiz belirteçte ya da aynı cümlede false ve hiçbir şey değişmez.
    @discardableResult
    public mutating func belirteceGit(_ belirtec: Int) -> Bool {
        guard let yeni = sahneCumleSirasi(belirtec: belirtec, cumleler: cumleler), yeni != sira else { return false }
        sirayaGit(yeni)
        return true
    }
}
