import Foundation

/// İngilizce sıklık listesi: satır numarası sıradır (1 = en sık). `veri/siklik/en-siklik.txt`
/// dosyasından gelir (`scripts/siklik-uret.py`). Eşleştirme NFC'ye çevrilmiş küçük harfle yapılır.
/// Phrasal verb listede yoktur; sırası fiilinin sırasıdır (`sira("pick up") == sira("pick")`).
public struct SiklikListesi: Sendable, Equatable {
    private let kelimeler: [String]
    private let siralar: [String: Int]
    /// Dosyada büyük harfle yazılan genel kelimelerin sıraları (Monday, English).
    private let buyukHarfliler: Set<Int>

    /// `#` ile başlayan ve boş satırlar atlanır. Satır kırpılır, NFC'ye çevrilir, küçük harfe
    /// çevrilir; harf içermeyen satır atlanır; tekrar eden kelime ilk sırasını korur.
    public init(metin: String) {
        var kelimeler: [String] = []
        var siralar: [String: Int] = [:]
        var buyukHarfliler = Set<Int>()
        for ham in metin.split(whereSeparator: \.isNewline) {
            let kirpik = ham.trimmingCharacters(in: .whitespaces)
            if kirpik.isEmpty || kirpik.hasPrefix("#") { continue }
            let kelime = Self.normallestir(kirpik)
            guard kelime.contains(where: \.isLetter), siralar[kelime] == nil else { continue }
            kelimeler.append(kelime)
            siralar[kelime] = kelimeler.count
            if kirpik.contains(where: \.isUppercase) { buyukHarfliler.insert(kelimeler.count) }
        }
        self.kelimeler = kelimeler
        self.siralar = siralar
        self.buyukHarfliler = buyukHarfliler
    }

    public static func yukle(_ url: URL) throws -> SiklikListesi {
        SiklikListesi(metin: try String(contentsOf: url, encoding: .utf8))
    }

    public var sayi: Int { kelimeler.count }

    /// 1 tabanlı sıra; listede yoksa nil. Listede olmayan çok sözcüklü lemma (phrasal verb: pick up, give up)
    /// ilk sözcüğünün sırasını alır.
    public func sira(_ lemma: String) -> Int? {
        let anahtar = Self.normallestir(lemma.trimmingCharacters(in: .whitespaces))
        if let s = siralar[anahtar] { return s }
        let sozcukler = anahtar.split(whereSeparator: \.isWhitespace)
        guard sozcukler.count > 1, let ilk = sozcukler.first else { return nil }
        return siralar[String(ilk)]
    }

    /// Kelime dosyada büyük harfle mi yazılmış (Monday, English): tarama onları küçük harfle göstermemek
    /// için seçmez.
    public func buyukHarfli(sira: Int) -> Bool { buyukHarfliler.contains(sira) }

    public func kelime(sira: Int) -> String? {
        kelimeler.indices.contains(sira - 1) ? kelimeler[sira - 1] : nil
    }

    private static func normallestir(_ s: String) -> String {
        s.precomposedStringWithCanonicalMapping.lowercased().precomposedStringWithCanonicalMapping
    }
}
