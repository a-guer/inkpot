#!/usr/bin/env python3
"""İngilizce sıklık listesini üretir (veri/siklik/en-siklik.txt).

Kullanım: python3 -I scripts/siklik-uret.py veri/siklik [--katlamalar] [--girdi=<klasör>]

1. Sabit adreslerden üç dosyayı yeni bir geçici klasöre indirir, sha256 doğrular.
   --girdi: daha önce indirilmiş üç dosya bu klasörden okunur (aynı sha256 denetimiyle; ağ yok).
2. Biçim süzgeci: SCOWLv2 (en_US + en_GB, boyut <= 60) içinde tam küçük biçimle bulunur, haric.txt'de değildir.
3. Çekimli biçimleri lemmaya katlar: SCOWL/VarCon İngiliz -> Amerikan yazımı, duzensiz.tsv, 12dicts 2+2+3lem
   (yalnız çekimler), düzenli kurallar.
4. Lemma sayıları biçimlerin sayılarının toplamıdır; ilk 20.000 lemmayı sıklık sırasıyla yazar, bant örneklerini
   yazdırır.
Yalnız standart kütüphane. --katlamalar: katlanan çiftlerin ilk 400'ünü de yazdırır.
"""
import hashlib
import os
import random
import re
import sys
import tempfile
import unicodedata
import urllib.request
import zipfile
from datetime import datetime, timezone

FW = "525f9b560de45753a5ea01069454e72e9aa541c6"
SCOWL = "7e99edab8e32f9f9ea2b15f249ca8d4d67237410"  # en-wl/wordlist rel-2026.02.25
GIRDILER = [
    ("en_50k.txt",
     f"https://raw.githubusercontent.com/hermitdave/FrequencyWords/{FW}/content/2018/en/en_50k.txt",
     "5351ff405b1126ef555791dd4d9798a48e3e9a501a9fc481a9da957752cfb458"),
    ("scowl-pre.txt",
     f"https://raw.githubusercontent.com/en-wl/wordlist/{SCOWL}/data/scowl-pre.txt",
     "c4f5cfaabce46bc6fe151c2aa29b121425aa045a14166ed6daaffe2cc872f0f3"),
    ("12dicts-6.0.2.zip",
     "https://downloads.sourceforge.net/project/wordlist/12Dicts/6.0/12dicts-6.0.2.zip",
     "64ac1d35acb66b550c7ebc56e080b62e0bad8f5984d72059dc2e05ac48780e52"),
]
LEM_YOLU = "Lemmatized/2+2+3lem.txt"
HEDEF = 20_000
# -ing biçimi çoğulu en az bu oranda geçiyorsa ad olarak da kullanılır (feeling 0,35; wedding 0,046; evening 0,025;
# going 0,0002): asıl lemmasına ve kendine sayılır.
ING_COGUL_ORANI = 0.015
SCOWL_BOYUT = 60
BANTLAR = [(1, 500), (501, 1000), (1001, 2000), (2001, 3000), (3001, 4000),
           (4001, 6000), (6001, 8000), (8001, 11000), (11001, 15000), (15001, 20000)]
BICIM = re.compile(r"[a-z][a-z'-]*")
HARF = re.compile(r"[a-z]")
UNLU = "aeiou"

# SCOWL satırında yazım bilgisi: A Amerikan, B/Z İngiliz, C Kanada, D Avustralya, _ diğer; ardından düzey.
YAZIM_SOZCUGU = re.compile(r"[ABZCD_][.=?v~V\-@x]?|\{\d+\}|\+")
TURETILMIS_YAZIM = re.compile(r"[ABZCD_]*[.=?v~V\-@x]?")
DUZEY = {"": 0, ".": 1, "=": 2, "?": 3, "v": 4, "~": 5, "V": 6, "-": 7, "@": 8, "x": 9}
BOLGE = {"US", "GB", "CA", "AU"}
ISARET = "*-@~!†"


def nfc(s):
    return unicodedata.normalize("NFC", s)


