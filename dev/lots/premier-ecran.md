# Lot premier-ecran — le premier écran de l'accueil montré à l'arrivée

*Maintainer's working notes, in French: brief of the first-screen batch.*

Ligne : AL-82 de `dev/registre.md`, réorientée par le mainteneur le 29/11 à 13 h 25 (« réoriente AL-82 vers le premier écran ») ; elle visait d'abord la liste rendue à l'avance (mesure du 27/11 dans `dev/lots/acces-machines.md`). Version mineure. Relecture : ciblée Sonnet, captures à 320, 390, 1440 et 5120 px.

## Constat (29/11, mesures sur une copie du site)

- La liste commence à 1930 px du haut sur un téléphone de 390 px et à 1970 px sur un portable de 1440 px : elle n'est dans aucun premier écran (844, 900 ou 1440 px de haut). Gagner sur elle ne se voit pas à l'arrivée.
- Le premier écran (date de vérification, quatre chiffres, barre de recherche, « Par où commencer ») est caché par `style.css` (`html:not(.ready) #view-dir>:not(.hero)`) jusqu'à ce que `app.js` ait tourné, et `app.js` est en bas de la page, après les données (≈ 600 ko, 163 ko compressés) : en 4G lente, l'écran reste vide sous le titre jusque vers 1.5 s, puis tout paraît d'un coup. Les icônes de l'en-tête (réglages, thème) attendent aussi : `header.js` est après les données.
- Prototype (copie de `site/`, rien de commité) : ces éléments relevés après chargement et écrits dans la page paraissent vers 0.34 s au lieu de ≈ 1.5 s. Défauts du prototype : la mise en page saute à l'arrivée du script sur téléphone (`layout()` de `app.js` déplace « Par où commencer » et cache le titre « Annuaire »), et « Par où commencer » dépend du pays du visiteur (`VC` de `app.js`).

## Voies comparées

- **Retenue (29/11, après essai) : deux blocs de données.** Le premier bloc, puis `app.js`, en tête de ce que le navigateur reçoit ; `url`, `contact`, `same`, `sources` et le résumé (`PAGE_LATE`, `PAGE_LATE_TEXTS` de `scripts/build.py` : ce que seules les cartes et l'index de recherche lisent) dans un second bloc en fin de page, fusionné par position à `DOMContentLoaded` ; la liste, l'index de recherche, une fiche ouverte et la place gardée au changement de langue attendent ce bloc. Toute la logique reste dans `app.js`, une seule fois, et le premier écran est juste pour tous les pays. `header.js` monte juste après l'en-tête ; les icônes de « Par où commencer » sont demandées dès l'en-tête de la page (`preload_icons`), sans quoi elles arrivaient en dernier (essai : 1.3 s à 1440 px sans elles). Jusqu'à la fin d'`app.js` : 83 ko compressés sur 163 (anglais) et 167 (français) pour la page entière ; avant le lot, `app.js` venait après toute la page.
- Écartée après essai : la construction écrit le premier écran (prototype du 29/11 : paraît vers 0.34 s) : « Par où commencer » dépend du pays et de la langue du visiteur (15 versions différentes sur 17 langues de navigateur essayées), une version écrite d'avance aurait changé à l'arrivée du script pour la plupart des visiteurs, et la logique aurait été écrite deux fois.
- Écartée : rendre le premier écran par un navigateur pendant la construction : un navigateur dans chaque construction (Version, Pages, aperçus, Check).
- Écartée : la liste à l'avance (AL-82 d'origine) : hors du premier écran, page +59 %, recherche utilisable +0.7 s.

## Étalon et critère (écrits avant le travail)

