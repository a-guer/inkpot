import Foundation
import Testing
@testable import InkpotCore

private let pencereler = [CGSize(width: 1440, height: 900), CGSize(width: 900, height: 600), CGSize(width: 1100, height: 760),
                          CGSize(width: 2560, height: 1440), CGSize(width: 900, height: 1200), CGSize(width: 1800, height: 640)]

@Suite struct IkizKitaplikDuzeniTests {
    private func esit(_ a: CGFloat, _ b: CGFloat, _ pay: CGFloat = 1e-6) -> Bool { abs(a - b) < pay }
    private func carpisir(_ a: CGRect, _ b: CGRect) -> Bool { a.insetBy(dx: 0.01, dy: 0.01).intersects(b.insetBy(dx: 0.01, dy: 0.01)) }

    private func icinde(_ a: CGRect, _ dis: CGRect) -> Bool {
        a.minX >= dis.minX - 0.01 && a.minY >= dis.minY - 0.01 && a.maxX <= dis.maxX + 0.01 && a.maxY <= dis.maxY + 0.01
    }

    // MARK: Akşam

    @Test func kitapciIkiEvEninde() {
        for p in pencereler {
            for n in [1, 3, 6, 12, 120] {
                let y = AksamKitaplikYerlesimi(metinSayisi: n, boyut: p), s = y.sokak, d = y.kitapci
                #expect(y.evler.count == n && y.davet == nil)
                // İki ev ve aralarındaki boşluk.
                #expect(esit(d.levha.width, 426 * s.olcek) && esit(d.levha.minX, y.evler[n - 1].govde.maxX + 14 * s.olcek))
                #expect(y.evler.allSatisfy { !carpisir($0.cerceve, d.cerceve) })
                #expect(d.cerceve.maxX <= s.icerikGenisligi)
                kitapciyiDenetle(d, s)
            }
        }
    }

    @Test func bosSokaktaDavetleCakismaz() throws {
        for p in pencereler {
            let y = AksamKitaplikYerlesimi(metinSayisi: 0, boyut: p), s = y.sokak, d = y.kitapci
            let davet = try #require(y.davet)
            #expect(y.evler.isEmpty && !s.kayar)
            #expect(!carpisir(davet, d.cerceve) && davet.maxX < d.cerceve.minX)
            #expect(davet.minX >= 24 && d.cerceve.maxX <= s.boyut.width - 16)
            #expect(davet.width >= 400 && davet.minY >= s.altBaslik.maxY && davet.maxY <= AksamKabuk(boyut: p).dock.minY)
            kitapciyiDenetle(d, s)
        }
    }

    private func kitapciyiDenetle(_ d: AksamKitapci, _ s: AksamSokagi) {
        #expect((2...4).contains(d.satir))
        // Çatısı başlığa, levhası rıhtım çubuğuna değmez; bütün parçaları çerçevenin içindedir.
        #expect(d.cerceve.minY >= s.altBaslik.maxY && d.levha.maxY <= AksamKabuk(boyut: s.boyut).dock.minY - 4 + 1e-6)
        for r in [d.govde, d.levha, d.cati] + d.tente.map(\.cerceve) + d.ev.pencereler.map(\.cerceve) {
            #expect(icinde(r, d.cerceve))
        }
        // Pencereler tentenin, tente levhanın üstünde kalır.
        let tenteUstu = d.tente.map(\.duz.minY).min() ?? 0
        #expect(d.ev.pencereler.allSatisfy { $0.cerceve.maxY <= tenteUstu + 1e-6 })
        #expect(d.tente.count % 2 == 1 && d.tente.first?.kirmizi == true && d.tente.last?.kirmizi == true)
        #expect(d.levha.height >= CGFloat(d.satir) * d.satirBoyu)
    }

    // MARK: Pul

