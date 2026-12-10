# Lot vitesse-fine — les deux pistes de l'essai Lighthouse et DevTools

*Maintainer's working notes, in French: brief of the batch that tries the two leads of the Lighthouse and DevTools trial.*

Lignes : AL-98, AL-99 de `dev/registre.md`, lancées par le mainteneur le 30/11 à 13 h 11 (« Fais ce lot vitesse maintenant »). Correctif (vX.Y.Z) si un changement est gardé (fragment de type `patch`, rien de visible). Relecture : ciblée Sonnet.

## Objet

1. AL-99 : le texte des scripts de la page (`site-src/app.js`, `site-src/header.js`) est inséré tel quel par `scripts/build.py`, commentaires et blancs compris.
2. AL-98 : au démarrage sur téléphone, `barH` lit `offsetHeight` de la barre juste après le déplacement des blocs et force une mise en page (31 ms sous trace, téléphone lent).

## Décision (le mainteneur, 30/11 à 13 h 37)

« ok pour ta recommandation sur les vitesses, avance » : la règle des 10 % (`MAINTENANCE.md`, Speed, décision du 24/11) est remplacée par celle-ci : un changement fait pour la vitesse est gardé s'il ne perd nulle part au-delà du bruit (9 passages alternés au moins de chaque ; perte au-delà du bruit : la médiane bouge de plus que l'écart entre quartiles des passages d'avant) et s'il gagne dans le même sens sur les deux pages, ou gagne des octets, exacts ; il n'ajoute ni dépendance ni étape aux workflows qui publient. Écrite dans `MAINTENANCE.md` par la demande #73. Amendée sur décision du mainteneur du 30/11 à 14 h 40 (« ok »), après la relecture : une perte au-delà du bruit ne compte que si une seconde série de 9 passages alternés la retrouve sur la même mesure (une vingtaine de mesures comparées : une passe son écart par hasard) ; le gain se juge sur la mesure que vise le changement, ou en octets.

## Mesures préalables (30/11, site construit à `main` 4194478)

- Octets compressés (gzip 6, comme `scripts/measure_speed.py`) : page entière 164181 o ; `app.js` avec ses chaînes 31312 o, 26795 o sans commentaires ni blancs (terser `--comments false`), 24695 o compressé et raccourci (terser `--compress --mangle`) ; `header.js` 2018 o, 1649 o, 1568 o. Gain : 4.9 KB à 7.1 KB, soit 3 à 4 % de la page, environ 25 à 35 ms à 1.6 Mbit/s.
- Coût : terser à la construction mettrait Node dans Pages, Version et Preview, qui n'en ont pas (Check l'a).

## Étalon et critère

Pour chaque variante : octets compressés de la page (exacts) ; `scripts/measure_speed.py` en passages alternés avec `main` (9 au moins de chaque) : premier écran et liste à 390 et 1440 px, décalages, tâche la plus longue et temps bloqué, puis repos, focus et recherche. Une variante qui change le texte servi passe aussi `python3 scripts/check_site.py` (avec et sans `--dejavu`) et les deux étalons des lots garde-attente et focus-marque.

## Mesures des variantes (30/11, 13 h 20 à 14 h 05)

Variantes, toutes construites depuis `main` à 293231d : `base` (le site tel quel) ; `min` (chaque script inline passé par terser `--comments false`, mesure seulement, CSP non recalculée) ; `barh` (`layout` lit la barre après le premier affichage : `requestAnimationFrame(()=>setTimeout(barH))`). `scripts/measure_speed.py --runs 3`, trois tours alternés (base, min, barh puis min, barh, base deux fois), 9 passages par variante et par page ; médiane et quartiles des passages, en ms (décalages : score) :

