# Inkpot — Tasarım belgesi

Tarih: 2026-12-13 · Durum: kurucu kararlarıyla yürürlükte (kullanıcı ayrıntıyı bıraktı, aşama onayı istemiyor)

## 1. Niyet ve neden

Inkpot, İngilizce okurken kelime öğreten bir macOS 26 uygulamasıdır. Kardeşi Plaatje (Hollandaca) ile aynı
yöntemi kullanır: anlamına bakılan her kelimeye Claude akılda kalıcı bir resim çizer. Resim, kelime metinde her
geçtiğinde kelimenin üstünde durur ve kelime öğrenildikçe küçülür, solar, kaybolur. Okurken çeviri kendiliğinden
gösterilmez; kelime resmiyle hatırlanır.

Kullanıcının isteği (2026-12-13): "İngilizceye özgü yap, mantığı ve yapıyı ona göre kur; arayüz vs. için Plaatje'den
esinlenebilirsin; herkese açık depoda, sırsız derle." Bu yüzden Inkpot Plaatje'nin bir çevirisi değildir. İngilizce
öğrenmenin kendine özgü zorlukları ürünün omurgasına girer:

- **Sayılabilir / sayılamaz isim** (a/an … vs. some …): Türkçe konuşanın en sık hatası ("an advice",
  "informations"). Hollandacadaki de/het'in yerini alan, isim başına ezberlenmesi gereken dil bilgisidir.
- **Düzensiz fiiller** (go – went – gone).
- **Phrasal verb'ler** (give up, look after, pick … up): parçacık fiilden ayrılabilir ("pick the kids up"),
  anlam çoğu zaman parçalardan çıkmaz.
- **Yazılış ile okunuş arasındaki uçurum:** her kelimenin okunuşu (IPA, vurgu) ve sesi kartın birinci sınıf parçasıdır.
- **İki ölçün (İngiliz / Amerikan):** ses, okunuş ve yazım varyantları (colour/color) tek kelimede birleşir.

Hedef kitle: Türkçe konuşan, İngilizce okumak isteyen yetişkin okur (kurucu kararı; kullanıcı kimin için olduğunu
belirtmedi). Bu yüzden **arayüz dili Türkçe**, anlamlar Türkçedir. İngilizce içerik `en` dil etiketi taşır.

## 2. Hedefler, hedef dışı, asla

**Hedefler**
- Gerçek İngilizce metni (haber, makale, roman bölümü, iş e-postası) zorlanmadan okumak.
- Kelimeleri resimle, sayılabilirliği ve fiil türünü yer hafızasıyla (kasaba) öğrenmek.
- Okunuşu kulakla ve gözle öğrenmek: kartta IPA + vurgu + ses, okurken Dinle.
- İlerlemeyi görmek: "Aslında ~N kelime biliyorsun", "Bu metnin %93'ünü anlıyorsun".
- Günde kısa, sakin bir tekrar (akşam yürüyüşü).

