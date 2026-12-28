# Inkpot

İngilizce okurken kelime öğreten bir macOS 26 uygulaması (SwiftUI, Liquid Glass).
Anlamına bakılan her kelimeye Claude akılda kalıcı küçük bir resim çizer (SVG). Resim,
kelime metinde her geçtiğinde kelimenin üstünde durur; kelime öğrenildikçe küçülür,
solar ve sonunda kaybolur. Ad buradan gelir: resimler hokkadaki mürekkepten çıkar.

Arayüz Türkçedir; Türkçe konuşan, İngilizce okumak isteyen yetişkin okur için yapıldı.
Hollandaca için yapılmış kardeş uygulama Plaatje ile aynı yöntemi kullanır, ama
İngilizceye özgü zorluklar (sayılabilir/sayılamaz isimler, düzensiz fiiller, phrasal
verb'ler, okunuş, İngiliz/Amerikan ölçünü) ürünün omurgasındadır.

## Sözlükten farkı

- **Okurken kendiliğinden Türkçe yok.** Metin İngilizce kalır; kelime resmiyle
  hatırlanır. Türkçe anlam yalnız kelimeye tıklayınca açılan kartta, cümle çevirisi
  yalnız istenince gelir.
- **Kart az ve öz:** bu cümledeki anlam, bir "aha" satırı (köken, parçalar, literal
  anlam), IPA okunuşu ve ses; "Daha fazla" altında çoğul, fiil biçimleri (go – went –
  gone), phrasal kalıplar, örnek cümle ve yanlış dost.
- **Seviye seçmek, kelime işaretlemek yok.** İlk tarama (~40 kelime) yaklaşık kaç
  kelime bildiğini tahmin eder; okudukça uygulama ne bildiğini kendisi öğrenir.
  Kitaplıkta her metin için "Bu metnin %93'ünü anlıyorsun" gibi bir tahmin görünür.
- **Suçluluk mekaniği yok:** seri, birikmiş sayaç, kırmızı hata yok. Günde kısa bir
  akşam yürüyüşü (tekrar) var; çıkış her an serbest.

## Kasaba

Öğrendiğin kelimeler akşam ışığındaki bir İngiliz sahil kasabasına yerleşir; dil
bilgisi yer hafızasıyla öğrenilir:

- **Sol sıra, a/an:** sayılabilir isimler; her biri kendi resmini taşıyan tuğla bir ev.
- **Sağ sıra, some:** sayılamaz isimler; dükkân vitrinleri (tartılarak satılan şeyler:
  su, bilgi, mobilya).
- **Köşe binaları:** iki türlü kullanılan isimler (coffee, chicken, time); iki cepheli.
- **Liman:** fiiller tekne. Düzensiz fiillerin yelkeni mor; phrasal verb'ler direkte
  parçacık bayrağı (up, out, off …) taşır ve aynı parçacıklılar aynı iskelede toplanır.
- **Pazar:** sıfatlar, zarflar ve öbür içerik kelimeleri.
- **Ufuktaki şehir:** ilk taramada bilinen kelimeler, yanan pencereler olarak.

Kasaba hep akşamdır; hiçbir ev yıkılmaz. Tekrar zamanı gelen kelimenin evinde ışık
söner; akşam yürüyüşünde hatırladıkça lambalar yeniden yanar.

## Temalar

Ayarlar › Görünüm'den beş görünüm seçilir. Tema yalnız renk değildir: sayfanın
yerleşimi, kelime kartı ve Kitaplık da değişir. Seçim hemen uygulanır, açık metin ve
sayfa korunur. Kelimelerin renk dili (sayılabilir, sayılamaz, düzensiz) hepsinde aynıdır.
Resimler uygulamanın kendi ekran görüntüleridir (örnek kitaplıkla).

**Akşam** (varsayılan): deniz fenerli gece kasabası. Kitaplık'ta her metin bir evdir;
anladığın kadar penceresi yanar.

![Akşam teması, Oku](docs/tasarim/temalar/gercek/aksam.jpg)

**Pul:** solda sayfa, sağda resmi çizilen kelimelerin pul duvarı.

![Pul teması, Oku](docs/tasarim/temalar/gercek/pul.jpg)

**Açık kitap:** resimler kenar boşluğunda, kelime kartı sağ sayfada.

![Açık kitap teması, Oku](docs/tasarim/temalar/gercek/kitap.jpg)

**Afiş:** kelime, kendi renginde dev bir afiş; yanında düz metin.

![Afiş teması, Oku](docs/tasarim/temalar/gercek/afis.jpg)

**Sahne:** her seferinde bir cümle; "Bütün sayfa" sayfanın tamamını açar.

![Sahne teması, Oku](docs/tasarim/temalar/gercek/sahne.jpg)

## Sunucusuz deneme

`open -a Inkpot --args --ornek` uygulamayı ağsız bir örnek kitaplıkla açar
("A Rainy Monday" ve beş İngilizce metin daha, resimler ve kelime kartlarıyla). Örnek
geçici bir klasöre kurulur; gerçek kitaplığa dokunulmaz. Bu modda Ayarlar
kapalıdır (yalnız bir not gösterir): gerçek ayarlar ve Anahtar Zinciri okunmaz,
yazılmaz; ağa çıkılmaz.

## Ayarlar

Depoda hiçbir sunucu adresi ya da anahtar yoktur. Claude'a erişim, Anthropic
Messages biçimini konuşan bir uç nokta üzerinden olur. Adres ve anahtar iki yoldan
biriyle verilir:

- uygulamanın **Ayarlar** penceresinden (Bağlantı sekmesi) elle girilir, ya da
- aynı sekmedeki **"Ayar dosyasından içe aktar…"** ile bir JSON ayar dosyasından
  alınır (alanlar: `adres`, `anahtar`, isteğe bağlı `eszamanli`, `gunlukSinir`).

Anahtar macOS Anahtar Zinciri'nde saklanır. İçe aktarmadan sonra çıkan "Dosyayı sil"
düğmesi, anahtarı düz metin taşıyan o dosyayı (yalnız onu, yalnız tıklanınca) siler.
Ayar dosyası depoya konmaz.

Ayarlar'da ayrıca ses ve **ölçün** (İngiliz en-GB / Amerikan en-US) seçilir; kartın
IPA'sı ve ses listesi buna göre değişir.

## Derleme

- `InkpotCore` yalnız Foundation kullanır; Linux'ta da sınanır: `swift test`.
  Sıklık listesi üreticisinin testleri: `python3 -I scripts/siklik-uret-test.py`.
- Uygulama macOS 26 ister ve Mac'te derlenir; bu deponun Mac derlemesi GitHub
  Actions'tadır (`.github/workflows/mac.yml`, `macos-26` ve `macos-26-intel`).
- `scripts/paketle.sh` evrensel (Apple Silicon + Intel) uygulamayı derler ve dmg
  üretir; sürüm `VERSION` dosyasından gelir. Simge PNG'leri depoda hazırdır
  (`paket-simge/`); simge SVG'leri değişince `scripts/simge-uret.sh` çalıştırılır.
- `scripts/ekran-goruntuleri.sh` bütün ekran görüntülerini uygulamanın ekran
  moduyla üretir.
- İsteğe bağlı itme öncesi sır taraması: `scripts/kancalari-kur.sh` (`core.hooksPath` →
  `.githooks/`, pre-push `scripts/sir-tara.sh` çalıştırır; testi `scripts/sir-tara-test.sh`).
- Sayfa çözümlemenin canlı ölçümü (ağa çıkmaz, isteğe bağlı):
  `INKPOT_CANLI_YAZ=1 swift test --filter CanliOlcum` en büyük sayfanın tam istek
  gövdesini `canli/cozumleme-istek.json`'a yazar; uç noktadan alınan ham yanıt
  `canli/cozumleme-yanit.json`'a konunca `INKPOT_CANLI_OKU=1 swift test --filter CanliOlcum`
  onu gerçek ayrıştırıcıdan geçirip `stop_reason`, token ve kapsamı yazar. `canli/` depoya girmez.
- CI: `.github/workflows/linux.yml` (her itişte `swift test` ve Python testleri) ve
  `mac.yml` (main itişinde; ekran görüntüleri ve dmg yapıt olarak kalır).

## Sürüm

`VERSION` dosyası güncellenir, `docs/surum-notlari.md`'ye notlar yazılır ve `v*`
etiketi itilir (ör. `git tag v0.1.0 && git push origin v0.1.0`). Mac CI etiketi görünce
dmg'yi üretir ve notlarla birlikte GitHub sürümüne koyar.

**İlk açılış:** dmg notarize edilmemiştir (Apple'ın onayından geçmez, yalnız yerel
imzalıdır); bu yüzden macOS ilk açılışta Inkpot'u engeller. Uygulamayı Uygulamalar'a
sürükledikten sonra Finder'da sağ tık › Aç'ı seç. macOS yine açmazsa Sistem Ayarları ›
Gizlilik ve Güvenlik'e git ve Inkpot için Yine de Aç'a bas. Bu bir kez yapılır;
sonraki açılışlar olağandır.

## Lisans ve atıflar

Inkpot'un kodu için lisans dosyası yoktur: tüm hakları saklıdır. Üçüncü taraf veriler
kendi lisans ve atıflarıyla gelir:

- **Sıklık listesi** (`veri/siklik/en-siklik.txt`): Hermit Dave'in FrequencyWords
  projesinden (OpenSubtitles 2018) türetilmiştir, CC BY-SA 4.0. Süzgeç SCOWL, lemma
  eşleştirmesi Alan Beale'in 12dicts listeleri (AGID bildirimiyle). Ayrıntı ve
  bildirimler: [`veri/siklik/LISANS.md`](veri/siklik/LISANS.md).
- **Yazı tipleri** (`Sources/Inkpot/Resources/Fonts/`): Alegreya Sans, Archivo, Bricolage
  Grotesque, EB Garamond, Figtree, Fraunces, Literata, Newsreader, Onest ve Source Serif 4;
  hepsi SIL Open Font License 1.1, lisansları yanlarındaki `*-OFL.txt` dosyalarında.