```
mesure                  n |                  base |                   min |                  barh | écart base (Q1-Q3)
en first                9 |     918 [  878- 1092] |     901 [  854- 1054] |     913 [  882-  954] | 214
en list                 9 |    1268 [ 1236- 1349] |    1247 [ 1210- 1386] |    1230 [ 1216- 1256] | 112
en longest              9 |     227 [  178-  338] |     212 [  173-  334] |     173 [  158-  210] | 161
en blocking             9 |     207 [  158-  360] |     242 [  132-  396] |     154 [  122-  215] | 202
en shift                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
en quiet                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
en focus                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
en search               9 |       0 [    0-   74] |       0 [    0-   56] |       0 [    0-   60] | 74
en 1440 first           9 |    1014 [  964- 1137] |     946 [  906-  985] |     966 [  941-  988] | 172
en 1440 list            9 |    1344 [ 1276- 1595] |    1266 [ 1245- 1300] |    1261 [ 1236- 1300] | 318
en 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
fr first                9 |     920 [  909-  993] |     899 [  880-  939] |     911 [  893-  964] | 84
fr list                 9 |    1276 [ 1264- 1356] |    1256 [ 1216- 1289] |    1286 [ 1241- 1315] | 92
fr longest              9 |     205 [  192-  268] |     224 [  200-  252] |     198 [  170-  220] | 76
fr blocking             9 |     213 [  166-  268] |     210 [  178-  252] |     182 [  147-  212] | 102
fr shift                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
fr quiet                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
fr focus                9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
fr search               9 |       0 [    0-   25] |       0 [    0-   84] |       0 [    0-   26] | 25
fr 1440 first           9 |     972 [  940- 1086] |     952 [  920- 1018] |     966 [  936- 1034] | 146
fr 1440 list            9 |    1307 [ 1284- 1373] |    1303 [ 1257- 1316] |    1341 [ 1283- 1421] | 90
fr 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] |       0 [    0-    0] | 0
```

- Octets compressés : `min` gagne 5046 o (accueil anglais) et 5088 o (français), environ 3 % de la page. Commentaires seuls retirés par une règle Python sans outil (lignes `//` entières et commentaires `  // ` de fin de ligne) : 4191 o sur `app.js` ; le programme reste le même (sortie de terser `-b --comments false` identique avant et après).
- Temps : aucune différence ne dépasse l'écart entre quartiles de `base`. `barh` abaisse la tâche la plus longue et le temps bloqué sur les deux pages (médianes 227 → 173 et 207 → 154 ms en anglais, 205 → 198 et 213 → 182 ms en français), dans le bruit ; `min` abaisse premier écran et liste de 1 à 7 %, dans le bruit ; aucune perte au-delà du bruit pour l'une ou l'autre.

## Mesures de la variante livrée (demande #73)

Contrôles sur ce build (ac394d5 ; les commits suivants ne changent pas la page servie, octets identiques) : `python3 scripts/check_site.py` avec et sans `--dejavu` verts, étalons `dev/lots/garde-attente/etalon.py` (8 défauts) et `dev/lots/focus-marque/etalon.py` (7 défauts) verts, test `ServedScripts` vu en échec sur une règle qui coupait aussi les `//` des adresses.

Build de la branche (`script()` en Python, `barH` différée) contre `main` à f517df4, `--runs 3` trois fois en alternance, 9 passages de chaque, deux séries. Octets compressés (gzip 6) : accueil anglais 164181 → 159814, français 168393 → 163975.

Série 1 (14 h 10 à 14 h 35) :

```
mesure                  n |                  base |                   lot | écart base (Q1-Q3)
en first                9 |     986 [  958- 1014] |     951 [  900- 1032] | 56
en list                 9 |    1322 [ 1276- 1346] |    1286 [ 1246- 1310] | 70
en longest              9 |     250 [  234-  278] |     221 [  184-  294] | 44
en blocking             9 |     295 [  270-  326] |     257 [  198-  321] | 56
en shift                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en quiet                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en focus                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en search               9 |      52 [    0-   59] |      56 [   26-   78] | 59
en 1440 first           9 |    1120 [ 1052- 1146] |    1045 [ 1021- 1146] | 94
en 1440 list            9 |    1337 [ 1314- 1400] |    1327 [ 1303- 1426] | 86
en 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr first                9 |     955 [  944- 1015] |     942 [  920-  956] | 71
fr list                 9 |    1296 [ 1275- 1304] |    1278 [ 1263- 1346] | 28
fr longest              9 |     244 [  226-  299] |     230 [  218-  250] | 73
fr blocking             9 |     248 [  224-  282] |     241 [  238-  302] | 58
fr shift                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr quiet                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr focus                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr search               9 |      57 [    0-   64] |      57 [   28-   78] | 64
fr 1440 first           9 |    1052 [ 1019- 1098] |    1011 [  990- 1044] | 79
fr 1440 list            9 |    1317 [ 1310- 1366] |    1309 [ 1273- 1367] | 56
fr 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] | 0
```

