"""The secrets of the repository's robots live in the environment main-only, limited to the branch main: only the jobs
that need one declare it, no job started by a pull request declares any environment, and the personal token once used
in place of the app's is read nowhere (MAINTENANCE.md, Maintainer's tasks, Secrets). Read from the workflows' text."""
import pathlib
import re
import unittest

WORKFLOWS = pathlib.Path(__file__).resolve().parent.parent / ".github" / "workflows"
ENVIRONMENT = "main-only"
DECLARING = {("fixes.yml", "open"), ("tidy.yml", "open"), ("links.yml", "links")}
PULL_REQUEST_EVENTS = {"pull_request", "pull_request_target", "pull_request_review", "pull_request_review_comment",
                       "issue_comment", "merge_group"}


def workflows():
    return sorted(WORKFLOWS.glob("*.yml"))


def on_block(text):
    m = re.search(r"(?m)^on:[ \t]*(.*)\n((?:[ \t]+.*\n|[ \t]*\n|#.*\n)*)", text)
    return m.group(1).split("#")[0], m.group(2)


def triggers(text):
    """The events of the `on:` block, written inline, as keys or as a list."""
    inline, block = on_block(text)
    return (set(re.findall(r"[a-z_]+", inline)) | set(re.findall(r"(?m)^  ([a-z_]+):", block))
            | set(re.findall(r"(?m)^  - ([a-z_]+)", block)))


def jobs(text):
    """Each job's name and text."""
    body = text[re.search(r"(?m)^jobs:\n", text).end():]
    parts = re.split(r"(?m)^  ([A-Za-z0-9_-]+):[ \t]*(?:#.*)?\n", body)
    return dict(zip(parts[1::2], parts[2::2]))


def declares_an_environment(job_text):
    """Any `environment` key of the job, whatever its form."""
    return re.search(r"(?m)^    ['\"]?environment['\"]?[ \t]*:", job_text) is not None


def environment(job_text):
    """The name of the job's environment when written plainly (`environment: x`, or `name: x` on a following line)."""
    m = re.search(r"(?m)^    environment:[ \t]*(?:#.*)?(?:\n[ \t]+#.*)*(?:\n[ \t]+name:[ \t]*)?([A-Za-z0-9_-]+)[ \t]*(?:#.*)?$",
                  job_text)
    return m and m.group(1)


def secrets_read(text):
    return set(re.findall(r"secrets\s*(?:\.\s*|\[\s*['\"])([A-Za-z0-9_]+)", text))


class SecretsOfTheEnvironment(unittest.TestCase):
    def test_the_helpers_read_the_workflows(self):
        text = (WORKFLOWS / "fixes.yml").read_text(encoding="utf-8")
        self.assertEqual(set(jobs(text)), {"find", "open"})
        self.assertIn("workflow_run", triggers(text))
        self.assertIn("pull_request", triggers((WORKFLOWS / "check.yml").read_text(encoding="utf-8")))
        self.assertEqual(environment(jobs((WORKFLOWS / "pages.yml").read_text(encoding="utf-8"))["deploy"]), "github-pages")

    def test_only_the_named_jobs_declare_the_environment(self):
        found = {(w.name, name) for w in workflows() for name, job in jobs(w.read_text(encoding="utf-8")).items()
                 if environment(job) == ENVIRONMENT}
        self.assertEqual(found, DECLARING)

    def test_a_secret_other_than_the_token_of_actions_is_read_only_there(self):
        for w in workflows():
            for name, job in jobs(w.read_text(encoding="utf-8")).items():
                for secret in secrets_read(job) - {"GITHUB_TOKEN"}:
                    with self.subTest(workflow=w.name, job=name, secret=secret):
                        self.assertEqual(environment(job), ENVIRONMENT)

    def test_no_secret_is_read_outside_a_job_or_passed_whole(self):
        for w in workflows():
            text = w.read_text(encoding="utf-8")
            with self.subTest(workflow=w.name):
                self.assertEqual(secrets_read(text[:re.search(r"(?m)^jobs:", text).start()]) - {"GITHUB_TOKEN"}, set())
                self.assertNotRegex(text, r"secrets\s*:\s*inherit|toJSON\(\s*secrets\s*\)")

    def test_no_job_started_by_a_pull_request_declares_an_environment(self):
        for w in workflows():
            text = w.read_text(encoding="utf-8")
            if triggers(text) & PULL_REQUEST_EVENTS:
                for name, job in jobs(text).items():
                    with self.subTest(workflow=w.name, job=name):
                        self.assertFalse(declares_an_environment(job))

    def test_no_pull_request_can_start_the_workflows_that_declare_it(self):
        names = {re.search(r"(?m)^name:[ \t]*(.+)$", w.read_text(encoding="utf-8")).group(1).strip(): w for w in workflows()}
        for w, _ in DECLARING:
            text = (WORKFLOWS / w).read_text(encoding="utf-8")
            with self.subTest(workflow=w):
                self.assertLessEqual(triggers(text), {"schedule", "workflow_dispatch", "workflow_run"})
                if "workflow_run" in triggers(text):
                    block = on_block(text)[1]
                    self.assertRegex(block, r"(?m)^    branches: \[main\]$")
                    for source in re.search(r"(?m)^    workflows: \[(.*)\]", block).group(1).split(","):
                        self.assertEqual(triggers(names[source.strip()].read_text(encoding="utf-8")) & PULL_REQUEST_EVENTS, set())

    def test_the_personal_token_is_read_nowhere(self):
        for w in workflows():
            with self.subTest(workflow=w.name):
                self.assertNotIn("DATA_FIXES_TOKEN", w.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
