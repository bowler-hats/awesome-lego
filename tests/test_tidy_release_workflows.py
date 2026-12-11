"""The jobs that can write in .github/workflows/tidy.yml and release.yml run no script of the repository: Tidy's job "open"
applies the patch of the job "tidy" only if it is a plain edit of Python files of scripts/ and tests/ or of PNG files of
media/ (README images excepted); Release tags and publishes through the organization's shared workflow, pinned, and its
job "follow" only sets the notes of earlier releases that the job "notes" built. The check is read from the workflow itself
and run in a scratch repository against a sound patch and hostile ones. Needs bash and git."""
import os
import pathlib
import re
import shutil
import subprocess
import tempfile
import unittest

WORKFLOWS = pathlib.Path(__file__).resolve().parent.parent / ".github" / "workflows"
STEP = "Check the patch, then apply it"
PNG = b"\x89PNG\r\n\x1a\n" + bytes(range(256)) * 4


def step_script(workflow, step):
    """The `run: |` block of the step named `step`, as written in the workflow."""
    lines = (WORKFLOWS / workflow).read_text(encoding="utf-8").splitlines()
    i = next(k for k, l in enumerate(lines) if l.strip().startswith("- name: " + step))
    j = next(k for k in range(i, len(lines)) if lines[k].strip() == "run: |")
    ind = len(lines[j + 1]) - len(lines[j + 1].lstrip())
    out = []
    for l in lines[j + 1:]:
        if l.strip() and len(l) - len(l.lstrip()) < ind:
            break
        out.append(l[ind:])
    return "\n".join(out) + "\n"


def job(workflow, name):
    """The text of one job of the workflow."""
    y = (WORKFLOWS / workflow).read_text(encoding="utf-8")
    m = re.search(rf"(?m)^  {name}:\n((?:    .*\n|\s*\n|  #.*\n)+)", y)
    return m.group(1)


def run_lines(text):
    """The lines of the run: blocks of a job."""
    out, ind = [], None
    for l in text.splitlines():
        if l.strip() == "run: |":
            ind = len(l) - len(l.lstrip()) + 2
        elif ind is not None and (not l.strip() or len(l) - len(l.lstrip()) >= ind):
            out.append(l)
        else:
            ind = None
            if l.strip().startswith("run: "):
                out.append(l.strip()[5:])
    return out


