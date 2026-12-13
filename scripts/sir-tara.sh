#!/usr/bin/env bash
# Depodaki dosyaları (içerik ve ad) ile commit kimliklerini özel desenlere karşı tarar.
# Desenler depoda tutulmaz: ${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}
# Kullanım: scripts/sir-tara.sh [dizin]   Çıkış: 0 temiz, 1 bulgu, 2 hata
# Bulgular dosya:satır olarak yazılır; eşleşen metin basılmaz. Hata durumunda kapalı çalışır.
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

[ "$BULGU" -eq 0 ] && echo "temiz"
exit "$BULGU"