Série 2 (15 h 05 à 15 h 30), après la relecture :

```
mesure                  n |                  base |                   lot | écart base (Q1-Q3)
en first                9 |    1045 [  982- 1072] |     934 [  914-  951] | 90
en list                 9 |    1311 [ 1272- 1322] |    1258 [ 1242- 1274] | 50
en longest              9 |     309 [  269-  336] |     216 [  186-  229] | 67
en blocking             9 |     309 [  290-  359] |     218 [  198-  258] | 69
en shift                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en quiet                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en focus                9 |       0 [    0-    0] |       0 [    0-    0] | 0
en search               9 |      62 [   26-   83] |      53 [   25-   76] | 57
en 1440 first           9 |    1027 [ 1004- 1047] |    1052 [ 1004- 1064] | 43
en 1440 list            9 |    1327 [ 1293- 1384] |    1294 [ 1278- 1312] | 92
en 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr first                9 |     982 [  953- 1020] |     938 [  914-  966] | 68
fr list                 9 |    1381 [ 1314- 1408] |    1295 [ 1272- 1318] | 94
fr longest              9 |     256 [  238-  284] |     208 [  185-  246] | 46
fr blocking             9 |     320 [  260-  355] |     230 [  202-  310] | 95
fr shift                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr quiet                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr focus                9 |       0 [    0-    0] |       0 [    0-    0] | 0
fr search               9 |      55 [    0-   72] |      57 [    0-   76] | 72
fr 1440 first           9 |    1060 [ 1035- 1102] |    1043 [ 1016- 1086] | 66
fr 1440 list            9 |    1344 [ 1308- 1367] |    1319 [ 1314- 1383] | 58
fr 1440 shift           9 |       0 [    0-    0] |       0 [    0-    0] | 0
```

## Relecture ciblée (30/11) et suites

- À corriger : notes du mainteneur absentes de la demande ; elles vont sur `main` par des commits `dev/` (usage du dépôt depuis la #29) : cahier, registre et contexte mis à jour.
- À corriger : gain de temps non démontré pour la variante livrée. La série du relecteur (9 passages de chaque, machine partagée) trouve une perte à peine au-delà du bruit au premier écran à 1440 px en anglais (1083 → 1123 ms pour un écart de 38) et une égale au bruit au temps bloqué en français ; aucun des deux changements ne peut ralentir le bureau (moins d'octets ; `barH` ne joue que sur téléphone), et la série 2 ci-dessus ne la retrouve pas (+25 ms pour un écart de 43). Constat sur la règle elle-même : avec une vingtaine de mesures comparées, une passe l'écart entre quartiles par hasard assez souvent ; règle amendée sur décision du mainteneur (ci-dessus). Avec elle, le lot passe : aucune perte retrouvée par les deux séries sur une même mesure ; gain sur la mesure visée (premier écran à 390 px : −35 et −13 ms en série 1, −111 et −44 ms en série 2) et en octets (−4.4 KB).
- Mineurs corrigés : docstrings de `script()` et `assemble()`, test sauté sans `node`, fragment réduit à ce que voit le visiteur (la règle n'est pas pour le CHANGELOG), carte des fichiers du lot dans le registre.
- Mineurs écartés : seuil de gain au-delà du bruit (la règle amendée demande un gain dans le même sens sur la mesure visée, sans seuil, décision du mainteneur) ; convention des commentaires dite seulement dans la docstring de `script()` (un commentaire d'une seule espace reste servi, sans effet sur le programme) ; budget par entrée de `index.html` à 3.7 % de marge au lieu de 2.3 % (sous les 5 % de la note).
