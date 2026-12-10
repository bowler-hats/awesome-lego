# Lot remise-a-plat : préparer le dépôt aux règles de l'organisation

*Maintainer's working notes, in French: brief of the batches that align this repository with the rules of the bowler-hats organization.*

Cahier écrit le 10/12/2026 ; lignes AL-117 à AL-119, AL-121, AL-123 à AL-125 de `dev/registre.md`, AL-115, AL-116, AL-120 et AL-122 de `dev/registre-clos.md`. Source : les règles des dépôts de l'organisation tranchées par le mainteneur le 08/12/2026 (PR exigée et squash seul, aucun contournement permanent ; numéro calculé par changie depuis un fragment et écrit dans la demande avant la fusion, « voie D » ; sessions qui fusionnent au vert, mot du mainteneur pour une demande sensible ; Renovate seul ; versions `X.Y.Z` et CHANGELOG au format unique), et l'ordre de pose de ces règles (hors dépôt), dont ce dépôt porte la consigne de fusion, la voie D, l'environnement des secrets, la séparation des jobs à droits, l'épinglage des images et la vérification du job `check`. Rien ici ne touche un réglage, un ruleset, un secret ni un environnement : ce sont des gestes du mainteneur.

## Ordre et demandes

Une demande par lot, sur la branche de la session, recréée depuis `main` après chaque fusion. La consigne (`consigne-fusion`) passe avant toute autre demande de session.