@unittest.skipUnless(shutil.which("git") and shutil.which("bash") and shutil.which("iconv"), "needs git, bash and iconv")
class TidyPatchCheck(unittest.TestCase):
    def setUp(self):
        self.d = pathlib.Path(tempfile.mkdtemp())
        self.repo, self.tmp = self.d / "repo", self.d / "tmp"
        for f, data in {"scripts/a.py": b"import os\nprint(1)\n", "tests/test_a.py": b"import sys\n", "media/logos/x.png": PNG,
                        "media/site-preview.png": PNG, "data/x.toml": b"a = 1\n", "README.md": b"# A\n"}.items():
            (self.repo / f).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / f).write_bytes(data)
        (self.tmp / "tidy").mkdir(parents=True)
        self.git("init", "-q")
        self.git("add", "-A")
        self.git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "base")

    def tearDown(self):
        shutil.rmtree(self.d)

    def git(self, *a):
        return subprocess.run(["git", *a], cwd=self.repo, check=True, capture_output=True).stdout

    def patch(self, change):
        """The patch of `change`, as the job "tidy" hands it over (git diff --binary); the tree is reset after."""
        change(self.repo)
        self.git("add", "-A")
        p = self.git("diff", "--cached", "--binary")
        self.git("reset", "-q", "--hard")
        self.git("clean", "-qfdx")
        return p

    def run_check(self, patch):
        (self.tmp / "tidy" / "tidy.patch").write_bytes(patch)
        (self.tmp / "tidy" / "tidy.md").write_text("- scripts/a.py: unused import\n", encoding="utf-8")
        env = dict(os.environ, TIDY=str(self.tmp / "tidy"), RUNNER_TEMP=str(self.tmp))
        r = subprocess.run(["bash", "-c", step_script("tidy.yml", STEP)], cwd=self.repo, env=env, capture_output=True, text=True)
        return r.returncode, r.stdout + r.stderr, self.git("status", "--porcelain", "--untracked-files=all").decode()

    def test_code_and_images_are_applied_and_shown(self):
        def change(r):
            (r / "scripts/a.py").write_text("print(1)\n", encoding="utf-8")
            (r / "media/logos/x.png").write_bytes(PNG[:-10])
        code, out, status = self.run_check(self.patch(change))
        self.assertEqual(code, 0, out)
        self.assertEqual(status, " M media/logos/x.png\n M scripts/a.py\n")
        self.assertIn("scripts/a.py", (self.tmp / "body.md").read_text(encoding="utf-8"))

    def hostile(self, change):
        code, out, status = self.run_check(self.patch(change))
        self.assertNotEqual(code, 0, out)
        self.assertEqual(status, "", "the tree was changed before the patch was refused")
        self.assertIn("::error::", out)

    def test_the_readme_images_are_refused(self):
        self.hostile(lambda r: (r / "media/site-preview.png").write_bytes(PNG[:-10]))

    def test_other_paths_are_refused(self):
        self.hostile(lambda r: (r / "data/x.toml").write_text("a = 2\n"))
        self.hostile(lambda r: (r / "README.md").write_text("# B\n"))

    def test_a_binary_change_of_code_is_refused(self):
        self.hostile(lambda r: (r / "scripts/a.py").write_bytes(b"\x00\x01binary\x00"))

    def test_a_new_file_a_deletion_a_link_and_a_mode_are_refused(self):
        self.hostile(lambda r: (r / "scripts/b.py").write_text("x = 1\n"))
        self.hostile(lambda r: (r / "tests/test_a.py").unlink())
        self.hostile(lambda r: ((r / "scripts/a.py").unlink(), os.symlink("../README.md", r / "scripts/a.py")))
        self.hostile(lambda r: os.chmod(r / "scripts/a.py", 0o755))

    def test_a_tracked_link_retargeted_and_other_folders_are_refused(self):
        os.symlink("../README.md", self.repo / "scripts/link.py")
        self.git("add", "-A")
        self.git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "link")
        self.hostile(lambda r: ((r / "scripts/link.py").unlink(), os.symlink("../data/x.toml", r / "scripts/link.py")))
        (self.repo / ".github").mkdir()
        (self.repo / ".github/x.py").write_text("x = 1\n")
        self.git("add", "-A")
        self.git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "github")
        self.hostile(lambda r: (r / ".github/x.py").write_text("x = 2\n"))

    def test_the_check_holds_no_token(self):
        block = job("tidy.yml", "open")
        block = block[block.index("- name: " + STEP):]
        block = block[:block.index("\n      - ", 1)]
        self.assertNotRegex(block, r"secrets\.|GH_TOKEN|GITHUB_TOKEN|steps\.app|github\.token")


@unittest.skipUnless(shutil.which("bash"), "needs bash")
class ReleaseSteps(unittest.TestCase):
    """The step of the job "follow", run with a fake gh that logs its arguments, against what the job "notes" hands over."""

    def setUp(self):
        self.d = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.d)
        (self.d / "bin").mkdir()
        (self.d / "notes" / "notes").mkdir(parents=True)
        gh = self.d / "bin" / "gh"
        gh.write_text('#!/bin/sh\necho "gh $*" >> "$LOG"\nexit 0\n')
        gh.chmod(0o755)

    def run_step(self, step, stale=""):
        n = self.d / "notes"
        (n / "stale.txt").write_text(stale)
        for t in stale.split():
            (n / "notes" / f"{t}.md").write_text("old\n")
        log = self.d / "log"
        log.write_text("")
        env = dict(os.environ, PATH=f"{self.d / 'bin'}:{os.environ['PATH']}", NOTES=str(n), LOG=str(log), GH_REPO="o/r")
        r = subprocess.run(["bash", "-c", step_script("release.yml", step)], env=env, capture_output=True, text=True)
        return r.returncode, r.stdout + r.stderr, log.read_text()

    def test_earlier_notes_are_set_and_names_checked(self):
        code, out, log = self.run_step("Notes of earlier releases follow CHANGELOG.md", stale="v4.10\nv4.15.1\n")
        self.assertEqual(code, 0, out)
        self.assertEqual(log.count("gh release edit"), 2)
        self.assertIn(f"gh release edit v4.15.1 --notes-file {self.d}/notes/notes/v4.15.1.md", log)
        code, out, log = self.run_step("Notes of earlier releases follow CHANGELOG.md", stale="v4.10\n--repo=x\n")
        self.assertNotEqual(code, 0)
        self.assertIn("::error::", out)

    def test_nothing_stale_sets_nothing(self):
        code, out, log = self.run_step("Notes of earlier releases follow CHANGELOG.md")
        self.assertEqual(code, 0, out)
        self.assertEqual(log, "")


