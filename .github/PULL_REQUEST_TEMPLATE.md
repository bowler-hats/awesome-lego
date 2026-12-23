What: 
Why: 
Unchanged: 
Risk: 

**Kind of change:** data (`data/`) · website (`site-src/`, `scripts/build.py`) · automation (`scripts/`, `.github/workflows/`) · documentation

**Sources, for a data change (links with date):**

- [ ] `python3 scripts/build.py --check --draft`, `python3 scripts/changes.py check --base origin/main --draft` and `python3 -m unittest discover -s tests` pass; `.changes/unreleased/<name>.yaml` says what changes; `VERSION`, `CHANGELOG.md` and `.changes/<version>.md` written by `scripts/pret.sh` only
- [ ] Data: only `data/*.toml` edited by hand, never the generated files
- [ ] Data: no affiliate or referral link
- [ ] Website or automation: what was run to check it, or the preview link, is written above
