import Foundation

// MARK: Akşam lambaları (K6)

extension OgrenmeDefteri {
    /// Bir akşamın en çok lamba sayısı: birikmiş sayı yoktur.
    public static let aksamSiniri = 12

    /// Bu akşamın sönük lambaları, seçim sırasıyla. `aksam.json`'daki gün bugün değilse seçim
    /// yeniden kurulur ve yazılır: kasabada evi olan (`koydekiler`), sırası gelmiş, bugün notlanmamış
    /// kelimelerden hatırlama olasılığı en düşük `aksamSiniri` tanesi (eşitlikte `description`).
    /// Seçim gün boyu değişmez.
    public func aksamLambalari(koydekiler: Set<KelimeAnahtari>) async throws -> [KelimeAnahtari] {
        let simdi = saat()
        let takvim = takvim
        let bugun = Zamanlayici.gun(simdi, takvim: takvim)
        return try await degistir { veri in
            if veri.aksam?.gun != bugun {
                var adaylar: [(anahtar: KelimeAnahtari, olasilik: Double)] = []
                for kayit in veri.kayitlar.values where koydekiler.contains(kayit.anahtar) {
                    guard let fsrs = kayit.fsrs,
                          Zamanlayici.siradaMi(fsrs, simdi: simdi, takvim: takvim),
                          !kayit.bugunNotlandi(simdi: simdi, takvim: takvim) else { continue }
                    adaylar.append((kayit.anahtar, Zamanlayici.hatirlama(fsrs, simdi: simdi, takvim: takvim)))
                }
                adaylar.sort {
                    $0.olasilik != $1.olasilik ? $0.olasilik < $1.olasilik
                        : $0.anahtar.description < $1.anahtar.description
                }
                veri.aksam = AksamOzeti(gun: bugun,
                                        secilenler: adaylar.prefix(Self.aksamSiniri).map(\.anahtar),
                                        yakilanlar: [])
            }
            let yanan = Set(veri.aksam?.yakilanlar ?? [])
            return (veri.aksam?.secilenler ?? []).filter { !yanan.contains($0) }
        }
    }

    /// Bugünün bütün seçimi, yakılanlar dahil (çiftlerin akşam payı için); `aksam.json` bugünün değilse boş.
    public func aksamSecimi() -> [KelimeAnahtari] {
        guard let aksam = veri.aksam, aksam.gun == Zamanlayici.gun(saat(), takvim: takvim) else { return [] }
        return aksam.secilenler
    }

    /// Yürüyüşte verilen bir cevap; çiftin cevabı çift defterinindir, burada yok sayılır. Bugün notlanmadıysa `iyi` ya da `unuttu` (`yuruyus`);
    /// notlandıysa not yok. `hatirladi` ise ve kelime bugünün seçimindeyse lamba yanar: kelime
    /// bugün zaten notlanmış olsa da (R2-4). Önce `ogrenme.json`, sonra `aksam.json` yazılır.
    public func yuruyusCevabi(_ c: YuruyusCevabi) async throws {
        guard let anahtar = c.anahtar else { return }
        let simdi = saat()
        let takvim = takvim
        let bugun = Zamanlayici.gun(simdi, takvim: takvim)
        try await degistir { veri in
            if var kayit = veri.kayitlar[anahtar], let fsrs = kayit.fsrs,
               !kayit.bugunNotlandi(simdi: simdi, takvim: takvim) {
                let not: Not = c.hatirladi ? .iyi : .unuttu
                kayit.fsrs = Zamanlayici.sonraki(fsrs, not: not, simdi: simdi, takvim: takvim)
                kayit.ardisikBasari = c.hatirladi ? kayit.ardisikBasari + 1 : 0
                kayit.tekrarEkle(Tekrar(tarih: simdi, not: not, kaynak: .yuruyus))
                veri.kayitlar[anahtar] = kayit
            }
            if c.hatirladi { Self.yak(&veri.aksam, anahtar, bugun: bugun) }
        }
    }
}

// MARK: Yürüyüş kartları ve durum makinesi

/// Kartın sorulduğu yön: resimden kelimeye, kelimeden resme ya da sesten kelimeye (§5.6: yalnız ses çalınır,
/// resim ve yazı gizli).
public enum YuruyusYonu: String, Sendable { case resimden, kelimeden, sesten }

extension YuruyusYonu {
    /// K6: tohum `kararliOzet("anahtar|gün")`; aynı gün aynı kelime hep aynı yönde sorulur. Kalan 0 ise
    /// kelimeden resme; 1 ise ve İngilizce ses yüklüyse (`sesVar`) sesten kelimeye; değilse resimden
    /// kelimeye. Ses yokken sesten yönü hiç seçilmez ve dağılım sesin olmadığı günlerdekiyle aynıdır.
    public static func yon(_ a: KelimeAnahtari, gun: String, sesVar: Bool = false) -> YuruyusYonu {
        switch kararliOzet("\(a)|\(gun)") % 3 {
        case 0: .kelimeden
        case 1 where sesVar: .sesten
        default: .resimden
        }
    }
}

