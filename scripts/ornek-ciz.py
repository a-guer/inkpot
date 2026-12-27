#!/usr/bin/env python3
"""Örnek kitaplığın çizimlerini (docs/tasarim/ornek-svg) uygulamanın gerçek çizim istemiyle çizer.

Kullanım:
  python3 -I scripts/ornek-ciz.py --ayar AYAR.json [--yalniz ad1,ad2] [--eksik] [--cikti KLASOR] [--liste]

- Sistem istemleri çalışma anında Sources/InkpotCore/YZ/CizimTarzi.swift'ten (kelime, parca, kare) okunur;
  kullanıcı iletisi CizimIstemi'ndeki gibi kurulur (model de oradan). Böylece istem uygulamayla eş kalır.
- İşler Sources/InkpotCore/Ornek/OrnekVeri.swift'ten: kartlı kelimeler (`k("lemma", .tür, say, "anlam", …)`),
  `parca-` önekli parça simgeleri (`parcaSimgeleri`, anlamı `p("anahtar", "anlam")`) ve hikâyenin dört karesi
  (`sahne:` satırları; panel1…4).
- Bağlantı adresi ve anahtar YALNIZ --ayar ile verilen JSON dosyasından okunur (`adres`, `anahtar`). Betik
  ikisini de hiçbir yere yazmaz, basmaz; HTTP hatasında yalnız durum kodu basılır.
- Aynı anda en çok 2 istek. Yanıttaki SVG, SVGTemizleyici'nin kurallarıyla süzülür (izinli öğe ve öznitelikler,
  yalnız iç `#` bağlantıları); viewBox (kelime/parça 0 0 512 512, kare 0 0 512 384), palet, yazı ve öğe sınırı
  denetlenir. Kötü çizim (ya da hata) bir kez yeniden istenir; yine olmazsa dosya yazılmaz.
- Yalnız standart kütüphane.
"""
import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARZ = os.path.join(KOK, "Sources/InkpotCore/YZ/CizimTarzi.swift")
ISTEM = os.path.join(KOK, "Sources/InkpotCore/YZ/CizimIstemi.swift")
VERI = os.path.join(KOK, "Sources/InkpotCore/Ornek/OrnekVeri.swift")
CIKTI = os.path.join(KOK, "docs/tasarim/ornek-svg")

SVG_NS = "http://www.w3.org/2000/svg"
XLINK_NS = "http://www.w3.org/1999/xlink"
# SVGTemizleyici.swift ile aynı izin listeleri.
IZINLI_OGELER = {"svg", "g", "path", "circle", "ellipse", "rect", "line", "polyline", "polygon", "defs",
                 "clipPath", "use"}
IZINLI_OZNITELIKLER = {"viewBox", "xmlns", "d", "cx", "cy", "r", "rx", "ry", "x", "y", "x1", "y1", "x2", "y2",
                       "width", "height", "points", "fill", "stroke", "stroke-width", "stroke-linecap",
                       "stroke-linejoin", "stroke-dasharray", "opacity", "fill-opacity", "stroke-opacity",
                       "fill-rule", "transform", "id", "clip-path", "href"}
# Bunlardan biri varsa çizim kötü sayılır (atılınca resim değişir ya da istem çiğnenmiştir).
KOTU_OGELER = {"text", "tspan", "image", "script", "foreignObject", "style", "filter", "linearGradient",
               "radialGradient", "pattern", "mask", "a", "iframe", "animate", "set"}
SESSIZ_OGELER = {"title", "desc", "metadata"}
PALET = {"#F4EFE6", "#FFD166", "#EF8354", "#4F9D69", "#5DA9E9", "#C7B8EA", "#FFFFFF", "#23302A"}
EN_COK_OGE = 2000
EN_COK_USE = 64


class KotuCizim(Exception):
    pass


# MARK: Kaynaklardan okuma

