# Lot garde-attente — la seconde d'attente du second bloc de données, gardée par Check

*Maintainer's working notes, in French: brief of the batch that guards the wait for the second data block.*

Ligne : AL-93 de `dev/registre.md`, lancée par le mainteneur le 29/11 à 17 h 41. Pas de version : le lot ne change que les contrôles (fragment de type `none`). Relecture : ciblée Sonnet.

## Contexte

Depuis la v4.13 (lot premier-ecran, `dev/lots/premier-ecran.md`, demande #68), la page d'accueil porte ses données en deux blocs : `data`, puis `app.js`, qui dessine le premier écran, puis `late` en fin de page (champs `PAGE_LATE`, `PAGE_LATE_TEXTS` de `scripts/build.py`). Pendant la seconde où `late` n'est pas arrivé, la liste est vide ; une action du visiteur qui a besoin des cartes est mise en attente (`PEND` de `site-src/app.js`), faite à l'arrivée par `late()`, et remplacée par toute recherche, tout filtre ou tout changement de vue faits ensuite (`update0`, `show`) ; l'arrivée de `details.json` la garde ; une arrivée par `#entry=<id>` garde son adresse pendant l'attente ; le pied de page de l'accueil reste caché jusqu'à `late` (classe `late` de `<html>`, `style.css`).

`scripts/check_site.py` ne voit que l'état final : la relecture et les deux contre-vérifications du lot premier-ecran ont trouvé six défauts de cette seconde que seul un serveur qui retient le bloc montrait.

## Objet

Un état de `scripts/check_site.py` (et sa ligne dans `MAINTENANCE.md`, section Check ou Render selon le workflow qui le lance) qui sert la page en retenant le bloc `late`, joue les gestes pendant l'attente et vérifie l'état après son arrivée, et une calibration qui prouve qu'il voit un défaut planté.

## Pièces

- `dev/lots/garde-attente/attente.py` : essai de la session du 29/11 (serveur qui retient `late` 3 s et `details.json` 1.5 s ; cas A à F et décalages D) ; point de départ, pas un modèle de style (le dépôt a ses règles : `scripts/hygiene.py`, ruff, vulture).
- `dev/lots/garde-attente/equiv.py` : étalon de correction du lot premier-ecran (page finale identique entre deux sites construits) ; à garder comme outil de lot, hors de Check.

## Cas à couvrir (résultat attendu ; 1 à 6 et 9 mesurés par `attente.py` le 29/11, 7 et 8 relevés par les relectures du lot premier-ecran)

1. Fiche de « Par où commencer » cliquée, puis puce de catégorie, pendant l'attente : adresse `#cat=<catégorie>`, compte filtré, aucune fiche ouverte.
2. Ligne « marque » cliquée pendant l'attente, 390 px : défilement jusqu'à l'annuaire, focus sur le titre de marque (`#bn-h`), adresse `#q=<marque>`.
3. Ligne « tout » d'une catégorie cliquée pendant l'attente, 390 px : défilement jusqu'à l'annuaire, adresse `#cat=<catégorie>`.
4. Arrivée par `#entry=<id>` : pendant l'attente, `location.hash` et le lien de langue portent `#entry=<id>` ; après, la fiche ouverte.
5. Adresse de marque (`#q=COBI`), `details.json` arrivé pendant l'attente, fiche cliquée avant : après, la fiche ouverte.
6. Fiche cliquée puis onglet Observatoire pendant l'attente : après, `#observatory`, annuaire caché.
7. Recherche tapée pendant l'attente : cherchée à l'arrivée (compte filtré, résumé compris dans l'index).
8. Changement de langue pendant l'attente puis retour : la place gardée revient.
9. Décalage de mise en page nul jusqu'à 2 s après la liste, à 390x844, 1440x900, 1440x2200 et 3840x2160.

## Étalon et critère (écrits avant le travail)

- Étalon : le nouvel état passe sur v4.13 (`main`), et échoue, chacun avec son message, sur chacun des défauts réintroduits un à un dans une copie : `PEND=null` retiré de `update0`, `PEND=null` retiré de `show`, garde de `PEND` retirée de `det`, `setURL` retiré de l'attente d'`openEntry`, `html:not(.late) #top~footer` rendu à `html:not(.ready) footer`.
- Durée ajoutée à Check : mesurée, à dire dans la demande ; l'attente retenue la plus courte qui reste sûre.
- Constats corrigés dans le lot : ceux qui touchent un cas ci-dessus, l'étalon, ou une régression de Check (durée, faux positif) ; les autres suivent l'étape 3 de la clôture de `passation`.

## Approche (29/11)

- Retenue commandée par le contrôle, pas par une durée : la page demandée avec `?hold=<jeton>` est envoyée jusqu'au bloc `late`, le reste quand le cas a joué ses gestes (`held`, `wait_context`, `held_goto`, `let_go` de `scripts/check_site.py` ; 20 s au plus, `HOLD_MAX`). Rien n'attend 3 s : chaque cas dure le temps de ses gestes, et un cas dont le bloc serait arrivé avant les gestes le dit (« this case sees nothing »).
- `details.json` retenu par Playwright (`page.route`) dans le cas 5, pour qu'il arrive après le clic et avant le bloc ; dans les cas 2 et 3, jusqu'à la lecture de l'état (arrivé après le mode marque, il redessine la bannière et le titre perd le focus : défaut de la page, AL-94).
- Défilement sans animation (`reduced_motion`) : la place se lit aussitôt.
- Calibration à chaque passage : le cas 1 rejoué sur une page dont `update0` ne remet plus `PEND` à zéro (`PLANT`, texte remplacé à l'envoi, politique de sécurité de la page contournée pour ce seul cas) doit échouer par un constat sur ce que fait la page (un « sees nothing » ou un « stopped » ne compte pas) ; si le texte de `PLANT` n'est plus dans la page, le contrôle le dit.
- Un geste impossible (élément absent, délai dépassé, 10 s au plus) donne un constat « stopped » de son cas, les autres cas continuent, et toute page retenue est relâchée.
- Un état par cas, partagé entre les navigateurs comme les autres (`--jobs`) ; pas dans `--data-only` (une demande de données seules ne change aucun script) ; `--wait-only` les lance seuls (étalon), exclusif de `--quick` et de `--data-only`.

## Mesures (29/11, session distante, 2 processeurs)

- Étalon (`dev/lots/garde-attente/etalon.py`, 2 min 5 s ; depuis la relecture, chaque défaut attendu dans son cas, par un constat sur ce que fait la page) : dépôt (v4.13) vert ; chacun des huit défauts réintroduits dans une copie reconstruite fait échouer son cas, avec son message : `PEND=null` retiré de `update0` (cas 1), de `show` (cas 6), garde de `PEND` retirée de `det` (cas 5), `setURL` retiré de l'attente d'`openEntry` (cas 4), pied de page caché jusqu'à `ready` seulement (cas 9 : décalage 0.071 à 1440x2200, 0.072 à 3840x2160), en plus du cahier : recherche tapée oubliée à l'arrivée du bloc (cas 7), ligne « tout » sans attente (cas 3), `placeBack` retiré de `late` (cas 8 ; trouvé par la relecture).
- Stabilité : `--wait-only` vert 7 fois sur 7 (dont `--dejavu` et `--jobs 1`), 12.5 s environ, calibration des sondes comprise ; après les corrections, 6 fois sur 6 sous charge (trois boucles actives, `--jobs 6`). Un échec du cas 2 (focus perdu) vu une fois avant les corrections : `details.json` arrivé après le mode marque (AL-94), écarté du cas.
- Durée ajoutée à la passe complète : 179 s contre 171 s sur `main` (+8 s, +5 %, une mesure de chaque) ; sur GitHub, étape `check_site.py` de Render : 131 s (5b3367d) puis 92 s (6ee199b) sur la #69, contre 92 à 122 s sur les quatre derniers passages de `main` : écart dans le bruit des passages.
- Erreur vue par Render sur ef9d1e2 : la place gardée au changement de langue est négative sur les exécuteurs (élément coupé par le haut de la vue), et `top--12` écrit dans le script de la page était une erreur de syntaxe ; valeurs passées en argument (5b3367d).

## Critère de correction de la relecture (écrit avant elle)

Constats corrigés dans le lot : ceux qui touchent un des neuf cas, l'étalon ou la calibration, ou une régression de Render (durée, faux positif, cas instable) ; les autres suivent l'étape 3 de la clôture de `passation`.

## Relecture (ciblée Sonnet, 29/11, sur ef9d1e2)

Aucun bloquant ; quatre « à corriger », tous dans le critère (cas, calibration, étalon) : gestes sans garde (un élément absent arrêtait tout le passage par une trace et gardait une page retenue 20 s), `--data-only --wait-only` vert sans rien jouer, calibration satisfaite par n'importe quel constat, étalon qui ne vérifiait pas le cas de chaque défaut : corrigés. Mineurs corrigés d'un geste sûr : page sans second bloc retenue 20 s au lieu d'être envoyée, fils du serveur non démons, compte « 12 cases » (12 états), champs de l'index absents de `summary_word`, étalon sans site construit ni nettoyage sur exception. Écarté : `#q=COBI` écrit en dur (même usage que les états existants ; sans COBI le cas dit qu'il ne voit rien). Le relecteur a fait échouer le cas 8 en retirant `placeBack` : défaut ajouté à l'étalon.

Contre-vérification (Sonnet, sur 6ee199b) : les sept corrections tiennent (dont la ligne « marque » qui perd le focus quand `details.json` arrive après le mode marque, reproduite : AL-94) ; `--wait-only` vert 14 fois sur 14, sous charge comprise ; aucun bloquant ni « à corriger ». Mineurs corrigés d'un geste sûr : traces d'asyncio sur la sortie d'erreur (requêtes de `details.json` jamais terminées, désormais interrompues à la fin du cas, après la lecture de ses erreurs), étalon muet sur un dépôt rouge, étalon sur un `site/` périmé (reconstruit à chaque passage), marques « sees nothing » écrites deux fois (`SEES_NOTHING` du script, lu par l'étalon). Écarté : mots de `KW` et textes de la page absents de `summary_word` (latent : ces mots sont dans plusieurs résumés, jamais retenus).
