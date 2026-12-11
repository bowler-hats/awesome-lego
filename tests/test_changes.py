"""Fragments of .changes/unreleased/ and the number written in the pull request (scripts/changes.py with changie,
scripts/pret.sh, workflow Check); generated files required up to date (scripts/build.py). Each check fails on a planted
defect. The tests that run changie fetch it through scripts/changie.sh (pinned version and checksum)."""
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import build  # noqa: E402
import changes  # noqa: E402

GOOD = {
    "plain.yaml": "kind: minor\nbody: Website, two sentences.\ntime: 2026-12-10T08:00:00Z\n",
    "single.yaml": "kind: patch\nbody: 'Data: the entry''s address moved. Feed: `@types/node`, `<name>`.'\ntime: 2026-12-10T08:00:00.12Z\n",
    "double.yaml": 'kind: none\nbody: "Automation: one."\n',
    "block.yaml": "kind: major\nbody: |-\n  Data: a new format,\n  on two lines.\ntime: 2026-12-10T08:00:00+01:00\ncustom:\n  series: 'v5: the new series.'\n",
}
BAD = {
    "kind.yaml": "kind: huge\nbody: 'Data: x.'\n",
    "nobody.yaml": "kind: minor\n",
    "paragraphs.yaml": "kind: minor\nbody: |-\n  One.\n\n  Two.\n",
    "heading.yaml": "kind: minor\nbody: '# Heading'\n",
    "mention.yaml": "kind: minor\nbody: 'Thanks @someone.'\n",
    "html.yaml": "kind: minor\nbody: 'A <b> tag.'\n",
    "series.yaml": "kind: minor\nbody: 'Data: x.'\ncustom:\n  series: 'No.'\n",
    "noseries.yaml": "kind: major\nbody: 'Data: x.'\n",
    "unknown.yaml": "kind: minor\nbody: 'Data: x.'\ncolour: red\n",
    "colon.yaml": "kind: minor\nbody: Data: x.\n",
    "quote.yaml": "kind: minor\nbody: 'Data: x.\n",
    "time.yaml": "kind: minor\nbody: 'Data: x.'\ntime: yesterday\n",
    "twice.yaml": "kind: minor\nkind: patch\nbody: 'Data: x.'\n",
    "Bad Name.yaml": "kind: minor\nbody: 'Data: x.'\n",
    "note.md": "kind: minor\nbody: 'Data: x.'\n",
}


class Fragments(unittest.TestCase):
    def write(self, files):
        d = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, d)
        for name, text in files.items():
            (d / name).write_text(text, encoding="utf-8")
        return d

    def test_the_forms_changie_writes_are_read(self):
        found, errors = changes.fragments(self.write(GOOD))
        self.assertEqual(errors, [])
        got = {f[0].name: f[1:] for f in found}
        self.assertEqual(got["single.yaml"], ("patch", "", "Data: the entry's address moved. Feed: `@types/node`, `<name>`."))
        self.assertEqual(got["block.yaml"], ("major", "v5: the new series.", "Data: a new format, on two lines."))
        self.assertEqual(got["double.yaml"][0], "none")

    def test_defects_are_refused(self):
        _, errors = changes.fragments(self.write(BAD))
        self.assertEqual(sorted(e.split(":")[0].rsplit("/", 1)[1] for e in errors), sorted(BAD))

    def test_a_folder_and_two_major_fragments_are_refused(self):
        d = self.write({"a.yaml": GOOD["block.yaml"], "b.yaml": GOOD["block.yaml"]})
        (d / "x.yaml").mkdir()
        _, errors = changes.fragments(d)
        self.assertTrue(any("a fragment is a file" in e for e in errors))
        self.assertTrue(any("2 major fragments" in e for e in errors))

    def test_a_byte_order_mark_and_the_keep_file_pass(self):
        d = self.write({"bom.yaml": "﻿" + GOOD["plain.yaml"], ".gitkeep": ""})
        self.assertEqual(changes.fragments(d)[1], [])

    def test_the_longest_body_allowed_passes(self):
        ok = "x" * build.CHANGELOG_MAX
        self.assertEqual(changes.fragments(self.write({"a.yaml": f"kind: minor\nbody: '{ok}'\n"}))[1], [])
        self.assertEqual(len(changes.fragments(self.write({"a.yaml": f"kind: minor\nbody: '{ok}x'\n"}))[1]), 1)