def dogrula(yol, ad, sha):
    with open(yol, "rb") as f:
        gercek = hashlib.sha256(f.read()).hexdigest()
    if gercek != sha:
        sys.exit(f"sha256 tutmuyor: {ad}\n  beklenen {sha}\n  gelen    {gercek}")
    print(f"tamam: {ad} {sha[:12]}")


def indir(klasor):
    for ad, url, sha in GIRDILER:
        yol = os.path.join(klasor, ad)
        istek = urllib.request.Request(url, headers={"User-Agent": "siklik-uret"})
        with urllib.request.urlopen(istek, timeout=300) as r, open(yol, "wb") as f:
            f.write(r.read())
        dogrula(yol, ad, sha)


def yerel(klasor):
    for ad, _, sha in GIRDILER:
        dogrula(os.path.join(klasor, ad), ad, sha)


def satirlar(yol):
    with open(yol, encoding="utf-8") as f:
        return [nfc(s.rstrip("\n")) for s in f]


def oku_haric(yol):
    return {s.strip().lower() for s in satirlar(yol) if s.strip() and not s.startswith("#")}


def _duzensiz_satirlari(yol):
    for s in satirlar(yol):
        if s.strip() and not s.startswith("#"):
            sutunlar = s.split("\t")
            yield sutunlar[0], sutunlar[1], sutunlar[2:] == ["+"]


def oku_duzensiz(yol):
    """biçim -> lemma."""
    return {bicim: lemma for bicim, lemma, _ in _duzensiz_satirlari(yol)}


def oku_duzensiz_ikili(yol):
    """Üçüncü sütunu '+' olan biçimler: lemmasına ve kendine sayılır (left: leave + left)."""
    return {bicim for bicim, _, ikili in _duzensiz_satirlari(yol) if ikili}


# --- SCOWLv2 (data/scowl-pre.txt) ---

class Scowl:
    """kume: boyut <= 60 en_US ya da en_GB kelimeleri (küçük harfli olanlar). buyuk: büyük harfle yazılan genel
    kelimeler (gün, ay, millet adı; kişi, yer, marka adı değil), küçük harf -> özgün yazım. gb_us: İngiliz yazımı ->
    Amerikan (aynı grup ve sözcük türünde, aynı konumdaki biçim). cekim: çekimli biçim -> lemmalar (her boyut, küçük
    harfle). sifat: boyut <= 60 sıfat ya da ünlem grubunun lemması olan kelimeler (interested, used, thanks)."""

    def __init__(self, kume, buyuk, gb_us, cekim, sifat):
        self.kume, self.buyuk, self.gb_us, self.cekim, self.sifat = kume, buyuk, gb_us, cekim, sifat


def _boyut(bilgi):
    """'35 [] [12dicts] 50 hacker 60 US [town]' -> bölgesiz, ABD ya da İngiltere bölümlerinin en küçük boyutu.
    Kategorili bölümler (hacker, roman-numerals) sayılmaz."""
    en_kucuk = None
    sozcukler = bilgi.split()
    i = 0
    while i < len(sozcukler):
        if not sozcukler[i].isdigit():
            i += 1
            continue
        boyut = int(sozcukler[i])
        i += 1
        bolge = kategori = None
        while i < len(sozcukler) and not sozcukler[i].isdigit():
            s = sozcukler[i]
            if s in BOLGE:
                bolge = s
            elif not s.startswith("["):
                kategori = s
            i += 1
        if kategori is None and bolge in (None, "US", "GB") and (en_kucuk is None or boyut < en_kucuk):
            en_kucuk = boyut
    return en_kucuk


def _yazimlar(sozcukler):
    """Yazım bilgisi sözcükleri -> {yazım: düzey}."""
    sonuc = {}
    for s in sozcukler:
        if s[0] in "ABZCD_":
            sonuc[s[0]] = DUZEY[s[1:]]
    return sonuc


def _gecerli(yazim, kod_kumesi, en_cok=1):
    """Yazım bilgisi yoksa her yazımda geçerli; varsa kod_kumesinden biri en_cok düzeyinde ya da altında olmalı
    (1 'include': varsayılan yazım denetimi listesi; 3 'disagreement': gotten gibi tartışmalı ama standart)."""
    if yazim is None:
        return True
    return any(yazim.get(k, 99) <= en_cok for k in kod_kumesi)


