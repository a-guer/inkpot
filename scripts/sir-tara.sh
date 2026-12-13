#!/usr/bin/env bash
# Depodaki dosyaları (içerik ve ad) ile commit kimliklerini özel desenlere karşı tarar.
# Desenler depoda tutulmaz: ${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}
# Kullanım: scripts/sir-tara.sh [dizin]   Çıkış: 0 temiz, 1 bulgu, 2 hata
# Bulgular dosya:satır olarak yazılır; eşleşen metin basılmaz.
set -u
DESENLER="${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}"
DIZIN="${1:-.}"
[ -f "$DESENLER" ] || { echo "desen dosyası yok: $DESENLER" >&2; exit 2; }
cd "$DIZIN" || exit 2
git rev-parse --git-dir >/dev/null 2>&1 || { echo "git deposu değil: $DIZIN" >&2; exit 2; }
BULGU=0

while IFS= read -r -d '' f; do
  if printf '%s' "$f" | grep -qE -f "$DESENLER"; then
    echo "ad: $f"; BULGU=1
  fi
  [ -f "$f" ] || continue
  if grep -aqE -f "$DESENLER" -- "$f"; then
    grep -anE -f "$DESENLER" -- "$f" | cut -d: -f1 | sed "s|^|$f:|"
    BULGU=1
  fi
done < <(git ls-files -z)

if git log --format='%an %ae%n%cn %ce' 2>/dev/null | grep -qE -f "$DESENLER"; then
  echo "commit kimliği: eşleşme var"; BULGU=1
fi

[ "$BULGU" -eq 0 ] && echo "temiz" || true
exit "$BULGU"