class PullRequest(unittest.TestCase):
    def test_content_without_a_fragment_fails_except_for_renovate(self):
        self.assertEqual(len(changes.pull_request({"data/shops.toml"}, False)[0]), 1)
        self.assertEqual(changes.pull_request({"data/shops.toml"}, False, "renovate/x")[0], [])
        self.assertEqual(len(changes.pull_request({"data/shops.toml"}, False, "renovate/x")[1]), 1)
        self.assertEqual(changes.pull_request({"data/shops.toml"}, True), ([], []))
        self.assertEqual(changes.pull_request({"MAINTENANCE.md", "tests/x.py"}, False), ([], []))

    def test_what_the_website_serves(self):
        self.assertTrue(changes.served(["site-src/app.js"]))
        self.assertTrue(changes.served(["media/logo.png"]))
        self.assertFalse(changes.served(["media/site-preview.png", "README.md", "scripts/tidy.py"]))


class GeneratedFiles(unittest.TestCase):
    def test_an_error_except_on_a_draft(self):
        self.assertEqual(build.out_of_date([], ""), ([], []))
        self.assertEqual(len(build.out_of_date(["README.md"], "")[0]), 1)
        errors, warnings = build.out_of_date(["README.md", "full-list.md"], "draft")
        self.assertEqual((errors, len(warnings)), ([], 2))

    def test_both_headings_of_the_changelog_are_read(self):
        text = "# v5.x — S.\n\n## v5.0.0 (2026-12-10)\nNew.\n\n# v4.x — T.\n\n## v4.15 — 2026-12-05\nOld.\n"
        self.assertEqual([(v, a or b) for v, a, b, _ in build.SECTION.findall(text)], [("5.0.0", "2026-12-10"), ("4.15", "2026-12-05")])
        self.assertEqual(build.changelog_long(text.replace("New.", "y" * (build.CHANGELOG_MAX + 1))), [f"v5.0.0: {build.CHANGELOG_MAX + 1} characters"])


