#!/usr/bin/env bash
# A pull request taken to main, numbered before its merge (MAINTENANCE.md, section Versions):
#   scripts/pret.sh <number> [--no-merge] [--approved]
# Run by a session, in the cloud or on a local computer (ready: `gh pr ready`, or the call the cloud's proxy gives where
# GraphQL does not pass; changie on Linux and macOS, scripts/changie.sh), in a clone of this repository, on the branch of
# the pull request, its work committed and pushed; a pull request from a fork is first carried into a branch of this
# repository, its commits kept.
# In order:
#  1. waits while another pull request is in flight (ready, numbered and its checks running), up to 30 minutes;
#  2. brings the branch up to date with main by a merge (never a rebase: no forced push); a conflict stops it;
#  3. writes the number (scripts/changes.py number: changie), the generated files (scripts/build.py) and, when it can,
#     the README image (scripts/readme_image.py; a stale image only warns), in one commit, and pushes it;
#  4. marks the pull request ready, waits for every check of its head (Check replays the number), the organization's
#     guard included: its judge (`juge`) is not asked on a draft, so it runs again once after the switch to ready; still
#     red alone, it objects or waits for the owner's signature: the approval link is printed (exit 3);
#  5. merges it by squash on the tested head, after checking that main has not moved (otherwise back to 2).
# A pull request whose body starts its sensitive line ("**Sensitive:") merges only with --approved, given once the
# maintainer's word is in the session's thread; --no-merge stops after 4. Prints what it waited for and how often main
# moved under it (the measure of collisions).
set -euo pipefail
n=${1:?usage: scripts/pret.sh <pull request number> [--no-merge] [--approved]}
shift
merge=true approved=false
for a in "$@"; do
  case "$a" in
    --no-merge) merge=false ;;
    --approved) approved=true ;;
    *) echo "unknown option $a" >&2; exit 2 ;;
  esac
done
cd "$(git rev-parse --show-toplevel)"
repo=$(sed -n 's/^REPO = "\([^"]*\)".*/\1/p' scripts/build.py)   # the repository, written there once (tests/test_build.py checks this reading)
[ -n "$repo" ] || { echo "REPO not found in scripts/build.py" >&2; exit 1; }
t0=$SECONDS waited=0 moved=0
generated='README\.md|full-list\.md|\.github/ISSUE_TEMPLATE/add-resource\.yml|media/site-preview(-dark)?\.png'   # written by scripts/build.py and readme_image.py
api() { gh api "$@"; }
fetch() {   # named refspecs: a clone made for one branch (--single-branch) has no origin/<branch> otherwise
  local specs=() b
  for b in "$@"; do specs+=("+refs/heads/$b:refs/remotes/origin/$b"); done
  git fetch -q origin "${specs[@]}"
}
pr() { api "repos/$repo/pulls/$n" --jq "$1"; }
before_after() {   # the page of the shared before/after for this head, when there is one, for the session to show; never stops the script
  local name found=""
  for name in before-after.html before-after-to-check.html; do
    found=$(api "repos/$repo/actions/artifacts?name=$name&per_page=100" --jq "[.artifacts[] | select(.workflow_run.head_sha == \"$head\" and (.expired | not))] | max_by(.id) // empty | \"\(.workflow_run.id)/artifacts/\(.id)\"" 2>/dev/null) || continue
    [ -z "$found" ] || echo "before and after of what is displayed ($name): https://github.com/$repo/actions/runs/$found"
  done
}

[ "$(pr .state)" = open ] || { echo "#$n is not open" >&2; exit 1; }
[ "$(pr .head.repo.full_name)" = "$repo" ] || { echo "#$n comes from a fork: its branch cannot be pushed from here" >&2; exit 1; }
ref=$(pr .head.ref)
[ "$(git rev-parse --abbrev-ref HEAD)" = "$ref" ] || { echo "check out the branch $ref first" >&2; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "commit or set aside the changes first" >&2; exit 1; }
fetch "$ref" main
git merge-base --is-ancestor "origin/$ref" HEAD \
  || { echo "the branch on GitHub has commits this clone lacks: git merge origin/$ref first" >&2; exit 1; }
body=$(pr .body)   # read whole first: a pipe cut short by head would fail under pipefail
if printf '%s\n' "$body" | sed -n 1,6p | grep -q '^\*\*Sensitive:' && $merge && ! $approved; then
  echo "#$n is sensitive: run it with --no-merge, or with --approved once the maintainer has said so" >&2; exit 1