US, GB = ("A", "_"), ("B", "Z", "_")
SUZGEC_DUZEYI = 3
# Büyük harfli kelimelerden yalnız sınıfsız (Monday, Christmas) ve millet adı (American, English) olanlar genel
# kelimedir; place, person, name, surname, upper, trademark, abbr özel addır.
GENEL_SINIF = ("", "demonym")
SIFAT_TURU = ("aj", "a", "i")  # sıfat, sıfat/zarf, ünlem


def _kelime(s):
    """İşaretlerini atar: '-gray' -> 'gray', 'travels~' -> 'travels'. (kelime, işaret) döner."""
    isaret = ""
    if len(s) > 1 and s[0] in "-@!":
        s = s[1:]
    while s and s[-1] in ISARET:
        isaret += s[-1]
        s = s[:-1]
    return s, isaret


def _girdileri_bol(metin):
    """'a, (A: b | B: c), -' -> ['a', '(A: b | B: c)', '-'] (parantez içindeki virgüller bölünmez)."""
    parcalar, derinlik, bas = [], 0, 0
    for i, c in enumerate(metin):
        if c == "(":
            derinlik += 1
        elif c == ")":
            derinlik -= 1
        elif c == "," and derinlik == 0:
            parcalar.append(metin[bas:i].strip())
            bas = i + 1
    parcalar.append(metin[bas:].strip())
    return [p for p in parcalar if p]


def _secenekler(girdi, satir_yazim):
    """Bir girdinin biçimleri: [(kelime, işaret, yazım sözlüğü)]. Parantezli seçeneklerin kendi yazımı olabilir;
    yazımsız seçenek satırın yazımını alır, yalnız düzey yazılmışsa ('~: abaci') satırın yazımlarına uygulanır."""
    if not (girdi.startswith("(") and girdi.endswith(")")):
        w, isaret = _kelime(girdi)
        return [(w, isaret, satir_yazim)]
    sonuc = []
    for secenek in girdi[1:-1].split(" | "):
        yazim = satir_yazim
        if ": " in secenek:
            bilgi, secenek = secenek.split(": ", 1)
            sozcukler = bilgi.split()
            if all(TURETILMIS_YAZIM.fullmatch(s) for s in sozcukler):
                yazim = {}
                for s in sozcukler:
                    kodlar = s.rstrip(".=?v~V-@x") or None
                    duzey = DUZEY[s[len(kodlar or ""):]]
                    if kodlar:
                        for k in kodlar:
                            yazim[k] = duzey
                    else:
                        for k in (satir_yazim or {"A": 0, "B": 0, "Z": 0, "_": 0}):
                            yazim[k] = max(duzey, (satir_yazim or {}).get(k, 0))
        w, isaret = _kelime(secenek.strip())
        sonuc.append((w, isaret, yazim))
    return sonuc


def _satir_coz(s):
    """SCOWL satırı -> (boyut, yazım anahtarı, yazım sözlüğü ya da None, lemma ya da None ('-'), sözcük türü,
    sözcük türü sınıfı, girdiler)."""
    s = s.split(" #", 1)[0]
    if ": " not in s:
        return None
    bilgi, kalan = s.split(": ", 1)
    yazim_anahtari, yazim = "", None
    ilk, ayrac, sonra = kalan.partition(": ")
    if ayrac and ilk and all(YAZIM_SOZCUGU.fullmatch(x) for x in ilk.split()):
        yazim_anahtari = ilk
        yazim = _yazimlar(ilk.split())
        kalan = sonra
    lemma_bilgisi, _, girdiler = kalan.partition(": ")
    lemma = re.split(r" [<{(]", lemma_bilgisi, maxsplit=1)[0].strip()
    lemma = None if lemma == "-" else _kelime(lemma)[0]
    tur = re.search(r" <([^>]*)>", lemma_bilgisi)
    tur_adi, _, sinif = tur.group(1).partition("/") if tur else ("", "", "")
    return (_boyut(bilgi), yazim_anahtari, yazim, lemma, tur_adi, sinif.rstrip("?"),
            [_secenekler(g, yazim) for g in _girdileri_bol(girdiler)])


