#if os(macOS)
import AppKit
import InkpotCore
import Metal
import SwiftUI

/// `--ekran <bolum> --cikti <png> [--koyu] [--yazi <pt>]` (bölüm `kart…` ise kelime kartı okuyucunun üstünde): bölümü 1280×800 pencerede (istenirse koyu görünümde) gösterir,
/// camın ve kapak resimlerinin oturması için bekler,
/// pencereyi PNG'ye yazar ve çıkar. Gerçek Liquid Glass için pencere sunucusundan `screencapture -l`
/// ile alınır; olmazsa görünümün kendi önbellek çizimine düşer.
@MainActor
enum EkranGoruntusu {
    static func al(_ bolum: Baslatma.EkranBolumu, cikti: URL, durum: UygulamaDurumu,
                   ayarlariAc: () -> Void) async {
        NSApplication.shared.setActivationPolicy(.regular)
        if Baslatma.simdiki.koyu { NSApplication.shared.appearance = NSAppearance(named: .darkAqua) }
        NSApplication.shared.activate()
        // Gerçek imleç pencerenin üstünde kalmasın: cam düğmeler fareye doğru esner (üstüne gelme
        // durumu) ve görüntüye karışır. İmleç sol kenara alınır: ekrandan taşan pencerede sağ kenar Yol'un listesine düşer.
        // Boyu verilmeyen pencere yalnız yanlardan taşar: imleç altına, Dock'un hizasına iner.
        if let ekran = NSScreen.main?.frame {
            CGWarpMouseCursorPosition(CGPoint(x: 1, y: Baslatma.simdiki.pencere == nil ? ekran.height - 2 : ekran.height / 2))
        }
        durum.bolum = .kitaplik
        // Örnek verinin en yeni metni (sayfa çözümü ve resimlerle); kolay durumlarında kolay sürümlü ders
        // kitabı sayfası; kitap durumlarında örnek e-kitap.
        if bolum.ikizMi {
            await durum.ikizHazir()
            await durum.ekranIkizKur(acilacak: bolum.hazirMetin)
            if bolum == .kitaplikHazir { await durum.ekranHazirlariAc() }
            if bolum == .yol || bolum == .yolCiftler || bolum == .yolCiftAyrinti { durum.bolum = .yol }
            if let id = bolum.hazirMetin {
                // `bolum`u okuyucuya kendisi geçirir.
                let acildi = (try? await durum.hazirMetinAc(id)) ?? false
                FileHandle.standardError.write(Data("ekran: hazır metin \(id) \(acildi ? "açık" : "YOK")\n".utf8))
            }
            FileHandle.standardError.write(Data(("ekran: yol \(durum.yolDurumu) metin \(durum.yolListesi.count) "
                + "kalınan \(durum.yoldaKalinan?.id ?? "yok") çift \(durum.ciftListesiTumu.count) "
                + "bu akşam \(durum.aksamCiftleri.count)\n").utf8))
        }
        let acilan = bolum.hazirMetin != nil
            ? nil
            : bolum.kolayMetinMi
            ? durum.metinler.firstIndex { $0.id == OrnekVeri.kolayMetinKimligi }
            : bolum.kitapMetniMi
            ? durum.metinler.firstIndex { $0.id == OrnekVeri.kitapKimligi }
            : durum.metinler.indices.first
        if bolum.okuMu, let i = acilan {
            let ilk = durum.metinler[i]
            // Kenar çubuğundaki oturum kutusu tuvaldeki üç kelimeyle dolu gösterilir.
            durum.bolum = .oku(ilk.id)
            // Yalnız bellekte: ekran modu örnek veriye yazmaz.
            if let s = Baslatma.simdiki.sayfa, ilk.sayfalar.indices.contains(s) { durum.metinler[i].sonSayfa = s }
            // Kitap: 2. bölümün ilk sayfası (yalnız bellekte; konum kaydı yazılmaz).
            if bolum.kitapMetniMi, let ikinci = ilk.bolumler?.dropFirst().first,
               ilk.sayfalar.indices.contains(ikinci.ilkSayfa) {
                durum.metinler[i].sonSayfa = ikinci.ilkSayfa
            }
            durum.oturumKelimeleri = ["bicycle", "raincoat", "chalk"]
                .map { KelimeAnahtari(lemma: $0, anlamNo: 1) }
                .filter { durum.kelimeler[$0]?.guncelCizim != nil }
            let yazi = Baslatma.simdiki.yazi ?? OkumaOlculeri.varsayilan
            let o = Tema.okumaOlcusu(yazi)
            let olcu = Tema.okumaOlculeri(yazi)
            FileHandle.standardError.write(Data(("ekran: oku yazı \(yazi) kutu \(o.kutu) pay \(o.ustBosluk)/\(o.altBosluk) boşluk \(o.bosluk) "
                + "satır \(olcu.satirYuksekligi) resim \(olcu.resim()) üst satıra pay \(olcu.ustSatiraPay(resim: olcu.resim()))\n").utf8))
        }
        if bolum.kolayMetinMi {
            let id = OrnekVeri.kolayMetinKimligi
            let asil = durum.metinAnlayislari[id]?.anlayis.yuzde
            let kolay = durum.kolayAnlayislari[id]?.anlayis.yuzde
            FileHandle.standardError.write(Data(("ekran: kolay metin \(acilan != nil ? "var" : "YOK") "
                + "görünüm \(durum.okunanMetin?.kolayGorunum == true ? "kolay" : "asıl") "
                + "zorlama \(Baslatma.simdiki.kolayZorlamasi.map { "\($0)" } ?? "yok") "
                + "yüzde asıl \(asil.map(String.init) ?? "yok") kolay \(kolay.map(String.init) ?? "yok")\n").utf8))
        }
        if bolum.kitapMetniMi {
            let kitap = durum.okunanMetin
            let no = kitap.flatMap { bolumBul($0, sayfa: $0.sonSayfa)?.no }
            FileHandle.standardError.write(Data(("ekran: kitap bölüm \(no.map(String.init) ?? "YOK")/"
                + "\(kitap?.bolumler?.count ?? 0) liste \(bolum == .okuKitapBolumler ? "açık" : "kapalı") "
                + "satır \(kitap.flatMap { bolumKonumu($0, sayfa: $0.sonSayfa) } ?? "YOK")\n").utf8))
        }
        if bolum.kitapMetniMi || bolum == .kitaplikEpubHata {
            // R4-19 notu çekimde görünsün (Görev 9 m8): kitabın son bölümü çözülmemiş gibi, yalnız bellekte.
            await durum.ekranKitapKismiGoster()
            let kitap = durum.metinler.first { $0.id == OrnekVeri.kitapKimligi }
            let a = kitap.flatMap { durum.metinAnlayislari[$0.id] }
            FileHandle.standardError.write(Data(("ekran: kitap yüzde \(a?.anlayis.yuzde.map(String.init) ?? "YOK") "
                + "çözülen \(a.map { "\($0.cozulenSayfa)/\($0.toplamSayfa)" } ?? "YOK") "
                + "not \(kitap.flatMap { kitapYuzdeNotu($0, a) } ?? "YOK")\n").utf8))
        }
        if bolum == .kitaplikEpubHata {
            // Kitaplık notu bellekte (R4-18): korumalı bir e-kitap bırakılmış gibi; dosya okunmaz.
            durum.ekranKitaplikNotuGoster(epubHataMetni(.korumali))
            FileHandle.standardError.write(Data("ekran: kitaplık notu \(durum.kitaplikNotu ?? "YOK")\n".utf8))
        }
        if let zorlama = Baslatma.simdiki.baglantiZorlamasi { baglantiyi(zorlama, durum: durum) }
        if bolum == .okuDinle { dinlemeyi(durum: durum) }
        if bolum.ceviriMi { await ceviriyi(bolum, durum: durum) }
        if bolum == .okuSesYok {
            // İngilizce ses yok (`--sesler yok`): Dinle'ye basılmış gibi rehber katmanı açık.
            durum.sesRehberiYeri = .dinle
            FileHandle.standardError.write(Data(("ekran: ses rehberi \(durum.seslendirici.rehber.map { "\($0)" } ?? "yok") "
                + "ses \(durum.seslendirici.sesler.count)\n").utf8))
        }
        let kartIcerigi = bolum.kartKelimesi.flatMap { karti($0, durum: durum) }
        if bolum == .kartCift {
            let a = durum.ekranCiftKartiGoster()
            FileHandle.standardError.write(Data(("ekran: kart \(a?.lemma ?? "YOK") çift grubu "
                + "\(durum.kartCifti?.gruplar.count ?? 0)\n").utf8))
        }
        if bolum.hikayeMi {
            // Hikâye (Plan 4): zorlanan durum yalnız bellekte; görünümün `.task` yenilemesinden sonra da
            // `hikayeyiSurdur`/`hikayeyiDenetle` onu yeniden uygular (R4-6). `hikaye-ayarsiz` boş veriyle zorlamasız.
            durum.bolum = .hikaye
            if let z = Baslatma.simdiki.hikayeZorlamasi { durum.hikayeZorla(z) } else { durum.hikayeEkranGunlugu() }
            // Altyazı ölçüsü (tuvalde 48 pt satır, 28 pt resim): resim üst satırın yazısına değmez (pay ≥ 0).
            let ao = AltyaziGorunumu.olcu
            let ar = ao.resim(ResimDestegi.hikaye.boyut)
            FileHandle.standardError.write(Data(("ekran: hikâye altyazı satır \(ao.satirYuksekligi) kutu \(ao.kutu) "
                + "resim \(ar) üst satıra pay \(ao.ustSatiraPay(resim: ar))\n").utf8))
        }
        if bolum == .kasaba {
            // Kasaba her zaman gecedir; `--yuruyus` ve `--kasaba-fare` görünümün kendisinde okunur.
            durum.bolum = .kasaba
            let b = Baslatma.simdiki
            FileHandle.standardError.write(Data(("ekran: kasaba ev \(durum.kasaba.count) sönük \(durum.anlik.sonukler.count) "
                + "şehir \(durum.kasabaSehir) yürüyüş \(b.kasabaYuruyus ?? 0) fare \(b.kasabaFare ?? "yok")\n").utf8))
        }
        if bolum == .yuruyus || bolum == .yuruyusCift { yuruyusu(durum: durum, ciftOnde: bolum == .yuruyusCift) }
        if bolum == .ayarlarGeriYukleOnay {
            // Onay katmanı, örnek verinin yedeğinin özetiyle (bellekte; dosya okunmaz, hiçbir şey hazırlanmaz).
            await durum.ekranGeriYuklemeOnayiGoster()
            FileHandle.standardError.write(Data(("ekran: geri yükleme onayı "
                + "\(durum.geriYuklemeOnayi.map { yedekOzetiMetni($0, takvim: .current) } ?? "YOK")\n").utf8))
        }
        if bolum == .kitaplikYedekYuklendi {
            // Açılış notu bellekte: takas yapılmaz, ayar yazılmaz.
            let guvenlik = GeriYukleme.guvenlikKlasoru(kok: durum.veriKoku)
                .appendingPathComponent("Inkpot-once-2026-12-11-093000.inkpot")
            durum.geriYuklemeSonucu = .yuklendi(guvenlikYedegi: guvenlik, ayarlar: YedekAyarlari())
            FileHandle.standardError.write(Data(("ekran: açılış notu "
                + "\(acilisNotu(durum.geriYuklemeSonucu, kurtarilan: nil)?.metin ?? "YOK")\n").utf8))
        }
        if bolum.ilkMi {
            // İlk açılış bellekte: tarama durumuna ve diske dokunulmaz.
            durum.ekranIlkKur(sonuc: bolum == .ilkSonuc)
            FileHandle.standardError.write(Data(("ekran: ilk kelime \(durum.taramaKelimeleri.count) "
                + "işaretli \(durum.taramaIsaretliler.count) tahmin \(durum.taramaSonucu?.tahmin ?? 0) "
                + "resim \(taramaResimleri(durum.kelimeler).count)\n").utf8))
        }
        let ana = anaPencere()
        // `--pencere GxY` ve `kart-uzun` (CI ekranı 1280×800 pencereyi almıyor, 677 pt): bütün uygulama, ekranla sınırlanmayan ayrı bir
        // pencerede. Asıl pencere o sırada boştur
        // (`AnaGorunum`): iki okuyucu aynı durumu iki ayrı genişlikle sürmesin.
        let buyuk = bolum.ayarlarMi ? nil : Baslatma.simdiki.buyukPencere.map { buyukPencere(durum: durum, boyut: $0) }
        if let buyuk {
            ana?.orderOut(nil)
            buyuk.makeKeyAndOrderFront(nil)
            buyuk.makeMain()
            NSApplication.shared.activate()
        }
        if let ana, buyuk == nil {
            ana.setContentSize(bolum.pencereBoyutu)
            ana.center()
            ana.makeKeyAndOrderFront(nil)
        }
        if Baslatma.simdiki.tamEkran, let ana {
            // Tam ekran geçiş animasyonu bitsin (willEnter → didEnter); araç çubuğu gizlenmiş olmalı.
            ana.toggleFullScreen(nil)
            try? await Task.sleep(for: .milliseconds(2500))
            FileHandle.standardError.write(Data(("ekran: tam ekran \(ana.styleMask.contains(.fullScreen)) "
                + "araç çubuğu görünür \(ana.toolbar?.isVisible ?? false)\n").utf8))
        }
        if bolum.ayarlarMi { ayarlariAc() }
        // Cam düz çıkarsa nedeni: "Saydamlığı azalt" ya da Metal aygıtı olmayan sanal makine.
        FileHandle.standardError.write(Data(("ekran: saydamlığı azalt "
            + "\(NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency) metal "
            + "\(MTLCreateSystemDefaultDevice()?.name ?? "yok")\n").utf8))
        let ekran = NSScreen.main?.frame ?? .zero
        FileHandle.standardError.write(Data(("ekran: ekran \(Int(ekran.width))×\(Int(ekran.height)) pencere "
            + "\(Int((buyuk ?? ana)?.frame.width ?? 0))×\(Int((buyuk ?? ana)?.frame.height ?? 0))\n").utf8))
        // Görünümler yerleşsin ve resim isteklerini versin; sonra rasterleştirici boşalana kadar
        // (en çok 10 sn) beklenir, son olarak belirme animasyonu ve cam otursun.
        let saat = ContinuousClock()
        let t0 = saat.now
        try? await Task.sleep(for: .milliseconds(1200))
        let bosaldi = await SVGRasterlestirici.ortak.bostaBekle(enFazla: .seconds(10))
        let hazir = saat.now - t0
        if let kartIcerigi {
            // Gecikmeli kart: içerik 900 ms'lik görevle gelir, rasterleştiricinin boşalma denetimi 1200 ms'de.
            // Ana iş parçacığı yoğunsa içerik denetimden sonra gelebilir; o zaman resmi hiç beklenmeden
            // çekilirdi. İçerik geldikten sonra resim isteği ve kartın yerinde yayla kısalması için ayrıca
            // beklenir (kart artık dal değiştirmez; bekleme yalnız bu yarışı kapatır).
            await kartIcerigi.value
            let t1 = saat.now
            try? await Task.sleep(for: .milliseconds(1200))
            let oturdu = await SVGRasterlestirici.ortak.bostaBekle(enFazla: .seconds(10))
            FileHandle.standardError.write(Data(("ekran: kart içerik sonrası resimler "
                + "\(oturdu ? "hazır" : "ZAMAN AŞIMI") \(CizimOlcumu.ms(saat.now - t1)) ms\n").utf8))
        }
        try? await Task.sleep(for: .milliseconds(700))
        let r = SVGRasterlestirici.ortak
        FileHandle.standardError.write(Data(("ekran: resimler \(bosaldi ? "hazır" : "ZAMAN AŞIMI") "
            + "\(CizimOlcumu.ms(hazir)) ms (yöntem \(r.yontem.rawValue)) · \(r.olcum.ozet)\n").utf8))

        // Çekimden hemen önceki hikâye durumu: çekim adının söylediği durumu göstermeli (Görev 10'un denetimi).
        if bolum.hikayeMi {
            durum.hikayeEkranGunlugu()
            FileHandle.standardError.write(Data(("ekran: hikâye rehber \(durum.sesRehberiYeri.map { "\($0)" } ?? "yok") "
                + "dinlenebilir \(durum.dinlenebilir)\n").utf8))
        }

        let hedef: NSWindow? = bolum.ayarlarMi
            ? NSApplication.shared.windows.first { $0.isVisible && $0 !== ana && $0.canBecomeKey }
            : buyuk ?? ana
        if bolum.ayarlarMi {
            // Sekme yüksekliği ölçülür (en çok 580 pt + pencere süsü): pencere CI ekranına sığmalı.
            FileHandle.standardError.write(Data(("ekran: ayarlar penceresi "
                + "\(Int(hedef?.frame.width ?? 0))×\(Int(hedef?.frame.height ?? 0)) içerik "
                + "\(Int(hedef?.contentLayoutRect.height ?? 0))\n").utf8))
        }
        var tamam = false
        if let hedef {
            try? FileManager.default.createDirectory(at: cikti.deletingLastPathComponent(),
                                                     withIntermediateDirectories: true)
            tamam = await sistemle(hedef, cikti)
            if !tamam { tamam = onbellekle(hedef, cikti) }
        }
        let ileti = tamam ? "ekran: \(bolum.rawValue) -> \(cikti.path)\n" : "ekran: \(bolum.rawValue) alınamadı\n"
        FileHandle.standardError.write(Data(ileti.utf8))
        exit(tamam ? 0 : 3)
    }

