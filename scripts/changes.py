#!/usr/bin/env python3
"""Fragments of .changes/unreleased/ and the number they give, written in the pull request before its merge by changie
(scripts/changie.sh, configuration .changie.yaml): standard library only, changie run as a program.

A pull request that changes what a reader sees adds a fragment .changes/unreleased/<name>.yaml, for example

    kind: minor
    body: 'Website: the about page keeps the place being read when the language changes. Feed: named Awesome LEGO.'
    time: 2026-12-10T08:00:00Z

(`scripts/changie.sh new --kind minor --body '…'` writes one). The kind is major, minor, patch or none, as
MAINTENANCE.md defines them (section Versions); a fragment of kind none gives no number and waits, cited by the entry of
the next version. A major fragment adds `custom:` then `  series: <one sentence>`: the heading of the new series of
versions. The body says what changes in two sentences, CHANGELOG_MAX characters at most (scripts/build.py), with no
bare @ (GitHub would notify the account) and no bare < (HTML): both in backticks. Values are plain, quoted ('…' or
"…") or a block (`|-` then indented lines), the forms changie writes.

Before the merge, `number` (run by scripts/pret.sh) writes the version in the pull request: changie gathers the fragments
in .changes/vX.Y.Z.md and rebuilds CHANGELOG.md from those files; VERSION follows. Check replays it from main and the
fragments the pull request added, and fails on a number written by hand, missing or wrong.

Usage:
  python3 scripts/changes.py check [--base REF [--draft]]
      every fragment well formed. --base REF (on a pull request: the branch it merges into, HEAD being the pull request
      merged with it): a change of the data, the website or the scripts that build it adds a fragment (a warning for
      the branches renovate/*, whose bot writes none: scripts/pret.sh adds it), and the number written in the pull
      request is the one its fragments give on REF; --draft: a pull request not numbered yet is only a warning.
  python3 scripts/changes.py number [--base REF] [--date YYYY-MM-DD]
      the next version written: a patch fragment added first when what the website serves changed since REF without
      a fragment that gives a number (a dependency Renovate raised, a file Tidy rebuilt), then changie batch and merge,
      VERSION; prints version=X.Y.Z, or nothing and changes nothing when nothing gives a number. Run by scripts/pret.sh
      on the branch brought up to date with main, and by previews.py on each pull request merged with main; a tree
      numbered already against REF stays as it is.
  python3 scripts/changes.py unnumber --base REF
      VERSION, CHANGELOG.md and .changes/ as on REF, the fragments the branch added put back: its number taken back
      before main is merged into it (scripts/pret.sh).

A version is MAJOR.MINOR.PATCH (4.16.0, 4.16.1, 5.0.0); the earlier tags vX.Y keep their names and their sections.
"""
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import CHANGELOG_MAX, README_IMAGES  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
CHANGES = ".changes"
UNRELEASED = f"{CHANGES}/unreleased"
HEADER = f"{CHANGES}/header.tpl.md"
KINDS = ("major", "minor", "patch", "none")
NUMBERED = {"major", "minor", "patch"}
SITE_ONLY = "Website: rebuilt with updated dependencies or files, nothing a visitor reads changes."  # the body of the patch
# that `number` adds when what the website serves changed without a fragment
OLD_NOTES = re.compile(r"\d+\.\d+(\.\d+)?\.md")  # the names of .changes/ before vX.Y.Z.md
NUMBER_FILES = ("VERSION", "CHANGELOG.md")  # written with .changes/ by `number`, never by hand
CONTENT = re.compile(r"^(data|site-src)/|^scripts/(build|refresh|trends)\.py$")  # what a reader sees, or what makes it: a pull
# request that changes it says so in a fragment (kind none for a change no page shows)
BOTS = re.compile(r"^renovate/")  # branches of a bot that cannot write a fragment: a warning instead of a failure
SITE = re.compile(r"^(data|site-src|media)/")  # what the website serves (vendored files: site-src/vendor/): changed without
# fragment, a patch
MENTION = re.compile(r"(?<![\w.`])@[A-Za-z0-9][\w-]*")
HEADING = re.compile(r"^## v(\d+\.\d+\.\d+) \((\d{4}-\d{2}-\d{2})\)$", re.M)  # the heading changie writes (.changie.yaml)
SERIES = re.compile(r"^# v\d+\.x — .+$", re.M)


