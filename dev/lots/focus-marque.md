# Lot focus-marque — le focus gardé quand `details.json` arrive en mode marque

*Maintainer's working notes, in French: brief of the batch that keeps the focus when details.json arrives in brand mode.*

Ligne : AL-94 de `dev/registre.md`, lancée par le mainteneur le 29/11 à 19 h 54. Correctif (vX.Y.Z) : la page change pour le visiteur (fragment de type `patch`). Relecture : ciblée Sonnet.

## Constat (29/11, lot garde-attente)

`details.json` (forces et faiblesses des fiches) est lu quand le navigateur est libre, ou dès qu'une carte est dépliée ou la recherche utilisée (`det` de `site-src/app.js`). À son arrivée en mode marque (`BM`), `det` appelle `update(false)`, qui redessine la liste et la bannière de la marque ; `keepFocus` ne rend le focus qu'à un contrôle repéré par un attribut `data-*` (`FKEYS`), si bien que le titre de la marque (`#bn-h`), qui a le focus après `brandMode`, le perd au profit de `<body>`. Reproduit hors de toute attente du second bloc : page chargée, ligne « marque » de « Par où commencer » cliquée à 390 px, `details.json` retenu puis relâché (`dev/lots/focus-marque/essai.py`, résultat : `bn-h` avant, `(body)` après). Les cas 2 et 3 du contrôle de l'attente retiennent `details.json` pour ne pas voir ce défaut (`scripts/check_site.py`, `wait_case`).

## Objet