public struct YuruyusKarti: Equatable, Sendable, Identifiable {
    public let id: KelimeAnahtari
    public let lemma: String
    public let sayilabilirlik: Sayilabilirlik?
    public let anlam: String
    public let resim: String
    public let yer: KasabaYeri
    public let yon: YuruyusYonu
    /// Göster adımı için: isimde "a/an" / "some" çipi, düzensiz fiilde üç biçim (`yuruyusGosterimi`).
    public let tur: SozcukTuru
    public let duzensiz: Bool
    /// Kartın fiil biçimleri (geçmiş, geçmiş ortaç); lemma bunlara katılmaz.
    public let fiilBicimleri: [String]

    public init(id: KelimeAnahtari, lemma: String, sayilabilirlik: Sayilabilirlik?, anlam: String, resim: String,
                yer: KasabaYeri, yon: YuruyusYonu, tur: SozcukTuru = .isim, duzensiz: Bool = false,
                fiilBicimleri: [String] = []) {
        self.id = id; self.lemma = lemma; self.sayilabilirlik = sayilabilirlik; self.anlam = anlam
        self.resim = resim; self.yer = yer; self.yon = yon
        self.tur = tur; self.duzensiz = duzensiz; self.fiilBicimleri = fiilBicimleri
    }

    /// Aynı kart, başka yönde (ekran görüntüsü modu yönü sabitler).
    public func yonlu(_ yon: YuruyusYonu) -> YuruyusKarti {
        YuruyusKarti(id: id, lemma: lemma, sayilabilirlik: sayilabilirlik, anlam: anlam, resim: resim, yer: yer,
                     yon: yon, tur: tur, duzensiz: duzensiz, fiilBicimleri: fiilBicimleri)
    }
}

/// Kartı, çizimi ya da (belli) türü olmayan kelime atlanır. `sesVar`: İngilizce ses yüklü mü (yoksa
/// sesten yönü seçilmez).
public func yuruyusKartlari(_ anahtarlar: [KelimeAnahtari], kelimeler: [KelimeAnahtari: KelimeKaydi],
                            gun: String, sesVar: Bool = false) -> [YuruyusKarti] {
    anahtarlar.compactMap { a in
        guard let k = kelimeler[a], k.turBiliniyor, let kart = k.kart, let cizim = k.guncelCizim,
              let yer = kasabaYeri(tur: k.tur, sayilabilirlik: kart.sayilabilirlik) else { return nil }
        return YuruyusKarti(id: a, lemma: k.id.lemma, sayilabilirlik: kart.sayilabilirlik, anlam: kart.anlam,
                            resim: cizim.dosya, yer: yer, yon: YuruyusYonu.yon(a, gun: gun, sesVar: sesVar),
                            tur: k.tur, duzensiz: kart.duzensiz, fiilBicimleri: kart.fiilBicimleri)
    }
}

// MARK: Göster adımı (§5.6)

/// Göster adımının İngilizceye özgü eki: isimde "a/an mı some mı?" yanıtı (renkli çip), düzensiz fiilde
/// üç biçim (yazılı ve, ses yüklüyse, sesli).
public struct YuruyusGosterimi: Equatable, Sendable {
    /// İsmin çipi (`HalkaRengi.isaret`: "a/an", "some", "a/an · some"); isim değilse ya da sayılabilirliği
    /// bilinmiyorsa nil.
    public let cip: HalkaRengi?
    /// Düzensiz fiilin üç biçimi: "go – went – gone"; yoksa nil.
    public let bicimMetni: String?
    /// Sesli okunacak metin: "go, went, gone" (virgüller ses motoruna kısa duraklar verir); yoksa nil.
    public let okunacak: String?
}

public func yuruyusGosterimi(_ kart: YuruyusKarti) -> YuruyusGosterimi {
    var cip: HalkaRengi? = nil
    if kart.tur == .isim {
        let h = halkaRengi(sayilabilirlik: kart.sayilabilirlik, duzensiz: kart.duzensiz, tur: .isim)
        if h != .notr { cip = h }
    }
    let bicimler = kart.fiilBicimleri.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    guard kart.tur == .fiil, kart.duzensiz, !bicimler.isEmpty else {
        return YuruyusGosterimi(cip: cip, bicimMetni: nil, okunacak: nil)
    }
    let uc = [kart.lemma] + bicimler
    return YuruyusGosterimi(cip: cip, bicimMetni: uc.joined(separator: " – "), okunacak: uc.joined(separator: ", "))
}

