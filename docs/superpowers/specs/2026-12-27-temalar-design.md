# Inkpot temaları: tasarım

Onay: 2026-12-27. Kullanıcının isteği: beş taslağın beşi de tema olarak seçilebilsin ve **her biri verilen
resimdeki gibi görünsün**. Bağlayıcı görüntüler: `docs/tasarim/temalar/<tema>-<oku|kitaplik>.png` (1440×900).
Plaatje aynı temaları sonra alır; bu belge yalnız Inkpot'tur.

## Amaç ve sınırlar

- Ayarlar › Görünüm'de beş tema; seçim anında uygulanır, uygulama yeniden açılmaz, açık metin ve sayfa korunur.
- Tema yalnız renk değildir: gezinme, okuma yerleşimi, kelime kartı ve Kitaplık temaya göre değişir.
- Değişmeyenler: veri, öğrenme sinyalleri, klavye (⌘V, ←/→, Boşluk, Esc, ⌘K, ⌘,), VoiceOver etiketleri, §5.4 renk
  dili (sayılabilir mavi "a/an", sayılamaz turuncu "some", düzensiz mor "≠", iki türlü bölünmüş halka).
- Okurken Türkçe kendiliğinden görünmez. Taslaklarda kart açık çizilmiştir; kart kapalıyken ne görüneceği aşağıda.
- Seri, suçluluk, birikmiş iş sayısı, kırmızı hata yok. Kasaba ve Akşam yürüyüşü her temada gecedir.
- Eski krem görünüm kalkar. Varsayılan tema: **Akşam**.

## Yaklaşımlar

1. Yalnız renk ve yazı tipi değişen temalar: ucuz, ama taslaklara benzemez. Elendi.
2. **Seçilen:** ortak mantık (sayfa çözümü, fare, ziyaret, dinleme, çeviri, kart durumu) tek yerde kalır; tema
   bir renk/yazı/köşe tablosu ile kendi kabuk görünümlerini verir (gezinme, Oku yerleşimi, kart, Kitaplık).
3. Her tema için ayrı ekranlar: mantık beş kez kopyalanır. Elendi.

## Temalar

Ölçüler 1440×900 taslaktan. Pencere 900×600 ile sınırsız arasında; hiçbir şey taşmaz, kesilmez, üst üste binmez.
**Geniş** ≥ 1080 pt: kart metnin yanında. **Dar** < 1080 pt: metin tam genişlik, kart üstte cam katman (bugünkü gibi
kipsel). İçerik alçak pencerede kendi içinde kayar.

### 1 Akşam (`aksam`)
- Hep koyu. Tam pencere gece sahnesi: gökyüzü geçişi #12203F → #22476F → #5F7FA0 → #F2B48A, yıldızlar, tepe, ışık
  hüzmeli deniz feneri, tenteli dükkân sırası, su ve bulanık yansıma. Bütün bölümler bu sahnenin üstünde.
- Üstte 44 pt satır: ad (Literata 22/700), sağda yüzde, Dinle, Kolaylaştır. Altta ortada cam **rıhtım çubuğu**
  (dock): 50 pt kapsüller, seçili #FFC95C üstüne #1A1A33.
- Oku: koyu cam panel (rgba(15,20,48,.66), köşe 34) solda 700 pt, sağda 516 pt kart. Kart kapalıyken panel ortada
  tek başına durur, sahne iki yanda görünür; kart açılınca panel sola kayar, kart sağdan gelir.
- Kart: 256 pt halkalı resim (sarı ışıma), "a raincoat" Literata 46, anlam sarı 23, aha, iki parça kutusu, aile
  çipleri, altta kasaba satırı.
- Kitaplık: "Bu akşam hangi kapıyı çalalım?" Her metin bir dükkân/ev: 12 pencereden `yuvarla(yüzde/100×12)` tanesi
  yanık, çatıda ilk resmin madalyonu, altta cam levha (başlık, sayfa, yüzde). Altıdan çok metin yatay kayar.