def scowl_oku(satir_listesi):
    kume, buyuk, gb_us, cekim, sifat = set(), {}, {}, {}, set()
    us_gecerli = set()
    eslesmeler = []

    def grup_isle(grup):
        cozulmus = [c for c in (_satir_coz(s) for s in grup) if c]
        son_lemma = {}
        ilk_lemma = None
        sira_sayaci = {}
        konumlu = {}  # (yazım anahtarı, k) -> (lemma, yazım, girdiler); k: o anahtarın gruptaki kaçıncı satırı
        for boyut, anahtar, yazim, lemma, tur_adi, sinif, girdiler in cozulmus:
            if (lemma and tur_adi in SIFAT_TURU and boyut is not None and boyut <= SCOWL_BOYUT
                    and lemma == lemma.lower()):
                sifat.add(lemma)
            if lemma is not None:
                son_lemma[anahtar] = lemma
                ilk_lemma = ilk_lemma or lemma
            lemma_cozulmus = son_lemma.get(anahtar, ilk_lemma)
            k = sira_sayaci.get(anahtar, 0)
            sira_sayaci[anahtar] = k + 1
            konumlu[(anahtar, k)] = (lemma, yazim, girdiler)
            kelimeler = []
            if lemma is not None:
                kelimeler.append((lemma, "", yazim))
            for g in girdiler:
                kelimeler += [x for x in g if x[0] != "-"]
            for w, isaret, y in kelimeler:
                if " " in w:
                    continue
                if _gecerli(y, US) and "@" not in isaret and "!" not in isaret:
                    us_gecerli.add(w)
                if (boyut is not None and boyut <= SCOWL_BOYUT
                        and (_gecerli(y, US, SUZGEC_DUZEYI) or _gecerli(y, GB, SUZGEC_DUZEYI))
                        and not set(isaret) & set("@!~")):
                    if w == w.lower():
                        kume.add(w)
                    elif sinif in GENEL_SINIF:
                        buyuk.setdefault(w.lower(), w)
                if lemma_cozulmus and w != lemma_cozulmus and " " not in lemma_cozulmus:
                    cekim.setdefault(w.lower(), set()).add(lemma_cozulmus.lower())
            # Parantez içi yazım seçenekleri: (A: traveling | B: travelling)
            for g in girdiler:
                us = [w for w, _, y in g if y and y.get("A", 99) == 0]
                for w, _, y in g:
                    if us and y and ("B" in y or "Z" in y) and w != us[0]:
                        eslesmeler.append((w, us[0]))
        # Satır düzeyinde yazım: A (düzey 0) satırı Amerikan; B/Z içeren öbür satırlar aynı konumda eşlenir.
        anahtarlar = list(dict.fromkeys(a for a, _ in konumlu))  # görünüş sırası: çıktı belirlenimci
        us_anahtar = next((a for a in anahtarlar if a and "A" in a.split()), None)
        if us_anahtar is None:
            return
        for a in anahtarlar:
            if a == us_anahtar or not a or not ({"B", "Z"} & set(_yazimlar(a.split()))):
                continue
            k = 0
            while (a, k) in konumlu and (us_anahtar, k) in konumlu:
                gl, _, gg = konumlu[(a, k)]
                ul, _, ug = konumlu[(us_anahtar, k)]
                if gl and ul:
                    eslesmeler.append((gl, ul))
                if len(gg) == len(ug):
                    for x, y in zip(gg, ug):
                        if x[0][0] != "-" and y[0][0] != "-":
                            eslesmeler.append((x[0][0], y[0][0]))
                k += 1

    grup = []
    for s in list(satir_listesi) + [""]:
        if s.startswith("#"):
            continue
        if not s.strip():
            if grup:
                grup_isle(grup)
            grup = []
        else:
            grup.append(s)
    for gb, us in eslesmeler:
        # İkisi de boyut <= 60 (tae -> te, notre -> noter gibi seyrek eşleşmeler alınmaz)
        if gb != us and gb in kume and us in kume and gb not in us_gecerli:
            gb_us.setdefault(gb, us)
    for w in kume:
        buyuk.pop(w, None)  # küçük harfli yazımı da olan kelime (god, april değil) küçük harfle kalır
    return Scowl(kume, buyuk, gb_us, cekim, sifat)


