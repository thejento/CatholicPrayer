"""Builds the Bible passages of the mysteries (DESIGN §3.9, ADR-024) and of the Jesse Tree
(DESIGN §3.24, ADR-044).

  python tool/scripture/build.py            # writes assets/data/scripture/{en,es,fr}.json
  python tool/scripture/build.py --raw es   # prints the Spanish source text before modernizing

Sources (downloaded into build/scripture/, never committed):
  en  Douay-Rheims 1899 American Edition, public domain       (eBible.org engDRA)
  fr  Sainte Bible néo-Crampon Libre, © 2022 Fraternité de Tibériade, CC BY-SA 4.0
                                                               (eBible.org francl)
  es  Torres Amat, 1836 edition, public domain                 (es.wikisource.org transcription)
      with the spelling modernized by tool/scripture/modern_es.py; the Old Testament is not
      transcribed there, so the Jesse Tree's Old Testament readings come from the
      Santa Biblia libre para el mundo, public domain              (eBible.org spablm)

In the Old Testament, néo-Crampon writes "Yahweh" and the Biblia libre "Yahvé". As the Church
asks for prayer (2008), and as the Douay-Rheims does, they are rendered "the Lord" (lord()).

Every download is pinned (ADR-041): the eBible archives by SHA-256, the Wikisource
pages by revision. A changed source stops the build; review the new text, then
update the pin.
"""
import hashlib
import html
import io
import json
import re
import sys
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "build/scripture"
OUT = ROOT / "assets/data/scripture"

# Mystery → (book, chapter, first verse, last verse). Book codes follow eBible VPL.
PASSAGES = {
    "joyful_1": ("LUK", 1, 26, 38),
    "joyful_2": ("LUK", 1, 39, 56),
    "joyful_3": ("LUK", 2, 1, 20),
    "joyful_4": ("LUK", 2, 22, 38),
    "joyful_5": ("LUK", 2, 41, 52),
    "luminous_1": ("MAT", 3, 13, 17),
    "luminous_2": ("JOH", 2, 1, 12),
    "luminous_3": ("MAR", 1, 14, 15),
    "luminous_4": ("MAT", 17, 1, 8),
    "luminous_5": ("MAT", 26, 26, 28),
    "sorrowful_1": ("MAT", 26, 36, 46),
    "sorrowful_2": ("MAT", 27, 26, 26),
    "sorrowful_3": ("MAT", 27, 27, 31),
    "sorrowful_4": ("LUK", 23, 26, 32),
    "sorrowful_5": ("LUK", 23, 33, 46),
    "glorious_1": ("MAR", 16, 1, 7),
    "glorious_2": ("LUK", 24, 46, 53),
    "glorious_3": ("ACT", 2, 1, 13),
    # The Assumption is not narrated in Scripture; Tradition reads Revelation 12.
    "glorious_4": ("REV", 12, 1, 1),
    "glorious_5": ("REV", 12, 1, 1),
}

# Jesse Tree figure → passage (I-04). 17-24 December follow the weekday Mass Gospels.
JESSE = {
    "creation": ("GEN", 1, 1, 5),
    "adam-and-eve": ("GEN", 3, 9, 15),
    "noah": ("GEN", 9, 8, 13),
    "abraham": ("GEN", 15, 1, 6),
    "isaac": ("GEN", 22, 9, 14),
    "jacob": ("GEN", 28, 10, 15),
    "joseph-of-egypt": ("GEN", 45, 3, 8),
    "moses": ("EXO", 3, 1, 6),
    "passover": ("EXO", 12, 21, 27),
    "joshua": ("JOS", 6, 15, 20),
    "ruth": ("RUT", 4, 13, 17),
    "samuel": ("1SA", 3, 1, 10),
    "jesse": ("ISA", 11, 1, 5),
    "david": ("1SA", 16, 6, 13),
    "solomon": ("1KI", 3, 5, 12),
    "elijah": ("1KI", 19, 9, 13),
    "jonah": ("JON", 3, 1, 5),
    "isaiah": ("ISA", 7, 10, 14),
    "jeremiah": ("JER", 33, 14, 16),
    "daniel": ("DAN", 7, 13, 14),
    "genealogy": ("MAT", 1, 1, 6),
    "joseph": ("MAT", 1, 18, 24),
    "zechariah": ("LUK", 1, 11, 17),
    "mary": ("LUK", 1, 26, 38),
    "elizabeth": ("LUK", 1, 39, 45),
    "magnificat": ("LUK", 1, 46, 55),
    "john-the-baptist": ("LUK", 1, 57, 66),
    "jesus": ("LUK", 1, 76, 79),
}
NEW_TESTAMENT = {"MAT", "MAR", "LUK", "JOH", "ACT", "REV"}