### 2 Pul (`pul`)
- Yeşil masa #1E4A40, üstte sağda bölüm sekmeleri (seçili #F6F1DF kapsül). Bricolage Grotesque + Source Serif 4.
- Oku: solda beyaz sayfa (köşe 14), sağda delikli kenarlı **pul duvarı** (kelime defterindeki resimli kelimeler, en
  yeni önce, 5 sütun). Öğrenilen kelimenin pulu damgalı (postmark). Metin içi resimler 2 pt renkli çerçeveli kare pul.
- Kart: duvarın ortasında beyaz kart (402 pt): renkli çerçeveli büyük resim ve sağ üstte IPA, "a raincoat" 40/800,
  anlam, aha, parçalar. Kart kapalıyken duvar tam görünür. Pula tıklamak o kelimenin kartını açar.
- Kitaplık: "N pul birikti" (N = öğrenilmiş resimli kelime) ve üç sütun krem kart; her kartta metnin ilk üç kelimesi pul.

### 3 Açık kitap (`kitap`)
- Bordo masa #5B1F2E, sayfa yığını kenarlı iki sayfalık **açık kitap**, orta kıvrım gölgesi, sağda dört renkli
  kurdele sekme. EB Garamond + Alegreya Sans.
- Oku: sol sayfada ortalı başlık 42, metin 25/44, resimler **kenar boşluğunda** (altında italik kelime; aynı kelime bir
  kez), metinde kelimenin altı renkli çizgili. Kenar resimleri kelimenin satırına hizalı, çakışmaz (aşağı itilir).
- Sağ sayfa kart: 330 pt zeminli resim, "a raincoat" 58, anlam + aha tek paragraf, parçalar, altta aile satırı. Kart
  kapalıyken sağ sayfada bu sayfanın öne çıkan kelimesinin resmi ve İngilizcesi durur (Türkçesiz) ve "Bir kelimeye
  dokun, burada açılsın."
- Dar: tek sayfa. Kitaplık: sol sayfa resim, "Yeni bir sayfa aç", bağlantı, Yapıştır, Dosya seç; sağ sayfa
  "İçindekiler" listesi (resim, başlık, kaynak, yüzde).

