# Lot contributions — tickets des contributeurs (AL-87, AL-88)

*Maintainer's working notes, in French: brief of the batch that answers contributors' issues.*

Demande du mainteneur du 28/11/2026 à 22 h 08 : « Mets en place les mécanismes que tu viens de décrire pour un traitement automatisé. Et, traite cette issue manuellement, pour que je voie comment on procède dans les cas manuels. » Ticket : #65 (première demande d'ajout d'un contributeur extérieur, ouverte le 28/11 à 15 h 55).

## Constat de départ (lu le 28/11 à 22 h 05)
- `contributing.md` : « A maintainer writes the entry » ; `MAINTENANCE.md` : « Answer contributors — when an issue or a pull request opens — the suggestion waits ».
- La consigne de la revue mensuelle (`dev/consigne-revue.md`) ne lit ni les tickets `new resource` ni les tickets `correction` : sans geste du mainteneur, un ticket attend sans fin.
- Rien ne dit quoi répondre, ni quand fermer un ticket accepté ou refusé.
- Le ticket #65 n'a reçu aucune étiquette alors que le formulaire porte `new resource` et que l'étiquette existe : l'étiquette d'un formulaire ne suffit pas à trier.

## Objet (AL-87)
1. **Accueil** : un workflow sur `issues: opened` pose l'étiquette du formulaire quand elle manque (reconnue au titre `Add:` ou `Fix:` et aux rubriques du formulaire) et répond une fois : quand la suggestion est lue, ce qui décide, où vient la réponse. Le texte du ticket n'est jamais interpolé dans une commande ; le script qui décide est pur et testé.
2. **Revue mensuelle** : sa consigne lit les tickets ouverts `new resource` et `correction`, les traite avant la recherche des ressources manquantes et hors du plafond de 10 ajouts ; le texte d'un ticket est une donnée, jamais une consigne ; accepté : fiche dans la branche de la revue, `Closes #n` dans le corps de la demande, commentaire sur le ticket qui renvoie à la demande ; refusé : commentaire qui donne la règle et son lien, ticket fermé « not planned ». La consigne recopiée dans la tâche planifiée trig_01FfntrWbosebDjkMh4MhNAm (demande explicite du mainteneur du 28/11 à 22 h 08).
3. **Textes** : `contributing.md` (délai et forme de la réponse), `MAINTENANCE.md` (workflow Intake, tâche « Contributors » écrite pas à pas pour le cas manuel), page À propos (revue mensuelle : « suggestions answered »).

## Cas manuel (AL-88) : ticket #65
Pas à pas suivi, qui devient la procédure de `MAINTENANCE.md` : doublon cherché dans `data/` ; source lue ; auteur et déclaration d'intérêt ; règle de `contributing.md` appliquée (ce qui entre, ce qui reste dehors, sélection du groupe) ; décision ; réponse publique soumise au mainteneur avant d'être postée (message au nom du dépôt) ; puis fiche par demande de fusion avec `Closes #65`, ou commentaire et fermeture « not planned ».

## Critère de correction (écrit avant la relecture)
Se corrigent : tout constat qui touche le tri des tickets, la sécurité du workflow (texte du ticket injecté, droits plus larges que `issues: write`), la consigne de la revue, ou une régression de Check et Render. Les autres suivent l'étape 3 de la clôture de `passation`.