| Ordre | Lot | Ligne | Sous-lot | Mot du mainteneur |
|---|---|---|---|---|
| 1 | consigne-fusion | AL-115, AL-120 | 0.2, lot C | oui : elle change qui fusionne |
| 2 | voie-d | AL-116 | 0.3 | non : elle retire une capacité (écriture sur `main` par l'application) |
| 3 | b1-jobs | AL-117 | 0.7 | oui : logique des jobs à droits |
| 4 | epinglage | AL-119 | 0.8 | non |
| 5 | environnement | AL-118 | 0.5 | oui, au lot 3 du plan : la demande reste ouverte, verte, non fusionnée, jusqu'à ce que le mainteneur ait créé l'environnement et ses secrets |

## Critères d'acceptation

### consigne-fusion (0.2, lot C)
1. `CLAUDE.md` et `dev/contexte.md` disent que tout entre sur `main` par une demande, que la session fusionne au vert par l'API, et qu'une demande sensible (droit, secret, environnement, logique de la garde) attend le mot du mainteneur ; plus aucune consigne de commit direct sur `main` : `git grep -n -i -E 'push.*main|pousse[rz]? .*main|HEAD:main|commit direct' -- CLAUDE.md dev/contexte.md` ne rend qu'une interdiction ou l'histoire datée.
2. Chaque décision remplacée est citée avec sa date (fusion réservée du 27/11, commit direct du 25/11, « no stricter ruleset »).
3. Lot C : le check-run de la tête de la dernière demande s'appelle `check` (`gh api repos/bowler-hats/awesome-lego/commits/<tête>/check-runs --jq '.check_runs[].name'`), et `check.yml` n'a ni filtre `paths`, ni `if:` qui le saute sur une demande prête.
4. `dev/outils/passation.sh --strict` ne signale que les écarts tolérés.

### voie-d (0.3)
1. Une demande qui touche un chemin livré (ce que sert le site ou la liste lue sur GitHub) porte son numéro : `VERSION`, la section du CHANGELOG, `README.md`, `full-list.md` et la liste du formulaire sont écrits dans la demande, depuis ses fragments, par changie et le script `pret.sh`, avant la fusion. Une demande sans chemin livré n'a ni fragment exigé ni numéro.
2. Check vérifie sans écrire que le numéro de la demande est celui que ses fragments donnent sur `main` ; il refuse un numéro tapé à la main, absent ou faux, et une demande à chemin livré sans fragment.
3. Numéros `X.Y.Z` (la v4.15 est suivie de 4.16.0 ou 4.15.1 ; les étiquettes anciennes gardent leur nom) ; section `## vX.Y.Z (AAAA-MM-JJ)`, deux phrases, 550 signes au plus.
4. Après la fusion, aucun workflow n'écrit sur `main` : le commit de squash porte déjà le numéro (`git show origin/main --stat`) ; chaque commit de `main` depuis a sa demande (`gh api repos/bowler-hats/awesome-lego/commits/<sha>/pulls --jq length` ≥ 1) et GitHub pour committer ; Release pose l'étiquette et la version immuable (`gh release view <étiquette>`) ; Pages publie sans attendre de commit de version.
5. `pret.sh` : une seule demande prête à la fois (il attend qu'aucune autre ne le soit, Renovate sans chemin livré excepté), met la branche à jour par fusion de `main` (jamais de rebase ni de poussée forcée), écrit le numéro, pousse, passe la demande en prête, attend le vert, fusionne par l'API sur la tête testée ; la voie courte de Check (seul le numéro changé depuis le dernier vert) demande `checks: read`, un droit de plus : sortie en AL-124, demande sensible à part.
6. Les robots (Data fixes, Tidy, Renovate) : leur demande se fusionne par une session qui lance `pret.sh` ; la revue mensuelle garde la fusion par le mainteneur tant qu'AL-123 n'est pas tranché, son fragment passe au format de changie ; le texte des documents (`CLAUDE.md`, `MAINTENANCE.md`, `contributing.md`, `dev/consigne-revue.md`) le dit, sans reste de l'ancienne voie.
7. Les aperçus donnent dans leur bandeau le numéro que la fusion donnerait.
8. Mesure des collisions : chaque passage de `pret.sh` dit s'il a dû attendre une autre demande ou renuméroter ; le relevé va à la ligne AL-116.
9. Tests, `actionlint`, `zizmor --offline`, `build.py --check` et Check verts.
10. Page À propos (AL-122) : la clé `c4d` dit, dans les deux langues, des contrôles puis une fusion au vert, le mot du mainteneur pour une demande sensible ; mêmes faits en anglais et en français.

### b1-jobs (0.7)
1. Aucun job qui tient un droit d'écriture du contenu, une clé ou un jeton n'exécute un fichier du dépôt : un job sans droit construit l'artefact (notes, patch), le job à droits le télécharge et le publie avec des actions épinglées et des `run:` en ligne.
2. Jobs visés : `release/release`, `tidy/tidy` ; `version/publish` disparaît avec la voie D. `links/links` reste en exception nommée (script du dépôt avec `GLOBALPING_TOKEN`, secret de faible valeur), écrite dans `MAINTENANCE.md`. `refresh/report` et `intake/intake` n'ont qu'`issues: write`, sans secret : exemptés.
3. Une publication réelle (version suivante) et un Tidy lancé à la main passent.

### epinglage (0.8)
1. Les images `docker://` tirées par étiquette (ClusterFuzzLite `:v1`, Scorecard `:v2.6.0`) sont appelées par empreinte, avec un commentaire que Renovate lit ; un `grep -rn 'docker://' .github/workflows` ne rend que des empreintes.
2. Le binaire lychee est vérifié par empreinte, ou la limite est écrite.
3. Fuzzing et Scorecard relancés à la main passent ; Scorecard publie encore ses résultats pour le badge.

### environnement (0.5)
1. Les jobs qui lisent un secret hors demande (`fixes/open`, `tidy/open` (`tidy/tidy` avant b1-jobs), `links/links`) déclarent un environnement limité à `main` ; `DATA_FIXES_TOKEN` (jeton personnel en contournement) n'est plus lu.
2. Aucun job lancé par une demande ne déclare l'environnement.
3. Demande ouverte, Check vert, non fusionnée avant le geste du mainteneur (environnement `main-only` créé, limité à la branche `main` ; secrets recréés à leur source dans l'environnement ; les trois secrets du dépôt supprimés et le jeton personnel révoqué) ; après la fusion, Links et Tidy lancés à la main sur `main` passent.