/// Uygulamanın deftere ilettiği olay. `ilkCevap`: kartın bu yürüyüşteki ilk cevabı. Çift kartında `anahtar` nil,
/// `ciftKimligi` doludur: olay kelime defterine değil çift defterine gider.
public struct YuruyusCevabi: Equatable, Sendable {
    public let anahtar: KelimeAnahtari?
    public let ciftKimligi: String?
    public let hatirladi: Bool
    public let ilkCevap: Bool

    public init(anahtar: KelimeAnahtari?, ciftKimligi: String? = nil, hatirladi: Bool, ilkCevap: Bool) {
        self.anahtar = anahtar; self.ciftKimligi = ciftKimligi; self.hatirladi = hatirladi; self.ilkCevap = ilkCevap
    }
}

public struct AksamYuruyusu: Sendable, Equatable {
    private struct Giris: Sendable, Equatable {
        let sira: Int
        var yeniden = 0
    }

    /// Bir kartın en çok kaç kez yeniden gireceği.
    private static let enCokYeniden = 2
    /// "Az sonra tekrar" kartı bu sıraya (0 tabanlı) geri koyar: 3. kart.
    private static let geriDonusSirasi = 2

    private let ogeler: [YuruyusOgesi]
    private var kuyruk: [Giris]
    public private(set) var gosterildi = false
    public private(set) var lambalar: [Bool]

    public init(ogeler: [YuruyusOgesi]) {
        self.ogeler = ogeler
        kuyruk = ogeler.indices.map { Giris(sira: $0) }
        lambalar = Array(repeating: false, count: ogeler.count)
    }

    public init(kartlar: [YuruyusKarti]) { self.init(ogeler: kartlar.map(YuruyusOgesi.kelime)) }

    public var simdikiOge: YuruyusOgesi? { kuyruk.first.map { ogeler[$0.sira] } }
    /// Öndeki kelime kartı; öndeki öğe çiftse nil (yürüyüşün bittiğini yalnız `bitti` söyler).
    public var simdiki: YuruyusKarti? { if case .kelime(let k)? = simdikiOge { k } else { nil } }
    public var bitti: Bool { kuyruk.isEmpty }

    public mutating func goster() {
        if !bitti { gosterildi = true }
    }

    private func olay(_ giris: Giris, hatirladi: Bool) -> YuruyusCevabi {
        let ilk = giris.yeniden == 0
        return switch ogeler[giris.sira] {
        case .kelime(let k): YuruyusCevabi(anahtar: k.id, hatirladi: hatirladi, ilkCevap: ilk)
        case .cift(let c): YuruyusCevabi(anahtar: nil, ciftKimligi: c.k, hatirladi: hatirladi, ilkCevap: ilk)
        }
    }

    /// Lambayı yakar; her zaman olay döner (R2-4). Kart kalmadıysa etkisiz bir olay döner
    /// (`hatirladi == false`, `ilkCevap == false`, boş anahtar): defter onu görmezden gelir.
    @discardableResult
    public mutating func hatirladim() -> YuruyusCevabi {
        guard let giris = kuyruk.first else {
            return YuruyusCevabi(anahtar: KelimeAnahtari(lemma: "", anlamNo: 0), hatirladi: false, ilkCevap: false)
        }
        kuyruk.removeFirst()
        lambalar[giris.sira] = true
        gosterildi = false
        return olay(giris, hatirladi: true)
    }

    /// Yalnız ilk cevapsa olay döner. Kart 3 kart sonraya (yoksa sona) girer; en çok 2 kez, sonra
    /// bu yürüyüşten çıkar.
    @discardableResult
    public mutating func azSonra() -> YuruyusCevabi? {
        guard var giris = kuyruk.first else { return nil }
        kuyruk.removeFirst()
        gosterildi = false
        let ilk = giris.yeniden == 0 ? olay(giris, hatirladi: false) : nil
        if giris.yeniden < Self.enCokYeniden {
            giris.yeniden += 1
            kuyruk.insert(giris, at: min(Self.geriDonusSirasi, kuyruk.count))
        }
        return ilk
    }

    /// Şimdiki kart gösterildi mi: cevap ancak o zaman kabul edilir.
    public var cevaplanabilir: Bool { gosterildi && !bitti }

    /// Arayüzün tek cevap kapısı. Kart gösterilmeden gelen cevap (ör. "Göster"e çift tıklamanın
    /// ikincisi yerine gelen düğmeye düşer) ya da kart kalmadıysa yok sayılır: durum değişmez, nil.
    /// Aksi hâlde `hatirladim()` ya da `azSonra()`; dönen olay deftere iletilir. Bu kapıdan etkisiz
    /// (boş anahtarlı) olay hiç çıkmaz.
    public mutating func cevapla(hatirladi: Bool) -> YuruyusCevabi? {
        guard cevaplanabilir else { return nil }
        return hatirladi ? hatirladim() : azSonra()
    }

