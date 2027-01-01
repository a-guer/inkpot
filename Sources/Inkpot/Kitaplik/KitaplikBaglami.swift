#if os(macOS)
import Foundation
import InkpotCore
import SwiftUI

/// Kitaplık'ı çizmek için gereken her şey. Metin getirme, açma, silme onayı, notlar ve bırakma konaktadır
/// (`KitaplikGorunumu`). Tema (`XKitaplik(k:)`) yalnız "Metinlerin"i çizer, kaydırmayı ve yerleşimi verir; "Hazır kitaplık" ve
/// "Bağlantılar" ortaktır. Her tema bölümün sekmelerini (`KitaplikSekmeleri`) ve hazır kitaplığın önerilerini kendi yerine koyar.
///
/// Çizilmesi gereken hâller: metin yok (`KitaplikBosDurumu`), metinler, bırakma vurgusu (`birakmaHedefi`), getirme
/// durumu ve notu (`KitaplikDurumSatiri`, `KitaplikNotSatiri`), geri yükleme şeridi (`KitaplikAcilisSeridi`).
/// Hazır parçalar `KitaplikParcalari.swift`te.
@MainActor
struct KitaplikBaglami {
    /// Bir metin.
    @MainActor
    struct Oge: Identifiable {
        nonisolated let id: UUID
        let metin: Metin
        /// Eklenme sırası (`kapakRenkSiralari`): komşu metinler farklı renk alır, ekleme renkleri kaydırmaz.
        let renkSirasi: Int
        /// Asıl anlayış yüzdesi; hiçbir sayfası çözülmediyse nil.
        let asilYuzde: Int?
        /// Kolay yüzde (R3-5); kolay sayfası var ama henüz çözülmediyse nil.
        let kolayYuzde: Int?
        /// Metnin kolay sayfası var: "Asıl / Kolay" seçimi görünür.
        let kolayVar: Bool
        /// E-kitabın bütün bölümleri çözülene dek "çözülen bölümlere göre" (R4-19).
        let yuzdeNotu: String?
        let ac: () -> Void
        /// Silmeyi sorar (onay penceresi konakta).
        let sil: () -> Void
        /// `true`: Kolay, `false`: Asıl. Metni açmaz.
        let surumSec: (Bool) -> Void

        init(metin: Metin, renkSirasi: Int, asilYuzde: Int?, kolay: MetinAnlayisi?, yuzdeNotu: String?,
             ac: @escaping () -> Void, sil: @escaping () -> Void, surumSec: @escaping (Bool) -> Void) {
            id = metin.id
            self.metin = metin
            self.renkSirasi = renkSirasi
            self.asilYuzde = asilYuzde
            kolayYuzde = kolay?.anlayis.yuzde
            kolayVar = kolay != nil
            self.yuzdeNotu = yuzdeNotu
            self.ac = ac
            self.sil = sil
            self.surumSec = surumSec
        }

        var baslik: String { metin.baslik }
        /// "Web bağlantısı · 12 Mar · 4 sayfa".
        var kaynakSatiri: String { Inkpot.kaynakSatiri(metin) }
        /// Web metninin adresi ("Kaynağı aç").
        var kaynak: URL? { kaynakAdresi(metin) }
        var sayfaSayisi: Int { metin.sayfalar.count }
        /// Kaldığı sayfa (1 tabanlı).
        var kalinanSayfa: Int { min(max(metin.sonSayfa, 0), max(sayfaSayisi - 1, 0)) + 1 }
        /// Kolay sürüm seçili (kolay sayfası varsa).
        var kolaySecili: Bool { kolayVar && metin.kolayGorunum == true }
        /// Gösterilen yüzde: seçili sürümünkü.
        var yuzde: Int? { kolaySecili ? kolayYuzde : asilYuzde }

        /// VoiceOver etiketi: başlık, kaynak, yüzde ve (seçimi olan metinde) seçili sürüm.
        var erisimEtiketi: String {
            var etiket = "\(baslik), \(kaynakSatiri)"
            if let yuzde {
                etiket += ", %\(yuzde) anlıyorsun"
                if let yuzdeNotu { etiket += ", \(yuzdeNotu)" }
            }
            if kolayVar { etiket += ", \(surumEtiketi(kolay: kolaySecili, yuzde: nil).erisim)" }
            return etiket
        }
    }

    /// Satır içi not: hata ya da sakin bağlantı notu.
    struct Not: Equatable {
        let metin: String
        let sakin: Bool
    }

    let durum: UygulamaDurumu
    /// Kendi metinleri, gösterim sırasıyla.
    let ogeler: [Oge]
    let yuklendi: Bool
    let not: Not?
    /// Web sayfası indiriliyor; e-kitap okunuyor.
    let indiriliyor: Bool
    let kitapAciliyor: Bool
    /// Pencerenin üstünde bir dosya ya da bağlantı sürükleniyor.
    let birakmaHedefi: Bool
    /// Örnek kitaplıkta bağlantı alanı kapalı.
    let baglantiKapali: Bool
    let baglanti: Binding<String>
    /// Alandaki adresle ↩.
    let baglantiGonder: () -> Void
    let yapistir: () -> Void
    let dosyaSec: () -> Void
    let acilisNotunuKapat: () -> Void

    // Hazır kitaplık ve bağlantılar

    let sekme: KitaplikSekmesi
    let sekmeSec: (KitaplikSekmesi) -> Void
    /// Hazır kitaplıktan öneriler: çoğunu anlayacakları; bilinmiyorsa kolaydan zora. Daha okunmadıysa boş.
    let onerilenler: [HazirSatir]
    /// Hazır metni (kimliğiyle) açar; biri açılırken yok sayılır.
    let hazirAc: (String) -> Void
    /// Açılmakta olan hazır metin.
    let acilan: String?
    /// Hazır metinlerin anlama yüzdeleri; seviye bilinmiyorsa nil.
    let hazirYuzdeler: [String: Int]?
    /// "Buraya getir"; indirilmekte olan bağlantının adresi.
    let baglantidanGetir: (DisBaglanti) -> Void
    let getirilen: String?
    /// Arama alanından çıkınca klavye odağını Kitaplık'a verir (⌘V yeniden metin getirir).
    let odagaDon: () -> Void

    /// Anlama yüzdesi söylenebiliyor.
    var biliniyor: Bool { hazirYuzdeler != nil }
    func hazirYuzde(_ id: String) -> Int? { hazirYuzdeler?[id] }

    /// Metin yok ve yükleme bitti.
    var bos: Bool { ogeler.isEmpty && yuklendi }

    /// Açılış notu (bu açılışta bir kez): okunamayan veri, yoksa geri yüklemenin sonucu.
    var acilisNotu: (metin: String, simge: String, finder: URL?)? {
        if let not = durum.okunamayanVeriNotu { return (not, "exclamationmark.circle", nil) }
        return InkpotCore.acilisNotu(durum.geriYuklemeSonucu, kurtarilan: durum.kurtarilanGuvenlikYedegi)
            .map { ($0.metin, $0.simge, $0.finderdaGoster) }
    }
}
#endif
