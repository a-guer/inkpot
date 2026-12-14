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

[ "$KALAN" -eq 0 ] && echo "sir-tara testleri geçti"
exit "$KALAN"