    /// `kitaplik-baglanti*`: Kitaplık'ın bağlantı alanı bir haber adresiyle dolu; indiriliyor ya da sayfadan metin
    /// çıkmamış gibi. Yalnız bellekte (ağa çıkılmaz).
    private static func baglantiyi(_ zorlama: Baslatma.BaglantiZorlamasi, durum: UygulamaDurumu) {
        let adres = "https://news.example.com/2563412"
        guard let url = URL(string: adres) else { return }
        switch zorlama {
        case .indiriliyor: durum.ekranBaglantiGoster(alan: adres, durum: .indiriliyor(url))
        case .hata: durum.ekranBaglantiGoster(alan: adres, durum: .hata(iceAlmaNotu(.metinYok)))
        }
        FileHandle.standardError.write(Data(("ekran: bağlantı alanı \(durum.baglantiAlani) "
            + "durum \(durum.baglantiDurumu) örnek \(durum.ornekModu)\n").utf8))
    }

    /// `oku-dinle`: ilk sayfanın ikinci paragrafındaki "raincoat"tan sesli okuma başlar (sessiz motor ilk
    /// sözcüğü bildirir): vurgu "raincoat"ta, düğme "Duraklat". Yalnız bellekte.
    private static func dinlemeyi(durum: UygulamaDurumu) {
        guard let metin = durum.okunanMetin else {
            FileHandle.standardError.write(Data("ekran: dinle için metin yok\n".utf8))
            return
        }
        let sayfa = metin.sayfalar.indices.contains(metin.sonSayfa) ? metin.sonSayfa : 0
        let belirtecler = metin.sayfalar.indices.contains(sayfa) ? belirtecle(metin.sayfalar[sayfa]) : []
        if let i = belirtecler.firstIndex(where: { $0.kelimeMi && $0.metin.lowercased() == "raincoat" }) {
            durum.seslendirici.sayfayiOku(belirtecler, baslangic: i)
        }
        let d = durum.seslendirici.dinleme
        FileHandle.standardError.write(Data(("ekran: dinle \(dinleDugmesi(d.durum).ad) okunan "
            + "\(d.okunan.map { belirtecler.indices.contains($0) ? belirtecler[$0].metin : "?" } ?? "yok")\n").utf8))
    }