### 4 Afiş (`afis`)
- Solda 92 pt siyah ray (simge + ad, seçili beyaz kutu, altta dikey "Inkpot"). Archivo wdth 125/wght 850 + Newsreader.
- Oku: solda kelimenin renginde afiş (mavi #2B6BFF / turuncu #FF7A2E, düzensiz mor), açık daire, taşan dev resim, dev
  "a" / "some", altta dev kelime (sığacak kadar küçülür), anlam + IPA + Seslendir, siyah şeritte parçalar. Sağda beyaz
  metin; seçili kelime afişin renginde kutu. Altta yüzde çubuğu ve "Sonraki".
- Kart kapalıyken afişte öne çıkan kelime durur, Türkçesi ve parçaları yoktur; şeritte "Kelimeye dokun".
- Kitaplık: kenarsız **afiş duvarı** (6 renk döner, farklı boylar) ve "Ne okuyoruz?" getirme kutusu.

### 5 Sahne (`sahne`)
- Açık mavi #BFDCFA zemin, üç büyük renkli daire, parlak açık cam, üstte ortada sekme kapsülü. Onest.
- Oku: **her seferinde bir cümle** (50/600), üstünde önceki ve altında sonraki cümle (20, soluk), ortada cümlenin
  öne çıkan kelimesinin 318 pt resmi, solda cümle ilerleme çizgileri, altta ← Dinle →. ←/→ cümle değiştirir; sayfanın
  sonunda sonraki sayfaya geçer. "Bütün sayfa" bütün sayfayı cam panelde gösterir, geri dönülür.
- Kelimeye dokununca kart çipleri: anlam + Seslendir = parça + parça. Ayrıntı (aha, daha fazla) çipe basınca açılır.
- Dinle okunan cümleyi izler. Kitaplık: ortadaki büyük cam kartlı **karusel**, "Okumaya başla", altta
  Yapıştır / Dosya / Bağlantı.

**Öne çıkan kelime:** cümlede/sayfada bu oturumda son bakılan kelime; yoksa öğrenilmemiş ilk resimli kelime; yoksa ilk
resimli kelime; hiç yoksa resimsiz sakin yer tutucu (tipografik). Öne çıkarma öğrenme sinyali yazmaz.

## Renk tablosu

Kaynak `Sources/InkpotCore/Tema/TemaPaleti.swift`. Açık / koyu (Akşam'da ikisi aynı):

| Belirteç | aksam | pul | kitap | afis | sahne |
|---|---|---|---|---|---|
| zemin | 141B3C | 1E4A40 / 0E2A24 | 5B1F2E / 2A1018 | FFFFFF / 0E1116 | BFDCFA / 14203A |
| zeminYazi | F3EEE2 | F6F1DF / EDE9DC | FFFFFF / F1E7E2 | 0E1116 / F4F5F7 | 1B1A2E / EEF2FA |
| zeminIkincil | DEDCEA | DCE3D4 / C5C9BF | F0DEDF / D9C5C8 | 2F353D / CDD2DA | 3F3A55 / C9D2E6 |
| sayfa | 151B40 | FFFFFF / 16211E | FCFCFA / 1E1C1B | FFFFFF / 14181F | EAF4FF / 1D2B49 |
| murekkep | F3EEE2 | 1F2B27 / EDE9DC | 20242B / EDE8DF | 0E1116 / F4F5F7 | 1B1A2E / EEF2FA |
| ikincil | DEDCEA | 3F4E48 / C5C9BF | 3A404A / C9C3B8 | 2F353D / CDD2DA | 3F3A55 / C9D2E6 |
| soluk | CFCFE0 | 55635D / A3AAA2 | 4B515B / A69F94 | 4E555F / A0A7B2 | 4A4562 / A9B4CD |
| dugme | FFC95C | 1E4A40 / F6F1DF | 5B1F2E / 8E3A50 | 0E1116 / F4F5F7 | 1B1A2E / EEF2FA |
| dugmeYazi | 1A1A33 | FFFFFF / 1F2B27 | FFFFFF / FFFFFF | FFFFFF / 0E1116 | FFFFFF / 1B1A2E |
| sayilabilir | 8DB8FF | 1F5FC4 / 7FB0FF | 1F5FB8 / 7DAEF2 | 1B4FD0 / 6E9BFF | 1550B0 / 8DBDF3 |
| sayilamaz | FFA873 | B8480F / F0935C | B4480F / EB9460 | B8430A / FF8F4D | A8380A / FFB277 |
| duzensiz | C9B2F5 | 74509F / B79BE6 | 74509F / B89BE0 | 6A35D9 / B394FF | 6A3FA0 / C7B8EA |

Kural (Linux'ta sınanır): murekkep, ikincil, soluk, üç renk → sayfa üstünde ≥ 4,5:1; zeminYazi, zeminIkincil → zemin
üstünde ≥ 4,5:1; dugmeYazi → dugme üstünde ≥ 4,5:1. Bir değer tutmazsa rengi aynı tonda koyult/aç, tabloyu da düzelt.

## Yazı tipleri

Hepsi SIL OFL, `google/fonts`: Literata, Figtree (aksam); Bricolage Grotesque, Source Serif 4 (pul); EB Garamond +
İtalik, Alegreya Sans Regular/Medium/Bold (kitap); Archivo (+ depodaki Newsreader) (afis); Onest (sahne). Lisanslar
yanlarında. Eksik glif (IPA) sistem yazısına düşer, kare görünmez.

## Erişilebilirlik ve hareket

Hareketi azalt: kayma/ölçek yerine solma, sahne kıpırdamaz. Saydamlığı azalt: cam yerine opak `sayfa`/`kagit`. Artık
süs (pul deliği, sahne, daire) VoiceOver'dan gizli. Tema değişimi 0,25 sn solma. Üstüne gelme ve basılma hâli her denetimde.

## Kabul

Her tema için CI'da `oku`, `kart`, `kitaplik-dolu`, `hikaye`, `yuruyus`, `ayarlar-gorunum` görüntüleri (Akşam dışında
koyu da), 1440×900 pencere; Oku+kart ve Kitaplık taslakla yan yana konup karşılaştırılır. Bütün eski durum görüntüleri
(şerit, çeviri, bölümler, ses yok…) varsayılan temada kusursuz.
