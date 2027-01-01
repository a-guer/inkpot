#!/usr/bin/env bash
# sir-tara.sh'nin sınaması: geçici bir git deposunda, uydurma bir desen dosyasıyla (gerçek desenler hiç
# okunmaz). Ağsız; Linux CI'da da koşar. Kullanım: scripts/sir-tara-test.sh   Çıkış: 0 geçti, 1 kaldı.
set -u
BETIK="$(cd "$(dirname "$0")" && pwd)/sir-tara.sh"
TMP="$(mktemp -d)" || exit 1
trap 'rm -rf "$TMP"' EXIT
KALAN=0
kal() { echo "KALDI: $1"; KALAN=1; }

GIZLI="gizli-belirtec-$RANDOM"
printf '# yorum\n%s\n' "$GIZLI" > "$TMP/desen"
export INKPOT_DESENLER="$TMP/desen"

yeni_depo() {
  rm -rf "$TMP/d"; mkdir "$TMP/d"
  git -C "$TMP/d" init -q
  git -C "$TMP/d" config user.name "Deneme"
  git -C "$TMP/d" config user.email "deneme@example.invalid"
  git -C "$TMP/d" config commit.gpgsign false
  echo "merhaba" > "$TMP/d/a.txt"
  git -C "$TMP/d" add a.txt && git -C "$TMP/d" commit -qm "ilk"
}
kos() { "$BETIK" "$TMP/d" > "$TMP/cikti" 2>&1; echo $?; }

# 1. Temiz depo.
yeni_depo
[ "$(kos)" = 0 ] && grep -qx temiz "$TMP/cikti" || kal "temiz depo temiz demeli"

# 2. Ağaçtaki dosya: dosya:satır yazılır, eşleşen metin yazılmaz.
yeni_depo
echo "x $GIZLI y" > "$TMP/d/b.txt"; git -C "$TMP/d" add b.txt; git -C "$TMP/d" commit -qm "b"
[ "$(kos)" = 1 ] || kal "ağaçtaki bulgu 1 dönmeli"
grep -q '^b.txt:1$' "$TMP/cikti" || kal "ağaçtaki bulgu dosya:satır yazmalı"

# 3. Geçmişte kalan sır (sonra silinmiş): commit kimliği yazılır.
yeni_depo
echo "$GIZLI" > "$TMP/d/c.txt"; git -C "$TMP/d" add c.txt; git -C "$TMP/d" commit -qm "c ekle"
SIRLI="$(git -C "$TMP/d" rev-parse HEAD)"
git -C "$TMP/d" rm -q c.txt; git -C "$TMP/d" commit -qm "c sil"
[ "$(kos)" = 1 ] || kal "geçmişteki bulgu 1 dönmeli"
grep -q "^commit geçmişi: $SIRLI$" "$TMP/cikti" || kal "geçmişteki bulgu commit kimliğini yazmalı"

# 4. Commit mesajındaki sır.
yeni_depo
echo "d" > "$TMP/d/d.txt"; git -C "$TMP/d" add d.txt; git -C "$TMP/d" commit -qm "mesaj $GIZLI"
MESAJLI="$(git -C "$TMP/d" rev-parse HEAD)"
[ "$(kos)" = 1 ] || kal "mesajdaki bulgu 1 dönmeli"
grep -q "^commit mesajı: $MESAJLI$" "$TMP/cikti" || kal "mesajdaki bulgu commit kimliğini yazmalı"

# 5. Ağaç, geçmiş ve mesajda aynı anda bulgu varken de eşleşen metin basılmaz.
yeni_depo
echo "$GIZLI" > "$TMP/d/e.txt"; git -C "$TMP/d" add e.txt; git -C "$TMP/d" commit -qm "e $GIZLI"
kos > /dev/null
grep -q "$GIZLI" "$TMP/cikti" && kal "eşleşen metin basılmamalı"

