# Lot audit-pages — l'annuaire et l'Observatoire passés à la grille de la page À propos

*Maintainer's working notes, in French: brief of the batch that reviews the form of the directory and the Observatory, with the small-screen rule of the about pages.*

Lignes : AL-86, AL-46 et AL-97 de `dev/registre.md`, lancées par le mainteneur le 30/11 à 15 h 45 (« Lance AL86 et les "à l'occasion" »). Mineur (vX.Y) pour chaque page qui change de forme (fragment de type `minor`). Relecture : ciblée Sonnet, avec captures, par demande.

## Méthode (décisions du mainteneur du 28/11, `dev/lots/a-propos.md`)

- **Une demande par page**, l'annuaire d'abord, l'Observatoire ensuite : les deux touchent `site-src/style.css` et `site-src/app.js`, et une branche part de `main`, jamais d'une branche non fusionnée.
- **Des variantes quand il y a un choix à faire**, un commit chacune avec sa ligne `Preview-compare:` (`CLAUDE.md`) ; le mainteneur choisit sur l'aperçu, la variante écartée est retirée avant la fusion.
- **Petit écran conçu à part** : chaque bloc a sa forme sur téléphone (une autre forme si besoin, pas une version plus petite), comparée à la version publiée de 320 à 390 px, élément par élément ; aucune régression sur téléphone pour un gain sur grand écran. Le téléphone de l'annuaire est déjà bien conçu (« Par où commencer » compacté, carte repliée) : le garder.
- **Mode sombre** : le texte reste sur le fond ; ce qui se lit d'un coup d'œil ou se manipule (tableau, plaque, encarts) reprend un fond de carte, pour se détacher comme aujourd'hui.
- **Ce qui « fait généré »** (critique du mainteneur sur l'ancienne page À propos, 28/11) se retire : marques de gabarit répétées partout.
- **Vitesse** : un changement qui touche le premier écran suit la règle de vitesse (`MAINTENANCE.md`, Speed, décision du 30/11).

## Audit du 28/11 (rapport rendu dans la conversation, sans modification ; à revérifier sur la v4.13.2 avant de proposer, le premier écran a changé depuis, #68)

Annuaire :
1. Marques de gabarit de l'ancienne page À propos : une barre jaune sur chaque titre ; des étiquettes en majuscules à chasse fixe partout (tuiles de chiffres, filtres, mentions sur les cartes) ; une ligne de date avec un point médian.
2. Sur grand écran, environ 1700 px avant la première fiche : les onze tuiles, la carte du monde, les filtres. Piste : replier la carte aussi sur grand écran, ou la déplacer.
3. À 1280 px, les onze tuiles laissent une case vide.

Observatoire (la page qui fait le moins « générée », grâce à de vrais graphiques : nuage en échelle logarithmique, frise des derniers signes de vie, tableau de chaleur) :
4. La page n'a pas d'ouverture.
5. « Fabricant non établi » forme un mur de 19 noms en couleur d'accent.
6. Les en-têtes en majuscules sont coupés sur téléphone (« BOU-TIQUES »).
7. Sur téléphone, les étiquettes du nuage se chevauchent (Canada, Italie, France).

## Lignes « à l'occasion » jointes

- AL-46, mineurs des relectures de la v4.0, chacun dans la demande de sa page : cercles de « Dernier signe de vie » petits au doigt, graphique entre 480 et 640 px (Observatoire) ; libellés des chiffres à 1.5 px du bord à 320 px, lien de catégorie gris, `:has()` avant Firefox 121, étiquettes `pt` et `es` (annuaire, à situer) ; survol d'onglet sur l'en-tête des aperçus (`scripts/previews.py`) ; `#` vide du bouton de langue de la page À propos. Un point qui ne se reproduit plus sur la v4.13.2 se clôt comme tel.
- AL-97 : changement de langue après avoir ouvert le bloc « more » d'un mode marque et défilé dedans : le bloc revient fermé, la carte repère est dans un bloc fermé, la place est perdue (`placeBack`, `site-src/app.js` ; même chose avant la #70). Avec la demande de l'annuaire.

## Revérification sur la v4.13.2 (30/11, 15 h 56, site construit en local, Chromium de Playwright, captures à 320, 390 et 1280 px, clair et sombre, en anglais et en français)

1. Marques de gabarit : **toujours là** — barre jaune (`border-left` de `h2`) sur « Where to start », « Map of the brick world », « Directory » ; majuscules à chasse fixe sur les quatre tuiles de chiffres, les libellés des filtres (« CATEGORIES », « SCOPE », « CRITERIA »), la zone des cartes (« OFFICIAL LEGO », « EUROPE, AMERICA »), les en-têtes du tableau et de la recherche ; ligne de date « … on 25 Nov 2026 · activity read on 30 Nov 2026 ». Les tuiles ont en plus un filet de couleur en haut.
2. Distance avant la première fiche à 1280 px : **2086 px** (2080 en français) : chiffres, « Where to start » (11 besoins, 3 rangées), carte du monde ouverte (≈ 650 px), barre de recherche et filtres. Téléphone : 2069 px à 320, 1917 à 390, « Par où commencer » ouvert et carte repliée (forme gardée).
3. Case vide à 1280 px : **ne se reproduit plus** (quatre tuiles depuis la v4.4) : clos comme tel.
4. Observatoire sans ouverture : **toujours** (la page commence par « Beyond the directory »).
5. « Maker not established » : **toujours** 19 noms en couleur d'accent, en une ligne continue.
6. En-têtes coupés sur téléphone : **toujours** (« BOU-TIQUES », « COMPA-RA-TEURS », « COMMU-NAUTÉS » à 320 px en français).
7. Étiquettes du nuage qui se chevauchent sur téléphone : **ne se reproduit plus** (un nom posé sur un autre texte est retiré depuis la v4.4, son point garde l'infobulle) ; à 390 px, un point bleu isolé (Nouvelle-Zélande) reste sans nom : à regarder dans la demande de l'Observatoire.

AL-46, pour l'annuaire : libellés des tuiles à **2.5 px** du bord droit à 320 px (« RESOURCES », « CATÉGORIES », « RESSOURCES », 7 px à gauche) : se reproduit ; `:has()` toujours seul responsable de la colonne du bandeau d'une marque sans logo (`.banner:not(:has(.logo))`) ; lien de catégorie en fin de ligne de « Par où commencer » toujours gris sans soulignement ; bouton de langue de la page À propos : `href` réel (`../fr/about/`), le `#` vide est à rejouer au clic.

## Critères d'acceptation (écrits le 30/11 à 16 h 00, avant le travail ; tirés de la demande du mainteneur du 30/11 à 15 h 45, de ses décisions du 28/11 sur la page À propos et de la règle de vitesse du 30/11)

Demande de l'annuaire :
- **A1** Les trois marques de gabarit du point 1 sont retirées de l'annuaire (titres de section sans barre, libellés en casse de phrase dans la police du texte, ligne de date sans point médian), comme sur la page À propos ; preuve : captures avant et après, et recherche dans `site-src/style.css` des règles retirées.
- **A2** Sur grand écran, la première fiche arrive plus haut qu'avant (2086 px à 1280), en variantes s'il y a un choix de forme (`Preview-compare:`) ; preuve : mesure par script de la position de la première carte, avant et après, à 1280 et 1440 px, en anglais et en français.
- **A3** Téléphone (320 à 390 px) sans régression, élément par élément, face à la v4.13.2 : même ordre des blocs, « Par où commencer » et carte gardés dans leur forme, première fiche pas plus bas qu'avant ; preuve : captures avant et après, mesure de la première carte.
- **A4** Mode sombre : le texte reste sur le fond, les tuiles, encarts et cartes gardent leur fond de carte ; preuve : captures sombres.
- **A5** AL-97 : après un changement de langue avec le bloc « more » d'un mode marque ouvert et défilé, le bloc revient ouvert et la carte repère à sa place (écart de 2 px au plus) ; preuve : un cas nouveau dans le contrôle, rouge sur la v4.13.2, vert après.
- **A6** AL-46, points de l'annuaire et des pages communes : libellés des tuiles à au moins 6 px du bord à 320 px dans les deux langues (mesure) ; colonne du bandeau d'une marque sans logo tenue sans `:has()` ; lien de catégorie de « Par où commencer » lisible comme un lien ; `#` vide du bouton de langue de la page À propos et survol d'onglet de l'en-tête des aperçus corrigés ou clos s'ils ne se reproduisent plus ; étiquettes `pt` et `es` : tranchées dans la demande, avec leur raison.
- **A7** Contrôles verts : `scripts/check_site.py` avec et sans `--dejavu`, étalons des lots garde-attente et focus-marque (si `site-src/app.js` change), `scripts/measure_speed.py` selon la règle de vitesse (le premier écran change), tests, `build.py --check`, `hygiene.py`, `changes.py check` ; fragment `minor`.

Demande de l'Observatoire : critères B1 à B10, plus bas.

**Critère de correction des relectures** : se corrigent les constats qui touchent un critère A1 à A7, l'étalon d'un contrôle, ou une régression (téléphone, mode sombre, vitesse, place gardée) ; les autres suivent l'étape 3 de la clôture (geste sûr, ligne du registre, écart motivé).

## Observatoire : revérification sur la v4.15.1 (26/12, avant 11 h 30, site construit en local, captures à 320, 390, 560, 1024 et 1440 px, clair et sombre, en français et en anglais)

Toujours là : pas d'ouverture (4) ; « Fabricant non établi » en mur de couleur d'accent, 17 noms (5) ; en-têtes coupés sur téléphone (6) ; Nouvelle-Zélande sans nom à 390 px (7) ; barre jaune des titres, majuscules à chasse fixe (1, reste de l'annuaire) ; cercles de « Dernier signe de vie » de 11 px, frise entre 480 et 640 px serrée avec 90 px perdus à droite (AL-46). AL-103, AL-104 (place perdue et « C-48/09 P » coupé) et AL-105 : reproduits.

Nouveaux :
8. La frise donne « 0 » actif aux Marques, Boutiques et Lieux à visiter, que son texte dit non mesurés : un 0 qui se lit comme « toutes muettes ».
9. À 1440 px, environ 790 px vides sous la frise, à côté du tableau des marques, deux fois plus haut.
10. À 320 px, la colonne YouTube du tableau des marques est hors de l'écran, sans rien qui le dise.
11. Nuage : le sens du bleu et du gris n'est dit nulle part ; la ligne pointillée barre des noms (Allemagne, Italie) ; à 390 px, des points couvrent les chiffres de l'axe.

## Critères d'acceptation de l'Observatoire (écrits le 26/12 à 11 h 23, avant le travail)

- **B1** Une ouverture : titre visible et ce que la page montre, en deux variantes (`Preview-compare:`) ; le choix revient au mainteneur. Preuve : captures.
- **B2** Aucune marque de gabarit : plus de barre jaune ni de majuscules à chasse fixe dans `#view-obs` ; bandeau d'une marque sans bord gauche épais (AL-105), sa couleur gardée sur tout le tour. Preuve : captures, règles retirées de `site-src/style.css`.
- **B3** « Fabricant non établi » : noms en couleur de texte, toujours cliquables et reconnaissables comme tels.
- **B4** Tableau des marques : aucun mot d'en-tête coupé et les cinq colonnes visibles sans défilement de 320 à 1440 px, dans les deux langues, `--dejavu` compris ; cases d'au moins 24 px. Preuve : mesure par script.
- **B5** Frise : seules les catégories mesurées ; un appui à 22 px d'un cercle au plus ouvre le plus proche ; aucune bande vide de plus de 20 px à droite, forme étroite jusqu'à 600 px de dessin. Preuve : mesure et essai par script.
- **B6** Grand écran : pas de colonne vide sous un graphique à 1280 et 1440 px. Preuve : captures.
- **B7** Nuage : sens des couleurs écrit, noms lisibles sur la ligne, chiffres de l'axe dégagés, la Nouvelle-Zélande nommée à 390 px. Preuve : captures.
- **B8** AL-103 : en-tête et cellules de « Category » en cellules de tableau, alignés avec leur ligne à 1280 px. AL-104 : place gardée à 2 px près au changement de langue sur la page À propos (300, 600 et 1500 px, à 390 et 1280 px), avec un contrôle rouge avant et vert après ; « C-48/09 P » jamais coupé de 320 à 1440 px.
- **B9** Téléphone (320 à 390 px) sans régression face à la v4.15.1, élément par élément ; page pas plus longue. Mode sombre : cartes gardées.
- **B10** Contrôles verts : `scripts/check_site.py` avec et sans `--dejavu`, tests, `build.py --check`, `hygiene.py`, `changes.py check` ; fragment `minor`.

Non-objectifs : les données de l'Observatoire, l'ordre des quatre blocs, l'accès au clavier des points des graphiques (déjà absent, à part).

**Critère de correction des relectures** : se corrigent les constats qui touchent B1 à B10 ou une régression ; les autres suivent l'étape 3 de la clôture.

## Mesures

Demande de l'annuaire : #77 (30/11). Formes à choisir : 83df98e (carte ouverte, comme la v4.13.2), 4010703 (carte repliée), e1e1fff (carte repliée et « Par où commencer » en lignes) ; compléments à garder quelle que soit la forme : 64c75dd, 4b0cb2c, 9f751c5 (une forme écartée se retire par l'annulation de son commit).

| Première fiche (px) | en 320 | en 390 | en 1280 | en 1440 | fr 320 | fr 390 | fr 1280 | fr 1440 |
|---|---|---|---|---|---|---|---|---|
| v4.13.2 | 2069 | 1917 | 2086 | 1968 | 2150 | 1942 | 2080 | 1968 |
| carte ouverte | 2067 | 1889 | 2082 | 1964 | 2148 | 1940 | 2076 | 1964 |
| carte repliée | 2067 | 1889 | 1401 | 1358 | 2148 | 1940 | 1412 | 1358 |
| repliée, lignes | 2067 | 1889 | 1276 | 1276 | 2148 | 1940 | 1307 | 1276 |

- Libellés des tuiles à 320 px : « ressources » à 4.1 px du bord avant 4b0cb2c, 6.8 px après (10.5 px sous 360 px de large) ; autres libellés à 7 px au moins.
- Vitesse (`measure_speed.py --runs 3` trois fois alternées, tête contre 19968af) : série 1, une mesure au-delà de son écart (`fr 1440 list` +54 ms, écart 32), non retrouvée par la série 2 (+26, écart 33) ; le relecteur trouve `en 1440 list` +40 ms sur une série, non retrouvé dans les deux séries du chef de projet (−19, +12) : aucune perte retenue.
- AL-97 : cas « #langbtn in brand mode » de `check_site.py`, rouge sur 19968af (bloc replié, carte à 18 px), vert sur la branche ; reproduction à 390 px : carte à 15896 px au lieu de 245 avant, 245 après.
- AL-46 : `#` vide de la page À propos non reproduit (0 et 600 px, 1280 et 390 px) ; `pt` et `es` laissés tels quels (décision du 24/11, codes de langue sans infobulle ; aucun visiteur ne les a signalés).
- Étalons garde-attente 8 sur 8 et focus-marque 7 sur 7, `check_site.py` avec et sans `--dejavu` vert, sur la tête après les corrections de la relecture.

Demande de l'Observatoire (26/12, 11 h 45). Formes à choisir : 7861906 (titre et phrase), cc0e17c (titre, phrase et quatre chiffres qui mènent aux panneaux) ; la forme écartée se retire par l'annulation de cc0e17c, le reste est commun.

| Hauteur de la page (px) | en 320 | en 390 | fr 320 | fr 390 | en 1440 | fr 1440 |
|---|---|---|---|---|---|---|
| v4.15.1 | 5697 | 5245 | 5800 | 5273 | 3212 | 3221 |
| phrase | 5693 | 5245 | 5793 | 5240 | 3260 | 3245 |
| phrase et chiffres | 5922 | 5478 | 6022 | 5473 | 3361 | 3365 |

- **B9 ne tient que pour la première forme** : les quatre chiffres allongent la page d'environ 230 px sur téléphone ; ce coût est donné au mainteneur avec le choix.
- Contrôle nouveau « corrected defects » (`scripts/check_site.py`), rouge sur la v4.15.1, vert après : cellules du tableau, place sur la page À propos, appui près d'un cercle et sur un pays sans fiche, en-têtes et colonnes du tableau des marques à 320 px, chiffres de l'ouverture.
- Relecture (Opus, 26/12) : 0 bloquant, 2 à corriger (pays sans fiche qui en ouvrait un autre au doigt ; page plus longue sur téléphone), 11 mineurs, dont 9 corrigés ; écartés : la France sans nom sur le nuage à 768 px (son point garde l'infobulle), « Mattel Brick Shop » sur deux lignes à 1440 px (les en-têtes ont besoin de la largeur).
- Contre-vérification (Opus, 26/12) : 0 bloquant, 3 à corriger, 1 mineur, les quatre corrigés. Au doigt, un nom de pays ouvre son propre pays (il ouvrait le point le plus proche) ; le point touché est celui dont le centre est le plus proche, même sous un autre : les 12 pays sans fiche n'ouvrent plus rien à 320 px, dans les deux langues (4 ouvraient un voisin). La note du nuage dit « là où la place le permet » : le centre d'un point reste caché pour 5 ou 6 pays sur 44 sous 390 px (9 avant), aucun à partir de 768 px.
- Le contrôle « corrected defects » voit maintenant un mot coupé dans un en-tête : rouge sur la v4.15.1 et sur une copie qui reprend l'ancien style, vert sur la branche.
- Choix du mainteneur (29/12, 23 h 22) : titre, phrase et quatre chiffres (cc0e17c gardé). B9 cède donc sur ce point, en connaissance du coût.
