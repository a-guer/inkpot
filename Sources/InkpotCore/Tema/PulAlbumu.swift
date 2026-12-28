import Foundation

/// Duvardaki bir pul: resimli bir kelime. Etiketi `id.lemma`'dır.
public struct PulOgesi: Identifiable, Equatable, Sendable {
    public let id: KelimeAnahtari
    /// Güncel çizimin göreli SVG yolu.
    public let resim: String
    /// Kartın sayılabilirliği (§5.4 renk dili): pul zemininin rengini belirler; bilinmiyorsa ya da isim değilse `nil`.
    public let sayilabilirlik: Sayilabilirlik?
    public let duzensiz: Bool
    /// Kelime öğrenilmiş: pul damgalıdır (`PulDamgasi`) ve birikenlerden sayılır.
    public let damgali: Bool
}

/// Kelime defterinden pul dizisi: güncel çizimi olan, türü belli (`turBiliniyor`: kasabadaki gibi yüzey biçimi
/// kayıtları süzülür, K14) ve türü çizilen (`SozcukTuru.cizilir`) kelimeler, en yeni eklenen önce. Aynı anda eklenenler lemmaya, sonra anlam numarasına göre sıralanır: sonuç girdinin (ör.
/// sözlüğün) sırasına bağlı değildir. Aynı anahtar yinelenirse yalnız en yeni resimli kaydı kalır; aynı lemmanın
/// farklı anlamları ayrı pullardır. Boş girdi boş dizi verir. Saf okuma: öğrenme sinyali yazmaz.
public func pulDizisi<S: Sequence>(_ kayitlar: S, ogrenilmis: (KelimeAnahtari) -> Bool) -> [PulOgesi]
where S.Element == KelimeKaydi {
    var gorulen = Set<KelimeAnahtari>()
    return kayitlar
        .compactMap { k in k.turBiliniyor && k.tur.cizilir ? k.guncelCizim.map { (kayit: k, dosya: $0.dosya) } : nil }
        .sorted { a, b in
            if a.kayit.eklenme != b.kayit.eklenme { return a.kayit.eklenme > b.kayit.eklenme }
            return (a.kayit.id.lemma, a.kayit.id.anlamNo, a.dosya) < (b.kayit.id.lemma, b.kayit.id.anlamNo, b.dosya)
        }
        .filter { gorulen.insert($0.kayit.id).inserted }
        .map { k, dosya in
            PulOgesi(id: k.id, resim: dosya, sayilabilirlik: k.kart?.sayilabilirlik,
                     duzensiz: k.kart?.duzensiz ?? false, damgali: ogrenilmis(k.id))
        }
}

/// Damga eşiği: kelime oturduysa ya da biliniyorsa öğrenilmiştir (resmi metinde solan ya da kalkan kelimeler).
/// Kaydı olmayan (`nil`), yeni ve tanıdık kelime damgasızdır.
public func pulDamgali(_ durum: OgrenmeDurumu?) -> Bool { durum.map { $0 >= .oturdu } ?? false }

/// Kitaplık başlığındaki sayı: damgalı pullar.
public func birikenPul(_ dizi: [PulOgesi]) -> Int { dizi.filter(\.damgali).count }

/// Kitaplık'ın büyük başlığı: `214 → "214 pul birikti"` (binlik noktalı). Tek pul "birikmez", sıfır ise eksiklik
/// değil davettir; ikisinin de kendi cümlesi vardır. Eksi sayı 0 sayılır.
public func pulBasligi(_ n: Int) -> String {
    switch n {
    case ..<1: "Albümün ilk puluna hazır"
    case 1: "İlk pulun albümde"
    default: "\(binlik(n)) pul birikti"
    }
}

/// Kitaplık'ın büyük başlığı, duvarla çelişmeden: `birikmis` damgalı, `toplam` duvardaki bütün pullar. Damgalı pul
/// varken taslaktaki cümle ("214 pul birikti"); hiç damga yokken duvar doluysa sayı duvarınkidir ("Albümünde 12 pul
/// var"), albüm boşsa davet. Eksi sayılar 0, `birikmis`ten küçük `toplam` ona eşit sayılır.
public func pulBasligi(birikmis: Int, toplam: Int) -> String {
    let b = max(0, birikmis), t = max(b, toplam)
    if b == 0, t > 1 { return "Albümünde \(binlik(t)) pul var" }
    if b == 1, t > 1 { return "İlk pulun damgalandı" }
    return pulBasligi(t == 1 ? 1 : b)
}

/// Başlığın altındaki cümle. Pullar var ama hiçbiri damgalı değilken yalnız damgayı anlatır: pullar albümdedir.
public func pulAltBasligi(birikmis: Int, toplam: Int) -> String {
    birikmis < 1 && toplam > 0 ? "Öğrendiğin kelimenin puluna damga vurulur."
        : "Öğrendiğin kelime damgasını yer, albümüne yapışır."
}