def scalar(raw, lines):
    """A YAML value in the forms changie writes: plain, '…' or "…" on one line, or a block |- / | of indented lines."""
    raw = raw.strip()
    if raw in ("|", "|-"):
        block = []
        while lines and (not lines[0].strip() or lines[0].startswith("  ")):
            block.append(lines.pop(0)[2:])
        while block and not block[-1].strip():
            block.pop()
        return "\n".join(block)
    if raw.startswith("'"):
        if not raw.endswith("'") or len(raw) < 2 or re.search(r"(?<!')'(?!')", raw[1:-1]):
            raise ValueError("a value in single quotes is closed on its line, its quotes doubled ('')")
        return raw[1:-1].replace("''", "'")
    if raw.startswith('"'):
        try:
            return json.loads(raw)
        except json.JSONDecodeError:
            raise ValueError('a value in double quotes is closed on its line') from None
    if ": " in raw or " #" in raw or raw[:1] in "&*!%@`|>{[,":
        raise ValueError("a value with `: `, ` #` or a sign of YAML at its start goes in quotes, or in a block `|-`")
    return raw


def load(text):
    """The keys of a fragment: kind, body, time, and series under custom."""
    lines, out = text.splitlines(), {}
    while lines:
        line = lines.pop(0)
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = re.fullmatch(r"([a-z]+):(.*)", line)
        if not m:
            raise ValueError(f"unexpected line {line.strip()[:40]!r}: keys kind, body, time and custom, at the start of the line")
        key, rest = m.groups()
        if key == "custom" and not rest.strip():
            while lines and lines[0].startswith("  "):
                sub = re.fullmatch(r"  ([a-z]+):(.*)", lines.pop(0))
                if not sub:
                    raise ValueError("under custom:, one key `  series: …`")
                out[f"custom.{sub.group(1)}"] = scalar(sub.group(2), lines)
            continue
        if key in out:
            raise ValueError(f"the key {key} is written twice")
        out[key] = scalar(rest, lines)
    return out


def parse(path):
    """(kind, series, body) of a fragment, or raises ValueError with what to fix."""
    if not path.is_file():
        raise ValueError("a fragment is a file, not a folder")
    if path.suffix != ".yaml" or not re.fullmatch(r"[a-z0-9]+([-_][a-z0-9]+)*", path.stem.lower()):
        raise ValueError("name a fragment <name>.yaml, with letters, digits, hyphens and underscores")
    keys = load(path.read_text(encoding="utf-8-sig"))  # a byte order mark left by an editor is no defect
    if set(keys) - {"kind", "body", "time", "custom.series"}:
        raise ValueError(f"unknown key(s): {', '.join(sorted(set(keys) - {'kind', 'body', 'time', 'custom.series'}))}")
    kind, series, body = keys.get("kind"), keys.get("custom.series"), (keys.get("body") or "").strip()
    if kind not in KINDS:
        raise ValueError("kind is major, minor, patch or none")
    if kind == "major" and not (series or "").strip():
        raise ValueError("a major fragment says the heading of its series: `custom:` then `  series: '<one sentence>'`")
    if kind != "major" and series is not None:
        raise ValueError("only a major fragment opens a series (custom.series)")
    if not body:
        raise ValueError("body says what changes")
    if "\n\n" in body or "\n \n" in body:
        raise ValueError("the body is one paragraph")
    text = " ".join(body.split())
    if text.startswith("#"):
        raise ValueError("the body is no heading: changie writes the heading of the version")
    if len(text) > CHANGELOG_MAX:
        raise ValueError(f"{len(text)} characters, {CHANGELOG_MAX} at most: say what changes in two sentences, the details go to the pull request")
    bare = re.sub(r"`[^`]*`", "", text + " " + (series or ""))  # what is not code: read as Markdown in the release and the pull request
    if MENTION.search(bare):
        raise ValueError("a bare @name notifies that account in the release and its pull request: write `@name` in backticks, or leave it out")
    if "<" in bare:
        raise ValueError("a bare < opens HTML in the release and its pull request: write `<name>` in backticks")
    if "time" in keys and not re.fullmatch(r"\d{4}-\d{2}-\d{2}T[\d:.]+(Z|[+-]\d{2}:\d{2})", keys["time"]):
        raise ValueError("time is an ISO 8601 date and time, as changie writes it (2026-12-10T08:00:00Z)")
    return kind, (series or "").strip(), text


def fragments(folder):
    """[(path, kind, series, body)] and the errors."""
    out, errors = [], []
    for p in sorted(folder.iterdir()) if folder.is_dir() else []:
        if p.name == ".gitkeep":
            continue
        try:
            out.append((p, *parse(p)))
        except ValueError as e:
            errors.append(f"{UNRELEASED}/{p.name}: {e}")
    majors = [f[0].name for f in out if f[1] == "major"]
    if len(majors) > 1:  # one version opens one series: the heading of the second would be lost
        errors.append(f"{UNRELEASED}/: {len(majors)} major fragments ({', '.join(majors)}): one version opens one series, make the others minor")
    return out, errors


def served(paths):
    """True if one of these paths changes what the website serves (the README images are not served)."""
    return any(SITE.match(p) and not p.startswith(tuple(f"media/{n}" for n in README_IMAGES)) for p in paths)