fi

# 1. one pull request in flight at a time: another one ready, numbered (VERSION differs from main's) and whose checks
#    still run is about to merge; one left red, or green and not merged, does not hold the others
main_version=$(git show origin/main:VERSION | tr -d '[:space:]')
while :; do
  busy=""
  others=$(api "repos/$repo/pulls?state=open&per_page=100" --jq ".[] | select(.draft | not) | select(.number != $n) | \"\(.number) \(.head.sha)\"")
  while read -r o sha; do
    [ -n "$o" ] || continue
    v=$(api "repos/$repo/contents/VERSION?ref=$sha" --jq .content | base64 --decode | tr -d '[:space:]')
    [ "$v" != "$main_version" ] || continue
    running=$(api "repos/$repo/commits/$sha/check-runs?per_page=100" --jq '[.check_runs[] | select(.status != "completed")] | length')
    [ "$running" = 0 ] || busy="$busy #$o"
  done <<< "$others"
  [ -z "$busy" ] && break
  [ $(( SECONDS - t0 )) -lt 1800 ] || { echo "still in flight after 30 minutes:$busy; nothing done" >&2; exit 1; }
  echo "waiting for$busy"; waited=$(( waited + 1 )); sleep 30
  fetch main; main_version=$(git show origin/main:VERSION | tr -d '[:space:]')
done

