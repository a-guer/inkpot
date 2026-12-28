#if os(macOS)
import InkpotCore
import SwiftUI

extension Metin {
    /// Açık sayfa: kayıtlı son sayfa, geçersizse ilk sayfa.
    var acikSayfa: Int { sayfalar.indices.contains(sonSayfa) ? sonSayfa : 0 }
}

/// Açık metnin görünmez sürücüsü (`BolumSurucusu`): sayfanın işleri ve ziyareti (`SayfaSurucusu`), bütün sayfaların
/// çözümü, sayfa çevrilince ve Oku'dan çıkınca okumanın bitmesi. Temanın kabuğunun dışındadır: okurken tema değişince
/// ziyaret, dinleme ve kart sürer, yalnız görünüm yenilenir.
struct OkumaSurucusu: View {
    let metin: Metin
    @Environment(UygulamaDurumu.self) private var durum
    @Environment(BolumOturumu.self) private var oturum
    @Environment(\.kartKipi) private var kartKipi

    private var sayfa: Int { metin.acikSayfa }

    /// Açık sayfanın bölümü (1 tabanlı); bölümsüz metinde nil. Değişince yalnız o bölüm çözülür (K9).
    private var bolumNo: Int? { bolumBul(metin, sayfa: sayfa)?.no }

    var body: some View {
        ZStack {
            SayfaSurucusu(model: oturum.model(metin, sayfa: sayfa, durum: durum))
                .id(sayfa)
                .transition(.identity)
        }
        .environment(\.kartAcik, durum.acikKart != nil && kartKipi == .kipsel)
        // Metin açılınca sayfaları bir kez çözülür (yüzde için, K11): bölümsüz metinde hepsi, e-kitapta açık
        // bölüm (K9); bağlantı sonradan kurulursa o zaman. E-kitapta okur başka bir bölüme geçince o bölüm.
        .task(id: durum.ayarlarTamam) { durum.butunSayfalariCozdur(metin, acikSayfa: sayfa) }
        .onChange(of: bolumNo) { durum.butunSayfalariCozdur(metin, acikSayfa: sayfa) }
        // Sayfa çevrilince ve Oku'dan çıkınca (metin değişince görünüm `.id` ile yenilenir) okuma durur. Yandaki kart
        // sayfa çevrilince açık kalır, Oku'dan çıkınca kapanır.
        .onChange(of: sayfa) { okumayiBitir() }
        .onDisappear {
            okumayiBitir()
            durum.okudanCikildi(metin.id)
        }
    }

    /// Okuma durur, rehber ve çeviri baloncuğu kapanır.
    private func okumayiBitir() {
        durum.seslendirici.durdur()
        if durum.sesRehberiYeri != nil { durum.sesRehberiYeri = nil }
        durum.ceviriyiKapat()
    }
}
#endif