def git(*args, cwd=ROOT):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True).stdout


def changie(*args, cwd=ROOT):
    return subprocess.run(["bash", str(ROOT / "scripts" / "changie.sh"), *args], cwd=cwd, capture_output=True, text=True,
                          check=True, timeout=300).stdout


def rename_notes(root):
    """.changes/X.Y.Z.md (the name before AL-132) renamed vX.Y.Z.md, the one changie writes now: a main older than that
    change, put back by replay or unnumber, or numbered against, would otherwise differ by its names alone."""
    for old in sorted((root / CHANGES).glob("[0-9]*.md")):
        if OLD_NOTES.fullmatch(old.name) and not (root / CHANGES / f"v{old.name}").exists():
            old.rename(old.with_name(f"v{old.name}"))


def number(root, base=None, date=None):
    """Writes the next version in the tree root (VERSION, CHANGELOG.md, .changes/): the new version, or None."""
    rename_notes(root)
    if base and (root / "VERSION").read_text(encoding="utf-8").strip() != git("show", f"{base}:VERSION", cwd=root).strip():
        return (root / "VERSION").read_text(encoding="utf-8").strip()  # numbered already against base
    folder = root / UNRELEASED
    found, errors = fragments(folder)
    if errors:
        raise SystemExit("\n".join("✗ " + e for e in errors))
    if not {f[1] for f in found} & NUMBERED and base and served(git("diff", "--name-only", "--no-renames", base, "--", cwd=root).split()
                                                               + git("ls-files", "--others", "--exclude-standard", cwd=root).split()):
        stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        (folder / "site-only.yaml").write_text(f"kind: patch\nbody: '{SITE_ONLY}'\ntime: {stamp}\n", encoding="utf-8")
        found, _ = fragments(folder)
    if not {f[1] for f in found} & NUMBERED:
        return None
    major = next((f for f in found if f[1] == "major"), None)
    changie("batch", "auto", cwd=root)
    new = changie("latest", cwd=root).strip().removeprefix("v")
    file = root / CHANGES / f"v{new}.md"  # vX.Y.Z.md: the name the organization's release workflow reads
    text = file.read_text(encoding="utf-8")
    if date:  # the day of the heading: changie writes today's
        text = HEADING.sub(lambda m: f"## v{m.group(1)} ({date})", text, count=1)
    if major:  # the heading of the series that ends goes under the first version of the new one, the new heading on top
        header = (root / HEADER).read_text(encoding="utf-8")
        old = SERIES.search(header)
        if not old:
            raise SystemExit(f"{HEADER} has no series heading `# vN.x — …`")
        text = text.rstrip("\n") + "\n\n" + old.group(0) + "\n\n"
        (root / HEADER).write_text(header[:old.start()] + f"# v{new.split('.')[0]}.x — {major[2]}" + header[old.end():], encoding="utf-8")
    file.write_text(text, encoding="utf-8")
    changie("merge", cwd=root)
    (root / "VERSION").write_text(new + "\n", encoding="utf-8")
    return new


def added_fragments(base, head):
    """{name: text} of the fragments the commits of head not on base added or changed (a rename is a removal and an
    addition), as they last were: one a numbering removed (the commit that removed it changed VERSION) counts, one
    removed by hand does not. --full-history: on the merge Check runs on, a fragment gone on both sides would otherwise
    hide the branch's commits from git log (history simplification)."""
    out = {}
    paths = set(git("log", "--full-history", "--no-merges", "--no-renames", "--diff-filter=AM", "--format=", "--name-only", f"{base}..{head}", "--", UNRELEASED).split())
    for path in sorted(p for p in paths if not p.endswith("/.gitkeep")):
        last = git("log", "-1", "--full-history", "--no-merges", "--no-renames", "--format=%H", f"{base}..{head}", "--", path).strip()
        if subprocess.run(["git", "cat-file", "-e", f"{last}:{path}"], cwd=ROOT, capture_output=True).returncode == 0:
            out[Path(path).name] = git("show", f"{last}:{path}")
        elif "VERSION" in git("diff-tree", "--no-commit-id", "--name-only", "-r", last).split():
            out[Path(path).name] = git("show", f"{last}^:{path}")
    return out


def unnumber(root, base):
    """VERSION, CHANGELOG.md and .changes/ as on base (the merge base of the branch with main), with the fragments the
    branch added: its number taken back, before main is merged into it and it is numbered again (scripts/pret.sh)."""
    kept = added_fragments(base, "HEAD")
    source = base
    if subprocess.run(["git", "cat-file", "-e", f"{base}:.changie.yaml"], cwd=root, capture_output=True).returncode:
        # base before changie (the pull request that brings it): as the branch was just before its first number
        first = git("log", "--full-history", "--no-merges", "--reverse", "--format=%H", f"{base}..HEAD", "--", "VERSION", cwd=root).split()
        source = f"{first[0]}^" if first else "HEAD"
    shutil.rmtree(root / CHANGES, ignore_errors=True)
    git("checkout", "--quiet", source, "--", CHANGES, *NUMBER_FILES, cwd=root)
    rename_notes(root)
    for name, text in kept.items():
        (root / UNRELEASED / name).write_text(text, encoding="utf-8")