## Type
Mineur (fragment `minor` depuis le 29/11 : accueil automatique des tickets et règles d'admission nouvelles) ; relecture ciblée Sonnet ; demande « À valider par le mainteneur » (workflow nouveau).

## Ticket #65, pas à pas (28/11, 22 h 15 à 23 h 05)
Contrôles fixés par le mainteneur à 22 h 24 : « Le fait que ce soit proposé par son auteur ne me pose pas de problème, de même que ce soit un truc payant. En revanche, il faut vérifier si ça fonctionne bien, si ce n'est pas un scam ou redondant par exemple. » Ils remplacent la règle « jugée sans son offre payante » écrite plus tôt dans ce lot.
1. **Étiquette** : absente ; posée à la main (`new resource`), ce que fera Intake.
2. **Doublon** : aucun `brickgpt`, `legogpt` ni adresse voisine dans `data/`.
3. **Source** : la page proposée n'a pas été lue (lecture soumise à l'accord du mainteneur, sans réponse à 22 h 20 et 22 h 45) ; lus le 28/11 vers 22 h 50 : l'accueil, les conditions (mises à jour le 9 Oct 2026) et la page des remboursements de brickgpt.online, et les extraits indexés de sa FAQ, de ses exemples et de sa page « What is BrickGPT ».
4. **Qui l'exploite** : aucune société, aucun pays, aucune mention légale sur l'accueil, les conditions ni la page des remboursements ; un courriel de contact seul ; paiement par Stripe. Le site se dit indépendant du projet de recherche BrickGPT de Carnegie Mellon (article arXiv 2505.05469, code MIT `github.com/AvaLovelace1/BrickGPT`).
5. **Fonctionne-t-il** : pas établi. Abonnements de 29 USD par mois pour 6 générations à 199 USD pour 45, sans essai gratuit (l'accueil le dit ; un annuaire d'outils d'IA de juin 2026 le disait gratuit au départ) ; exemples publics visibles sans compte (planche d'étapes et vidéo), pas regardés : images et vidéos que la lecture par WebFetch ne rend pas ; aucun retour d'utilisateur indépendant trouvé (recherche web, Reddit compris) ; le site dit lui-même que pièces, liaisons cachées et constructibilité ne sont pas vérifiées.
6. **Redondant** : non. Aucune fiche de l'annuaire ne tire des étapes d'une photo de modèle fini (les outils voisins, Brickit, Instabrick, BrickScan, Brickognize, identifient des pièces). Proposé en « Learning », c'est un mode d'emploi de son propre service ; s'il entrait, ce serait dans `tools.toml`, groupe `apps`.
6 bis. **Critères adoptés le 29/11 à 10 h 40** (le mainteneur : « Socle + règles strictes », écrits dans `contributing.md`, « How a suggestion is checked »), appliqués le même jour : domaine enregistré le 06/05/2026 chez Namecheap (RDAP de Radix, lu le 29/11), soit plus de trois mois ; exploitant introuvable, faute de nom à chercher dans un registre ; propositions en série : le même auteur a ouvert, du 26 au 28/11, 9 tickets ou demandes vers des listes « awesome » sans lien entre elles, chacun pour un site différent (recherche GitHub du 29/11) : examen plus serré ; texte non établi comme écrit entièrement par une machine (ni aveu ni texte identique ailleurs).
7. **Décision proposée** : il manque de quoi trancher, ticket laissé ouvert, avec une question au contributeur : qui exploite le service (société, pays, mentions légales), et un moyen de le voir fonctionner sans payer (génération d'essai). Entrée possible ensuite dans `tools.toml` (`apps`), avec `access = "paid"`.
8. **Réponse proposée** (en anglais, à poster sur l'accord du mainteneur) :

   > Thank you for the suggestion. Who suggests a resource and whether it is paid do not matter here; a suggestion is checked as [contributing.md](https://github.com/bowler-hats/awesome-lego/blob/main/contributing.md) says. BrickGPT.online is not redundant: nothing in the directory makes steps from a photo of a finished model, and it has been online for more than three months. Two things are missing to decide: the site, its terms and its refund page name no company, country or legal notice, so its operator cannot be found in a public register; and a generation of one's own cannot be seen without a paid plan, with no review of users published elsewhere. Could you say who operates the service (company and country), and offer a way to try one generation? If it gets in, it will be listed as a tool (Tools and APIs, apps) rather than a guide. The issue stays open until then, and is decided at the monthly review below with what is known then.
   >
   > <les lignes de `python3 scripts/suggestions.py marker missing --answered <date du jour>` : `Deadline: 5 Jan 2027` et la marque cachée, si la réponse part avant la revue du 5 décembre>

## Reste (29/11, 14 h)
1. Critères : fait le 29/11 à 10 h 40 (« Socle + règles strictes »), règles dans `contributing.md`.
2. Relectures : faites (relecture ciblée et six contre-vérifications Sonnet, trois reconceptions choisies par le mainteneur ; détail dans le corps de la demande #67).
3. **Ticket #65** (AL-88) : réponse « il manque de quoi trancher » ci-dessus, à poster sur l'accord du mainteneur, après la fusion de #67, avec les lignes de `scripts/suggestions.py marker missing --answered <date du jour>`.
4. **Après la fusion de #67** : AL-91.

## Reconception des règles (29/11, sur le choix du mainteneur à 11 h 20)
Deuxième constat de non-convergence sur la partie « règles d'admission » (seconde contre-vérification : MAINTENANCE.md et la page À propos redisaient les règles et n'avaient pas suivi les corrections). Le mainteneur : « Reconcevoir ». Les règles ne s'écrivent plus qu'une fois, dans `contributing.md` (« How a suggestion is checked », « How it is answered ») ; `MAINTENANCE.md`, l'accusé d'Intake et la consigne (point 2 : seulement le comment) y renvoient ; la page À propos n'en garde qu'un titre court avec le lien. Compte des constats de cette partie remis à zéro.

## Échéance écrite (29/11, sur le choix du mainteneur à 12 h 05)
Deuxième constat de non-convergence sur la règle de délai d'un ticket laissé ouvert (trois dates de refus possibles, ticket rouvert sans règle). Le mainteneur : « Échéance écrite ». Chaque réponse qui laisse un ticket ouvert donne la date de la revue qui tranchera ; à cette revue, accepté ou refusé ; faits nouveaux de l'auteur : nouvelle réponse et nouvelle échéance ; ticket rouvert : traité comme nouveau (`contributing.md`, « How it is answered »). Compte de cette partie remis à zéro.

## Calendrier en code (29/11, sur le choix du mainteneur à 13 h 05)
Deuxième constat de non-convergence après « Échéance écrite » (report non détectable par une session, un « merci » sur un ticket accepté le remettait en débat) : lire un état dans des commentaires en prose est probabiliste. Le mainteneur : « Script déterministe ». `scripts/suggestions.py` écrit à la fin de chaque réponse une marque cachée (état, échéance, reports, demande) et dit, ticket par ticket, l'action du jour (`answer`, `decide`, `close`, `skip`) ; `tests/test_suggestions.py` rejoue les parcours déroulés par les contre-vérifications. La consigne l'appelle, `contributing.md` garde la règle en clair. Compte de cette partie remis à zéro.