# 6. Kapalı çalışma: desen dosyası yoksa 2.
INKPOT_DESENLER="$TMP/yok" "$BETIK" "$TMP/d" > /dev/null 2>&1
[ $? -eq 2 ] || kal "desen dosyası yoksa 2 dönmeli"

# 7. Kapalı çalışma: geçmiş okunamıyorsa (HEAD yok) 2.
rm -rf "$TMP/bos"; mkdir "$TMP/bos"; git -C "$TMP/bos" init -q
"$BETIK" "$TMP/bos" > /dev/null 2>&1
[ $? -eq 2 ] || kal "commit'siz depoda 2 dönmeli"

# 8. Hazır metin verisi: gerçek veri adlı dosya ağaçta, alt klasörde ve büyük harfle de yakalanır.
ornek_ekle() {  # $1 own değeri
  mkdir -p "$TMP/d/veri/ikiz-ornek"
  printf '[{"id":"own-a1-1","own":%s,"p":["x"]}]' "$1" > "$TMP/d/veri/ikiz-ornek/a1.json"
  printf '[{"id":"own-a1-1","own":1,"k":[]}]' > "$TMP/d/veri/ikiz-ornek/yol.json"
}
isle() { git -C "$TMP/d" add -A; git -C "$TMP/d" commit -qm "$1"; }
for ad in kutuphane.json bantlar.json kelimeler.json baglantilar.json yol.json sozluk.txt a1.json c2.json k01.json K42.JSON; do
  yeni_depo
  mkdir -p "$TMP/d/alt/klasor"; echo '[]' > "$TMP/d/alt/klasor/$ad"; isle "veri"
  [ "$(kos)" = 1 ] || kal "ağaçtaki $ad 1 dönmeli"
  grep -q "^hazır veri: alt/klasor/$ad$" "$TMP/cikti" || kal "ağaçtaki $ad adıyla yazılmalı"
done
# Benzer ama başka adlar veri sayılmaz.
yeni_depo
for ad in sayi.json k1.json d1.json yollar.json; do echo '[]' > "$TMP/d/$ad"; done; isle "öbür adlar"
[ "$(kos)" = 0 ] || kal "başka adlı dosya veri sayılmamalı"

# 9. Eklenip silinen veri dosyası da itilmiş olur: geçmişte adı aranır.
yeni_depo
echo '[]' > "$TMP/d/kutuphane.json"; isle "ekle"
git -C "$TMP/d" rm -q kutuphane.json; isle "sil"
[ "$(kos)" = 1 ] || kal "geçmişteki veri dosyası 1 dönmeli"
grep -q '^hazır veri (geçmiş): kutuphane.json$' "$TMP/cikti" || kal "geçmişteki veri dosyası adıyla yazılmalı"

# 10. Örnek klasörü: yalnız own kayıt. Geçmişte own olmayan kayıt da bulgudur.
yeni_depo
ornek_ekle 1; isle "örnek"
[ "$(kos)" = 0 ] || kal "own örnek temiz olmalı"
ornek_ekle 0; isle "own değil"
[ "$(kos)" = 1 ] || kal "own olmayan örnek kaydı 1 dönmeli"
grep -q '^örnek veride own olmayan kayıt: veri/ikiz-ornek/a1.json$' "$TMP/cikti" || kal "own olmayan kayıt dosyasıyla yazılmalı"
ornek_ekle 1; isle "düzelt"
[ "$(kos)" = 1 ] || kal "geçmişteki own olmayan örnek kaydı 1 dönmeli"
# Çözülemeyen örnek dosyası temiz sayılmaz.
yeni_depo
ornek_ekle 1; echo '{bozuk' > "$TMP/d/veri/ikiz-ornek/b1.json"; isle "bozuk"
[ "$(kos)" = 1 ] || kal "çözülemeyen örnek dosyası 1 dönmeli"
# Alt klasör örnek sayılmaz.
yeni_depo
mkdir -p "$TMP/d/veri/ikiz-ornek/alt"; echo '[]' > "$TMP/d/veri/ikiz-ornek/alt/k01.json"; isle "alt"
[ "$(kos)" = 1 ] || kal "örnek klasörünün altındaki klasör 1 dönmeli"