class VersionIsTheSharedWorkflow(unittest.TestCase):
    """Rule 7: the tag and the immutable release come from the organization's workflow, at a pinned commit."""

    def test_the_call_is_pinned_and_holds_the_one_right_it_needs(self):
        y = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        self.assertRegex(y, r"(?m)^permissions: \{\}$")
        self.assertRegex(y, r"(?m)^    uses: bowler-hats/\.github/\.github/workflows/version\.yml@[0-9a-f]{40} # v\d+\.\d+\.\d+$")
        self.assertEqual(re.findall(r"(?m)^      (\w[\w-]*: \w+)", job("release.yml", "version")), ["contents: write"])
        self.assertNotIn("steps:", job("release.yml", "version"))

    def test_only_main_pushes_start_it(self):
        y = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        self.assertIn("push:\n    branches: [main]", y)
        self.assertNotIn("workflow_dispatch", y)  # the shared workflow refuses anything but a push to the default branch

    def test_the_files_changie_writes_are_the_ones_it_reads(self):
        config = (WORKFLOWS.parent.parent / ".changie.yaml").read_text(encoding="utf-8")
        self.assertIn("versionFormat: '## {{.Version}} (", config)  # the version carries its v, as the file name does
        names = sorted(p.name for p in (WORKFLOWS.parent.parent / ".changes").glob("*.md") if p.name != "header.tpl.md")
        self.assertTrue(names and all(re.fullmatch(r"v\d+\.\d+\.\d+\.md", n) for n in names), names)
        version = (WORKFLOWS.parent.parent / "VERSION").read_text(encoding="utf-8").strip()
        self.assertTrue((WORKFLOWS.parent.parent / ".changes" / f"v{version}.md").is_file())


class WritingJobsRunNoScriptOfTheRepository(unittest.TestCase):
    def test_tidy_open_and_release_follow_run_no_script(self):
        for workflow, name in (("tidy.yml", "open"), ("release.yml", "follow")):
            text = job(workflow, name)
            self.assertIn("contents: write", text, workflow)
            # comments and single-quoted texts aside; a double-quoted text counts unless it substitutes nothing
            commands = "\n".join(re.sub(r"\"[^\"$`]*\"", "", re.sub(r"'[^']*'|(^|\s)#.*", "", l)) for l in run_lines(text))
            self.assertNotRegex(commands, r"\b(python3?|bash|sh|node|npx|npm|pip|make|source)\b|(^|[\s(\"])\.?/?(scripts|tests|tools|dev)/\S+|\$\(\s*\.|`", f"{workflow}, job {name}")
            for uses in re.findall(r"uses:\s*(\S+)", text):  # pinned third-party actions only: no local action, no image
                self.assertRegex(uses, r"^[\w.-]+/[\w./-]+@[0-9a-f]{40}$", f"{workflow}, job {name}")

    def test_the_scripts_run_in_jobs_that_cannot_write(self):
        for workflow, name in (("tidy.yml", "tidy"), ("release.yml", "notes")):
            text = job(workflow, name)
            self.assertIn("scripts/", text)
            self.assertNotIn(": write", text, f"{workflow}, job {name}")

    def test_follow_sets_notes_without_a_checkout(self):
        self.assertNotIn("actions/checkout", job("release.yml", "follow"))


if __name__ == "__main__":
    unittest.main()