    /// Düğmeyle gelen cevap kabul edilir mi. "Göster"den (gösterim anı `gosterim`, sistem çalışma süresi
    /// saniyesi) sonraki çift tıklama süresi içinde gelen düğme cevabı yok sayılır: fare çift
    /// tıklamasının ikincisi, "Göster"in yerine gelen cevap düğmesine düşmüş olabilir (`cevapla` kapısının
    /// yanında ikinci emniyet). Gösterim anı yoksa ya da saat geri görünüyorsa cevap kaybolmaz.
    /// Gösterimden sonra cevabın bekletildiği en uzun süre (Plan 2 NB2): yavaş çift tıklama ayarı (erişilebilirlik)
    /// bilerek verilen cevabı yutmasın.
    public static let cevapBeklemesiSiniri: TimeInterval = 0.5

    public static func dugmeCevabiKabul(_ gosterim: TimeInterval?, _ simdi: TimeInterval,
                                        _ ciftTiklamaSuresi: TimeInterval) -> Bool {
        guard let gosterim else { return true }
        let gecen = simdi - gosterim
        return gecen < 0 || gecen >= min(ciftTiklamaSuresi, cevapBeklemesiSiniri)
    }

    public var kalanMetni: String {
        let kalan = lambalar.filter { !$0 }.count
        if kalan == 0 { return "Hepsi yandı. Kasaban aydınlık." }
        return bitti ? "Kalanlar yarına kalır, sorun değil." : "\(kalan) lamba kaldı"
    }
}

// MARK: Yürüyüş metinleri (R2-16)

public func yuruyusSuresiMetni(_ lambaSayisi: Int) -> String {
    "Yaklaşık \(max(1, Int((Double(lambaSayisi) * 15 / 60).rounded(.up)))) dakika"
}

public struct YuruyusSorusu: Equatable, Sendable {
    public let yerSatiri: String
    public let yerSimgesi: String
    public let yerVurgusu: Sayilabilirlik?
    public let soru: String
    public let ipucu: String
    /// Resmin VoiceOver adı, binanın türüne göre ("Bu evin resmi", "Bu teknenin resmi").
    public let resimEtiketi: String
}

public func yuruyusSorusu(yer: KasabaYeri, sayilabilirlik: Sayilabilirlik?, yon: YuruyusYonu) -> YuruyusSorusu {
    let satir: String, simge: String, vurgu: Sayilabilirlik?, etiket: String
    let resimdenSoru: String, kelimedenSoru: String
    switch yer {
    case .sayilabilirSira:
        satir = "a/an sırasında bir ev"; simge = "house.fill"; vurgu = .c; etiket = "Bu evin resmi"
        resimdenSoru = "Bu evde kim oturuyor?"; kelimedenSoru = "Evini gözünün önüne getir."
    case .sayilamazSira:
        satir = "some sırasında bir vitrin"; simge = "storefront.fill"; vurgu = .u; etiket = "Bu vitrinin resmi"
        resimdenSoru = "Bu vitrinde ne var?"; kelimedenSoru = "Vitrinini gözünün önüne getir."
    case .koseBasi:
        satir = "köşe başında bir bina"; simge = "building.2.fill"; vurgu = .cu; etiket = "Bu binanın resmi"
        resimdenSoru = "Bu binada kim oturuyor?"; kelimedenSoru = "Binasını gözünün önüne getir."
    case .liman:
        satir = "limanda bir tekne"; simge = "sailboat.fill"; vurgu = nil; etiket = "Bu teknenin resmi"
        resimdenSoru = "Bu teknede kim var?"; kelimedenSoru = "Teknesini gözünün önüne getir."
    case .pazar:
        satir = "pazarda bir tezgâh"; simge = "basket.fill"; vurgu = nil; etiket = "Bu tezgâhın resmi"
        resimdenSoru = "Bu tezgâhın sahibi kim?"; kelimedenSoru = "Tezgâhını gözünün önüne getir."
    }
    let soru: String, ipucu: String
    switch yon {
    case .resimden: soru = resimdenSoru; ipucu = "Kelimeyi içinden söyle, sonra bak."
    case .kelimeden: soru = kelimedenSoru; ipucu = "Resmi düşün, sonra bak."
    case .sesten: soru = "Hangi kelimeyi duydun?"; ipucu = "Dinle, kelimeyi içinden söyle, sonra bak."
    }
    return YuruyusSorusu(yerSatiri: satir, yerSimgesi: simge, yerVurgusu: vurgu, soru: soru, ipucu: ipucu,
                         resimEtiketi: etiket)
}

public func lambaErisimMetni(yanan: Int, toplam: Int) -> String {
    "Yanan lamba: \(yanan) / \(toplam)"
}