def swift_dizesi(kaynak, ad):
    """`public static let <ad>: String = #\"\"\"…\"\"\"#` ham dizesini Swift'in girinti kuralıyla döndürür."""
    m = re.search(r'static let ' + ad + r': String = #"""\n(.*?)\n( *)"""#', kaynak, re.S)
    if not m:
        sys.exit(f"CizimTarzi.{ad} bulunamadı")
    girinti = len(m.group(2))
    return "\n".join(s[girinti:] if s.startswith(" " * girinti) else s.lstrip() for s in m.group(1).split("\n"))


def istemler():
    tarz = open(TARZ, encoding="utf-8").read()
    model = re.search(r'private static let model = "([^"]+)"', open(ISTEM, encoding="utf-8").read())
    return {"kelime": swift_dizesi(tarz, "kelime"), "parca": swift_dizesi(tarz, "parca"),
            "kare": swift_dizesi(tarz, "kare")}, (model.group(1) if model else "claude-opus-5-6")


def isler():
    """Ad → (tür, kullanıcı iletisi). Ad, docs/tasarim/ornek-svg'deki dosya adıdır (uzantısız)."""
    veri = open(VERI, encoding="utf-8").read()
    sonuc = {}
    for m in re.finditer(r'^\s*k\("([^"]+)", \.(\w+), (?:nil|\.\w+), "([^"]+)"', veri, re.M):
        lemma, anlam = m.group(1), m.group(3)
        ileti = f'Kelime: "{lemma}" (anlamı: {anlam})'
        if " " in lemma:  # CizimIstemi.kelimeIstegi: phrasal verb'de parçacık satırı
            ileti += f"\nParçacık: {lemma.split()[-1]}"
        sonuc[lemma.replace(" ", "-")] = ("kelime", ileti)
    anlamlar = {}
    for m in re.finditer(r'\bp\("([^"]+)", "([^"]+)"\)', veri):
        anlamlar.setdefault(m.group(1), m.group(2))
    blok = re.search(r'parcaSimgeleri: \[String: String\] = \[(.*?)\]', veri, re.S)
    for anahtar, ad in re.findall(r'"([^"]+)": "([^"]+)"', blok.group(1) if blok else ""):
        if ad.startswith("parca-"):
            sonuc[ad] = ("parca", f'Parça: "{anahtar}" (anlamı: {anlamlar[anahtar]})')
    hikaye = re.search(r'ornekHikaye = Hikaye\((.*?)pencere:', veri, re.S)
    sahneler = re.findall(r'sahne: "([^"]+)"', hikaye.group(1) if hikaye else "")
    liste = "\n".join(f"{i + 1}. {s}" for i, s in enumerate(sahneler))
    for no, sahne in enumerate(sahneler, 1):  # CizimIstemi.kareIstegi
        sonuc[f"panel{no}"] = ("kare", f"Kare: {sahne}\n\nHikâyenin dört karesi (yalnız süreklilik için; "
                                       f"yalnız yukarıdaki kareyi çiz):\n{liste}")
    return sonuc


# MARK: Temizleme

def yerel(ad):
    return ad.split("}", 1)[1] if ad.startswith("{") else ad