# 11. Örnek klasörü 400 KB'yi aşamaz.
yeni_depo
ornek_ekle 1; head -c 410000 /dev/zero | tr '\0' '#' > "$TMP/d/veri/ikiz-ornek/sozluk.txt"; isle "büyük"
[ "$(kos)" = 1 ] || kal "büyük örnek klasörü 1 dönmeli"
grep -q '^örnek veri 400 KB' "$TMP/cikti" || kal "büyük örnek klasörü söylenmeli"

# 12. Örneğin öbür dosyaları da yalnız örnek metinlerden türer: sözlük, çiftler, bantlar, bağlantılar, sayılar.
turev_ekle() {  # $1 değişen dosya, $2 içeriği
  mkdir -p "$TMP/d/veri/ikiz-ornek"
  printf '[{"id":"own-a1-1","own":1,"p":["x"],"g":[{"a":["hot"],"b":["cold"]}]}]' > "$TMP/d/veri/ikiz-ornek/a1.json"
  printf '# açıklama\nA1|a|hot|cold|sıcak|soğuk\n' > "$TMP/d/veri/ikiz-ornek/sozluk.txt"
  printf '[{"k":"hot|cold","a":["hot"],"b":["cold"],"m":["own-a1-1"]}]' > "$TMP/d/veri/ikiz-ornek/kelimeler.json"
  printf '{"sinirlar":[1],"metinler":{"own-a1-1":[1,0,0,0]}}' > "$TMP/d/veri/ikiz-ornek/bantlar.json"
  printf '[{"t":"x","url":"https://example.com/x"}]' > "$TMP/d/veri/ikiz-ornek/baglantilar.json"
  printf '{"ornek":1}' > "$TMP/d/veri/ikiz-ornek/sayi.json"
  [ $# -eq 0 ] || printf '%s' "$2" > "$TMP/d/veri/ikiz-ornek/$1"
}
yeni_depo
turev_ekle; isle "türevler"
[ "$(kos)" = 0 ] || kal "örnekten türeyen dosyalar temiz olmalı"
while IFS=$'\t' read -r ad icerik; do
  yeni_depo
  turev_ekle "$ad" "$icerik"; isle "yabancı $ad"
  [ "$(kos)" = 1 ] || kal "yabancı $ad 1 dönmeli: $icerik"
  grep -q "^örnek veride yabancı içerik: veri/ikiz-ornek/$ad$" "$TMP/cikti" || kal "yabancı $ad adıyla yazılmalı"
  grep -q "zyxish" "$TMP/cikti" && kal "yabancı $ad içeriği basılmamalı"
  turev_ekle; isle "geri al"
  [ "$(kos)" = 1 ] || kal "geçmişteki yabancı $ad 1 dönmeli"
done <<'YABANCI'
sozluk.txt	A1|a|hot|zyxish|sıcak|soğuk
sozluk.txt	zyxish
kelimeler.json	[{"k":"hot|cold","a":["hot"],"b":["cold"],"m":["zyxish"]}]
kelimeler.json	[{"k":"hot|zyxish","a":["hot"],"b":["zyxish"],"m":[]}]
kelimeler.json	{"zyxish":1}
bantlar.json	{"sinirlar":[1],"metinler":{"zyxish":[1]}}
baglantilar.json	[{"t":"zyxish","url":"https://example.org/x"}]
sayi.json	{"kut":1936}
YABANCI
# Örnekten sonradan çıkarılan metnin geçmişteki türevleri yabancı sayılmaz.
yeni_depo
turev_ekle; isle "türevler"
git -C "$TMP/d" rm -qr veri; isle "sil"
[ "$(kos)" = 0 ] || kal "silinen örneğin geçmişi temiz olmalı"

[ "$KALAN" -eq 0 ] && echo "sir-tara testleri geçti"
exit "$KALAN"