    /// `oku-ceviri*`: ilk sayfanın "raincoat" sözcüğüne sağ tıkla "Cümleyi çevir" denmiş gibi baloncuk bellekte
    /// açılır. Hazır çeviri örnek önbellekten okunur (ağa gidilmez); yükleniyor ve bağlantısız durumları zorlanır.
    private static func ceviriyi(_ bolum: Baslatma.EkranBolumu, durum: UygulamaDurumu) async {
        guard let metin = durum.okunanMetin else {
            FileHandle.standardError.write(Data("ekran: çeviri için metin yok\n".utf8))
            return
        }
        let sayfa = metin.sayfalar.indices.contains(metin.sonSayfa) ? metin.sonSayfa : 0
        let belirtecler = metin.sayfalar.indices.contains(sayfa) ? belirtecle(metin.sayfalar[sayfa]) : []
        guard let i = belirtecler.firstIndex(where: { $0.kelimeMi && $0.metin.lowercased() == "raincoat" }) else {
            FileHandle.standardError.write(Data("ekran: çeviri için raincoat yok\n".utf8))
            return
        }
        let ceviriDurumu: AcikCeviri.Durum
        var kaynak = "zorlama"
        switch bolum {
        case .okuCeviriYukleniyor:
            ceviriDurumu = .yukleniyor
        case .okuCeviriBaglantisiz:
            ceviriDurumu = .not(SakinNotlar.ceviri(.baglantiYok, ayarlarTamam: durum.ayarlarTamam))
        default:
            let cumleMetni = paragrafCumlesi(iceren: i, belirtecler: belirtecler)?.metin ?? ""
            let onbellekte = await durum.ceviriler.onbellekte(cumleMetni)
            kaynak = onbellekte == nil ? "ÖNBELLEKTE YOK" : "önbellek"
            ceviriDurumu = .hazir(onbellekte ?? OrnekVeri.ceviriOrnegi)
        }
        durum.ekranCeviriGoster(parca: i, belirtecler: belirtecler, durum: ceviriDurumu)
        let a = durum.acikCeviri
        FileHandle.standardError.write(Data(("ekran: çeviri \(a.map { "\($0.durum)" } ?? "yok") kaynak \(kaynak) "
            + "cümle \(a?.cumle ?? "yok") aralık \(a.map { "\($0.aralik)" } ?? "yok")\n").utf8))
    }

