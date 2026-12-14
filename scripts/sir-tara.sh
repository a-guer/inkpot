#!/usr/bin/env bash
# Depodaki dosyaları (içerik ve ad), commit kimliklerini, HEAD'den ulaşılan bütün commit'lerin
# değişikliklerini (git log -p) ve commit mesajlarını özel desenlere karşı tarar.
# Desenler depoda tutulmaz: ${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}
# Kullanım: scripts/sir-tara.sh [dizin]   Çıkış: 0 temiz, 1 bulgu, 2 hata
# Bulgular dosya:satır ya da commit kimliği olarak yazılır; eşleşen metin basılmaz. Hata durumunda kapalı çalışır.
set -u
DESENLER="${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}"
DIZIN="${1:-.}"
hata() { echo "$1" >&2; exit 2; }
[ -f "$DESENLER" ] || hata "desen dosyası yok: $DESENLER"
cd "$DIZIN" || exit 2
git rev-parse --git-dir >/dev/null 2>&1 || hata "git deposu değil: $DIZIN"

TMP="$(mktemp -d)" || exit 2
trap 'rm -rf "$TMP"' EXIT
# Boş ve # ile başlayan satırlar desen sayılmaz (boş desen her şeyle eşleşirdi).
grep -Ev '^[[:space:]]*(#|$)' "$DESENLER" > "$TMP/desen"
[ -s "$TMP/desen" ] || hata "desen dosyası boş: $DESENLER"
# Geçersiz düzenli ifade grep'te 2 döner.
printf 'x\n' | grep -E -f "$TMP/desen" >/dev/null 2>&1
[ $? -le 1 ] || hata "geçersiz desen"

git ls-files -z > "$TMP/dosyalar" || hata "git ls-files başarısız"
git log --format='%an %ae%n%cn %ce' > "$TMP/kimlikler" 2>/dev/null || hata "git log başarısız"

BULGU=0
while IFS= read -r -d '' f; do
  if printf '%s' "$f" | grep -qE -f "$TMP/desen"; then
    echo "ad: $f"; BULGU=1
  fi
  [ -f "$f" ] || continue
  grep -anE -f "$TMP/desen" -- "$f" > "$TMP/cikti" 2>/dev/null
  rc=$?
  if [ "$rc" -eq 0 ]; then
    cut -d: -f1 "$TMP/cikti" | sed "s|^|$f:|"; BULGU=1
  elif [ "$rc" -ne 1 ]; then
    hata "okunamadı/tarama hatası: $f"
  fi
done < "$TMP/dosyalar"

grep -qE -f "$TMP/desen" "$TMP/kimlikler"
rc=$?
if [ "$rc" -eq 0 ]; then echo "commit kimliği: eşleşme var"; BULGU=1
elif [ "$rc" -ne 1 ]; then hata "kimlik taraması hatası"; fi

# Geçmiş: her commit'in başına \x01<sha> satırı konur; eşleşen satırların numaraları, öncesindeki son
# başlığa (commit'e) eşlenir. Fark satırları +, -, boşluk ya da git'in kendi başlıklarıyla başlar, \x01'le
# başlamaz. Yalnız commit kimliği basılır.
gecmis_tara() {  # $1 etiket, $2 log dosyası
  grep -anE -f "$TMP/desen" -- "$2" > "$TMP/gecmis-cikti" 2>/dev/null
  local rc=$?
  if [ "$rc" -eq 1 ]; then return 0; fi
  [ "$rc" -eq 0 ] || hata "$1 taraması hatası"
  cut -d: -f1 "$TMP/gecmis-cikti" > "$TMP/satirlar" || hata "$1 taraması hatası"
  LC_ALL=C awk 'NR == FNR { istenen[$1] = 1; next }
                /^\001/ { c = substr($0, 2) }
                (FNR in istenen) && c != "" { print c }' "$TMP/satirlar" "$2" | LC_ALL=C sort -u > "$TMP/shalar" \
    || hata "$1 taraması hatası"
  [ -s "$TMP/shalar" ] || hata "$1 taraması: eşleşme commit'e bağlanamadı"
  sed "s|^|$1: |" "$TMP/shalar"; BULGU=1
}
git log -p --no-color --no-ext-diff --format='%x01%H' HEAD > "$TMP/gecmis" 2>/dev/null \
  || hata "git log -p başarısız"
gecmis_tara "commit geçmişi" "$TMP/gecmis"
git log --no-color --format='%x01%H%n%B' HEAD > "$TMP/mesajlar" 2>/dev/null || hata "git log mesajları başarısız"
gecmis_tara "commit mesajı" "$TMP/mesajlar"

[ "$BULGU" -eq 0 ] && echo "temiz"
exit "$BULGU"