1. La correction dans `site-src/app.js` : après l'arrivée de `details.json`, le focus reste où il était (titre de la marque, et tout élément de la liste qui l'avait), et la place sur la page ne bouge pas.
2. Un cas de `scripts/check_site.py` qui le garde : mode marque ouvert avant l'arrivée de `details.json`, puis `details.json` relâché, focus et place vérifiés ; sa ligne dans `MAINTENANCE.md` (section Render). Les cas 2 et 3 de l'attente peuvent alors cesser de retenir `details.json` (à trancher dans le lot, selon ce que l'étalon montre).

## Cas à couvrir (résultat attendu)

1. Ligne « marque » de « Par où commencer » cliquée, 390 px : focus sur `#bn-h` après l'arrivée de `details.json`.
2. Bouton « tout sur <marque> » d'une carte, et marque choisie dans la carte des marques de l'Observatoire : même résultat.
3. Arrivée par une adresse de marque (`#q=COBI`), focus posé par le visiteur sur un lien d'une carte de la liste : focus gardé sur ce lien.
4. Place sur la page (`scrollY`) inchangée à 2 px près à l'arrivée de `details.json`, à 390 et 1440 px.
5. Forces et faiblesses de la bannière remplies à l'arrivée (`fillD`), comme aujourd'hui.
6. À vérifier aussi : une recherche en cours quand `details.json` arrive (`det` reconstruit l'index et refait la recherche, `setQuery` puis `update(false)`) : même perte de focus sur un lien d'une carte des résultats ? Si oui, dans le lot.

## Étalon et critère (écrits avant le travail)

- Étalon : le nouveau cas échoue sur `main` (v4.13 et la #69) et passe après la correction ; le contrôle de l'attente (`check_site.py --wait-only`) et la passe complète restent verts ; l'étalon de l'attente (`dev/lots/garde-attente/etalon.py`) reste vert.
- Constats corrigés dans le lot : ceux qui touchent un cas ci-dessus, l'étalon, ou une régression (focus, place, contenu de la bannière, durée de Render) ; les autres suivent l'étape 3 de la clôture de `passation`.

## Pièces

- `dev/lots/focus-marque/essai.py` : reproduction du 29/11 (serveur local, `details.json` retenu par Playwright, focus lu avant et après).
- Machinerie de retenue de `details.json` et des pages : `scripts/check_site.py` (`wait_context`, `held_goto`, `wait_case`) ; cahier `dev/lots/garde-attente.md`.

## Approche (29/11, en cours de lot)

- Sondes avant le travail (`main`, v4.13 et #69), 390 et 1440 px : focus perdu dans les six cas, recherche en cours comprise (cas 6 : dans le lot). `scrollY` inchangé partout, mais le redessin **referme la carte que le visiteur a dépliée** et **déplace ce qu'il regarde** : carte suivie déplacée de 80 px (mode marque, 390 px), 166 px (1440 px) et 1136 px (recherche, 390 px). Le cas 4 se mesure donc sur la position dans la vue de l'élément suivi (sa carte, ou la bannière), à 2 px près, plutôt que sur `scrollY`, qui doit bouger pour compenser.
- Correction : `keepView` (`site-src/app.js`) entoure le redessin que fait `det` à l'arrivée de `details.json` (mode marque et recherche) : il retient l'élément focalisé (sa carte ou la bannière, et son rang parmi les contrôles), les cartes dépliées et le bloc « more » ouvert, et un repère (la carte focalisée si elle est dans la vue, sinon le premier élément de la liste dans la vue) ; après le redessin, il remplit les cartes jusqu'au repère (`fillTo`), rouvre, refocalise sans défiler et tient le repère à sa place. Les cartes redessinées hors de l'écran gardent une hauteur estimée (`content-visibility:auto`, style.css) : un seul recalage laissait 43 px d'écart ; le recalage se répète donc jusqu'à 2.5 s, arrêté au premier geste du visiteur, par `holdAt`, sortie de `placeBack` (changement de langue), qui la reprend. Écarté : un redessin partiel en mode marque (seul le bloc « more » dépend de `details.json`), parce que la recherche doit redessiner de toute façon.
- Cas 2 et 3 de l'attente : ils gardent `details.json` retenu (choix technique du lot) ; chaque cas joue une chose de façon déterministe, et l'arrivée de `details.json` a ses trois cas.

## Relecture ciblée (29/11) et corrections

Critère de correction : celui écrit plus haut (cas du cahier, étalon, régression).

- À corriger, corrigé : `holdAt` tenait un élément retiré de la page (un redessin dans les 2.5 s faisait défiler la page) et deux tenues se battaient au changement de langue en mode marque. La tenue s'arrête quand l'élément quitte la page, au clic (`pointerdown`) et quand une autre commence (`HOLD`) ; `keepView` reprend la tenue en cours (repère et place du changement de langue). Sondé : clic de souris sur « reset » 200 ms après l'arrivée, page immobile ; changement de langue en mode marque (1440 px), carte repère à 466 px avant et après (`main` : place perdue). Gardé par le cas « on a card in brand mode » (redessin par un clic de script, sans événement de pointeur).
- À corriger, corrigé : vue tableau, focus et place perdus ; les lignes (`tr[data-go]`) sont des parties de la liste, cas « details.json in the table ».
- Mineurs corrigés : focus du résumé du bloc « more » et du lien de suggestion (parties `details.more`, `.missl`, sondés : gardés, place à 0 px) ; cas « during a search » sur un mot de 30 résumés au moins (`common_word`), qui voit la place ; variable `ft` renommée ; identifiant du registre retiré d'un commentaire servi aux visiteurs.
- Mineurs écartés : cas 2 sans cas du contrôle (bouton d'une carte et carte des marques passent par le même `brandMode` que le cas 1, sondés) ; liste des contrôles focalisables recopiée dans `check_site.py` (deux langages) ; boucle de `popstate` voisine de `holdAt` (autre mécanisme : une valeur de `scrollY`).
- Limite : un glissement de la barre de défilement pendant une tenue n'est pas joué (le Chromium sans tête n'a pas de barre classique) ; un arrêt sur tout défilement d'autrui a été essayé puis retiré : il arrête aussi les recalages du navigateur (43 px d'écart en recherche, cas « a change of language » rouge).

## Contre-vérification (29/11) et corrections

- Les quatre corrections tiennent (focus, place et carte dépliée gardés en tableau, bloc « more », ligne de suggestion ; page immobile après un clic, de souris ou de script ; changement de langue en mode marque à 1440 et 390 px, `details.json` relâché à 0, 150, 400 et 900 ms : élément repère à son `dy`).
- À corriger, corrigé : la garde de l'arrêt sur élément retiré était aveugle (sans cet arrêt, la page remonte à 0 en 130 à 300 ms, avant la première mesure prise à 150 ms ; étalon rouge deux fois sur deux). Premier constat de non-convergence de cette garde. La mesure part de `scrollY` juste après le clic et suit chaque image pendant 1.5 s (le navigateur recale lui-même de 8 px pendant le clic, sur `main` aussi). Mesuré : vert trois fois sur trois avec la correction, défaut vu cinq fois sur cinq.
- Mineurs corrigés : fragment (tableau et redessin pendant la tenue nommés) ; durée de `--wait-only` (ci-dessous).
- Mineurs écartés : reprise de la tenue en cours par `keepView` gardée, sans preuve d'utilité (avec ou sans elle, mêmes sondes du changement de langue et `--wait-only` vert : elle couvre un repère encore en recalage quand `details.json` arrive, cas non reproduit) ; aucune garde du changement de langue en mode marque (sondé seulement) ; liste des parties et formule de clé recopiées dans `check_site.py` (deux langages ; une partie ajoutée sans copie y donne « sees nothing », pas un silence).

## Mesures

- Étalon : les quatre cas nouveaux (`details.json after a brand line` 390 px, `on a card in brand mode` 1440 px, `during a search` 390 px, `in the table` 1440 px) échouent sur `main` (focus, carte refermée, place) et passent avec la correction ; `dev/lots/focus-marque/etalon.py` retire un à un sept morceaux de la correction (redessin sans `keepView`, focus, réouverture, place en mode marque et en recherche, lignes du tableau, arrêt de la tenue) : chacun vu par le constat attendu.
- Sondes après la correction : cas 1 à 6 à 390 et 1440 px, focus gardé, carte dépliée gardée, élément suivi à 0 px près ; forces et faiblesses de la bannière remplies (1440 px).
- Étalon de l'attente (`dev/lots/garde-attente/etalon.py`) : vert, après mise à jour du texte de son défaut « garde de PEND retirée de det » (même défaut, texte nouveau de `det`).
- Durée, sur la machine de la session (2 processeurs) : `--wait-only` 13.4 s sur `main`, 19.5 s avec les quatre cas et le clic ; passe complète 3 min 43 s (avec trois cas). Job Render sur GitHub : 167 s (d83d5e9), 158 s (513b7a3), contre 125 à 159 s pour les demandes du 29/11 avant le lot.