    /// Kelime kartını okuyucunun üstünde açar; zorlanan durum yalnız bellekte kurulur (diske yazılmaz,
    /// servise gidilmez). Gecikmeli zorlamada içeriği getiren görevi döndürür (çekim onu bekler).
    private static func karti(_ lemma: String, durum: UygulamaDurumu) -> Task<Void, Never>? {
        let a = KelimeAnahtari(lemma: lemma, anlamNo: 1)
        guard var kayit = durum.kelimeler[a] else {
            FileHandle.standardError.write(Data("ekran: kart \(lemma) örnek veride yok\n".utf8))
            return nil
        }
        let zorlama = Baslatma.simdiki.kartZorlamasi
        let isi = kayit.kart.map { CizimIsi.kelime(a, anlam: $0.anlam) }
        var icerikGorevi: Task<Void, Never>? = nil
        switch zorlama {
        case .gecikmeli:
            // İskeletle açılır; içerik az sonra gelir (gerçek akıştaki gibi), kart üstten sabit kalmalı.
            let tam = kayit
            kayit.kart = nil
            icerikGorevi = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(900))
                durum.kelimeler[a] = tam
                FileHandle.standardError.write(Data("ekran: kart \(lemma) içerik geldi\n".utf8))
            }
        case .iskelet, .hata, .ayarYok:
            // Yeni kelime: içerik ve resim henüz yok (hatada içerik alınamadı).
            kayit.kart = nil
            kayit.cizimler = []
        case .turBekliyor:
            // Çözümsüz sayfadan açılmış kayıt: tür yer tutucusu, çizim yok (K14).
            kayit.tur = .diger
            kayit.turBelli = nil
            kayit.cizimler = []
        case .ciziliyor:
            kayit.cizimler = []
            if let isi { durum.cizimDurumlari[isi] = .ciziliyor }
        case .cizilemedi:
            kayit.cizimler = []
            if let isi { durum.cizimDurumlari[isi] = .cizilemedi }
        case .yarin:
            kayit.cizimler = []
            if let isi { durum.cizimDurumlari[isi] = .yarin }
        case nil:
            break
        }
        durum.kelimeler[a] = kayit
        durum.kartGoster(a, tur: kayit.tur)
        if zorlama == .hata { durum.kartHatasi = .baglanti }
        if zorlama == .ayarYok {
            // M1: bağlantı hiç kurulmamış (örnek modunda zaten öyle; burada açıkça).
            durum.ayarlarTamam = false
            durum.kartHatasi = .ayarYok
        }
        let parca = kayit.kart?.parcalar.count ?? 0
        FileHandle.standardError.write(Data(("ekran: kart \(lemma) zorlama \(zorlama.map { "\($0)" } ?? "yok") "
            + "parça \(parca) resim \(kayit.guncelCizim?.dosya ?? "yok") "
            + "panel \(kurulusPaneliBeklenir(a, cizilir: KartMantigi.cizilir(kayit.tur)) ? "bekler" : "yok")\n").utf8))
        return icerikGorevi
    }

    /// Akşam yürüyüşü: örneğin bu akşamki lambaları, kartların yönü sabit (`--yuruyus-yon`, varsayılan
    /// resimden; görüntü günden bağımsız olsun). Durum makinesi yalnız bellekte ilerler: ekran modunda
    /// `yuruyusCevapla` deftere yazmaz. Her cevaptan önce kart gösterilir (gösterilmemiş kart cevap almaz).
    /// `ciftOnde`: önce bir kelime, sonra bir eş/zıt çifti; `--yuruyus-cevap` ile kelimenin lambası yanık, çiftin cevabı açık.
    private static func yuruyusu(durum: UygulamaDurumu, ciftOnde: Bool) {
        let b = Baslatma.simdiki
        let yon = b.yuruyusYonu ?? .resimden
        durum.yuruyusuBaslat()
        let kartlar = yuruyusKartlari(durum.anlik.sonukler, kelimeler: durum.kelimeler, gun: durum.anlik.bugun)
            .map { $0.yonlu(yon) }
        durum.yuruyus = AksamYuruyusu(kartlar: kartlar)
        if ciftOnde {
            let ciftler = durum.aksamCiftleri.map { YuruyusOgesi.cift(kartYap($0, gun: durum.anlik.bugun)) }
            let kelimeler = kartlar.map { YuruyusOgesi.kelime($0) }
            if b.yuruyusCevap {
                durum.yuruyus = AksamYuruyusu(ogeler: Array(kelimeler.prefix(1)) + ciftler + Array(kelimeler.dropFirst()))
                durum.yuruyusGoster()
                durum.yuruyusCevapla(hatirladi: true)
                durum.yuruyusGoster()
            } else {
                durum.yuruyus = AksamYuruyusu(ogeler: ciftler + kelimeler)
            }
        } else if b.yuruyusBitti {
            while durum.yuruyus?.bitti == false {
                durum.yuruyusGoster()
                durum.yuruyusCevapla(hatirladi: true)
            }
        } else if b.yuruyusCevap {
            // İki lamba yanık (şerit iki hâli de göstersin), üçüncü kartın cevabı açık.
            for _ in 0..<2 where durum.yuruyus?.bitti == false {
                durum.yuruyusGoster()
                durum.yuruyusCevapla(hatirladi: true)
            }
            durum.yuruyusGoster()
        }
        let y = durum.yuruyus
        let ondeki: String = y?.simdiki?.lemma ?? y?.simdikiOge?.id ?? "yok"
        FileHandle.standardError.write(Data(("ekran: yürüyüş kart \(kartlar.count) yön \(yon.rawValue) "
            + "şimdiki \(ondeki) gösterildi \(y?.gosterildi ?? false) "
            + "yanan \(y?.lambalar.filter { $0 }.count ?? 0) bitti \(y?.bitti ?? false) "
            + "zemin kasaba (şehir penceresi \(Sehir.yananSayi(bilinen: durum.kasabaSehir)), "
            + "fener \(RihtimFenerleri.olcekler.count * 2), bulanıklık \(Int(YuruyusSahnesi.bulaniklik)))\n").utf8))
    }

    /// `--pencere`: başlıklı (trafik ışıkları ve boş araç çubuğu gerçek pencereyle aynı yerde), ekrandan taşabilen pencere.
    private static func buyukPencere(durum: UygulamaDurumu, boyut: CGSize) -> NSWindow {
        let p = TasanPencere(contentRect: NSRect(origin: .zero, size: boyut),
                             styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
        let barindiran = NSHostingView(rootView: AnaGorunum(ekranPenceresi: true).environment(durum))
        barindiran.sizingOptions = []
        p.contentView = barindiran
        p.isReleasedWhenClosed = false
        let ekran = NSScreen.main?.visibleFrame ?? .zero
        p.setFrame(NSRect(x: ekran.minX, y: ekran.maxY - boyut.height, width: boyut.width, height: boyut.height),
                   display: true)
        return p
    }

    private final class TasanPencere: NSWindow {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { true }
        override func constrainFrameRect(_ r: NSRect, to screen: NSScreen?) -> NSRect { r }
    }

    private static func anaPencere() -> NSWindow? {
        NSApplication.shared.windows.first { $0.isVisible && $0.canBecomeMain }
            ?? NSApplication.shared.windows.first
    }

    /// Pencere sunucusundan, gölgesiz (`-o`), sessiz (`-x`).
    private static func sistemle(_ pencere: NSWindow, _ cikti: URL) async -> Bool {
        try? FileManager.default.removeItem(at: cikti)
        let surec = Process()
        surec.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        surec.arguments = ["-l", String(pencere.windowNumber), "-o", "-x", cikti.path]
        let bitti: Int32? = await withCheckedContinuation { devam in
            surec.terminationHandler = { s in devam.resume(returning: s.terminationStatus) }
            do { try surec.run() } catch {
                surec.terminationHandler = nil
                devam.resume(returning: nil)
            }
        }
        guard bitti == 0,
              let nitelik = try? FileManager.default.attributesOfItem(atPath: cikti.path),
              let boyut = nitelik[.size] as? NSNumber, boyut.intValue > 10_000 else { return false }
        return true
    }

    private static func onbellekle(_ pencere: NSWindow, _ cikti: URL) -> Bool {
        guard let gorunum = pencere.contentView,
              let temsil = gorunum.bitmapImageRepForCachingDisplay(in: gorunum.bounds) else { return false }
        gorunum.cacheDisplay(in: gorunum.bounds, to: temsil)
        guard let veri = temsil.representation(using: .png, properties: [:]) else { return false }
        return (try? veri.write(to: cikti)) != nil
    }
}
#endif