@unittest.skipUnless(shutil.which("git") and shutil.which("curl"), "needs git, and curl for changie")
class Numbering(unittest.TestCase):
    """A small repository with this one's scripts and changie configuration: main, then a branch."""

    def setUp(self):
        self.root = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.root)
        for f in ("scripts/changes.py", "scripts/build.py", "scripts/changie.sh", ".changie.yaml", ".changes/header.tpl.md"):
            (self.root / f).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / f, self.root / f)
        (self.root / ".changes/unreleased").mkdir()
        (self.root / ".changes/unreleased/.gitkeep").write_text("", encoding="utf-8")
        (self.root / ".changes/v4.15.0.md").write_text("## v4.15 — 2026-12-05\nOld.\n", encoding="utf-8")
        (self.root / "VERSION").write_text("4.15\n", encoding="utf-8")
        (self.root / "site-src").mkdir()
        (self.root / "site-src/style.css").write_text("a{}\n", encoding="utf-8")
        self.changie("merge")
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.email", "t@example.com")
        self.git("config", "user.name", "t")
        self.commit("main")
        self.git("checkout", "-q", "-b", "pr")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.root, capture_output=True, text=True, check=True).stdout

    def changie(self, *args):
        return subprocess.run(["bash", "scripts/changie.sh", *args], cwd=self.root, capture_output=True, text=True, check=True)

    def changes(self, *args, env=None):
        r = subprocess.run([sys.executable, "scripts/changes.py", *args], cwd=self.root, capture_output=True, text=True,
                           env={**os.environ, **(env or {})}, timeout=300)
        return r.returncode, r.stdout + r.stderr

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def fragment(self, name, text):
        (self.root / ".changes/unreleased" / name).write_text(text, encoding="utf-8")
        self.commit(name)

    def number(self):
        code, out = self.changes("number", "--base", "main")
        self.assertEqual(code, 0, out)
        self.commit("number")
        return out

    def check(self, *more):
        return self.changes("check", "--base", "main", *more)

    def test_a_branch_is_numbered_and_checked(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        code, out = self.check("--draft")
        self.assertEqual(code, 0, out)
        self.assertIn("not numbered yet: its merge gives v4.16.0", out)
        code, out = self.check()
        self.assertEqual(code, 1)  # ready without its number
        self.assertIn("version=4.16.0", self.number())
        self.assertEqual((self.root / "VERSION").read_text(encoding="utf-8"), "4.16.0\n")
        self.assertIn("## v4.16.0 (", (self.root / "CHANGELOG.md").read_text(encoding="utf-8"))
        self.assertEqual([p.name for p in (self.root / ".changes/unreleased").iterdir()], [".gitkeep"])
        self.assertEqual(self.check(), (0, f"✓ {changes.UNRELEASED}: fragments waiting: none\n"))
        self.assertEqual(self.changes("number", "--base", "main")[1], "version=4.16.0\n")  # numbered already: unchanged
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_a_number_written_by_hand_is_refused(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        self.number()
        (self.root / "VERSION").write_text("4.99.0\n", encoding="utf-8")
        self.commit("by hand")
        code, out = self.check()
        self.assertEqual(code, 1)
        self.assertIn("differs from the one its fragments give", out)

    def test_a_number_without_fragment_is_refused(self):
        (self.root / "VERSION").write_text("4.16.0\n", encoding="utf-8")
        self.commit("by hand")
        self.assertEqual(self.check()[0], 1)

    def test_a_website_change_without_fragment_gives_a_patch(self):
        (self.root / "site-src/style.css").write_text("b{}\n", encoding="utf-8")
        self.commit("css")
        code, out = self.check("--draft")
        self.assertIn("without a fragment", out)  # site-src/ is content: an error for a person's branch
        self.assertEqual(code, 1)
        self.assertEqual(self.changes("check", "--base", "main", "--draft", env={"BRANCH": "renovate/x"})[0], 0)
        self.assertIn("version=4.15.1", self.number())
        self.assertIn(changes.SITE_ONLY, (self.root / "CHANGELOG.md").read_text(encoding="utf-8"))
        # the notes of the version, where the organization's release workflow reads them: .changes/vX.Y.Z.md, heading first
        self.assertTrue((self.root / ".changes/v4.15.1.md").read_text(encoding="utf-8").startswith("## v4.15.1 ("))
        self.assertEqual(self.changes("check", "--base", "main", env={"BRANCH": "renovate/x"})[0], 0)

    def test_fragments_of_kind_none_wait_then_are_cited(self):
        self.fragment("n.yaml", GOOD["double.yaml"])
        self.assertEqual(self.changes("number", "--base", "main"), (0, "1 fragment(s) of kind none wait for the next version\n"))
        self.assertEqual(self.check(), (0, f"✓ {changes.UNRELEASED}: fragments waiting: n.yaml (none)\n"))
        self.fragment("p.yaml", GOOD["single.yaml"])
        self.number()
        self.assertIn("Automation: one.", (self.root / "CHANGELOG.md").read_text(encoding="utf-8"))

    def test_a_major_opens_a_series_above_the_one_it_ends(self):
        self.fragment("m.yaml", GOOD["block.yaml"])
        self.assertIn("version=5.0.0", self.number())
        text = (self.root / "CHANGELOG.md").read_text(encoding="utf-8")
        self.assertLess(text.index("# v5.x — v5: the new series."), text.index("## v5.0.0 ("))
        self.assertLess(text.index("## v5.0.0 ("), text.index("# v4.x — "))
        self.assertLess(text.index("# v4.x — "), text.index("## v4.15 — "))
        self.assertEqual(self.check()[0], 0)

    def test_the_number_is_taken_back_and_written_again_when_main_moves(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        self.number()
        self.git("checkout", "-q", "main")
        self.fragment("other.yaml", GOOD["single.yaml"])
        self.changes("number")
        self.commit("v4.15.1 on main")
        self.git("checkout", "-q", "pr")
        base = self.git("merge-base", "main", "pr").strip()
        self.assertEqual(self.changes("unnumber", "--base", base)[0], 0)
        self.assertEqual((self.root / "VERSION").read_text(encoding="utf-8"), "4.15\n")
        self.assertTrue((self.root / ".changes/unreleased/a.yaml").exists())
        self.commit("taken back")
        self.git("merge", "-q", "--no-edit", "main")
        self.assertIn("version=4.16.0", self.number())
        self.assertEqual(self.check()[0], 0)

    def test_a_fragment_removed_by_hand_does_not_come_back(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        (self.root / ".changes/unreleased/a.yaml").unlink()
        self.commit("removed")
        self.fragment("b.yaml", GOOD["single.yaml"])
        self.assertIn("version=4.15.1", self.number())
        self.assertEqual(self.check()[0], 0)
        self.assertNotIn("Website, two sentences.", (self.root / "CHANGELOG.md").read_text(encoding="utf-8"))

    def test_a_renamed_fragment_is_numbered_under_its_new_name(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        self.git("mv", ".changes/unreleased/a.yaml", ".changes/unreleased/b.yaml")
        self.commit("renamed")
        self.assertIn("version=4.16.0", self.number())
        self.assertEqual(self.check()[0], 0)

    def test_a_fragment_from_main_changed_on_the_branch_is_replayed(self):
        self.git("checkout", "-q", "main")
        self.fragment("n.yaml", GOOD["double.yaml"])  # of kind none: waits on main
        self.git("checkout", "-q", "pr")
        self.git("merge", "-q", "--no-edit", "main")
        (self.root / ".changes/unreleased/n.yaml").write_text(GOOD["plain.yaml"], encoding="utf-8")
        self.commit("now a minor")
        self.assertIn("version=4.16.0", self.number())
        self.assertEqual(self.check()[0], 0)

    def test_the_merge_check_runs_on_replays_the_number(self):
        self.fragment("a.yaml", GOOD["plain.yaml"])
        self.number()
        self.git("checkout", "-q", "--detach", "main")
        self.git("merge", "-q", "--no-ff", "--no-edit", "pr")  # as GitHub builds it: main first, the fragment gone on both sides
        self.assertEqual(self.changes("check", "--base", "HEAD^1")[0], 0)

    def old_names_on_main(self):
        """main keeps the names before AL-132 (.changes/4.15.0.md); the branch starts from it."""
        self.git("checkout", "-q", "main")
        self.git("mv", ".changes/v4.15.0.md", ".changes/4.15.0.md")
        self.commit("old names on main")
        self.git("checkout", "-q", "-B", "pr")

    def test_a_base_with_the_old_names_and_a_branch_with_the_new_ones_passes(self):
        self.old_names_on_main()
        self.git("mv", ".changes/4.15.0.md", ".changes/v4.15.0.md")
        self.commit("renamed")
        self.fragment("a.yaml", GOOD["plain.yaml"])
        code, out = self.check("--draft")
        self.assertEqual(code, 0, out)
        self.assertIn("not numbered yet: its merge gives v4.16.0", out)

    def test_a_branch_numbered_on_a_main_with_the_old_names(self):
        self.old_names_on_main()
        self.fragment("a.yaml", GOOD["plain.yaml"])
        self.assertIn("version=4.16.0", self.number())
        self.assertTrue((self.root / ".changes/v4.16.0.md").exists())
        self.assertTrue((self.root / ".changes/v4.15.0.md").exists())
        self.assertFalse((self.root / ".changes/4.15.0.md").exists())
        self.assertEqual(self.check()[0], 0)


if __name__ == "__main__":
    unittest.main()
