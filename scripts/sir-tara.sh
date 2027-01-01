#!/usr/bin/env bash
# Depodaki dosyaları (içerik ve ad), commit kimliklerini, HEAD'den ulaşılan bütün commit'lerin
# değişikliklerini (git log -p) ve commit mesajlarını özel desenlere karşı tarar.
# Desenler depoda tutulmaz: ${INKPOT_DESENLER:-$HOME/.config/inkpot/ozel-desenler.txt}
# Ayrıca hazır metin verisinin (Yol, kitaplık, çiftler) depoya ya da geçmişe girmediğini denetler.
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

# Hazır metin verisi (Yol, hazır kitaplık, çiftler) bu depoya girmez; yalnız `veri/ikiz-ornek` vardır ve oradaki
# her kayıt uygulama için yazılmıştır (`own`). Adlar geçmişte de aranır: eklenip silinen dosya da itilmiş olur.
VERI_ADI='(^|/)((kutuphane|bantlar|kelimeler|baglantilar|yol|[abc][12]|k[0-9][0-9])\.json|sozluk\.txt)$'
ORNEK_ADI='^veri/ikiz-ornek/((kutuphane|bantlar|kelimeler|baglantilar|yol|sayi|[abc][12]|k[0-9][0-9])\.json|sozluk\.txt)$'
veri_adlari() {  # $1 etiket; girdi: satır başına bir yol
  awk 'NF' | LC_ALL=C sort -u | grep -vE "$ORNEK_ADI" | grep -iE "$VERI_ADI|^veri/ikiz-ornek/" | sed "s|^|$1: |" > "$TMP/veri"
  if [ -s "$TMP/veri" ]; then cat "$TMP/veri"; BULGU=1; fi
}
tr '\0' '\n' < "$TMP/dosyalar" > "$TMP/adlar"
git -c core.quotePath=false log -m --no-renames --name-only --format= HEAD > "$TMP/gecmis-adlar" 2>/dev/null \
  || hata "git log --name-only başarısız"
veri_adlari "hazır veri" < "$TMP/adlar"
veri_adlari "hazır veri (geçmiş)" < "$TMP/gecmis-adlar"

# Örnek dosyalarının içeriği, geçmişteki bütün hâlleriyle: her kayıtta `own` 1'dir; sözlük, çiftler ve bantlar yalnız bu
# kayıtların sözlerini ve kimliklerini taşır, bağlantılar uydurmadır.
git log -m --no-renames --raw --no-abbrev --format= HEAD -- veri/ikiz-ornek > "$TMP/ornek-gecmis" 2>/dev/null \
  || hata "örnek veri geçmişi okunamadı"
if [ -s "$TMP/ornek-gecmis" ] || grep -q '^veri/ikiz-ornek/' "$TMP/adlar"; then
  command -v python3 >/dev/null || hata "örnek veri denetimi için python3 gerekli"
  python3 -I - "$TMP/adlar" "$TMP/ornek-gecmis" > "$TMP/ornek" <<'PY'
import json, os, re, subprocess, sys

UST_SINIR = 400_000
KAYITLI = re.compile(r"/(yol|kutuphane|[abc][12]|k[0-9][0-9])\.json$")
bulgular, boy, dosyalar = [], 0, []
kimlikler, sozler = set(), set()


def kayitlari_denetle(yol, veri, ek):
    """Temiz kayıtların kimlikleri ve grup sözleri toplanır."""
    try:
        kayitlar = json.loads(veri)
        temiz = isinstance(kayitlar, list) and all(k["own"] == 1 for k in kayitlar)
        if temiz:
            kimlikler.update(k["id"] for k in kayitlar)
            sozler.update(w for k in kayitlar for g in k.get("g", []) for w in g["a"] + g["b"])
    except (ValueError, KeyError, TypeError):
        temiz = False
    if not temiz:
        bulgular.append(f"örnek veride own olmayan kayıt: {yol}{ek}")


def turemis(ad, veri):
    """Dosyada örnek kayıtlardan gelmeyen bir şey yoksa doğru."""
    if ad == "sozluk.txt":
        satirlar = [s.split("|") for s in veri.decode().splitlines() if s.strip() and not s.startswith("#")]
        return all(len(s) == 6 and set(filter(None, f"{s[2]},{s[3]}".split(","))) <= sozler for s in satirlar)
    d = json.loads(veri)
    if ad == "kelimeler.json":
        return all(set(g["a"] + g["b"]) <= sozler and set(g["m"]) <= kimlikler for g in d)
    if ad == "bantlar.json":
        return set(d["metinler"]) <= kimlikler
    if ad == "baglantilar.json":
        return all(b["url"].startswith("https://example.com/") for b in d)
    return ad != "sayi.json" or d["ornek"] == 1


for yol in open(sys.argv[1], encoding="utf-8").read().splitlines():
    if yol.startswith("veri/ikiz-ornek/") and os.path.isfile(yol):
        veri = open(yol, "rb").read()
        boy += len(veri)
        dosyalar.append((yol, veri, ""))
gorulen = set()
for satir in open(sys.argv[2], encoding="utf-8").read().splitlines():
    alanlar, yol = satir.split("\t", 1)
    ozet = alanlar.split()[3]
    if ozet.strip("0") and (ozet, yol) not in gorulen:
        gorulen.add((ozet, yol))
        veri = subprocess.run(["git", "cat-file", "blob", ozet], check=True, capture_output=True).stdout
        dosyalar.append((yol, veri, " (geçmiş)"))
for dosya in dosyalar:
    if KAYITLI.search(dosya[0]):
        kayitlari_denetle(*dosya)
for yol, veri, ek in dosyalar:
    if KAYITLI.search(yol):
        continue
    try:
        temiz = turemis(yol.rsplit("/", 1)[1], veri)
    except (ValueError, KeyError, TypeError, AttributeError):
        temiz = False
    if not temiz:
        bulgular.append(f"örnek veride yabancı içerik: {yol}{ek}")
if boy > UST_SINIR:
    bulgular.append(f"örnek veri 400 KB'yi aşıyor: {boy} bayt")
print("\n".join(dict.fromkeys(bulgular)), end="\n" if bulgular else "")
PY
  [ $? -eq 0 ] || hata "örnek veri denetimi hatası"
  if [ -s "$TMP/ornek" ]; then cat "$TMP/ornek"; BULGU=1; fi
fi

[ "$BULGU" -eq 0 ] && echo "temiz"
exit "$BULGU"
