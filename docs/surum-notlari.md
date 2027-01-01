# Inkpot sürüm notları

## 0.5.1

**Düzeltmeler:** görünüşte küçük kusurlar.

- **Metnin sonu:** Pul, Akşam ve Afiş'te sayfanın altında yarım kesilmiş başlık, soru ya da kutu görünmez; Afiş'te kayan
  metin üstte de yumuşak biter.
- **Kelime kartı:** Pul ve Açık kitap'ta eş ve zıt simgesi kelimelerinin yanında durur.
- **Hazır kitaplık:** kapaktaki kelimeler kendi renginin dışına taşmaz, iki yan aynı sayıda satıra bölünür. Uzun başlıklar
  kartlarda ve son açtıklarında daha az kesilir; üstüne gelince tamamı görünür.
- **Yol:** "Kaldığın yer" satırında metnin Türkçe adı kesilmez, alta iner.
- **Sahne:** sayılarda 1'in iki yanı açık kalmaz.

## 0.5.0

**Yol:** Oku'nun yanında yeni bölüm. Hazır İngilizce metinler kolaydan zora dizilir; okuduğun her metnin lambası
yanar ve yol kaldığın yerden sürer. Kendi metnini getirmeden de okumaya başlanır.

- **Eş ve zıt kelimeler:** okurken birbirinin zıddı ya da eşi olan kelimeler iki renkle işaretlenir; kendi
  metinlerinde de. ⌘E ile ya da Ayarlar › Görünüm'den kapanır. Kelime kartı kelimenin eşlerini ve zıtlarını da söyler.
- **Metnin sonu:** kısa bir alıştırma, metnin çiftleri ve "Okudum". Okuduğun metnin çiftleri akşam yürüyüşüne girer.
- **Çiftler:** Yol'un ikinci sekmesi. Bütün çiftler; aranır, seviyesine göre süzülür.
- **Kitaplık'ta iki yeni sekme:** Hazır kitaplık ve Bağlantılar. Bağlantıdaki sayfanın metni kitaplığına getirilir.
- **Kısayollar:** ⌘1…⌘5 bölümler, ⌘E eş ve zıt izleri.
- **Ayarlar › Hakkında:** metinlerin, kelime listelerinin ve yazı tiplerinin kaynakları ve lisansları.

Buradan indirilen dmg yalnız örnek metinleri taşır.

**Eski sürüme dönmek:** 0.5.0'ın verisi 0.2.0 ile açılırsa eski sürüm, açtığın hazır metinlerin dosyalarını
`.bozuk-` adıyla kenara alır; silmez. Kendi metinlerin, kelimelerin ve öğrenmen etkilenmez. Yine de dönmeden önce
Dosya › Yedeği Dışa Aktar ile yedek al.

## 0.2.0

**Temalar:** Ayarlar › Görünüm'de beş görünüm var; seçince hemen değişir, açık metin ve
sayfa yerinde kalır. Tema yalnız renk değildir: sayfa, kelime kartı ve Kitaplık da başkadır.
Eski krem görünümün yerini Akşam aldı.

- **Akşam:** deniz fenerli gece kasabası; Kitaplık'ta her metin, anladığın kadar
  penceresi yanan bir ev.
- **Pul:** sayfanın yanında, resmi çizilen kelimelerin biriktiği pul duvarı.
- **Açık kitap:** iki sayfalık kitap; resimler kenar boşluğunda, kart sağ sayfada.
- **Afiş:** kelime, renginde dev bir afiş olur; yanında düz metin.
- **Sahne:** her seferinde bir cümle, üstünde kelimenin resmi. "Bütün sayfa" sayfanın
  tamamını açar.
- Geniş pencerede kart metnin yanında durur, okumaya ara vermeden bakılır; dar pencerede
  eskisi gibi sayfanın üstüne gelir.
- Kasaba ve akşam yürüyüşü her temada gecedir; kelimelerin renkleri aynı şeyi söyler.

**Düzeltme:** sayfa açılırken tanınan kelimelerin resimleri bazen hiç gelmiyordu.

**Düzeltme:** Sahne'de "Bütün sayfa" ortadan açılınca üstte kalan, hiç gösterilmeyen
kelimeler de okunmuş sayılıyordu. Afiş'in Kitaplık'ında başlığın son kelimesi tek başına
kalmaz.

**Düzeltme:** Sahne'de kart açıkken başka bölüme atlayınca kart kapanır, yeni bölüm ilk cümlesinden
başlar; okurken tema değişince atlanan cümleler okunmuş sayılmaz.

## 0.1.1

- **Kelime kartı açılıyor:** kart isteğinin şeması API'de reddedildiği için kart her
  kelimede "Bu sefer anlamı getiremedim" diyordu; düzeltildi.
- **Sayfa daha çabuk hazırlanıyor:** yapay zekânın kimi yanıtı geçerli olduğu hâlde atılıp
  yeniden isteniyordu; artık okunuyor.
- **Yeni modeller:** çizimler Claude Opus 5.6, kolaylaştırma ve günün hikâyesi Claude
  Sonnet 5.6 ile. Var olan çizimler ve kolay sayfalar olduğu gibi kalır.

## 0.1.0

İlk sürüm: İngilizce okurken kelime öğreten, resimli bir macOS 26 uygulaması.

**İlk açılış:** dmg notarize edilmemiştir (Apple'ın onayından geçmez, yalnız yerel
imzalıdır); bu yüzden macOS ilk açılışta Inkpot'u engeller. Uygulamayı Uygulamalar'a
sürükledikten sonra Finder'da sağ tık › Aç'ı seç. macOS yine açmazsa Sistem Ayarları ›
Gizlilik ve Güvenlik'e git ve Inkpot için Yine de Aç'a bas. Bu bir kez yapılır;
sonraki açılışlar olağandır.

- **Resimli okuma:** anlamına baktığın kelimeye Claude küçük bir resim çizer; resim
  kelime her geçtiğinde üstünde durur, öğrendikçe küçülür ve solar. Okurken
  kendiliğinden Türkçe gösterilmez.
- **Kelime kartı:** bu cümledeki Türkçe anlam, "aha" satırı, IPA okunuşu ve ses;
  çoğul, fiil biçimleri, phrasal kalıplar, örnek cümle ve yanlış dost.
- **Kasaba:** sayılabilir isimler a/an sırasında ev, sayılamazlar some vitrininde,
  iki türlüler köşe başında; fiiller limanda tekne, düzensizlerin yelkeni mor,
  phrasal verb'ler parçacık bayrağıyla aynı iskelede.
- **Akşam yürüyüşü:** günde kısa, sakin bir tekrar; resimden, kelimeden ya da sesten.
- **İlk tarama:** seviye sormadan yaklaşık kaç kelime bildiğini tahmin eder; her
  metin için "anlıyorsun" yüzdesi.
- **Ses ve ölçün:** İngiliz ya da Amerikan okunuş ve ses; Dinle sayfayı okur.
- **Kitaplık:** yapıştır, .txt/.md, EPUB ya da web bağlantısı; Kolaylaştır, cümle
  çevirisi, günün hikâyesi, yedek ve geri yükleme.
- **Örnek kitaplık:** `--ornek` ile ağsız deneme.
- **Ayarlar:** uç nokta ve anahtar Ayarlar'dan ya da ayar dosyasından; anahtar
  Anahtar Zinciri'nde.
