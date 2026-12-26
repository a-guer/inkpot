#if os(macOS)
import CoreGraphics

/// Kelime kartının pencerede durduğu yer (tasarım: "Dar pencerede hiçbir şey kaybolmaz").
enum KartKipi: Equatable, Sendable {
    /// Geniş pencere: kart sayfanın yanında durur ve kipsel değildir. Okuyucu canlıdır: başka sözcüğe tıklamak kartı
    /// değiştirir, ←/→ ve Boşluk çalışır, Esc kartı kapatır.
    case yanda
    /// Dar pencere: kart okuyucunun üstünde kipsel cam katmandır; okuyucu bulanıklaşır ve kapanır.
    case kipsel

    /// Kartın yana sığdığı en dar pencere.
    static let genisEsigi: CGFloat = 1080
}

/// Pencerenin (içerik alanının değil) genişliğine göre kart kipi. Genişlik henüz ölçülmediyse kipsel.
func kartKipi(pencereGenisligi g: CGFloat) -> KartKipi {
    g.isFinite && g >= KartKipi.genisEsigi ? .yanda : .kipsel
}

/// Çapalı katman (bölüm listesi, ses rehberi) çapanın altına mı açılır: altta yer varsa ya da üstte daha az yer varsa.
/// Bazı temalarda çapa (Dinle, bölüm satırı) ekranın altındadır; katman o zaman yukarı açılır.
func katmanAltaAcilir(capaUst: CGFloat, capaAlt: CGFloat, alan: CGFloat, katman: CGFloat, aralik: CGFloat,
                      pay: CGFloat) -> Bool {
    let altta = alan - capaAlt - aralik - pay
    let ustte = capaUst - aralik - pay
    return altta >= katman || altta >= ustte
}
#endif