# --- 12dicts 2+2+3lem ---

def lem_oku(metin):
    """2+2+3lem: başlık satırı, ardından girintili, virgülle ayrılmış ilgili kelimeler (çekim, yazım türevi,
    -ful/-ish/-less/-ly/-ness türetmesi). 'x -> [y]' x'in başka başlıkla da ilgili olduğunu gösterir.
    (biçim -> başlıklar, başlıklar) döner; '!' (yeni kelime) işareti atılır."""
    formlar, basliklar = {}, set()
    baslik = None
    for s in metin.replace("\r", "").split("\n"):
        if not s.strip():
            continue
        if s[0] in " \t":
            if baslik is None:
                continue
            for parca in s.strip().split(", "):
                w = parca.split(" -> ")[0].strip().rstrip("!")
                if w and w != baslik:
                    formlar.setdefault(w, set()).add(baslik)
        else:
            baslik = s.split(" -> ")[0].strip().rstrip("!")
            basliklar.add(baslik)
    return formlar, basliklar


# --- düzenli kurallar ---

def kural_adaylari(w):
    """Düzenli çekim kurallarıyla olası lemmalar: -s/-es/-ies, -ed/-ied, -ing, -er/-est (çift ünsüz, -e)."""
    c = set()
    n = len(w)

    def ciftsiz(k):
        # stopp -> stop, bigg -> big (ll, ss, ff, zz hariç: kendi yazımlarıdır)
        if len(k) >= 3 and k[-1] == k[-2] and k[-1] not in UNLU + "lsfz":
            c.add(k[:-1])

    if n >= 4 and w.endswith("ies"):
        c.add(w[:-3] + "y")
    elif n >= 4 and w.endswith("es"):
        c.add(w[:-2])
        c.add(w[:-1])
    elif n >= 3 and w.endswith("s") and not w.endswith("ss"):
        c.add(w[:-1])
    if n >= 5 and w.endswith("ied"):
        c.add(w[:-3] + "y")
    elif n >= 4 and w.endswith("ed"):
        k = w[:-2]
        c.update({k, k + "e"})
        ciftsiz(k)
    if n >= 5 and w.endswith("ying"):
        c.add(w[:-4] + "ie")  # lying -> lie
    if n >= 5 and w.endswith("ing"):
        k = w[:-3]
        c.update({k, k + "e"})
        ciftsiz(k)
    for ek in ("est", "er"):
        if n >= len(ek) + 3 and w.endswith(ek):
            k = w[:-len(ek)]
            if k.endswith("i"):
                c.add(k[:-1] + "y")  # happier -> happy
            c.update({k, k + "e"})
            ciftsiz(k)
            break
    c.discard(w)
    return {x for x in c if len(x) >= 2}