def replay(base, head="HEAD"):
    """(errors, warnings, version): the number head writes against the one its fragments give on base."""
    if subprocess.run(["git", "cat-file", "-e", f"{base}:.changie.yaml"], cwd=ROOT, capture_output=True).returncode:
        return [], ["the branch merged into has no .changie.yaml yet: number not replayed"], None
    changed = set(git("diff", "--name-only", "--no-renames", base, head).split())
    tmp = Path(tempfile.mkdtemp(prefix="replay-"))
    try:
        git("worktree", "add", "--quiet", "--detach", str(tmp / "t"), head)
        wt = tmp / "t"
        shutil.rmtree(wt / CHANGES)
        git("checkout", "--quiet", base, "--", CHANGES, *NUMBER_FILES, cwd=wt)  # main's .changes/, VERSION and CHANGELOG.md
        rename_notes(wt)
        for name, text in added_fragments(base, head).items():
            (wt / UNRELEASED / name).write_text(text, encoding="utf-8")
        dates = HEADING.findall((ROOT / "CHANGELOG.md").read_text(encoding="utf-8")) if "VERSION" in changed else []
        date = dates[0][1] if dates else None
        new = number(wt, base, date)
        diff = git("diff", "--name-only", "--no-renames", head, "--", CHANGES, *NUMBER_FILES, cwd=wt).split()
        diff += [p for p in git("ls-files", "--others", "--exclude-standard", "--", CHANGES, cwd=wt).split()]
    finally:
        subprocess.run(["git", "worktree", "remove", "--force", str(tmp / "t")], cwd=ROOT, capture_output=True)
        shutil.rmtree(tmp, ignore_errors=True)
    errors, warnings = [], []
    before = [d for _, d in HEADING.findall(git("show", f"{base}:CHANGELOG.md"))]
    if date and (date > dt.datetime.now(dt.timezone.utc).date().isoformat() or (before and date < max(before))):
        errors.append(f"CHANGELOG.md: the day of the new version ({date}) is after today or before the last version")
    if diff:
        what = ", ".join(sorted(set(diff))[:6])
        if new and "VERSION" not in changed:
            return errors, [f"not numbered yet: its merge gives v{new} (scripts/pret.sh writes it; {what})"], new
        errors.append(f"the number written differs from the one its fragments give on {base}"
                      f"{f' (v{new})' if new else ' (none)'}: {what}; write it again with scripts/pret.sh, never by hand")
    return errors, warnings, new


def pull_request(changed, added_fragment, branch=""):
    """(errors, warnings): the fragment a change of what a reader sees needs."""
    if added_fragment or not any(CONTENT.match(f) for f in changed):
        return [], []
    say = f"the data or the website change without a fragment: add {UNRELEASED}/<name>.yaml (contributing.md), or no version and no CHANGELOG entry will say so"
    return ([], [say]) if BOTS.match(branch) else ([say], [])


def main(argv):
    found, errors = fragments(ROOT / UNRELEASED)
    if argv[:1] == ["check"]:
        warnings = []
        if "--base" in argv:
            base = argv[argv.index("--base") + 1]
            branch = os.environ.get("BRANCH", "")
            changed = set(git("diff", "--name-only", "--no-renames", base, "HEAD").split())
            e, warnings = pull_request(changed, bool(added_fragments(base, "HEAD")), branch)
            errors += e
            e, w, _ = replay(base)
            if w and "--draft" not in argv and w[0].startswith("not numbered yet"):
                e, w = e + w, []
            errors += e
            warnings += w
        for w in warnings:
            print("! " + w)
        if errors:
            print("\n".join("✗ " + e for e in errors), file=sys.stderr)
            return 1
        waiting = ", ".join(f"{f[0].name} ({f[1]})" for f in found) or "none"
        print(f"✓ {UNRELEASED}: fragments waiting: {waiting}")
        return 0
    if argv[:1] == ["unnumber"]:
        unnumber(ROOT, argv[argv.index("--base") + 1])
        return 0
    if argv[:1] == ["number"]:
        if errors:
            print("\n".join("✗ " + e for e in errors), file=sys.stderr)
            return 1
        base = argv[argv.index("--base") + 1] if "--base" in argv else None
        date = argv[argv.index("--date") + 1] if "--date" in argv else None
        new = number(ROOT, base, date)
        if new is None:
            print(f"{len(found)} fragment(s) of kind none wait for the next version", file=sys.stderr)
            return 0
        print(f"version={new}")
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
