#!/usr/bin/env python3
"""scripts/siklik-uret.py katlama testleri. Ağsız; küçük SCOWL ve 12dicts örnekleri gerçek satırlardan kopyalandı.

Kullanım: python3 -I scripts/siklik-uret-test.py
"""
import importlib.util
import os
import sys
import unittest

sys.dont_write_bytecode = True  # betik klasörüne __pycache__ yazılmasın

BETIK_KLASORU = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("siklik_uret", os.path.join(BETIK_KLASORU, "siklik-uret.py"))
su = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(su)

# en-wl/wordlist data/scowl-pre.txt satırları (işlem 7e99eda), bilgi sütunu kısaltıldı.
SCOWL = """\
35 [12dicts] 85 [ukacd]: A Cv DV: color <n>
35 [12dicts] 85 [ukacd]: B C D: colour <n>
35 [12dicts] 70 [moby]: A Cv DV: - <n>: color's
35 [12dicts] 70 [moby]: B C D: - <n>: colour's
35 [12dicts] 85 [ukacd]: A Cv DV: - <n>: colors
35 [12dicts] 85 [ukacd]: B C D: - <n>: colours

35 [12dicts] 85 [ukacd]: A Z: organize <v>: organized, organizing, -
35 [12dicts] 85 [ukacd]: B: organise <v>: organised, organising, -
35 [12dicts] 85 [ukacd]: A Z: - <v>: -, -, organizes
35 [12dicts] 85 [ukacd]: B: - <v>: -, -, organises

35 [12dicts] 85 [ukacd]: travel <v>: -, (A: traveling | B: travelling), -
35 [12dicts] 85 [ukacd]: - <v>: (A: traveled | B: travelled), -, travels

35 [12dicts] 85 [ukacd]: child <n>: children
35 [12dicts] 70 [moby]: - <n>: -, child's, children's

35 [12dicts] 85 [ukacd]: childish <aj>

70 [moby] 80 [enable] 85 [ukacd]: A Cv DV: colorable <n>
70 [moby] 80 [enable] 85 [ukacd]: B C D: colourable <n>

50 [name] 70 [5desk] [moby] 85 [ukacd]: Aachen <n/name?>

35 [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby] 80 [upper] 85 [ukacd]: Monday <n>
35 [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby]: - <n>: Monday's
35 [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby] 80 [upper] 85 [ukacd]: - <n>: Mondays

35 [] [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby] 80 [upper] 85 [ukacd]: American <n/demonym>
35 [] [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby]: - <n/demonym>: American's
35 [] [12dicts] 40 [3esl] 50 [name] 70 [3of6] [5desk] [moby] 80 [upper] 85 [ukacd]: - <n/demonym>: Americans

50 [census] [name] 70 [3of6] [5desk] [moby] 80 [upper] 85 [ukacd]: April <n/person>

35 [] [12dicts] [ukfreq] 40 [3esl] 60 [brif] 70 [3of6] [5desk] [moby] 80 [enable] 85 [ukacd]: get <v>: got, (got | ?: gotten), -, gets
"""

LEM = """\
child
    childish, childishly, childishness, childless, childlessness, childlike, children
childish
color
    colored -> [colored], colorful, colors, colour, coloured -> [colored], colours
organize
    organise, organised, organises, organising, organized, organizes, organizing
travel
    traveled, traveling, travelled, travelling, travels
"""


def scowl():
    return su.scowl_oku(SCOWL.splitlines())