**Hedef dışı:** gramer dersleri, yazma/konuşma pratiği, telaffuz puanlama (mikrofon), eşitleme ve hesap,
iPhone/iPad, PDF içe alma (Plaatje'de kullanıcı istemedi; aynı karar).

**Asla:** suçluluk mekaniği (seri, birikmiş sayaç, kırmızı hata), bilgiye boğan kart, okurken kendiliğinden Türkçe,
kullanıcıdan seviye seçmesini ya da kelime işaretlemesini istemek, Plaatje taslaklarından kötü görünen bir ekran,
depoda herhangi bir sır (sunucu adresi, anahtar, kişisel bilgi).

## 3. Kısıtlar

- **Platform:** macOS 26, SwiftUI, gerçek Liquid Glass. Mantık paketi yalnız Foundation (Linux'ta `swift test`).
- **Depo:** herkese açık GitHub `a-guer/inkpot`. Açık depoda Actions ücretsizdir; Mac CI (`macos-26`, `macos-26-intel`
  iki bacak, ilki yapıtı bırakır) main itişinde ve `v*` etiketinde çalışır; etiket dmg'yi GitHub sürümüne koyar.
  Bu geliştirme makinesi Linux'tur; Mac derlemesi yalnız CI'dadır. Ev sunucusunda derleme yok.
- **Sırsızlık:** depoda hiçbir adres/anahtar/kişisel ayrıntı yok. Claude erişimi, Anthropic Messages biçimini
  konuşan bir uç nokta üzerinden; adres ve anahtar Ayarlar'dan girilir ya da bir ayar dosyasından içe aktarılır,
  anahtar Anahtar Zinciri'nde durur. Commit kimliği GitHub noreply. Plaatje'nin `ozel-desenler` taraması (yerelde,
  depoya girmeyen desen listesiyle) her itişten önce çalışır.
- **Yapay zekâ modelleri:** çizim Opus (`claude-opus-5-5`), çözümleme/kart/çeviri Haiku (`claude-haiku-5-5`),
  kolaylaştırma ve hikâye metni Sonnet (`claude-sonnet-5-5`) — Plaatje'deki ölçümlü dağılım.
- **Bağımsızlık:** Inkpot Plaatje'den ayrı bir uygulamadır: ayrı paket kimliği (`app.inkpot.mac`), ayrı veri klasörü
  (`~/Library/Application Support/Inkpot/`), ayrı Anahtar Zinciri servisi. İkisi aynı Mac'te yan yana çalışır.

## 4. Yaklaşımlar

1. **Plaatje'nin temiz açık kopyasından çatallanıp dil katmanını ve kasabayı İngilizceye göre yeniden kurmak — seçilen.**
   Plaatje'nin herkese açık, özel bilgiden arındırılmış yansısı (`a-guer/plaatje-app` içeriği) başlangıç olur. Arayüz
   cilası (866 Mac testi, ekran görüntüsü düzeni, AAA şartları) korunur; İngilizceye özgü her şey (çözümleme şeması,
   kart içeriği, istemler, sıklık listesi ve lemma katlama, ses, örnek metinler, kasaba anlamları, ilk tarama)
   baştan yazılır. Bedel: büyük ama mekanik bir yeniden adlandırma ve her dil noktasının elden geçmesi.
2. **Plaatje'yi çok dilli yapmak (dil parametresi):** tek kod tabanı, ama kullanıcının "İngilizceye özgü kur"
   isteğine ters; de/het'e kurulu köy ve şemalar iki dili zorla ortak kalıba sokar; Plaatje gizli depoda. Elendi.
3. **Sıfırdan yazmak:** temiz ama Plaatje'nin aylarca cilalanmış arayüzünü yeniden üretmek demek; kalite ve süre
   riski. Elendi.

## 5. Kararlar

### 5.1 Ad ve kimlik
- Ad **Inkpot** (mürekkep hokkası: resimler mürekkepten çıkar). Kod modülleri `Inkpot` (uygulama) ve `InkpotCore`.
- Yeni uygulama simgesi: hokka + içinden çıkan küçük bir resim balonu; Plaatje simgesinin düzeni ve katmanları örnek alınır.

### 5.2 Çözümleme (sayfa başına bir Haiku çağrısı)
Sıkı biçim korunur (`numara:lemma|kod|ekler`), İngilizce kodlar:
- İsimler: `c` sayılabilir, `u` sayılamaz, `cu` iki türlü kullanılan isim bu bağlamda (sayılabilir anlamda `c`,
  sayılamaz anlamda `u` yazılır; `cu` yalnız gerçekten karar verilemezse). Lemma tekil (children → child).
- `f` düzenli fiil, `fd` düzensiz fiil (lemma mastar: went → go). `s` sıfat, `z` zarf, `w` işlev sözcüğü
  (the, a, of, to, I, which …, yardımcı fiiller be/have/do/will/can … yardımcı kullanımda), `o` özel ad, `n` sayı, `x` diğer.
- **Phrasal verb:** lemma iki kelimelik biçimdir (`pick up`). Fiil sözcüğü `|>N` ile parçacığa bağlanır;
  parçacığın dizesinde lemma yine `pick up`'tır. Bitişik kullanımda da ("pick up the kids") ikisi aynı lemmayı
  taşır. Parçacığın fiilsiz edat/zarf kullanımı phrasal sayılmaz. Örnek: "She picked the kids up." →
  `0:she|w 1:pick up|f|>4 2:the|w 3:kid|c 4:pick up|f`.
- `|#anlamNo` Plaatje'deki gibi (bank 1 kıyı / 2 banka).
- Yazım varyantları tek lemmaya iner: **Amerikan yazımı kanonik** (colour → color). Kart, metindeki yazımı da gösterir.
- **Dil bilgisi anlama bağlıdır, kullanıma değil (kurucu kararı).** Sayılabilirlik anlam kaydının özelliğidir:
  *paper* malzeme (`u`, #1) ve gazete (`c`, #2) iki ayrı anlam, iki ayrı resim, iki ayrı evdir; çözümleyici anlamları
  sayılabilirliğe göre ayırması için yönlendirilir. Kalıcı değer kartın `sayilabilirlik` alanıdır (anlam başına
  bir Haiku çağrısı); sayfa çözümlemesindeki `c/u/cu` yalnız türü belirtir ve kart gelene dek geçici yer verir.
  `cu` yalnız aynı anlamın gerçekten iki türlü kullanıldığı isimlerdir (coffee, chicken, time); köşe binası onlarındır.
  Yardımcı fiil kullanımı (*have* yardımcı) o geçişte `w` olur ve resim almaz; asıl fiil kullanımı aynı
  `have#1` kaydını taşır. Resim gösterimi Plaatje'deki gibi geçişin kendi türüne bakar; kaydın türü ilk içerik
  (çizilir) kullanımdan gelir.
- Kısaltmalar (don't, I'm, she'd) belirteçleyicide tek sözcük kalır; çözümleyici onları `w` sayar
  (lemma açık biçim: don't → do not). `'s` iyelik eki sözcüğe yapışık kalır, lemma kök isimdir.

### 5.3 Kelime modeli ve kart
`KartIcerigi` İngilizceye göre:
- `anlam` (≤40 karakter Türkçe, bu cümledeki anlam), `aha` (≤40, literal anlam / köken / parçalar).
- `okunus`: IPA (seçili ölçüne göre; GB ya da US), vurgulu hece işaretli. `okunus2`: öbür ölçünün IPA'sı farklıysa.
- `sayilabilirlik` (yalnız isim): `c`/`u`/`cu`; `cogul` (yalnız sayılabilir isim, düzensizse vurgulu: child → children).
- `fiilBicimleri` (yalnız fiil): `[past, past participle]` (go → went, gone); düzensizse kart vurgular.
- `phrasal` (yalnız phrasal verb): `ayrilabilir: Bool` ve en çok 2 örnek kalıp ("pick it up", "pick up the kids").
- `parcalar` (biçimbirim tuğlaları: un-, -able, -ness, kökler; Latin/Yunan kökleri de olur: *port* "taşı"),
  `aile` (≤4 kelime), `ornek` (`en` + `tr`), `yanlisDost` (isteğe bağlı, ≤40: Türkçe konuşanın tuzağı;
  ör. *actually* "aslında", "aktüel" değil). Boşsa gösterilmez.
- Kartın Türkçe anlamı, aha satırı ve kasaba satırı Plaatje düzenindedir; "Daha fazla" bölümünde çoğul, fiil
  biçimleri, phrasal kalıplar, örnek ve yanlış dost.

### 5.4 Renk dili (de/het'in yerine)
- **Sayılabilir** mavi (#2F6FC6), **sayılamaz** kehribar (#B5541F), **iki türlü** iki renkli halka.
- **Düzensiz fiil** kartta ve kasabada mor vurgu (#7B5EA7); düzenli fiil vurgu almaz.
- Her renk yanında metin/simge de taşır (renk körlüğü): "a/an", "some", "≠" (düzensiz).

### 5.5 Kasaba (Köy'ün yerini alır)
Akşam ışığında, perspektifte uzaklaşan bir **İngiliz sahil kasabası caddesi**; caddenin ortasında liman. Yerleşim
motoru Plaatje'nin köy düzeninden türetilir (iki yaka + su + pazar), anlamlar İngilizcedir:
- **Sol sıra: sayılabilir isimler** — her kelime kendi resmini taşıyan bitişik nizam tuğla bir ev; kapının
  üstünde "a/an" levhası rengi. **Sağ sıra: sayılamaz isimler** — dükkân vitrinleri (sayılamayan şeyler
  "tartılarak satılır": su, bilgi, mobilya). İki türlü isimler köşe başında, iki cepheli bir binada; köşeler
  kavşaklarda, sıralara dönüşümlü (6, 12, 18… derinliklerde sol, sağ, sol…).
- **Liman: fiiller tekne.** Liman caddenin ortasında: iki rıhtım arasında uzanan bir liman ağzı; tekneler
  bakanın önünden başlar. Düzensiz fiillerin yelkeni mor. **Phrasal verb'ler** teknenin direğinde parçacık
  bayrağı taşır (up, out, off …); aynı parçacıklı fiiller limanda aynı iskelede toplanır, böylece parçacığın
  ortak anlamı (up = tamamlama/yukarı) gözle görülür.
- **Pazar (iskelede tezgâhlar, caddenin sonunda):** sıfatlar, zarflar, diğer içerik kelimeleri.
- **Ufuktaki şehir:** ilk taramada bilinen kelimeler, yanan pencereler olarak.
- Lambalar, sönme, "hiçbir ev yıkılmaz", alt cam kart ("Bu akşam N evin ışığı söndü" / Akşam yürüyüşü),
  fareyle ad gösterme Plaatje'deki gibidir. Kasaba hep akşamdır.
- Kart satırı örnekleri: "Kasabanda *a/an* sırasına taşındı", "Kasabanda *some* vitrinine yerleşti",
  "Limanda *up* iskelesine tekne oldu", "Limanda mor yelkenli tekne oldu (düzensiz)".

### 5.6 Akşam yürüyüşü
Plaatje akışı (lamba, "Göster", "Hatırladım, lambayı yak" / "Az sonra tekrar", çıkış her an serbest). İngilizceye
özgü ek: isimde "a/an mı some mı?" yanıtı göster adımında renkle; düzensiz fiilde göster adımı üç biçimi
(go – went – gone) sesli okur. Yön: bazen resimden kelimeye, bazen kelimeden resme, bazen **sesten kelimeye**
(yalnız ses çalınır, resim ve yazı gizli; Dinle sesi yüklüyse).

### 5.7 Sıklık listesi ve ilk tarama
- Kaynak: Hermit Dave FrequencyWords `content/2018/en/en_50k.txt` (OpenSubtitles 2018, CC BY-SA 4.0), sabit işleme
  ve sha256'ya bağlı. Süzgeç: açık lisanslı bir İngilizce kelime listesi (SCOWL/`en_US` + `en_GB` birleşimi,
  ya da eşdeğer izinli liste). Çekimli biçimler lemmaya katlanır: düzensiz tablo (went→go, children→child,
  better→good) + düzenli kurallar (-s/-es/-ies, -ed, -ing, -er/-est, çift ünsüz). İngiliz yazımı Amerikan'a
  katlanır. İlk 20.000 lemma, `veri/siklik/en-siklik.txt`, LISANS.md ile.
- **Phrasal verb'lerin sıklığı (kurucu kararı):** listede yoktur; sırası fiilinin sırası sayılır (get up ≈ get).
  Kaydı olmayan bir phrasal verb, fiili tahmini bilinen aralıktaysa anlayış yüzdesinde bilinen sayılır; tıklanınca
  "yeni" olur ve çizilir (Plaatje'deki "bilindiği varsayılan kelimeye tıklanırsa yeni olur" kuralı). İlk taramaya
  phrasal verb konmaz.
- İlk tarama Plaatje'deki gibi (~40 kelime, bantlardan kademeli; "Aslında yaklaşık N kelime biliyorsun").
  Türk okur için bant örnekleri İngilizce; Türkçede de kullanılan ödünçler (radio, hotel, taxi) taramaya
  konmaz (bilgi vermezler).

### 5.8 Ses ve ölçün
- Ayarlar'da **ölçün seçimi: İngiliz (en-GB) / Amerikan (en-US)**; varsayılan İngiliz. Ses listesi seçilen ölçünün
  seslerini önce, kaliteye göre sıralar; kartın IPA'sı bu ölçünü kullanır. Ses yoksa Plaatje'nin ses rehberi
  (Sistem Ayarları'ndan English (UK)/(US) ses indir).
- Kartta ses düğmesi kelimeyi, uzun basış örnek cümleyi okur. Dinle sayfayı okur, okunan kelime yanar.

### 5.9 İstemler
Bütün sistem istemleri "İngilizce öğrenen Türkçe konuşan yetişkin" için yeniden yazılır:
- Çizim: teknikler `parcalar` (unbelievable = un + believe + able; Latin kökler), `nesne`, `hareket` (phrasal
  verb'de parçacığın yönü okla: up yukarı, out dışarı, off kopma), `mecaz`. Ses köprüsü: Türkçe bir kelimeye
  gerçekten benziyorsa (ör. *carpet* ~ "karpit" değilse zorlama). Tarz/palet Plaatje'nin STYLE'ı.
- Kart, çözümleme (5.2), cümle çevirisi (İngilizce → Türkçe), kolaylaştırma (Sonnet, ≥%95 bilinen kelime,
  yalnız İngilizce), web temizleme.
- Hikâye: Ayşe, İngiltere'de bir sahil kasabasına yeni taşınmış, meraklı ve biraz sakar; kısa koyu saç, sarı
  yağmurluk (Plaatje'deki karakterle aynı kişi değil, yeni bir hikâye dünyası). Altyazı A2–B1 İngilizce, ≤18 sözcük;
  JSON alanı `en`. "Türkçesini göster" düğmesi.

### 5.10 Örnek kitaplık
`--ornek` modu İngilizce örnek metinlerle açılır (bu proje için yazılmış özgün kısa metinler: ör. "A Rainy Monday",
bir iş e-postası, bir haber yazısı); çözümlemeleri, kartları ve çizimleri depoda sabit veridir (Claude ile bir kez
üretilir; deponun geri kalanıyla aynı koşullarda). Ekran görüntüsü modu bu veriyle çalışır.

### 5.11 Korunanlar (Plaatje'den aynen, yalnız adı/dili uyarlanarak)
Kitaplık (yapıştır, .txt/.md, EPUB, web bağlantısı), resimli metin (ruby) ve boyut kademeleri, örtük öğrenme
sinyalleri, FSRS benzeri zamanlama, çizim kuyruğu ve sınırları, Kolaylaştır, cümle çevirisi, Dinle, yedek/geri
yükleme, SVG temizleme, bağlantısız çalışma, ayar dosyası içe aktarma, ekran görüntüsü modu, AAA arayüz şartları
(yay animasyonları, hover/basılı, klavye, VoiceOver, Hareketi azalt, açık/koyu kâğıt).

### 5.12 Lisans (kurucu kararı, kullanıcının öbür açık depolarındaki gibi)
Kullanıcının açık depoları (plaatje-app, super-arama) lisans dosyası taşımıyor; Inkpot da kod için lisans dosyası
taşımaz (tüm hakları saklı). Üçüncü taraf veriler kendi lisans ve atıflarıyla gelir: `veri/siklik/LISANS.md`
(FrequencyWords CC BY-SA 4.0; SCOWL/ESDB ve 12dicts atfı), fontların OFL dosyaları. Kullanıcı isterse sonradan
MIT eklenir.

## 6. Kurucuya bırakılanlar
- Yeniden adlandırmanın düzeni (önce mekanik ad değişimi + yeşil test, sonra dil işleri).
- Kasaba sahnesinin çizim ayrıntıları (tuğla evler, vitrin, iskele, bayraklar) — Plaatje'nin GeceSahnesi/EvGorunumu
  üzerinden; ekran görüntüsünde Plaatje köyünden kötü görünmemeli.
- Kelime listesi süzgecinin tam kaynağı ve lisans atfı (izinli olmalı).
- Örnek metinlerin içeriği.
- Eski Plaatje verisinden içe aktarma yok.

## 7. Geliştirme düzeni
- Mantık TDD ile Linux'ta (`swift test`); her görev yeşil testle biter.
- Mac CI açık depoda ücretsizdir ama yine de yalnız iş taşlarında itilir; ekran görüntüleri CI yapıtından alınıp
  Plaatje karşılıklarıyla karşılaştırılır.
- Teslim: `v0.1.0` etiketi → GitHub sürümünde evrensel dmg; kopyası `~/ortak/`.

## 8. Kabul
- Linux `swift test` ve Mac CI yeşil; dmg sürümde.
- Ekran görüntülerinde: İngilizce örnek metin resimli; kartta IPA, a/an–some rengi, düzensiz fiil biçimleri,
  phrasal kalıplar; kasabada iki sıra, liman ve parçacık bayrakları; ses rehberi English sesini anlatır.
- Depoda sır yok: özel desen taraması temiz.
- Hiçbir ekran Plaatje'deki karşılığından kötü görünmez.
