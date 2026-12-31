"""Builds site/ for the before/after of a pull request (tests/before-after.mjs), with what a reading of the published website
would miss: made-up measurements (the real ones are read from the network), no version number (it changes on every page at
each release), and under preview/ the three pages of scripts/previews.py on a made-up pull request, the image shown when a
page is shared, and the texts a screen shows only in part: the strengths, weaknesses and sources of every entry, the words
of the interface in both languages.
Not a test file."""
import html
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import tomllib

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import previews  # noqa: E402

URL = "https://github.com/example/example/pull/1"
SITE, OUT, METRICS = ROOT / "site", ROOT / "site" / "preview", ROOT / "data" / "metrics.json"
SHAS = ("1111111aaaa", "2222222bbbb")
ROWS = [{"sha": SHAS[0], "subject": "First version", "head": False, "href": f"{SHAS[0][:7]}/", "note": "the menu"},
        {"sha": SHAS[1], "subject": "Second version", "head": True, "href": "../", "note": "the menu, shorter"}]


def resources():
    return [r for f in sorted(ROOT.glob("data/*.toml")) for r in tomllib.loads(f.read_text(encoding="utf-8")).get("resource", [])]


def build():
    """The website as scripts/build.py makes it, on made-up stars."""
    ids = [r["id"] for r in resources() if r.get("github")]
    kept = METRICS.read_text(encoding="utf-8") if METRICS.exists() else None
    METRICS.write_text(json.dumps({i: {"stars": 100 + len(i)} for i in ids}), encoding="utf-8")
    try:
        subprocess.run([sys.executable, "scripts/build.py", "--site-only"], cwd=ROOT, check=True)
    finally:
        METRICS.unlink() if kept is None else METRICS.write_text(kept, encoding="utf-8")
    version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    for f in SITE.rglob("*.html"):
        f.write_text(f.read_text(encoding="utf-8").replace(f">v{version}<", ">v0.0.0<"), encoding="utf-8")


SMALL = "<style>p{font:11px/1.25 sans-serif;margin:0 0 4px;overflow-wrap:anywhere}</style>"   # the shared tool cuts the pictures of a page taller than 250000 pixels


def texts():
    """The words of the interface, English then French, and the sources of every entry."""
    words = json.loads((ROOT / "site-src" / "strings.json").read_text(encoding="utf-8"))
    lines = [(k, " / ".join(str(v[lang]) for lang in ("en", "fr") if lang in v) if isinstance(v, dict) else str(v)) for k, v in words.items()]
    lines += [(r["id"], " ; ".join(s["url"] for s in r["sources"])) for r in resources()]
    return SMALL + "<main>" + "".join(f"<p><b>{html.escape(k)}</b> {html.escape(v)}</p>" for k, v in lines) + "</main>"


def points():
    """The strengths and weaknesses of every entry, in both languages, one under the other."""
    en, fr = (json.loads((SITE / p / "details.json").read_text(encoding="utf-8")) for p in ("", "fr"))
    line = lambda sides: html.escape(" / ".join(" ; ".join(texts) for texts in sides))
    text = "".join(f"<p><b>{i}</b> {line(en.get(i, []))}</p><p>{line(fr.get(i, []))}</p>" for i in sorted({*en, *fr}))
    return f"{SMALL}<main>{text}</main>"


def page(title, body):
    return ('<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
            f'<title>{title}</title><body><h1>{title}</h1>{body}</body></html>')


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    build()
    with tempfile.TemporaryDirectory() as tmp:   # copied aside first: the previews go inside the website they copy
        site = pathlib.Path(tmp) / "site"
        shutil.copytree(SITE, site)
        shutil.copy(site / "404.html", site / "index.html")   # a short page in the frames: the home page is compared on its own
        previews.place(site, OUT / "1", 1, SHAS[1], URL, True, "9.9.9", "c/")
        previews.place(site, OUT / "1" / "c" / SHAS[0][:7], 1, SHAS[0], URL, True, "9.9.9", "../")
    pulls = [{"n": 1, "title": "A new menu", "sha": SHAS[1][:7], "failed": False, "url": URL},
             {"n": 2, "title": "Notes", "sha": "3333333", "failed": False, "url": URL, "unchanged": True}]
    pages = {"index.html": previews.index(pulls), "1/c/index.html": previews.commit_list(1, URL, ROWS),
             "1/compare/index.html": previews.compare_page(1, ROWS),
             "social.html": page("Social image", '<img src="../media/social.png" alt="">'), "points.html": page("Strengths and weaknesses", points()),
             "texts.html": page("Words of the interface and sources", texts())}
    for name, text in pages.items():
        (OUT / name).parent.mkdir(parents=True, exist_ok=True)
        (OUT / name).write_text(text, encoding="utf-8")


if __name__ == "__main__":
    main()