def temizle(ham, tur):
    """SVGTemizleyici kurallarıyla süzülmüş SVG; kurallara uymuyorsa KotuCizim."""
    try:
        kok = ET.fromstring(ham)
    except ET.ParseError as h:
        raise KotuCizim(f"XML bozuk ({h.__class__.__name__})")
    if yerel(kok.tag) != "svg":
        raise KotuCizim("kök svg değil")
    beklenen = (512, 384) if tur == "kare" else (512, 512)
    vb = [float(x) for x in re.split(r"[\s,]+", kok.get("viewBox", "").strip()) if x]
    if len(vb) != 4 or (vb[2], vb[3]) != beklenen:
        raise KotuCizim(f"viewBox {kok.get('viewBox')!r}, beklenen 0 0 {beklenen[0]} {beklenen[1]}")
    sayac = {"oge": 0, "use": 0}

    def gez(e):
        ad = yerel(e.tag)
        if ad in KOTU_OGELER:
            raise KotuCizim(f"yasak öğe <{ad}>")
        sayac["oge"] += 1
        sayac["use"] += ad == "use"
        temiz = {}
        for a, v in e.attrib.items():
            a = "href" if a == f"{{{XLINK_NS}}}href" else yerel(a)
            if a.lower().startswith("on") or a == "style":
                raise KotuCizim(f"yasak öznitelik {a}")
            if a not in IZINLI_OZNITELIKLER:
                continue
            if a == "href" and not re.fullmatch(r"#[A-Za-z0-9_.:-]+", v.strip()):
                raise KotuCizim("dış bağlantı")
            if "url(" in v and not re.fullmatch(r"\s*url\(#[A-Za-z0-9_.:-]+\)\s*", v):
                raise KotuCizim("dış url()")
            if a in ("fill", "stroke") and v.strip().upper() not in PALET | {"NONE"}:
                raise KotuCizim(f"paletsiz renk {v}")
            temiz[a] = v
        if e is kok:
            temiz.pop("width", None)
            temiz.pop("height", None)
        e.attrib.clear()
        e.attrib.update(temiz)
        e.text = None
        e.tail = None
        for c in list(e):
            cad = yerel(c.tag)
            if cad in SESSIZ_OGELER or not isinstance(c.tag, str):
                e.remove(c)
            elif cad not in IZINLI_OGELER and cad not in KOTU_OGELER:
                e.remove(c)
            else:
                gez(c)
        e.tag = f"{{{SVG_NS}}}{ad}"

    gez(kok)
    if sayac["oge"] > EN_COK_OGE or sayac["use"] > EN_COK_USE:
        raise KotuCizim("öğe sınırı")
    if sayac["oge"] < 4:
        raise KotuCizim("boş çizim")
    ET.register_namespace("", SVG_NS)
    return ET.tostring(kok, encoding="unicode") + "\n"


# MARK: İstek

def iste(ayar, model, sistem, ileti):
    govde = {"model": model, "max_tokens": 16000, "system": sistem,
             "messages": [{"role": "user", "content": ileti}],
             "output_config": {"effort": "medium"}}  # CizimIstemi: thinking gönderilmez (5.6 uyarlar), efor medium
    # İletiler adresi ya da anahtarı alıntılayabilir (geçersiz URL, başlık değeri): hiçbir istisnanın metni
    # basılmaz, yalnız türü ya da HTTP durum kodu.
    try:
        istek = urllib.request.Request(
            ayar["adres"].rstrip("/") + "/v1/messages", data=json.dumps(govde).encode(), method="POST",
            headers={"x-api-key": ayar["anahtar"], "Authorization": "Bearer " + ayar["anahtar"],
                     "anthropic-version": "2023-06-01", "content-type": "application/json"})
        with urllib.request.urlopen(istek, timeout=300) as y:
            d = json.load(y)
    except urllib.error.HTTPError as h:
        raise KotuCizim(f"HTTP {h.code}") from None
    except json.JSONDecodeError:
        raise KotuCizim("yanıt JSON değil") from None
    except (urllib.error.URLError, TimeoutError, OSError) as h:
        raise KotuCizim(f"bağlantı yok ({h.__class__.__name__})") from None
    except Exception as h:  # ValueError, http.client.InvalidURL …: metin adres/anahtar içerebilir
        raise KotuCizim(type(h).__name__) from None
    if not isinstance(d, dict):
        raise KotuCizim("yanıt biçimi beklenmedik")
    metin = "".join(b.get("text", "") for b in d.get("content", []) if b.get("type") == "text")
    if d.get("stop_reason") == "max_tokens":
        raise KotuCizim("yanıt kesildi")
    return metin


