import Testing
@testable import InkpotCore

private func ses(_ id: String, _ dil: String, _ k: SesKalitesi) -> SesBilgisi {
    SesBilgisi(id: id, ad: id, dil: dil, kalite: k)
}

@Suite struct SesSecimiTests {
    @Test func siralama() {
        let s = [ses("a", "en-AU", .premium), ses("b", "en-GB", .varsayilan), ses("c", "en-US", .premium),
                 ses("d", "en-GB", .premium), ses("e", "nl-NL", .premium), ses("f", "en_US", .gelismis),
                 ses("g", "en-IN", .gelismis)]
        #expect(SesSecimi.ingilizceSesler(s, olcun: .gb).map(\.id) == ["d", "b", "c", "f", "a", "g"])
        #expect(SesSecimi.ingilizceSesler(s, olcun: .us).map(\.id) == ["c", "f", "d", "b", "a", "g"])
    }

    @Test func olcunOnce() {
        let s = [ses("us", "en-US", .premium), ses("gb", "en-GB", .varsayilan)]
        #expect(SesSecimi.sec(s, tercih: nil, olcun: .gb)?.id == "gb")
        #expect(SesSecimi.sec(s, tercih: nil, olcun: .us)?.id == "us")
    }

    @Test func tercihKorunur() {
        let s = [ses("a", "en-GB", .premium), ses("b", "en-GB", .varsayilan), ses("c", "nl-NL", .premium)]
        #expect(SesSecimi.sec(s, tercih: "b", olcun: .gb)?.id == "b")
        #expect(SesSecimi.sec(s, tercih: "c", olcun: .gb)?.id == "a")
        #expect(SesSecimi.sec(s, tercih: nil, olcun: .gb)?.id == "a")
        #expect(SesSecimi.sec([ses("c", "nl-NL", .premium)], tercih: nil, olcun: .gb) == nil)
    }

    @Test func olcunYoksaDigerIngilizceSes() {
        let s = [ses("au", "en-AU", .gelismis), ses("in", "en-IN", .premium)]
        #expect(SesSecimi.ingilizceSesler(s, olcun: .gb).count == 2)
        #expect(SesSecimi.ingilizceSesler(s, olcun: .gb).first?.id == "in")
        #expect(SesSecimi.durum(s, olcun: .gb) == nil)
        #expect(SesSecimi.sec(s, tercih: nil, olcun: .us)?.id == "in")
    }

    @Test func hicIngilizceYoksaSesYok() {
        #expect(SesSecimi.durum([ses("a", "nl-NL", .premium)], olcun: .gb) == .sesYok)
        #expect(SesSecimi.durum([], olcun: .us) == .sesYok)
    }

    @Test func sesYoksaRehber() {
        #expect(SesSecimi.durum([ses("a", "en-GB", .varsayilan)], olcun: .gb) == .dahaIyisiVar)
        #expect(SesSecimi.durum([ses("a", "en-GB", .gelismis)], olcun: .gb) == nil)
        #expect(SesSecimi.durum([ses("a", "en-GB", .varsayilan), ses("b", "en-US", .premium)], olcun: .gb) == nil)

        #expect(SesRehberi.sesYok.baslik == "İngilizce ses yüklü değil")
        #expect(SesRehberi.sesYok.metin == "Dinlemek için Mac'ine bir İngilizce ses indir. Bir kez yapılır, birkaç dakika sürer.")
        #expect(SesRehberi.dahaIyisiVar.baslik == "Daha doğal bir ses var")
        #expect(SesRehberi.dahaIyisiVar.metin == "Şu anki İngilizce ses basit kalitede. Geliştirilmiş ya da Premium bir ses çok daha doğal okur.")
        // Rehber başlığının simgesi (görünüm karar vermez).
        #expect(SesRehberi.sesYok.simge == "speaker.slash")
        #expect(SesRehberi.dahaIyisiVar.simge == "waveform")
        #expect(SesKalitesi.varsayilan.ad == "Basit")
        #expect(SesKalitesi.gelismis.ad == "Geliştirilmiş")
        #expect(SesKalitesi.premium.ad == "Premium")
        #expect(SesKalitesi.varsayilan < SesKalitesi.premium)
    }

    @Test func rehberMetni() {
        let ortak = ["Sistem Ayarları'nı aç", "Erişilebilirlik › Seslendirilen İçerik", "Sistem sesi › Sesleri Yönet…"]
        let gb = ortak + ["English (United Kingdom) altından bir ses indir; Premium en doğalıdır"]
        let us = ortak + ["English (United States) altından bir ses indir; Premium en doğalıdır"]
        #expect(SesRehberi.sesYok.adimlar(olcun: .gb) == gb)
        #expect(SesRehberi.dahaIyisiVar.adimlar(olcun: .gb) == gb)
        #expect(SesRehberi.sesYok.adimlar(olcun: .us) == us)
        #expect(Olcun.gb.dilKodu == "en-GB")
        #expect(Olcun.us.dilKodu == "en-US")
        #expect(Olcun.gb.sistemSesDili == "English (United Kingdom)")
        #expect(Olcun.us.sistemSesDili == "English (United States)")
    }

    @Test func hizlar() {
        #expect(KonusmaHizi.yavas.oran == 0.42)
        #expect(KonusmaHizi.normal.oran == 0.5)
        #expect(KonusmaHizi.varsayilan == .yavas)
        #expect(KonusmaHizi.yavas.ad == "Yavaş")
        #expect(KonusmaHizi.normal.ad == "Normal")
    }
}