class Katlayici:
    def __init__(self, kume, gb_us, duzensiz, lem_formlar, lem_basliklar, cekim, sayim, sifat=frozenset(),
                 ikili=frozenset()):
        self.kume = kume
        self.gb_us = gb_us
        self.duzensiz = duzensiz
        self.lem_formlar = lem_formlar
        self.lem_basliklar = lem_basliklar
        self.cekim = cekim
        self.sayim = sayim
        self.sifat = sifat
        self.ikili = ikili

    def us(self, w):
        return self.gb_us.get(w, w)

    def _en_iyi(self, adaylar):
        return max(sorted(adaylar), key=lambda x: (self.sayim.get(x, 0), len(x)))

    def ing_ad_mi(self, b):
        """-ing biçimi ad olarak da kullanılıyor mu: çoğulu da sık (feelings, meetings, weddings; goings değil)."""
        return self.sayim.get(b + "s", 0) >= ING_COGUL_ORANI * self.sayim.get(b, 0) > 0

    def katla(self, w):
        """Asıl lemma: İngiliz yazımı -> Amerikan, iyelik, duzensiz.tsv, 12dicts (yalnız çekimler), düzenli kurallar.
        Ad sayılmayan bir -ing başlığına katlanan çoğul bir adım daha katlanır (goings -> going -> go)."""
        l = self._katla(w)
        if l != self.us(w) and l.endswith("ing") and not self.ing_ad_mi(l):
            return self._katla(l)
        return l

    def _katla(self, w):
        w = self.us(w)
        if w.endswith("'s") and len(w) > 3:
            return self._katla(w[:-2])  # iyelik: colour's -> color
        if w in self.duzensiz:
            return self.us(self.duzensiz[w])
        baslik = w in self.lem_basliklar
        if baslik and w.endswith(("er", "est")):
            return w  # 12dicts başlığı olan karşılaştırma biçimi (number, stranger, liver) kendi kelimesidir
        # 12dicts çekim yanında -ful/-ish/-ly/-ness türetmelerini de yazar: yalnız SCOWL'un çekim saydığı ya da
        # düzenli kuralların ürettiği çiftler katlanır. Başlık olan biçimde (art, crew, media) SCOWL'un eski çekimleri
        # (be, crow, medium) sayılmaz, yalnız düzenli kurallar.
        basliklar = {h for h in self.lem_formlar.get(w, ())
                     if h in kural_adaylari(w) or (not baslik and h in self.cekim.get(w, ()))}
        if basliklar:
            return self.us(self._en_iyi(basliklar))
        if baslik:
            return w
        adaylar = {a for a in kural_adaylari(w) if a in self.kume}
        if adaylar:
            return self.us(self._en_iyi(adaylar))
        return w

    def lemmalar(self, w):
        """Biçimin sayıldığı lemmalar. Katlanan düzenli biçim kendi başına da kelimeyse (12dicts başlığı ya da SCOWL
        sıfat/ünlem lemması, -ed hariç: married, feeling, thanks) kendine de sayılır; çözümleme hangisini verirse
        versin sırası bulunur. Düzensiz biçimde bu yalnız duzensiz.tsv'deki '+' ile olur (left, thought); be/have/do
        biçimleri (are, doing, having) hiç ayrı sayılmaz."""
        l = self.katla(w)
        b = self.us(w)
        if b.endswith("'s") or b == l or l in ("be", "have", "do"):
            return [l]
        if b in self.duzensiz:
            return [l, b] if b in self.ikili else [l]
        if b.endswith("ing"):
            return [l, b] if self.ing_ad_mi(b) else [l]  # going, trying ayrı sayılmaz
        if b in self.lem_basliklar or (b in self.sifat and not b.endswith("ed")):
            return [l, b]  # SCOWL'un -ed sıfatlarının çoğu ortaçtır (opened, traveled): yalnız 12dicts başlığı
        return [l]