- Mesure nouvelle dans `scripts/measure_speed.py` : **premier écran**, l'instant de la navigation après lequel l'image du premier écran ne change plus (capture vidéo du navigateur, au pixel près), et le **décalage de mise en page** (somme des `layout-shift`) jusqu'à 2 s après la liste ; à 390 px comme aujourd'hui, et à 1440 px.
- Gardé si le premier écran gagne 10 % au moins sur la plus lente des deux pages (règle du 24/11, `MAINTENANCE.md`, « la mesure qu'il vise »), sans perte de plus de 10 % sur la liste, l'attente, la prise de focus et la première recherche, et sans décalage de mise en page plus grand qu'avant.
- Constats corrigés dans le lot : ceux qui touchent le premier écran, l'étalon, ou une régression (mise en page qui saute, texte ou lien faux, accessibilité) ; les autres suivent l'étape 3 de la clôture de `passation`.

## Mesures

`scripts/measure_speed.py`, 7 passages, médianes, plus lente des deux pages ; avant : `main` à 0751517 (v4.12), après : branche `premier-ecran` à b6da8c5.

| Mesure | Avant | Après | Écart |
|---|---|---|---|
| Premier écran, 390 px | 1572 ms | 1025 ms | −35 % |
| Premier écran, 1440 px | 1832 ms | 1088 ms | −41 % |
| Liste, 390 px | 1498 ms | 1316 ms | −12 % |
| Décalage de mise en page (390 et 1440 px ; 1440x2200, 3840x2160, 1440x3000 par l'essai de relecture) | 0 | 0 | — |
| Attente, prise de focus (tâche la plus longue) | moins de 50 ms | moins de 50 ms | — |
| Première recherche (tâche la plus longue, en / fr) | 62 / 50 ms | 57 / 54 ms | bruit |

La relecture a mesuré de son côté −33 % et −40 % sur le premier écran, −8 % sur la liste.

Étalon de correction : la page finale (annuaire rempli, forces et faiblesses lues, Observatoire, titre, adresse, focus, défilement) identique avant et après pour 14 arrivées (accueil, recherches, filtres, fiche, Observatoire, tableau, marque) à 390 et 1440 px, en anglais et en français, langues de navigateur variées : 28 cas sur 28, seule la classe `late` de `<html>` en plus (script de la session, hors dépôt).

## Relecture (ciblée Sonnet, 29/11)

Aucun bloquant ; six « à corriger » : action en attente jamais remplacée par une action suivante, ligne « marque » ou « tout » de « Par où commencer » cliquée pendant l'attente (défilement et focus perdus), pied de page visible sous l'annuaire vide sur un écran haut (décalage de 0.05 à 0.07), adresse `#entry=` perdue pendant l'attente : corrigés (b6da8c5), vérifiés par un serveur qui retient le second bloc 3 s ; cahier et carte des fichiers de la ligne du lot : corrigés dans `dev/`. Mineurs corrigés : texte du fragment, de `MAINTENANCE.md` et de `scripts/hygiene.py`, frappe écrasée à l'arrivée du bloc, place du changement de langue lue tout de suite, index de recherche sans scrutation, mesure qui échoue sans image. Écartés : compte de l'annuaire sans la recherche pendant l'attente, retour en arrière pendant l'attente (fenêtre d'une seconde, juste à l'arrivée du bloc). Garde à poser : AL-93.

Contre-vérification 1 (Sonnet) : les six corrections tiennent ; deux « à corriger » de plus sur l'action en attente : l'arrivée de `details.json` en mode marque l'effaçait (né de la correction : premier constat de non-convergence sur cette partie), un changement de vue ne la remplaçait pas ; corrigés (a8772f5). Mineurs : chiffres de ce cahier (corrigés) ; adresse d'une fiche cliquée pendant l'attente après une arrivée par `#entry=` (écarté : l'adresse se corrige à l'arrivée du bloc, une seconde).

Contre-vérification 2 (Sonnet) : les deux corrections tiennent, essais avant et après ; un mineur écarté : une frappe suivie d'un clic en moins de 120 ms (délai de la barre de recherche) fait gagner la frappe.

## Limites connues

- Pendant la seconde qui suit le premier écran, la liste est vide et la recherche attend le second bloc : un mot tapé avant est cherché à son arrivée.