SOURCES = {
    "en": {
        "source": "Douay-Rheims Bible, 1899 American Edition",
        "license": "Public domain",
        "url": "https://ebible.org/Scriptures/engDRA_vpl.zip",
        "sha256": "4b7ddcaec6bcf1d973d483a14e6495657daba94056b3a9678d0002315e7e57dd",
    },
    "fr": {
        "source": "Sainte Bible néo-Crampon Libre, © 2022 Fraternité de Tibériade",
        "license": "CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/), unmodified excerpts; Luke 1:45 completed from the Crampon 1923 (public domain)",
        # The Old Testament excerpts (the Jesse Tree) are adapted: God's name, see lord().
        "license-ot": "CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/), "
        "«\u00a0Yahweh\u00a0» rendu par «\u00a0le Seigneur\u00a0»",
        "url": "https://ebible.org/Scriptures/francl_vpl.zip",
        "sha256": "9d73ec3d40b3d3449b94127869ca62c11a348f7f96004521764149ff9196372c",
    },
    "es": {
        "source": "Sagrada Biblia, traducción de Félix Torres Amat (1836), ortografía modernizada",
        "license": "Dominio público",
    },
    # Old Testament in Spanish (the Jesse Tree): not transcribed from the Torres Amat.
    "es-ot": {
        "source": "Santa Biblia libre para el mundo, «Yahvé» se lee «el Señor»",
        "license": "Dominio público",
        "url": "https://ebible.org/Scriptures/spablm_vpl.zip",
        "sha256": "d45881576218d5738588221bef8eec267828291196f636dc6ba1501b1c158602",
    },
}

# Verses missing or cut short in a source, completed from a public-domain edition.
# fr LUK 1:45 stops at "Heureuse celle qui a cru" in the eBible francl file; the rest is
# from the Crampon 1923 it modernizes (fr.wikisource.org/wiki/Bible_Crampon_1923/Luc).
FIXES = {
    ("fr", "LUK", 1, 45): "Heureuse celle qui a cru\u202f! car elles seront accomplies les choses "
    "qui lui ont été dites de la part du Seigneur\u202f!\u00a0»",
}

# Book → (page, revision). The revision fixes the text; the page name is for people.
WIKISOURCE = {
    "MAT": ("La_Sagrada_Biblia_(XIII)/Mateo", 1229135),
    "MAR": ("La_Sagrada_Biblia_(XIII)/Marcos", 1229134),
    "LUK": ("La_Sagrada_Biblia_(XIII)/Lucas", 1229133),
    "JOH": ("La_Sagrada_Biblia_(XIII)/Juan", 1229132),
    "ACT": ("La_Sagrada_Biblia_(XIV)/Hechos", 1229140),
    "REV": ("La_Sagrada_Biblia_(XV)/Apocalipsis", 1229148),
}

def fetch(url: str, name: str, sha256: str | None = None) -> bytes:
    """The file at [url], cached as [name]; with [sha256], checked against it."""
    path = CACHE / name
    if not path.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        req = urllib.request.Request(url, headers={"User-Agent": "RosaryCompanion-build/1.0"})
        path.write_bytes(urllib.request.urlopen(req, timeout=60).read())
    data = path.read_bytes()
    if sha256 and hashlib.sha256(data).hexdigest() != sha256:
        sys.exit(f"{path} ({url}) has changed: SHA-256 {hashlib.sha256(data).hexdigest()}, "
                 f"expected {sha256}. Review the new source, then update SOURCES.")
    return data


def vpl_verses(lang: str) -> dict:
    """{(book, chapter, verse): text} from an eBible VPL archive ([lang] is a SOURCES key)."""
    data = fetch(SOURCES[lang]["url"], f"{lang}.zip", SOURCES[lang]["sha256"])
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        name = next(n for n in z.namelist() if n.endswith("_vpl.txt"))
        text = z.read(name).decode("utf-8-sig")
    verses = {}
    for line in text.splitlines():
        m = re.match(r"([1-3A-Z]{3}) (\d+):(\d+) (.*)", line)
        if m:
            verses[(m[1], int(m[2]), int(m[3]))] = m[4].strip()
    return verses