while :; do
  # 2. up to date with main: a number written against an older main is taken back first, a conflict in the generated
  #    files takes main's side (written again in 3), any other conflict stops it
  fetch main
  if ! git merge-base --is-ancestor origin/main HEAD; then
    mb=$(git merge-base origin/main HEAD)
    if [ "$(git show "$mb:VERSION" | tr -d '[:space:]')" != "$(tr -d '[:space:]' < VERSION)" ]; then
      python3 scripts/changes.py unnumber --base "$mb"
      git add -A -- VERSION CHANGELOG.md .changes
      git commit -q -m "Number taken back: main moved"
    fi
    if ! git merge --no-edit -q origin/main; then
      left=$(git diff --name-only --diff-filter=U | grep -vxE "$generated" || true)
      if [ -n "$left" ]; then git merge --abort; echo "conflict with main in: $left; resolve it by a merge, then run again" >&2; exit 1; fi
      conflicted=$(git diff --name-only --diff-filter=U)
      xargs git checkout -q origin/main -- <<< "$conflicted"
      xargs git add -- <<< "$conflicted"
      git commit -q --no-edit
    fi
  fi
  base=$(git rev-parse origin/main)
  mine=$(git merge-base origin/main HEAD)
  if [ "$(git show "$base:VERSION" | tr -d '[:space:]')" != "$(tr -d '[:space:]' < VERSION)" ]; then
    python3 scripts/changes.py unnumber --base "$mine"   # numbered on main as it is: written again below, the same unless a fragment changed
  fi
  # 3. the number and the files it writes
  python3 scripts/changes.py number --base "$base" | tee "${RUNNER_TEMP:-/tmp}/pret-version.txt"
  python3 scripts/build.py
  if ! git diff --quiet -- VERSION; then
    { python3 scripts/build.py --site-only > /dev/null && python3 scripts/readme_image.py; } \
      || echo "! README image not taken: it warns until the next version takes it (decision of 25/11/2026)"
  fi
  git add -A -- VERSION CHANGELOG.md .changes README.md full-list.md .github/ISSUE_TEMPLATE/add-resource.yml media/site-preview.png media/site-preview-dark.png
  if ! git diff --cached --quiet; then
    git commit -q -m "Number: v$(tr -d '[:space:]' < VERSION)"
  fi
  since=$(python3 -c 'import time; print(time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(time.time() - 5)))') triggered=false   # a few seconds for the clocks
  [ "$(pr .head.sha)" = "$(git rev-parse HEAD)" ] || triggered=true
  git push -q origin "HEAD:$ref"
  head=$(git rev-parse HEAD)
  # 4. ready, then every check of the head; after a push or the switch to ready, a Check run started since then
  asked=false   # the guard's judge rerun, once per head
  if [ "$(pr .draft)" = true ]; then
    why=$(gh pr ready "$n" -R "$repo" 2>&1) || api -X POST "repos/$repo/pulls/$n/ccr/ready_for_review" > /dev/null ||
      { echo "pull request $n not marked ready: $why" >&2; exit 1; }
    triggered=true
  fi
  if $triggered; then
    until [ "$(api "repos/$repo/commits/$head/check-runs?check_name=check&per_page=100" --jq "[.check_runs[] | select(.started_at >= \"$since\")] | length")" != 0 ]; do
      [ $(( SECONDS - t0 )) -lt 3600 ] || { echo "no Check run started on $head" >&2; exit 1; }
      sleep 10
    done
  fi
  while :; do
    # every check completed, and the newest `check` started after the newest `tests`: a run cancelled by the next one (a
    # push, then the switch to ready, on the same head) still runs its `check`, which fails, before the next run's exists;
    # the guard's two jobs are expected too
    until [ "$(api "repos/$repo/commits/$head/check-runs?per_page=100" --jq '.check_runs as $r
      | ([$r[] | select(.name == "check") | .started_at] | max) as $c | ([$r[] | select(.name == "tests") | .started_at] | max) as $t
      | (["garde", "juge"] - [$r[].name] | length) == 0 and ([$r[] | select(.status != "completed")] | length) == 0 and ($t == null or ($c != null and $c >= $t))')" = true ]; do
      [ $(( SECONDS - t0 )) -lt 3600 ] || { echo "checks still running after an hour" >&2; exit 1; }
      sleep 15
    done
    # the newest run of each check counts (a run cancelled by the next one does not)
    bad=$(api "repos/$repo/commits/$head/check-runs?per_page=100" --jq '[.check_runs | group_by(.name)[] | max_by(.started_at)
      | select(.conclusion | IN("success", "skipped", "neutral") | not) | .name] | join(", ")')
    { [ "$bad" = juge ] && ! $asked; } || break
    job=$(api "repos/$repo/commits/$head/check-runs?check_name=juge&per_page=100" --jq '[.check_runs[].id] | max')
    # the judge says so itself when it was not asked because the pull request was a draft (an earlier run of this script
    # may have marked it ready)
    unasked=$(api "repos/$repo/check-runs/$job/annotations?per_page=50" --jq 'any(.[]; .title == "garde juge" and ((.message // "") | test("^(judged|sensitive) draft: not asked yet")))')
    [ "$unasked" = true ] || break
    asked=true
    until why=$(api -X POST "repos/$repo/actions/jobs/$job/rerun" 2>&1); do
      # GitHub refuses while another job of the same run still runs
      [[ "$why" == *"already running"* ]] || { echo "the guard's judge not started again: $why" >&2; exit 1; }
      [ $(( SECONDS - t0 )) -lt 3600 ] || { echo "the guard's judge could not start again on $head" >&2; exit 1; }
      sleep 15
    done
    echo "the guard's judge runs again, now that the pull request is ready"
    # a failed or empty reading is not a new run: wait for another number
    until new=$(api "repos/$repo/commits/$head/check-runs?check_name=juge&per_page=100" --jq '[.check_runs[].id] | max') &&
      [[ "$new" =~ ^[0-9]+$ && "$new" != "$job" ]]; do
      [ $(( SECONDS - t0 )) -lt 3600 ] || { echo "the guard's judge did not start again on $head" >&2; exit 1; }
      sleep 5
    done
  done
  before_after
  if [ "$bad" = juge ]; then
    page=$(api repos/bowler-hats/.github/contents/garde/approvers.json --jq '.content | gsub("\\s"; "") | @base64d | fromjson | .page') || page=""
    echo "the guard's judge is red on $head: its summary says why; when it asks for the owner's signature, the approval link: $page#v=1&repo=$repo&rid=$(api "repos/$repo" --jq .id)&pr=$n&sha=$head" >&2
    exit 3
  fi
  [ -z "$bad" ] || { echo "red on $head: $bad" >&2; exit 1; }
  $merge || { echo "green and ready, not merged (--no-merge)"; break; }
  # 5. main still where the number was written, then the merge on the tested head
  fetch main
  if [ "$(git rev-parse origin/main)" != "$base" ]; then
    moved=$(( moved + 1 )); echo "main moved: up to date again and numbered again"; continue
  fi
  api -X PUT "repos/$repo/pulls/$n/merge" -f merge_method=squash -f sha="$head" --jq .message
  break
done
echo "#$n: $(cat "${RUNNER_TEMP:-/tmp}/pret-version.txt" 2>/dev/null || true); waited ${waited}x for another pull request; main moved ${moved}x; $(( SECONDS - t0 )) s"