def ciz(ad, tur, ileti, ayar, model, sistemler, cikti):
    for deneme in (1, 2):
        try:
            metin = iste(ayar, model, sistemler[tur], ileti)
            bas, son = metin.find("<svg"), metin.rfind("</svg>")
            if bas < 0 or son < bas:
                raise KotuCizim("SVG yok")
            svg = temizle(metin[bas:son + 6], tur)
            meta = {k: (re.search(rf"^{k}:\s*(.*)$", metin[:bas], re.M) or [None, ""])[1].strip()
                    for k in ("TEKNIK", "SAHNE", "KOPRU")}
            with open(os.path.join(cikti, ad + ".svg"), "w", encoding="utf-8") as f:
                f.write(svg)
            return ad, True, meta
        except Exception as h:  # KotuCizim kendi (gizsiz) iletisini taşır; ötekilerde yalnız tür adı
            neden = str(h) if isinstance(h, KotuCizim) else type(h).__name__
            print(f"  {ad}: {neden} (deneme {deneme})", flush=True)
            if deneme == 1:
                time.sleep(3)
    return ad, False, {}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--ayar", help="adres ve anahtarı taşıyan JSON dosyası")
    ap.add_argument("--yalniz", help="virgülle ayrılmış adlar (ör. bicycle,ring-up,panel2)")
    ap.add_argument("--eksik", action="store_true", help="yalnız klasörde olmayanları çiz")
    ap.add_argument("--cikti", default=CIKTI)
    ap.add_argument("--liste", action="store_true", help="işleri ve iletileri yaz, çizme")
    a = ap.parse_args()

    sistemler, model = istemler()
    hepsi = isler()
    secilen = dict(hepsi)
    if a.yalniz:
        adlar = [x.strip() for x in a.yalniz.split(",") if x.strip()]
        bilinmeyen = [x for x in adlar if x not in hepsi]
        if bilinmeyen:
            sys.exit(f"bilinmeyen ad: {', '.join(bilinmeyen)}")
        secilen = {x: hepsi[x] for x in adlar}
    if a.eksik:
        secilen = {x: v for x, v in secilen.items() if not os.path.exists(os.path.join(a.cikti, x + ".svg"))}
    if a.liste:
        for ad, (tur, ileti) in secilen.items():
            print(f"{ad} [{tur}] {ileti.splitlines()[0]}")
        print(f"{len(secilen)} iş, model {model}")
        return
    if not a.ayar:
        sys.exit("--ayar gerekli")
    try:
        with open(a.ayar, encoding="utf-8") as f:
            ham = json.load(f)
        ayar = {"adres": str(ham["adres"]).strip(), "anahtar": str(ham["anahtar"]).strip()}
    except (OSError, ValueError, KeyError, TypeError):
        sys.exit("ayar dosyası okunamadı (adres ve anahtar gerekli)")
    # Değerler hiçbir iletide geçmez; yalnız biçim denetlenir.
    if not re.fullmatch(r"https?://[^\s/]+(/\S*)?", ayar["adres"]) or not ayar["anahtar"] \
            or any(c in ayar["anahtar"] for c in "\r\n\t "):
        sys.exit("ayar dosyası geçersiz: adres http:// ya da https:// ile başlamalı, anahtar boş olmamalı")
    os.makedirs(a.cikti, exist_ok=True)
    print(f"{len(secilen)} çizim, model {model}, en çok 2 istek aynı anda", flush=True)
    basarisiz = []
    with ThreadPoolExecutor(max_workers=2) as havuz:
        for ad, tamam, meta in havuz.map(lambda i: ciz(i[0], i[1][0], i[1][1], ayar, model, sistemler, a.cikti),
                                         secilen.items()):
            if tamam:
                print(f"✓ {ad}: {meta.get('TEKNIK', '')} · {meta.get('SAHNE', '')}"
                      + (f" · köprü {meta['KOPRU']}" if meta.get("KOPRU") else ""), flush=True)
            else:
                basarisiz.append(ad)
                print(f"✗ {ad}", flush=True)
    if basarisiz:
        print("çizilemedi: " + ",".join(basarisiz))
        sys.exit(1)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit("durduruldu")
    except Exception as h:  # iz dökümü adres ya da anahtar içerebilir: yalnız tür adı
        sys.exit(f"beklenmedik hata: {type(h).__name__}")