class ScowlOkuma(unittest.TestCase):
    def test_suzgecBoyutAltmis(self):
        s = scowl()
        for w in ("color", "colour", "colors", "colours", "organise", "travelled", "children", "childish"):
            self.assertIn(w, s.kume)
        self.assertNotIn("colorable", s.kume)  # boyut 70
        self.assertNotIn("aachen", s.kume)  # özel ad, küçük harfle yok

    def test_buyukHarfliGenelKelimeler(self):
        # Gün, ay, millet adları büyük harfle yazılır ama genel kelimedir; kişi ve yer adları değildir.
        s = scowl()
        self.assertEqual(s.buyuk["monday"], "Monday")
        self.assertEqual(s.buyuk["american"], "American")
        self.assertIn("mondays", s.buyuk)
        self.assertNotIn("aachen", s.buyuk)
        self.assertIn("monday", s.cekim["mondays"])

    def test_tartismaliDuzeySuzgecte(self):
        self.assertIn("gotten", scowl().kume)  # '?' düzeyi (disagreement) standarttır

    def test_sifatVeUnlem(self):
        s = scowl()
        self.assertIn("childish", s.sifat)
        self.assertNotIn("children", s.sifat)

    def test_gbUs(self):
        s = scowl()
        self.assertEqual(s.gb_us["colour"], "color")
        self.assertEqual(s.gb_us["colours"], "colors")
        self.assertEqual(s.gb_us["organised"], "organized")
        self.assertEqual(s.gb_us["travelled"], "traveled")
        self.assertNotIn("color", s.gb_us)
        self.assertNotIn("colourable", s.gb_us)  # boyut 70: seyrek eşleşme alınmaz

    def test_cekimler(self):
        s = scowl()
        self.assertIn("child", s.cekim["children"])
        self.assertIn("travel", s.cekim["traveled"])
        self.assertNotIn("childish", s.cekim)


