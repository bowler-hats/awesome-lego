# Contributing

This list aims to be accurate and current, and complete where no reference exists. Every entry is checked at its source.

Contributions are written in English. The website is bilingual, but French texts are not required: without them the build warns « French translation missing », the French page shows the entry in English, and the monthly review adds them.

**Suggest without editing files:** open an issue with the [Add a resource](https://github.com/bowler-hats/awesome-lego/issues/new?template=add-resource.yml) or [Fix an entry](https://github.com/bowler-hats/awesome-lego/issues/new?template=fix-entry.yml) form. A maintainer writes the entry: each suggestion is read at its source during the monthly review and answered in its issue, as "How it is answered" says below.

**How a suggestion is checked** (a new resource; a correction is checked at its source), whoever suggests it and whether it is paid or not; these rules are written here only, and the monthly review and a maintainer by hand apply them:
- **Not redundant:** it gives what no entry of its group gives; a derivative or a copy says what it changes.
- **Works as described:** each function it announces can be seen in its free part or its public samples, without an account; otherwise a demonstration is asked of its author.
- **Trustworthy**, for a paid service or a shop:
  - it says who runs it (company, country), found in the public register of that country where one exists, otherwise an identity that can be cross-checked (address, listing at a distributor or a fair);
  - its domain is not younger than what the site says of itself;
  - refund terms are published before payment, and reviews elsewhere than on the site.
- **Online for at least three months** (an event: counted from its organiser).
- **Not machine-written:** a suggestion plainly written by a machine (its author says so, or the same text is posted to other lists) is declined; the same resource can be suggested again by a person. A doubt alone becomes a question.
- **Not serial:** a resource suggested to many other lists at once, or by an author suggesting many unrelated resources, is looked at more closely: the author's other recent suggestions are read, and every question asked needs its answer before it gets in. Stars and votes prove nothing.

**How it is answered:** in its issue, at a monthly review, with one of four answers.

| Answer | What the issue gets | What happens to it |
|---|---|---|
| *Already listed* (a correction: already corrected) | a link to the entry | closed |
| *Accepted* | the pull request that adds the entry once it passes the checks, with `Closes #<n>` in its description | closed once it is merged; answered again at the next review if it is closed without being merged |
| *Declined* | the rule and its reason | closed as not planned |
| *Missing something to decide* | what is missing and a line `Deadline: <date>` | accepted or declined at the first review on or after the deadline |

The deadline is the review that will decide:
- usually the second review after the answer. The answering review is not counted; for an answer given between two reviews, the next review is the first;
- when the wait depends on a later date, the first review on or after it (a resource too young: the day it reaches three months online).

What can change before and at the deadline:
- **New facts** in a comment of the issue's author move the deadline once: a new answer at the next review, any of the four, with a new deadline if something is still missing. A comment without new facts changes nothing, and the comments of the maintainer's account are never facts.
- **At the deadline**, the decision is made with what is known then, facts added by the author included. A resource that still cannot be read is declined; it can be suggested again.
- **An issue reopened** after an answer is answered as a new one.

Each answer ends with a hidden line that [`scripts/suggestions.py`](scripts/suggestions.py) writes and reads to keep this calendar.

**Edit the data yourself:**
1. Edit the TOML file of the category in [`data/`](data/), following [`data/SCHEMA.md`](data/SCHEMA.md). A new entry gets `added` set to the day it enters the directory (it feeds the site's feed of new resources).
2. Run `python3 scripts/build.py --check --draft` (the latest Python release, no dependency; the checks run on it only).

   To see the website, run `python3 scripts/build.py --site-only && python3 -m http.server -d site` and open http://localhost:8000.

   Commit the data only. `README.md`, `full-list.md`, the category list of the issue form, `VERSION` and `CHANGELOG.md` are generated, never edited by hand: the maintainers write them just before the merge (`scripts/pret.sh`), and a number written by hand fails the checks.
3. Add a file `.changes/unreleased/<name>.yaml` (letters, digits, hyphens and underscores) that says what changes in two sentences, 550 characters at most. For example

   ```
   kind: minor
   body: 'Data: 3 museums in Denmark, and the address of a club that moved.'
   ```

   - The kind is `major`, `minor`, `patch` or `none`, as [MAINTENANCE.md](MAINTENANCE.md#versions) defines them. A major one adds `custom:` then `  series: '<the heading of the new series>'`.
   - A change of `data/`, of the website or of the scripts that make its pages fails the checks without this file (kind `none` when no page shows the change).
   - `bash scripts/changie.sh new --kind minor --body '…'` writes one ([changie](https://changie.dev)); `python3 scripts/changes.py check` reads it. The version number and the CHANGELOG entry are written from it just before the merge.
4. Open a pull request. Checks validate the data, the fragment and the site; links are tested every week by a separate job.

To run the other checks of the pull request yourself: `python3 -m unittest discover -s tests` and, when the website changes, `python3 scripts/check_site.py`. The second needs `npm ci`, `pip install -r tests/requirements.txt`, then `python3 -m playwright install chromium`; add `--dejavu` to draw the page with the wider fonts of the GitHub runners.

**Code:** a change of the scripts, the workflows or the website comes with its tests in [`tests/`](tests/):
- a new function or check gets a test that fails without it (a check is tried on a defect planted on purpose);
- a fixed bug gets a test that reproduces it.

The Check workflow runs them on every pull request, and Render checks the website in a browser.

**Selection:** each entry may carry ranks 1 to 5 within its group, worldwide and per country or language (`rank`, with its reasons; see [`data/SCHEMA.md`](data/SCHEMA.md)).
- The README lists the rank 1 worldwide of each group.
- "Where to start" on the website shows the entries ranked for the visitor's country or language.
- The [full list](full-list.md) keeps every entry, inactive and dead ones included.

How the directory is kept up to date: [MAINTENANCE.md](MAINTENANCE.md).

**What is listed:**
- Where a reference directory kept up to date already lists every resource of a kind (clubs of a country, channels of a language), the directory points to it and keeps the 3 to 5 that stand out per country or language in each group.
- Unique places (museums, permanent exhibitions) and every active brand of compatible bricks that sells sets in Europe are listed in full.

The [about page](https://3001.club/about/) says the same for visitors.

**What gets in:**
- Resources useful to builders of every age (children, their parents and teachers, adults), publicly reachable, active or still a reference.
- Official LEGO or compatible bricks, in the 8 mm stud system, a smaller format or a construction system of its own ("Other formats"). Resources only about large toddler blocks such as DUPLO stay out.
- Shops must state their delivery terms; brands must have an official site.
- Each entry needs at least one source with a date.

**What stays out:**
- affiliate or referral links, link shorteners;
- pages that show nothing useful without an account (a site where an account opens a part, the rest readable without one, gets in);
- copies of copyrighted instructions, sellers of counterfeit sets presented as official LEGO;
- self-promotion without substance.

**Links read at the source:** four fields are filled only from the resource's own pages (for `makers`, see its line); leave them out rather than guess. See [`data/SCHEMA.md`](data/SCHEMA.md).
- `brands`: alternative brands an entry sells, tracks, reviews or discusses.
- `funding`: how a comparator, review site or channel earns money.
- `makers`: who makes a brand's bricks, read from the brand, the maker or two independent sources.
- `audience`: the public a resource states it is made for (children, adults, or both).

**Writing:** factual and short, no marketing words. The build refuses what does not follow the rules of [`data/SCHEMA.md`](data/SCHEMA.md), "Writing rules"; the main ones:
- The card's text says what sets the entry apart in 35 words at most.
- Decimal point, no thousands separator; prices including taxes.
- Dates with the month in letters, abbreviated (3 Jul 2027).
- No abbreviations except proper names, technical terms and the months of dates.
- In French, « LEGO officiel » is a label only.

**Licences:** by contributing, you agree that your contribution is published under the licenses of the repository (content: CC BY-NC-SA 4.0; code: GNU AGPL 3.0).
- The licence of each file is set in [`REUSE.toml`](REUSE.toml) (texts in [`LICENSES/`](LICENSES/)) and checked by `reuse lint`: a new file outside the paths listed there needs its line.
- Brand logos (`media/logos/`) are trademarks of their owners, under none of these licences.

Everyone follows the [code of conduct](CODE_OF_CONDUCT.md).