    @Test func pulSekmeleriIzgarayi22Indirir() {
        // Taslakta ızgara pencerenin 228. noktasındadır: üst satır 76, baş 124, pay 28.
        #expect(PulKitaplikDuzeni.izgaraUstu == CGFloat(228 + 22))
        for g in [1440, 900, 2560] as [CGFloat] {
            let d = PulKitaplikDuzeni(genislik: g, adet: 9), r = (0..<9).map(d.cerceve)
            for i in r.indices { for j in r.indices where j > i { #expect(!carpisir(r[i], r[j])) } }
            #expect(r.allSatisfy { $0.minX >= 24 && $0.maxX <= g - 24 + 1e-6 })
        }
    }

    // MARK: Afiş

    @Test func afisDuvariRafaYerAcar() {
        #expect(afisDuvarYuksekligi(gorunen: 800, rafVar: true) == 760 && afisDuvarYuksekligi(gorunen: 800, rafVar: false) == 800)
        // Alçak pencerede duvar kısalmaz, raf altta kalır.
        #expect(afisDuvarYuksekligi(gorunen: 599, rafVar: true) == 599 && afisDuvarYuksekligi(gorunen: 600, rafVar: true) == 560)
    }

    // MARK: Sahne

    @Test func karuselinDuraklari() {
        let s = SahneDuraklari(metin: 3, bos: false, oneri: 8)
        #expect(s.sayi == 11 && s.durak(2) == .metin(2) && s.durak(3) == .oneri(0) && s.durak(10) == .oneri(7) && s.durak(11) == nil && s.durak(-1) == nil)
        #expect(s.sayac(2) == "3 / 3" && s.sayac(4) == "Öneri 2 / 8")
        #expect(s.ilkOneri == 3)
    }

    @Test func metinYokkenOnerilerGezilir() {
        let s = SahneDuraklari(metin: 0, bos: true, oneri: 8)
        #expect(s.sayi == 9 && s.durak(0) == .bos && s.durak(1) == .oneri(0) && s.sayac(0) == "8 öneri" && s.sayac(1) == "Öneri 1 / 8")
        #expect(sahneSekmeliKarusel(pencere: pencereler[0], sayi: s.sayi, konum: 1).kartlar.contains { $0.sira == 2 })
        // Metinler daha yüklenmediyse boş kart da yoktur.
        #expect(SahneDuraklari(metin: 0, bos: false, oneri: 0).sayi == 0)
    }

    @Test func karuselSekmelereYerAcar() {
        for p in pencereler {
            for ek in [0, 62] as [CGFloat] {
                let eski = sahneKaruseli(pencere: p, sayi: 11, konum: 4, halka: true)
                let s = sahneSekmeliKarusel(pencere: p, sayi: 11, konum: 4, ek: ek)
                #expect(s.eylemler == eski.eylemler && esit(s.merkez.midX, p.width / 2))
                #expect(s.kartlar.allSatisfy { $0.cerceve.minY >= sahneSekmelerininAlti + ek && $0.cerceve.maxY <= s.eylemler.minY })
                #expect(esit(s.merkez.width / s.merkez.height, 492.0 / 640) && s.olcek < eski.olcek + 1e-9 && s.olcek > 0.4)
                for i in s.kartlar.indices.dropFirst() { #expect(s.kartlar[i - 1].cerceve.maxX < s.kartlar[i].cerceve.minX) }
                #expect(Set(s.kartlar.map(\.sira)).count == s.kartlar.count)
            }
        }
    }

    @Test func listeDegisinceOrtadakiDurak() {
        func orta(_ eski: [String], _ eskiKendi: Int, _ yeni: [String], _ kendi: Int, _ o: Int) -> Int {
            sahneDurakSirasi(eski: eski, eskiKendi: eskiKendi, yeni: yeni, kendi: kendi, orta: o, ilk: 1)
        }
        // Öneriler gelince ya da değişince ortadaki kart yerinde kalır.
        #expect(orta(["a", "b"], 2, ["a", "b", "x", "y"], 2, 1) == 1)
        #expect(orta(["a", "x", "y"], 1, ["a", "y", "z"], 1, 2) == 1)
        // Giden önerinin yerine başa dönülür; eklenen metin ortaya gelir; silinen metnin yerine komşusu.
        #expect(orta(["a", "x"], 1, ["a", "y"], 1, 1) == 0)
        #expect(orta(["a", "b", "x"], 2, ["yeni", "a", "b", "x"], 3, 2) == 0)
        #expect(orta(["a", "b", "x"], 2, ["a", "x"], 1, 1) == 0)
        // İlk metinler yüklenince açılıştaki durak.
        #expect(orta(["bos", "x"], 0, ["a", "b", "c", "x"], 3, 1) == 1)
        #expect(orta(["a"], 1, [], 0, 0) == 0)
    }

    // MARK: Kitap

    @Test func icindekilerdeEnCokDortHazirSatir() {
        #expect(KitapIcindekiler.hazirSatir(oneri: 8) == 4 && KitapIcindekiler.hazirSatir(oneri: 3) == 3 && KitapIcindekiler.hazirSatir(oneri: 0) == 0)
        #expect(KitapIcindekiler.hazirSatir(oneri: -2) == 0)
    }
}