def wikisource_verses(book: str) -> dict:
    """{(book, chapter, verse): text} from the Torres Amat transcription."""
    _, revision = WIKISOURCE[book]
    api = f"https://es.wikisource.org/w/api.php?action=parse&prop=text&format=json&oldid={revision}"
    page = json.loads(fetch(api, f"es-{book}-{revision}.json"))["parse"]["text"]["*"]
    page = re.sub(r"<sup[^>]*class=\"reference\"[^>]*>.*?</sup>", "", page, flags=re.S)
    page = re.sub(r"<span[^>]*class=\"pagenum\"[^>]*>.*?</span>", "", page, flags=re.S)
    page = re.split(r"<(?:div|ol)[^>]*class=\"[^\"]*references", page)[0]
    # Each verse starts with <span title="chapter:verse" ...>verse</span>.
    marks = list(re.finditer(r'<span title="(\d+):(\d+)"[^>]*>\d+</span>', page))
    verses = {}
    for m, nxt in zip(marks, marks[1:] + [None]):
        chunk = page[m.end() : nxt.start() if nxt else len(page)]
        chunk = re.split(r"CAP[IÍ]TULO", chunk)[0]
        text = " ".join(html.unescape(re.sub(r"<[^>]+>", " ", chunk)).split())
        text = re.sub(r"\s+([,.;:!?»)])", r"\1", text).strip(" —")
        verses.setdefault((book, int(m[1]), int(m[2])), text)
    return verses


# God's name in the Old Testament → "the Lord", with the article joined to a preposition
# before it (de + el = del, à + le = au). Each rule is (pattern, replacement).
LORD = {
    "fr": [
        # Adonai YHWH, a name given to a place, and God addressed directly.
        (r"\bSeigneur Yahweh\b", "Seigneur Dieu"),
        (r"\bYahweh-Yiréh\b", "Le-Seigneur-voit"),
        (r"\b(Maintenant|Parlez), Yahweh\b", r"\1, Seigneur"),
        (r"\bde Yahweh\b", "du Seigneur"),
        (r"\bà Yahweh\b", "au Seigneur"),
        (r"(^|[«“.!?]\s*)Yahweh\b", r"\1Le Seigneur"),
        (r"\bYahweh\b", "le Seigneur"),
    ],
    "es": [
        (r"\bSeñor Yahvé\b", "Señor Dios"),
        (r"\b(Ahora pues), Yahvé\b", r"\1, Señor"),
        (r"\bde Yahvé\b", "del Señor"),
        (r"\ba Yahvé\b", "al Señor"),
        (r"(^|[«“¡¿.!?]\s*)Yahvé\b", r"\1El Señor"),
        (r"\bYahvé\b", "el Señor"),
    ],
}


def lord(lang: str, text: str) -> str:
    """[text] with God's name rendered "the Lord" (fr, es Old Testament)."""
    for pattern, replacement in LORD.get(lang, []):
        text = re.sub(pattern, replacement, text)
    if re.search(r"Yahv|Yahw|Jehov", text):
        sys.exit(f"{lang}: God's name left in: {text}")
    return text


def all_passages() -> dict:
    return {**PASSAGES, **{f"jesse_{k}": v for k, v in JESSE.items()}}


def passages(lang: str) -> dict:
    wanted = all_passages()
    ot_source = None
    if lang == "es":
        from modern_es import modernize

        source = {}
        for book in {p[0] for p in wanted.values()} & NEW_TESTAMENT:
            source.update(wikisource_verses(book))
        clean = lambda t: modernize(re.sub(r"\s*\[\d+\]", "", t))
        ot = vpl_verses("es-ot")
        ot_source = f"{SOURCES['es-ot']['source']} · {SOURCES['es-ot']['license']}"
    else:
        source = vpl_verses(lang)
        clean = lambda t: t
        ot = source
        if "license-ot" in SOURCES[lang]:
            ot_source = f"{SOURCES[lang]['source']} · {SOURCES[lang]['license-ot']}"
    out = {}
    for key, (book, chapter, first, last) in wanted.items():
        old = book not in NEW_TESTAMENT
        verses = []
        for v in range(first, last + 1):
            text = FIXES.get((lang, book, chapter, v)) or (ot if old else source).get((book, chapter, v))
            if not text:
                sys.exit(f"{lang}: missing {book} {chapter}:{v} for {key}")
            verses.append({"v": v, "t": lord(lang, text) if old else clean(text)})
        out[key] = {"chapter": chapter, "verses": verses}
        if old and ot_source:
            out[key]["source"] = ot_source
    return out


def main():
    sys.path.insert(0, str(Path(__file__).parent))
    if len(sys.argv) == 3 and sys.argv[1] == "--raw":
        import modern_es

        modern_es.modernize = lambda t: t
        for key, p in passages(sys.argv[2]).items():
            for v in p["verses"]:
                print(f"{key} {p['chapter']}:{v['v']} {v['t']}")
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for lang in ("en", "es", "fr"):
        meta = {k: v for k, v in SOURCES[lang].items() if k in ("source", "license")}
        doc = {"language": lang, **meta, "passages": passages(lang)}
        (OUT / f"{lang}.json").write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n", "utf-8")
        print(f"{lang}: {len(doc['passages'])} passages, "
              f"{sum(len(p['verses']) for p in doc['passages'].values())} verses")


if __name__ == "__main__":
    main()