def uret(cikti, katlamalari_goster, girdi=None):
    betik_klasoru = os.path.dirname(os.path.abspath(__file__))
    yardim = os.path.join(betik_klasoru, "siklik")
    haric = oku_haric(os.path.join(yardim, "haric.txt"))
    duzensiz = oku_duzensiz(os.path.join(yardim, "duzensiz.tsv"))
    ikili = oku_duzensiz_ikili(os.path.join(yardim, "duzensiz.tsv"))

    with tempfile.TemporaryDirectory(prefix="siklik-") as gecici:
        if girdi:
            yerel(girdi)
            gecici = girdi
        else:
            indir(gecici)
        ham = []
        for s in satirlar(os.path.join(gecici, "en_50k.txt")):
            parca = s.split(" ")
            if len(parca) == 2 and parca[1].isdigit():
                ham.append((parca[0], int(parca[1])))
        scowl = scowl_oku(satirlar(os.path.join(gecici, "scowl-pre.txt")))
        with zipfile.ZipFile(os.path.join(gecici, "12dicts-6.0.2.zip")) as z:
            lem_formlar, lem_basliklar = lem_oku(nfc(z.read(LEM_YOLU).decode("utf-8")))

    sayim = {}
    ilk_sira = {}
    for w, n in ham:
        if w not in sayim:
            ilk_sira[w] = len(ilk_sira) + 1
        sayim[w] = sayim.get(w, 0) + n
    sozluk = scowl.kume | set(scowl.buyuk)
    kat = Katlayici(sozluk, scowl.gb_us, duzensiz, lem_formlar, lem_basliklar, scowl.cekim, sayim, scowl.sifat,
                    ikili)

    toplam = {}
    lemma_ilk = {}
    cift = []
    suzulmus = 0
    for w, r in ilk_sira.items():
        if not BICIM.fullmatch(w) or len(HARF.findall(w)) < 2:
            continue
        if w not in sozluk and kat.us(w) not in sozluk and w not in duzensiz:
            continue
        suzulmus += 1
        if kat.us(w) in haric or kat.katla(w) in haric:
            continue  # dışlanan kelime (his: hi'ye katlanmaz) ve dışlanan lemmanın çekimi (fucking -> fuck)
        for l in kat.lemmalar(w):
            if l in haric:
                continue
            if l != w:
                cift.append((r, w, l))
            toplam[l] = toplam.get(l, 0) + sayim[w]
            lemma_ilk.setdefault(l, r)
    liste = [k for k, _ in sorted(toplam.items(), key=lambda kv: (-kv[1], lemma_ilk[kv[0]], kv[0]))]
    # Büyük harfle yazılan genel kelimeler (Monday, English) özgün yazımıyla yazılır; Tarama onları seçmez.
    liste = [scowl.buyuk.get(k, k) if k not in scowl.kume else k for k in liste]
    print(f"süzülmüş: {suzulmus}  katlanan çift: {len(cift)}  katlama sonrası: {len(liste)}")
    if len(liste) < HEDEF:
        sys.exit(f"yetersiz: {len(liste)} < {HEDEF}")
    liste = liste[:HEDEF]

    if katlamalari_goster:
        for r, w, l in cift[:400]:
            print(f"  {r:6d} {w} -> {l}")

    girdi_sha = {ad: sha for ad, _, sha in GIRDILER}
    baslik = [
        "# İngilizce sıklık listesi: en sık 20.000 lemma, sıklık sırasıyla (satır numarası = sıra).",
        f"# kaynak: hermitdave/FrequencyWords content/2018/en/en_50k.txt, işlem {FW}, sha256 {girdi_sha['en_50k.txt']}",
        f"# süzgeç: SCOWLv2 en-wl/wordlist data/scowl-pre.txt, işlem {SCOWL}, sha256 {girdi_sha['scowl-pre.txt']} "
        f"(en_US + en_GB, boyut <= {SCOWL_BOYUT})",
        f"# lemma: 12dicts 6.0.2 {LEM_YOLU}, 12dicts-6.0.2.zip sha256 {girdi_sha['12dicts-6.0.2.zip']}",
        "# işlem: SCOWL ile süzüldü, İngiliz yazımı Amerikan'a ve çekimli biçimler lemmaya katlandı, sayılar "
        "toplandı (scripts/siklik-uret.py), ilk 20.000 alındı",
        f"# üretim tarihi: {datetime.now(timezone.utc).date().isoformat()}",
        "# lisans: CC BY-SA 4.0 (bkz. LISANS.md)",
    ]
    os.makedirs(cikti, exist_ok=True)
    with open(os.path.join(cikti, "en-siklik.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(baslik + liste) + "\n")

    rng = random.Random(2026)
    for a, b in BANTLAR:
        dilim = liste[a - 1:b]
        ornek = sorted(rng.sample(dilim, 50), key=dilim.index)
        print(f"\n[{a}-{b}] " + " ".join(ornek))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    girdiler = [a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--girdi=")]
    if len(args) != 1 or len(girdiler) > 1:
        sys.exit("kullanım: python3 -I scripts/siklik-uret.py <çıktı klasörü> [--katlamalar] [--girdi=<klasör>]")
    uret(args[0], "--katlamalar" in sys.argv, girdiler[0] if girdiler else None)