class Katlama(unittest.TestCase):
    def katlayici(self, kume=(), duzensiz=None, s=None, lem=""):
        formlar, basliklar = su.lem_oku(lem)
        return su.Katlayici(
            kume=set(kume) | (s.kume if s else set()) | (set(s.buyuk) if s else set()),
            gb_us=s.gb_us if s else {},
            duzensiz=duzensiz or {},
            lem_formlar=formlar,
            lem_basliklar=basliklar,
            cekim=s.cekim if s else {},
            sayim={},
            sifat=s.sifat if s else set(),
        )

    def test_ingilizYazimiKatlanir(self):
        k = self.katlayici(s=scowl(), lem=LEM)
        for bicim, lemma in [("colour", "color"), ("organise", "organize"), ("travelled", "travel"),
                             ("colours", "color"), ("organised", "organize")]:
            self.assertEqual(k.katla(bicim), lemma, bicim)

    def test_duzensizKatlanir(self):
        duzensiz = su.oku_duzensiz(os.path.join(BETIK_KLASORU, "siklik", "duzensiz.tsv"))
        k = self.katlayici(kume={"go", "child", "good"}, duzensiz=duzensiz)
        for bicim, lemma in [("went", "go"), ("children", "child"), ("better", "good")]:
            self.assertEqual(k.katla(bicim), lemma, bicim)

    def test_duzenliKatlanir(self):
        k = self.katlayici(kume={"cat", "stop", "make", "city", "big"})
        for bicim, lemma in [("cats", "cat"), ("stopped", "stop"), ("making", "make"), ("cities", "city"),
                             ("bigger", "big")]:
            self.assertEqual(k.katla(bicim), lemma, bicim)

    def test_turetmeKatlanmaz(self):
        # 12dicts -ish/-ly/-ness türetmelerini de başlığın altına yazar; yalnız çekimler katlanır.
        k = self.katlayici(s=scowl(), lem=LEM)
        self.assertEqual(k.katla("childish"), "childish")
        self.assertEqual(k.katla("children"), "child")

    def test_bagimsizBicimIkiLemmayaSayilir(self):
        # Kendi başına da kelime olan düzenli biçim (married, feeling) hem lemmasına hem kendine sayılır; düzensiz
        # biçim yalnız duzensiz.tsv'de '+' ile işaretliyse (left: "turn left"). -ing biçimi ancak çoğulu da
        # sıksa (feelings) ad sayılır; going ayrı sayılmaz. Çözümleme hangisini verirse versin sırası bulunur.
        lem = ("go\n    goes, going -> [going], gone, went\ngoing\n    goings\n"
               "feel\n    feeling -> [feeling], feels, felt\nfeeling\n    feelings\n"
               "marry\n    married -> [married], marries, marrying\nmarried\n"
               "leave\n    leaves, leaving, left -> [left]\nleft\n"
               "say\n    said -> [said], saying, says\nsaid\n"
               "do\n    did, does, doing -> [doing], done\ndoing\n    doings\n")
        duzensiz = {"went": "go", "left": "leave", "said": "say"}
        k = self.katlayici(kume={"go", "leave", "say", "do", "feel", "marry"}, duzensiz=duzensiz, lem=lem)
        k.ikili = {"left"}
        k.sayim = {"going": 1000, "goings": 1, "feeling": 100, "feelings": 35}
        self.assertEqual(k.lemmalar("going"), ["go"])
        self.assertEqual(k.lemmalar("feeling"), ["feel", "feeling"])
        self.assertEqual(k.lemmalar("feelings"), ["feeling"])
        self.assertEqual(k.lemmalar("married"), ["marry", "married"])
        # SCOWL -ed sıfatlarının çoğu ortaçtır (opened, traveled): yalnız 12dicts başlığı ya da '+' ayrı sayılır.
        k.sifat = {"opened", "thanks"}
        k.kume = k.kume | {"open", "thank"}
        self.assertEqual(k.lemmalar("opened"), ["open"])
        self.assertEqual(k.lemmalar("thanks"), ["thank", "thanks"])
        self.assertEqual(k.lemmalar("left"), ["leave", "left"])
        self.assertEqual(k.lemmalar("said"), ["say"])
        self.assertEqual(k.lemmalar("doing"), ["do"])  # be/have/do biçimleri ayrı sayılmaz
        self.assertEqual(k.lemmalar("goings"), ["go"])  # ayrı sayılmayan -ing başlığının çoğulu da fiile
        self.assertEqual(k.lemmalar("went"), ["go"])
        self.assertEqual(k.lemmalar("goes"), ["go"])
        self.assertEqual(k.lemmalar("go"), ["go"])

    def test_duzensizIkiliIsaret(self):
        yol = os.path.join(BETIK_KLASORU, "siklik", "duzensiz.tsv")
        ikili = su.oku_duzensiz_ikili(yol)
        self.assertIn("left", ikili)
        self.assertNotIn("went", ikili)
        self.assertIn("living", ikili)  # düzenli biçim de işaretlenebilir: "for a living"
        self.assertEqual(su.oku_duzensiz(yol)["left"], "leave")

    def test_basliksaKarsilastirmaKatlanmaz(self):
        # number 12dicts başlığıdır; numb'ın üstünlüğü sayılmaz.
        k = self.katlayici(kume={"numb"}, lem="numb\n    number, numbest, numbly\nnumber\n    numbers\n")
        self.assertEqual(k.lemmalar("number"), ["number"])
        self.assertEqual(k.lemmalar("numbers"), ["number"])

    def test_iyelikKatlanir(self):
        k = self.katlayici(s=scowl(), lem=LEM)
        self.assertEqual(k.katla("colour's"), "color")
        self.assertEqual(k.katla("children's"), "child")


class Yardimci(unittest.TestCase):
    def test_haricKufurVeIslev(self):
        haric = su.oku_haric(os.path.join(BETIK_KLASORU, "siklik", "haric.txt"))
        for w in ("the", "of", "and", "fuck", "shit", "bitch"):
            self.assertIn(w, haric)
        for w in ("be", "have", "go", "house"):
            self.assertNotIn(w, haric)

    def test_oduncDosyasi(self):
        odunc = su.oku_haric(os.path.join(BETIK_KLASORU, "siklik", "odunc.txt"))
        for w in ("radio", "hotel", "taxi", "television"):
            self.assertIn(w, odunc)


if __name__ == "__main__":
    unittest.main()
