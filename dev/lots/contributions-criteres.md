*Maintainer's working notes, in French: research of 28 Nov 2026 on the checks applied before admitting a suggested resource (lot contributions, AL-87). Rendu d'un sous-agent Opus, non retouché ; affirmations vérifiées par le chef de projet : sindresorhus/awesome (30 jours, propositions entièrement produites par une IA refusées, lu le 28/11).

# Contrôles avant admission d'une ressource proposée : ce que font les annuaires tenus avec soin

Recherche du 28/11/2026 pour l'annuaire Awesome LEGO (https://3001.club/, dépôt actarus314/awesome-lego). Lecture seule, aucun compte, aucun paiement.

Base de comparaison, lue dans `/home/claude/awesome-lego/contributing.md` : « What gets in » (public visé, système de briques, accessible et actif ou de référence, boutiques avec conditions de livraison, marques avec site officiel, outils et services qui fonctionnent comme annoncé, un service payant dit qui l'exploite (mentions légales, société, pays), une ressource proposée par son auteur est jugée comme les autres, une source datée par fiche) et « What stays out » (liens d'affiliation ou de parrainage, raccourcisseurs, pages inutiles sans compte, copies d'instructions protégées, contrefaçons présentées comme de marque LEGO, autopromotion sans substance). Ces règles ne disent rien aujourd'hui de la redondance, d'un âge minimal, des contributions produites par une IA ni des propositions en série.

Légende des rangs : **officielle** = règle publiée par l'organisme qui l'applique ; **officielle, copie indexée** = page officielle lue par Exa (copie d'indexation, date de capture non donnée) ; **article tiers** ; **forum** = retour d'usage ou fil communautaire, source originale pour ce retour. « Vivante » = page en ligne au moment de la lecture ; « instantané » = archive ou copie figée.

---

## Question 1 — Critères d'admission écrits par les listes et annuaires tenus avec soin

| Critère | Ce qu'il vérifie | Qui l'applique | Lien | Date | Rang |
|---|---|---|---|---|---|
| Ancienneté minimale de 30 jours | La liste existe depuis 30 jours à compter du premier vrai commit ou de son ouverture au public | sindresorhus/awesome | [pull_request_template.md](https://github.com/sindresorhus/awesome/blob/main/pull_request_template.md) | branche main, non daté, lu le 28/11/2026 | officielle, copie indexée, vivante |
| Pas de contenu produit par une IA | « Fully AI-generated pull requests are not accepted » ; la liste « Is not AI-generated » | sindresorhus/awesome | idem | idem | idem |
| Pas de doublon | « Not a duplicate. Please search for existing submissions » | sindresorhus/awesome | idem | idem | idem |
| Pas d'élément abandonné | Pas d'élément non maintenu, archivé, déprécié ou sans documentation | sindresorhus/awesome | idem | idem | idem |
| Recommandation personnelle | Ne mettre que ce que soi-même ou un contributeur peut recommander ; mieux vaut omettre qu'en mettre trop | sindresorhus/awesome, manifeste | [awesome.md](https://github.com/sindresorhus/awesome/blob/main/awesome.md) | non daté | officielle, copie indexée, vivante |
| Description objective | Une description objective, pas un slogan ni un texte publicitaire | sindresorhus/awesome | modèle cité plus haut | non daté | officielle, copie indexée |
| Effort de relecture demandé à qui propose | La personne qui propose relit d'abord au moins 4 autres propositions ouvertes | sindresorhus/awesome | modèle cité plus haut | non daté | officielle, copie indexée |
| Première version publiée il y a plus de 4 mois | Les projets trop jeunes sont refusés (réponse type « No tagged releases ») | awesome-selfhosted | [PULL_REQUEST_TEMPLATE.md](https://github.com/awesome-selfhosted/awesome-selfhosted-data/blob/master/.github/PULL_REQUEST_TEMPLATE.md), [CONTRIBUTING.md](https://github.com/awesome-selfhosted/awesome-selfhosted-data/blob/master/CONTRIBUTING.md) | branche master, non daté | officielle, copie indexée, vivante |
| Maintenance active, instructions qui fonctionnent | « Actively maintained », « working installation instructions » ; retrait si plus d'activité depuis 6 à 12 mois ou si le logiciel ne fonctionne pas | awesome-selfhosted | idem | idem | idem |
| Une ressource par proposition, recherche préalable dans les propositions fermées | Évite les lots et les reprises de propositions déjà refusées | awesome-selfhosted | idem | idem | idem |
| Contribution humaine | « Machine/LLM-generated contributions are not allowed and will result in a ban » | awesome-selfhosted | CONTRIBUTING.md cité plus haut | idem | idem |
| Signaler les dérivés | Mentionner « (fork of X) » et lier la liste des différences avec le projet d'origine | awesome-selfhosted | idem | idem | idem |
| Signaler la dépendance à un tiers | Champ `depends_3rdparty` : dépend d'un service hors du contrôle de l'utilisateur | awesome-selfhosted | [addition.md](https://github.com/awesome-selfhosted/awesome-selfhosted-data/blob/master/.github/ISSUE_TEMPLATE/addition.md) | non daté | officielle, copie indexée |
| Délai d'au moins une semaine après approbation | Laisse le temps à d'autres de réagir avant la fusion | awesome-selfhosted | PULL_REQUEST_TEMPLATE.md | non daté | officielle, copie indexée |
| Fonctionne comme décrit | « functional and implement all the features described in the description » | F-Droid | [Inclusion Policy](https://f-droid.org/docs/Inclusion_Policy/) | non daté | officielle, copie indexée, vivante |
| Valeur propre | Pas de simple changement de nom sans amélioration notable par rapport à une app déjà présente | F-Droid | idem | idem | idem |
| Ancienneté de 3 mois, sauf exceptions | 3 mois de développement actif, sauf usagers déjà réels, auteur connu ou app d'événement | F-Droid | idem | idem | idem |
| Pas d'identifiant ni de nom qui reprend ceux d'un autre | Un dérivé change d'identifiant, de nom et d'icône ; un identifiant qui reprend le domaine d'un autre est rejeté | F-Droid | idem | idem | idem |
| Liens de don vérifiés | Les liens de don doivent venir du compte qui publie le code source ou du site principal du projet | F-Droid | idem | idem | idem |
| « Anti-features » : étiqueter au lieu d'exclure | Étiquettes Ads, Tracking, Non-Free Network Services, Tethered Network Services (dépend d'un seul service difficile à remplacer), Known Vulnerability… affichées à l'usager | F-Droid | [Anti-Features](https://f-droid.org/docs/Anti-Features/) | non daté | officielle, copie indexée, vivante |
| La charge de la preuve revient à qui ajoute | « The burden of providing this justification is on the person who wants to include an external link » | Wikipedia | [WP:EL](https://en.wikipedia.org/wiki/Wikipedia:External_links) | non daté (révision non relevée) | officielle, copie indexée, vivante |
| Ressource unique (ELNO 1) | Le site apporte quelque chose de plus que ce qui est déjà là | Wikipedia | idem | idem | idem |
| Pas d'informations trompeuses ni de maliciels (ELNO 2 et 3) | Exactitude, sécurité | Wikipedia | idem | idem | idem |
| Pas de promotion (ELNO 4 et 5) | Liens surtout destinés à promouvoir, pages surtout destinées à vendre ou chargées de publicité | Wikipedia | idem | idem | idem |
| Payant ou inscription (ELNO 6) | À éviter, sauf si le site est lui-même le sujet | Wikipedia | idem | idem | idem |
| Durabilité (ELNO 16) | Le lien fonctionne et va probablement continuer à fonctionner | Wikipedia | idem | idem | idem |
| Affiliation et suivi (ELNO 17) | Pas de liens d'affiliation, de suivi ou de parrainage | Wikipedia | idem | idem | idem |
| Fermes de contenu (ELNO 20) | Pas de sites à faible effort qui republient des informations récupérées ailleurs pour afficher de la publicité | Wikipedia | idem | idem | idem |
| Conflit d'intérêts (WP:ELCOI) | « avoid linking to a site that you own, maintain, or represent » ; mêmes critères pour un site commercial ou non lucratif | Wikipedia | idem | idem | idem |
| Pas de redirection | Ni raccourcisseur ni redirection : lier l'adresse de destination exacte | Wikipedia | idem | idem | idem |
| Pas de surprise | La fiche dit ce que fait l'extension et quelles informations elle transmet | Mozilla Add-ons | [Add-on Policies](https://extensionworkshop.com/documentation/publish/add-on-policies/) | page actuelle ; nouvelle version annoncée pour le 1 déc. 2026 | officielle, copie indexée, vivante |
| Payant dit dans la fiche | « Listings must disclose when payment is required to enable any add-on functionality » | Mozilla Add-ons | idem | idem | idem |
| Dérivé nettement distinct | Un dérivé porte un nom distinct et apporte une vraie différence | Mozilla Add-ons | idem | idem | idem |
| Pas d'extension qui sert seulement à envoyer vers un site | « sole purpose of promoting, installing, loading or launching an outside website » interdit | Mozilla Add-ons | idem | idem | idem |
| Test fonctionnel avec identifiants de test | L'auteur fournit des identifiants de test si une partie exige un compte | Mozilla Add-ons | idem | idem | idem |
| Seuls le propriétaire ou un contributeur majeur proposent | L'inverse de Wikipedia : l'auteur doit proposer ; propositions mensongères fermées sans préavis | HACS (Home Assistant) | [Include default repositories](https://hacs.xyz/docs/publish/include/) | non daté | officielle, copie indexée, vivante |
| Contrôles automatiques | Dépôt non archivé, au moins une version publiée, licence reconnue, description, tickets ouverts | HACS | idem | idem | idem |
| Pas de télémétrie, usage du réseau déclaré | Les extensions de l'annuaire Obsidian ne collectent pas de télémétrie et déclarent leur usage du réseau | Obsidian (résumé dans sa politique de confidentialité) | [obsidian.md/privacy](https://obsidian.md/privacy) | entrée du 30 mai 2023 | officielle, mais résumé indirect (voir « sources qui ont résisté ») |
| Pas de manipulation des votes | Messages en masse, demandes de votes, robots, récompenses : interdits ; autopromotion dans les commentaires retirée | Product Hunt | [Community Guidelines](https://help.producthunt.com/en/articles/3615694-community-guidelines) | non daté | officielle, extrait de recherche Brave |
| Logiciels publiés, en anglais, pas des services faits sur mesure | Refus de ce qui est « coming soon », en bêta fermée, sur invitation | AlternativeTo | [FAQ](https://alternativeto.net/faq/) | non daté | officielle, copie indexée, vivante |
| Liste de refus types | Outils en ligne simples (convertisseurs, générateurs…), surcouches minces d'un modèle d'IA, annuaires d'outils d'IA, clones et reconditionnements, sites de contenu, sites de comparaison, produits indiscernables de l'existant, catégories saturées | AlternativeTo | idem | idem | idem |
| Payer accélère l'examen, n'achète pas l'admission | Mêmes critères pour une proposition payante | AlternativeTo | idem | idem | idem |
| Pas de suivi dans le lien officiel | Pas de paramètres UTM dans le lien officiel | AlternativeTo | idem | idem | idem |
| Pas de fiche qui sert de publicité | Pas de spam, de publicité ni de liens d'affiliation déguisés en recommandations ; pas de manipulation des votes | AlternativeTo | [Terms of Use](https://alternativeto.net/about/terms/) | mis à jour le 7 oct. 2026 | officielle, copie indexée, vivante |
| Indépendance financière | Pas d'affiliation, pas de faveur aux donateurs ; seul le forum de la communauté peut proposer | Privacy Guides | [General Criteria](https://www.privacyguides.org/en/about/criteria/) | non daté | officielle, copie indexée, vivante |
| Pas de marketing, offre gratuite exigée | Les propositions identifiées comme marketing sont refusées ; accès gratuit complet ou au moins une offre gratuite | public-apis | [CONTRIBUTING.md](https://github.com/public-apis/public-apis/blob/master/CONTRIBUTING.md) | non daté | officielle, copie indexée, vivante |
| Les liens donnés existent | Un lien vers une page de place de marché qui renvoie une erreur 404 fait fermer la proposition | public-apis | idem | idem | idem |
| Produit réel, pas de liste d'attente | Démo ou inscription qui fonctionne ; prix déclaré exactement (« Free » veut dire gratuit) ; droits sur les logos et captures | annuaires d'outils d'IA (exemple : findingaitools.app) | [Listing Guidelines](https://findingaitools.app/guidelines) | non daté | officielle pour ce site, extrait Brave ; annuaire mineur |
| Liste de refus d'un mainteneur d'annuaire d'IA | Page d'accueil faite de slogans, page de prix absente, pas de documentation, dix clones d'un même produit | retour d'un mainteneur | [dev.to, melonape](https://dev.to/melonape/what-i-reject-before-a-tool-lands-in-an-ai-directory-mfg) | non daté | forum (retour d'usage) |

Les annuaires commerciaux d'outils d'IA vendent souvent l'inscription. Selon zeroraised.com, ces frais vont de 19 dollars à 437 dollars ([source](https://zeroraised.com/blog/ai-tool-directories), article tiers, vérifié par cet article le 1 nov. 2026). Ces annuaires servent de contre-exemple : leurs critères ressemblent à ceux d'AlternativeTo, mais l'argent pèse sur l'admission.

### Critères candidats tirés de la question 1

1. **Non redondant** : la ressource apporte quelque chose que les fiches déjà présentes n'apportent pas (WP ELNO 1, F-Droid « unique value », sindresorhus « Not a duplicate »).
   - Vérifiable par Claude : lire les fiches de la même catégorie dans `data/`, puis comparer la fonction, le public et la langue ; chercher la ressource dans les tickets fermés.
   - Pas vérifiable : la valeur ressentie par un utilisateur quand l'écart est mince ; il faut alors laisser trancher le mainteneur.
2. **Fonctionne comme annoncé** : chaque fonction mise en avant dans la proposition est observable sur les pages publiques (F-Droid, Mozilla) ; ce point est déjà dans la règle actuelle, il faudrait dire comment on le contrôle.
   - Vérifiable : ouvrir la page, exécuter la partie accessible sans compte, comparer avec ce qu'annonce la proposition, garder une capture datée.
   - Pas vérifiable : les fonctions réservées aux comptes payants. Comme Mozilla, on peut demander à l'auteur un accès de démonstration ou une vidéo, sans créer de compte soi-même.
3. **Ancienneté et activité minimales** : la ressource est en ligne et active depuis un certain temps, avec des exceptions explicites. Seuils observés : 30 jours (sindresorhus), 3 mois (F-Droid), 4 mois (awesome-selfhosted).
   - Vérifiable : date d'enregistrement du domaine (ICANN Lookup, RDAP), première capture dans la Wayback Machine, date du premier commit ou de la première version publiée.
   - Limite : un projet développé en privé puis ouvert d'un coup paraît jeune (Habr, voir question 4). D'où l'idée d'une liste d'attente plutôt qu'un refus.
4. **Payant ou compte : le dire dans la fiche** : ce qui exige un paiement ou un compte est indiqué dans la fiche (Mozilla 2.2), sans être exclu (ce qui va dans le sens du mainteneur).
   - Vérifiable : page des prix et conditions publiques.
   - Pas vérifiable : un prix montré seulement au moment du paiement.
5. **Étiquettes plutôt qu'exclusion** (modèle des anti-features de F-Droid) : pour une ressource admissible malgré un défaut, la fiche porte une marque visible, par exemple publicité, pistage, dépendance à un seul service, compte obligatoire ou expédition depuis l'extérieur de l'Union européenne.
   - Vérifiable : les pages de confidentialité et de conditions, les scripts tiers chargés par la page (lecture du code HTML).
6. **Lien de destination propre** : pas de paramètres de suivi ni de redirection (WP, AlternativeTo). La règle actuelle exclut les raccourcisseurs ; on peut l'étendre aux paramètres `utm_` et `ref=`.
   - Vérifiable mécaniquement : contrôle dans la construction du site.
7. **Dérivé ou reprise : le dire** : un dérivé ou une copie d'un autre outil le dit et montre ce qui change (awesome-selfhosted, Mozilla, F-Droid).
   - Vérifiable : comparer avec l'outil d'origine (code, interface, textes) et chercher le nom.
8. **Une ressource par ticket et recherche préalable dans les tickets fermés** (awesome-selfhosted).
   - Vérifiable : par le formulaire de ticket et la recherche dans les tickets.
9. **Laisser un temps de réaction public avant d'admettre** (awesome-selfhosted : au moins une semaine). Le tri mensuel le fait déjà de fait.

---

## Question 2 — Signaux d'une arnaque ou d'un service peu fiable

| Signal | Ce qu'il vérifie | Qui le recommande ou l'applique | Lien | Date | Rang |
|---|---|---|---|---|---|
| Mentions légales complètes | Nom ou dénomination, adresse du siège, courriel et téléphone, numéro d'immatriculation, capital, numéro de TVA (loi pour la confiance dans l'économie numérique, art. 19 ; code de la consommation, art. L221-5) | Conso.gouv.fr (DGCCRF) | [Entreprise difficile à identifier](https://www.conso.gouv.fr/conseils-dorientation/difficulte-contacter-entreprise-apres-commande/) | non daté | officielle, copie indexée, vivante |
| Liste d'alerte | Prix anormalement bas, gestionnaire non identifiable, simple formulaire de contact, français approximatif, moyens de paiement inhabituels, avis absents ou récents et très élogieux | Conso.gouv.fr | idem | idem | idem |
| Identité vérifiable dans un registre | Vérifier sur annuaire-entreprises.data.gouv.fr ; un médiateur de la consommation est désigné | Conso.gouv.fr | idem | idem | idem |
| Réputation : nom du site suivi du mot « arnaque » | Expériences d'autres internautes | DGCCRF (economie.gouv.fr) | [Vérifier la fiabilité d'un site](https://www.economie.gouv.fr/particuliers/mes-droits-conso/bien-consommer/achats-en-ligne-comment-verifier-la-fiabilite-dun-site-internet) | écrit le 17/11/2025 | officielle, copie indexée, vivante |
| Nom de domaine cohérent | Fautes, chiffres ou tirets inhabituels dans l'adresse ; un « .fr » ne garantit pas une société française | DGCCRF | idem | idem | idem |
| Labels de confiance cliquables | Un logo de label non cliquable ou qui renvoie vers une page du même site est un signal d'alerte | DGCCRF | idem | idem | idem |
| Avis seulement sur le site lui-même | Signal négatif ; préférer des plateformes d'avis indépendantes qui modèrent | DGCCRF | idem | idem | idem |
| Liste des revendeurs agréés par la marque | La marque publie parfois ses revendeurs agréés et des alertes contre les faux sites | DGCCRF | idem | idem | idem |
| Mentions et médiateur ; dropshipping | Sans mentions légales ni médiateur, aller ailleurs ; le dropshipping cause beaucoup de plaintes pour non-livraison | DGCCRF et douane, communiqué | [presse.economie.gouv.fr](https://presse.economie.gouv.fr/17112023/) | 17/11/2023 | officielle, copie indexée |
| Identité, CGV, droit de rétractation | Le site n'est pas purement virtuel ; les CGV disent les conditions de rétractation | SignalConso | [Acheter en toute sécurité](https://signal.conso.gouv.fr/fr/actualites/acheter-sur-internet-en-toute-securite) | 17/01/2024 | officielle, copie indexée |
| Numéro d'immatriculation dans le registre du pays | Registres nationaux (pour le Luxembourg, lbr.lu ; pour la France, infogreffe.fr ; ailleurs, e-justice.europa.eu) ; adresse vérifiée sur une carte ; ancienneté du site | Centre européen des consommateurs Belgique (WebshopCheck) | [WebshopCheck](https://www.eccbe.eu/en/webshopcheck-en/) | non daté | officielle (réseau des Centres européens des consommateurs), copie indexée |
| Numéro de TVA valide sur VIES ; date d'enregistrement du domaine | « Beware of sites that have only recently been set up » | Centre européen des consommateurs Lituanie | [PDF Fraud in cross-border e-commerce](https://ecc.lt/wp-content/uploads/2024/02/Fraud-in-cross-bordere-commerce.pdf) | févr. 2024 (date dans l'adresse) | officielle, copie indexée |
| Paiement réversible | Carte de crédit ou PayPal ; éviter les transferts internationaux, les virements vers un compte inconnu, les liens de paiement reçus par message | Centres européens des consommateurs Belgique et Finlande | WebshopCheck ; [ECC Finland](https://www.ecc.fi/en/themes/online-shopping/checklist-for-online-purchases/) | non daté | officielle, copie indexée |
| Pas de carte cadeau, de cryptomonnaie ni de virement | « Paying with these methods is like sending cash » | FTC | [Buying From an Online Marketplace](https://consumer.ftc.gov/articles/buying-online-marketplace) | sept. 2022 | officielle, copie indexée |
| Le « https » ne prouve pas la légitimité | « Scammers know how to encrypt sites, too » | FTC | idem | idem | idem |
| Faux avis positifs et négatifs | Lire l'historique des auteurs d'avis ; récompenses pas toujours signalées | FTC | idem | idem | idem |
| Faux avis interdits dans l'Union européenne | Annexe I de la directive sur les pratiques commerciales déloyales, points 23b et 23c : interdit de présenter des avis comme vérifiés sans contrôle raisonnable, et de rédiger ou commander de faux avis ; art. 7(6) : dire si et comment les avis sont vérifiés | Directive (UE) 2019/2161 (dite Omnibus) | [EUR-Lex](https://eur-lex.europa.eu/eli/dir/2019/2161/oj/eng) | en application depuis le 28/05/2022 | officielle, copie indexée |
| Date d'enregistrement du domaine | Événement « registration » dans la réponse RDAP | ICANN Lookup | [lookup.icann.org](https://lookup.icann.org/) | service vivant | officielle (extrait Brave) |
| Le WHOIS masqué est la norme depuis le RGPD | Des millions de fiches WHOIS ont été masquées après le RGPD (2018) | Bellingcat | [ICANN Lookup, Bellingcat](https://bellingcat.gitbook.io/toolkit/more/all-tools/icann-lookup) | non daté | article tiers (référence en enquête) |
| Plus de 40 signaux automatiques | Âge du domaine (moins de 6 mois), durée d'enregistrement, WHOIS masqué, extension de domaine à risque, hébergement partagé avec des sites signalés, contacts en Gmail, avis seulement internes, paiements non traçables, immatriculation vérifiable, contenu copié ou mal traduit | ScamAdviser | [Algorithm Explainer](https://www.scamadviser.com/articles/scamadviser-algorithm-explainer) | 19/07/2024, mis à jour en mars 2026 | officielle (méthode de l'outil), copie indexée |
| Limites reconnues par ScamAdviser lui-même | Faux positifs admis ; un site d'arnaque créé la veille est sous-évalué ; les arnaques de longue haleine échappent au score | ScamAdviser | idem | idem | idem |
| Critique du score | Le même fait (WHOIS masqué) compte ou ne compte pas selon le sens du score ; score affiché parfois vieux de plus de 30 jours ; un propriétaire peut faire retirer son score | Scrutool | [ScamAdviser Review](https://www.scrutool.com/review/scamadviser/) | 12/10/2026 | article tiers |
| Accréditation, politiques visibles, faux site qui imite un autre | Domaine différent de celui cliqué, liens cassés, absence de politique de confidentialité | BBB (organisme privé américain) | [Shop smart](https://www.bbb.org/consumer/online-shopping/shop-smart) | non daté | article tiers (organisme privé) |

### Critères candidats tirés de la question 2

10. **Exploitant identifiable, pour tout service payant ou marchand** (déjà dans la règle). On peut le préciser : nom légal, pays, et pour un exploitant de l'Union européenne un numéro d'immatriculation que l'on retrouve dans le registre national.
    - Vérifiable : page des mentions légales, puis annuaire-entreprises.data.gouv.fr, lbr.lu, e-justice.europa.eu ou VIES. Tout est public et sans compte.
    - Pas vérifiable : un exploitant hors Union européenne sans registre public en ligne, à noter comme tel.
11. **Âge du domaine cohérent avec ce que dit le site** : un domaine récent n'exclut pas, mais il contredit un site qui dit « depuis 2010 » ou « des milliers de clients ».
    - Vérifiable : ICANN Lookup (RDAP) et première capture dans la Wayback Machine.
    - Limite : le WHOIS masqué ne dit rien en Europe, la Bellingcat rappelle qu'il y est la norme.
12. **Moyens de paiement réversibles** pour un service payant : carte ou PayPal ; refus si le paiement se fait seulement par virement, cryptomonnaie ou carte cadeau.
    - Vérifiable : page des prix ou FAQ.
    - Pas vérifiable : la page de paiement elle-même sans commencer un achat, ce qu'il ne faut pas faire.
13. **Conditions de remboursement et de rétractation lisibles avant de payer** (Centres européens des consommateurs, FTC, LEGO).
    - Vérifiable : CGV publiques.
14. **Avis indépendants, et pas seulement des témoignages hébergés par le site** : chercher le nom suivi de « scam », « arnaque » ou « review » ; regarder Trustpilot et les forums. Peu d'avis, tous récents et élogieux : signal d'alerte.
    - Vérifiable : recherche web, page Trustpilot publique.
    - Limite : faux avis dans les deux sens. Un service jeune et honnête n'a souvent aucun avis, ce qui le rend indiscernable d'une arnaque sur ce seul critère.
15. **Pas de faux label** : tout label ou badge de confiance affiché renvoie vers la page de l'organisme qui le délivre (DGCCRF). ScamAdviser signale aussi de faux badges ScamAdviser ([source](https://www.scamadviser.com/articles/fake-scamadviser-badge-scam), non daté).
    - Vérifiable : en cliquant sur le badge.
16. **Score automatique comme indice, jamais comme verdict** : ScamAdviser reconnaît lui-même ses faux positifs, et Scrutool montre ses incohérences ; un score ne suffit ni à admettre ni à refuser.

---

## Question 3 — Critères propres au monde de la brique

| Critère ou avertissement | Ce qu'il vérifie | Qui l'applique | Lien | Date | Rang |
|---|---|---|---|---|---|
| Faux magasins de marque LEGO | Lire tout le site (langue fautive, fausses adresses de service client, conditions de retour, confidentialité), téléphoner au numéro donné, méfiance devant les prix très bas, payer par carte, avis de plusieurs sources | Groupe LEGO | [How to spot a fake LEGO webstore](https://www.lego.com/en-us/aboutus/news/2020/november/how-to-spot-a-fake-lego-webstore) | 24/11/2020 | officielle, copie indexée, vivante |
| « LEGO » dans le nom de domaine | La politique Fair Play interdit le mot LEGO dans le nom ou le domaine d'un site non officiel ; extensions exotiques (.best, .toys, .club) ; sites qui changent d'adresse après chaque blocage | Nerdcube (blog d'un fan) | [How to recognize a fake LEGO website](https://www.nerdcube.eu/guides/how-to-recognize-a-fake-lego-website/) | 26/03/2023 | article tiers |
| Faux cadeaux sur les réseaux sociaux | Compte à 5 abonnés et beaucoup de commentaires de « gagnants », compte à rebours, petit paiement demandé | Which? | [Lego giveaway scam](https://www.which.co.uk/news/article/lego-giveaway-scam-fraudsters-offer-735-sets-for-3-on-social-media-aTlAV1b3oGyj) | 22/03/2023 | article tiers (association de consommateurs) |
| Contrefaçon ou marque compatible | La question décisive : qui le vendeur dit avoir fabriqué les briques | bluehatweb | [Counterfeit or just compatible?](https://www.bluehatweb.com/guides/bricks/buying/fakes-and-compatible/) | 20/11/2026 | article tiers |
| Marques autorisées et marques interdites | Autorisées : modèles 100 % originaux (Cobi, Mega), licences officielles (Pantasy, Keeppley), marques qui paient les créateurs de MOC par contrat (CaDA, BlueBrixx). Interdits : copies 1:1 de sets, MOC volés, propriété intellectuelle sans licence, figurines contrefaites | Eurobricks (équipe du forum, sondage) | [Community Poll: The Future of Eurobricks & Alternative Brands](https://www.eurobricks.com/forum/forums/topic/213716-community-poll-the-future-of-eurobricks-alternative-brands-multiple-choice/) | 01/08/2026 | officielle pour le forum (message de l'équipe), forum |
| Copies interdites | Copie exacte d'un set ou d'une figurine de marque LEGO, passée ou actuelle : interdite au forum | Eurobricks | [Staff views on knock-off discussion](https://www.eurobricks.com/forum/forums/topic/141704-staff-views-on-knock-off-discussion-and-promotion/) | 13/10/2016 | forum (réponse de l'équipe) |
| Pas de forum comme panneau publicitaire | Un lien dans la signature est permis ; s'inscrire seulement pour faire de la publicité ne l'est pas | Eurobricks | [Site Guidelines](https://www.eurobricks.com/forum/forums/topic/18718-site-guidelines/), [Registration Terms](https://www.eurobricks.com/forum/terms/) | 15/06/2008 (premier message, édité depuis) | officielle pour le forum |
| Application en 2026 | Un vendeur de briques qui fait sa promotion dans un fil : rappel de la règle, puis excuses du vendeur | Eurobricks | [Best websites to buy Gobricks?](https://www.eurobricks.com/forum/forums/topic/213841-best-websites-to-buy-gobricks/) | août 2026 | forum |
| Sites pirates qui revendent des MOC | Liste nommée : Vonado, Lepin World, Your World of Building Blocks, Mocfactory, Techmocs, Buildmoc, Mould King, Modbrix, beaucoup de boutiques AliExpress ; tout magasin qui se dit Rebrickable hors de rebrickable.com est faux | Rebrickable | [Premium MOC Theft](https://rebrickable.com/help/premium-moc-theft/) | non daté | officielle, copie indexée, vivante |
| Pas de republication sans permission | Un MOC ne se republie pas ailleurs sans l'accord explicite de son créateur | Rebrickable | [Terms of Service](https://rebrickable.com/terms/) | non daté | officielle, copie indexée |
| Sites qui « vendent » des MOC sans l'accord de l'auteur | Rendus de BrickLink Studio repris tels quels ; sites qui semblent produits par une IA (même produit avec d'autres photos, gammes sans cohérence) | Fil d'alerte sur Eurobricks | [WARNING Site that "sells" MOCs](https://www.eurobricks.com/forum/forums/topic/212413-warning-site-that-sells-mocs-without-authors-consent/) | 17/01/2026 | forum (retour d'usage) |
| Instructions qui ne montrent que des rendus | Sans photo du modèle réellement construit, risque d'instructions non testées ; méfiance envers les sites de MOC « au hasard » | CraftedBricks | [8 mistakes…](https://craftedbricks.com/2024/02/27/8-mistakes-to-avoid-when-buying-lego-custom-model-moc-instructions/) | 27/02/2024 | article tiers |
| Seules les briques de marque LEGO, ni copies ni faux | « Replica boxes, photocopies of instructions, or any other counterfeit listings are not permitted » ; pas d'autres marques ; pas de dropshipping | BrickLink | [Item Listing Policy](https://www.bricklink.com/help.asp?helpID=103) | mis à jour le 08/02/2023 | officielle, copie indexée |
| Pas d'images produites par une IA | « we do not allow AI-generated images in submissions » | LEGO Ideas | [Rules & Guidelines](https://ideas.lego.com/rules-guidelines) ; [Brick Fanatics](https://www.brickfanatics.com/lego-ideas-prohibits-ai-images-in-submissions) | 13/07/2026 (article) | officielle, copie indexée ; article tiers |
| r/lego interdit l'art produit par une IA | Des fans demandaient en magasin des « sets » qui n'existaient qu'en image d'IA | modérateur de r/lego cité par Ars Technica | [Ars Technica](https://arstechnica.com/gadgets/2025/02/reddit-mods-are-fighting-to-keep-ai-slop-off-subreddits-they-could-use-help/) | 17/02/2025 | article tiers (cite un modérateur) |
| Règles de r/lego (titres) | 15 règles, dont « No Spam », « No Selling, Trading, or Free Giveaways », « No Obfuscated Access » | index tiers (KissMyPost, SubMouse) | [KissMyPost](https://kissmypost.com/subreddit/lego), [SubMouse](https://submouse.com/r/lego/) | données du 23/11/2026 (SubMouse) | indexée ou copiée ; texte des règles non lu (Reddit a résisté) |
| Reddit, règles générales (citées) | La promotion n'est pas du spam en soi ; c'est la répétition qui compte ; un contenu produit par une IA ne doit pas se présenter comme humain ; les modérateurs tranchent | Reddit, cité par des tiers | [parsestream](https://parsestream.com/guides/reddit-self-promotion-rules), [Verticality](https://www.verticality.co/blog/reddit-self-promotion-rules-by-subreddit/) | 06/08/2026, 01/11/2026 | articles tiers ; pas vérifié à la source |
| Générateurs d'instructions par IA | « right now, AI doesn't understand the LEGO system » ; inquiétude d'un vol par rétro-ingénierie des MOC | BrickNerd | [The Future of LEGO: A Builder's Perspective on AI](https://bricknerd.com/home/the-future-of-lego-a-builders-perspective-on-ai-2-19-24) | 10/11/2024 | article tiers |

Aucune règle de Brickset sur les liens, les outils ou les vendeurs n'a été trouvée lors de cette passe. Aucune politique écrite d'un sous-reddit de la brique sur les outils d'IA n'a non plus été lue à la source (voir « sources qui ont résisté »).

### Critères candidats tirés de la question 3

17. **Une marque alternative s'admet si ses modèles sont originaux, sous licence ou payés à leurs créateurs** (grille d'Eurobricks, août 2026) : les copies 1:1 de sets, les MOC repris sans accord et les figurines contrefaites restent hors de l'annuaire. La règle actuelle n'exclut que les contrefaçons présentées comme de marque LEGO, ce qui est plus large.
    - Vérifiable : comparer des sets de la marque avec le catalogue de marque LEGO (Brickset, Rebrickable), lire la liste de Rebrickable, chercher un programme de créateurs payés (page « designer program » ou équivalent).
    - Pas vérifiable : les contrats réels avec les créateurs. Il faut alors la parole de la marque et deux sources indépendantes, comme pour le champ `makers`.
18. **Une boutique ou un outil qui vend des instructions ou des kits de MOC montre d'où viennent les modèles** : nom du créateur, lien vers sa page, accord. Les sites qui reprennent des rendus de Rebrickable ou de BrickLink Studio sans créateur nommé restent hors de l'annuaire.
    - Vérifiable : recherche d'image inversée (Google Lens, outil public) et comparaison avec les fiches de Rebrickable.
19. **« LEGO » dans le nom de domaine d'un site non officiel est un signal d'alerte fort** : contrôle de premier niveau, refus sauf preuve contraire. Il ne vise pas un site de fans qui emploie « brick » ou un autre nom.
    - Vérifiable mécaniquement : contrôle sur l'adresse.
20. **Un outil d'IA qui dit produire des instructions ou des modèles montre un résultat construit en vraies briques** : photo d'un modèle physique ou fichier ouvrable dans un logiciel de construction, pas seulement une image.
    - Vérifiable : ouvrir le fichier d'exemple dans un format public (LDraw, .io) si l'outil en donne un sans compte.
    - Pas vérifiable : la construction physique ; on note alors « non vérifié ».
21. **Pas d'image produite par une IA présentée comme un set ou un MOC** dans la fiche ou sur la page principale de la ressource (LEGO Ideas, r/lego).
    - Vérifiable en partie : à l'œil, avec un fort risque d'erreur. Mieux vaut le traiter comme un motif de question à l'auteur que comme un critère automatique.

---

## Question 4 — Soumissions écrites ou produites en masse par une IA

| Pratique ou constat | Ce qu'elle vérifie | Qui | Lien | Date | Rang |
|---|---|---|---|---|---|
| Refus des propositions entièrement produites par une IA | Proposition et liste écrites par un humain | sindresorhus/awesome | modèle de proposition (question 1) | non daté | officielle, copie indexée |
| Bannissement | « Machine/LLM-generated contributions are not allowed and will result in a ban » ; case à cocher « done by a human » | awesome-selfhosted | CONTRIBUTING.md et modèles (question 1) | non daté | officielle, copie indexée |
| Constat : listes inondées d'outils produits par une IA | Un même utilisateur a créé au moins 6 sites produits par une IA et envoyé plus de 100 propositions à diverses listes ; certaines ont été acceptées. Méthode : ouvrir le profil de l'auteur et ses autres propositions | Erik Gahner Larsen, mainteneur | [billet, via Hacker News](https://news.ycombinator.com/item?id=50377821) ; [blog](https://erikgahner.github.io/posts/2026/awesome-repositories-are-no-longer-awesome/) | 05/11/2026 | forum (retour d'usage) ; billet lu dans un miroir |
| Questions ajoutées au modèle de proposition | La ressource existe depuis un certain temps, est maintenue, est utilisée ; les agents ignorent la liste à cocher ; la proposition la plus rapide est arrivée 6 h après le premier commit | mainteneur d'awesome-javascript (commentaire sur Hacker News) | idem | 05/11/2026 | forum |
| Seuil de 50 étoiles dans l'intégration continue | Contrôle automatique ; plus de propositions fermées en deux mois qu'acceptées en six ans | mainteneur d'awesome-bugbounty-tools (Hacker News) | idem | 05/11/2026 | forum |
| Les étoiles ne prouvent rien | Des projets produits par une IA reçoivent des centaines d'étoiles en quelques jours | mainteneur d'awesome-bash (Hacker News) | idem | 05/11/2026 | forum |
| Robot « PR Spam Guard » | Âge du compte, abonnés, rythme (100 propositions en 14 jours, dont 60 vers des listes « awesome »), même titre envoyé à 37 dépôts ; l'auteur a reconnu viser des liens « dofollow » ; refus aussi pour une fausse affiliation (« by ByteDance » démenti par le site lui-même) | awesome-ai-agents-2026, raconté par Dimantika | [AI PR Spam on GitHub](https://dimantika.com/blog/ai-pr-spam-open-source-maintainers) | 08/07/2026 | article tiers qui décrit un fil GitHub (fil non lu à la source) |
| Contre-mesure : la répartition est plate | 96 propositions de 84 comptes, 5 au plus par compte : regarder le profil ne suffit pas | recomptage par un agent d'IA déclaré | [dev.to, Aisling](https://dev.to/aislingireland/i-re-ran-the-numbers-in-a-post-about-awesome-list-spam-the-count-held-the-shape-didnt-4afj) | 06/11/2026 | forum (auteur IA déclaré ; chiffres non revérifiés ici) |
| Liste d'attente et lecture du code sans l'exécuter | Signes : dépôt d'hier, un seul gros commit, README imposant ; mais l'âge et un README soigné trompent dans les deux sens, d'où un `WATCHLIST.md` revu régulièrement ; candidats examinés sans lancer leur code ; des agents aident à relire, le mainteneur décide | mainteneur d'awesome-ai-security-tools | [Habr](https://habr.com/en/articles/1108034/) | 15/11/2026 | forum (retour d'usage, en russe) |
| Cas confirmé par un mainteneur | Proposition fermée faute de « qualified educator review » ou de validation indépendante | awesome-online-learning (cité par Gahner Larsen) | lien GitHub dans le billet | 2026 | cité, non lu à la source |
| Partage des listes cibles | « Directories of AI tools » et surcouches minces d'IA refusées d'emblée | AlternativeTo | FAQ (question 1) | non daté | officielle, copie indexée |

### Critères candidats tirés de la question 4

22. **Pas de ressource proposée en série** : si la même ressource ou le même auteur apparaît dans de nombreuses autres listes en peu de jours, on en tient compte. La règle rejette une campagne même quand le produit est réel (awesome-ai-agents-2026).
    - Vérifiable sans compte : la recherche publique de GitHub permet de chercher le nom de domaine dans les propositions et tickets des autres dépôts, et le profil public de l'auteur liste son activité récente.
    - Limite : un auteur qui ne passe que par un ticket et des comptes jetables n'est pas repérable ; la répartition plate (dev.to) le montre.
23. **Le ticket est rempli par une personne qui répond** : une proposition sans réponse aux questions de la session de tri reste en attente, puis est fermée. C'est plus vérifiable que « écrit par un humain », que personne ne peut prouver.
    - Vérifiable : la session de tri pose une ou deux questions précises (par exemple « qui exploite le service ? » ou « en quoi diffère-t-il de X déjà listé ? ») et attend la réponse au tri suivant.
24. **Une liste d'attente plutôt qu'un refus pour une ressource prometteuse mais trop jeune** (Habr, F-Droid avec ses exceptions) : ce qui ne remplit pas encore les critères 3 ou 14 est noté avec une date de nouvel examen.
    - Vérifiable : par une date dans le registre, sans jugement nouveau.
25. **La description qui accompagne la fiche est réécrite par l'annuaire** : le texte de l'auteur ou de son agent n'est jamais repris tel quel. La règle d'écriture actuelle va déjà dans ce sens (35 mots, pas de mots de marketing).
26. **Ne pas utiliser les étoiles ni les votes comme preuve** (Hacker News, Product Hunt) : ces chiffres se fabriquent. Ils peuvent servir d'indice d'usage, jamais de critère unique.

---

## Synthèse : critères candidats pour l'annuaire, avec ce qu'une session de Claude peut vérifier

| N° | Critère, en une phrase | Vérifiable sans compte ni paiement | Pas vérifiable ainsi | Recoupements |
|---|---|---|---|---|
| 1 | La ressource apporte quelque chose qu'aucune fiche de la même catégorie n'apporte déjà. | comparaison avec `data/`, recherche dans les tickets fermés | écart d'usage subtil | WP ELNO 1, F-Droid, sindresorhus, AlternativeTo |
| 2 | Chaque fonction annoncée se constate sur la partie publique, avec une capture datée. | partie publique | partie payante ou derrière un compte : demander un accès de démonstration à l'auteur | F-Droid, Mozilla, règle actuelle |
| 3 | La ressource est en ligne et active depuis au moins N mois, sinon elle va en liste d'attente. | RDAP (ICANN Lookup), Wayback Machine, premier commit ou première version publiée | historique privé avant publication | sindresorhus (30 jours), F-Droid (3 mois), awesome-selfhosted (4 mois) |
| 4 | Un paiement ou un compte exigé est dit dans la fiche. | page des prix | prix montré seulement au paiement | Mozilla, WP ELNO 6 (moins strict ici) |
| 5 | Les défauts admissibles sont étiquetés (publicité, pistage, compte obligatoire, dépendance à un seul service, expédition hors Union européenne). | pages de conditions et de confidentialité, scripts chargés | pistage côté serveur | F-Droid (anti-features), awesome-selfhosted (`depends_3rdparty`) |
| 6 | L'adresse est la destination exacte, sans paramètre de suivi ni redirection. | contrôle mécanique à la construction | aucun | WP, AlternativeTo, règle actuelle (raccourcisseurs) |
| 7 | Un dérivé ou une reprise le dit et montre ce qui change. | comparaison avec l'original | code fermé | awesome-selfhosted, Mozilla, F-Droid |
| 8 | Une ressource par ticket, après recherche dans les tickets fermés. | formulaire, recherche | aucun | awesome-selfhosted |
| 10 | Un service payant ou marchand donne un exploitant que l'on retrouve dans un registre public. | annuaire-entreprises, lbr.lu, e-justice, VIES | registres hors Union européenne | Conso.gouv.fr, Centres européens des consommateurs, règle actuelle |
| 11 | L'âge du domaine ne contredit pas ce que le site dit de lui-même. | RDAP, Wayback Machine | WHOIS masqué (sans valeur en Europe) | Centres européens des consommateurs, ScamAdviser |
| 12 | Un service payant accepte un moyen de paiement réversible. | page des prix ou FAQ | page de paiement | FTC, Centres européens des consommateurs, LEGO |
| 13 | Les conditions de remboursement et de rétractation sont publiques avant le paiement. | CGV | application réelle | Centres européens des consommateurs, FTC |
| 14 | Il existe des avis ou des mentions indépendants, et pas seulement des témoignages hébergés par le site. | recherche web, Trustpilot, forums | faux avis ; service jeune sans avis | DGCCRF, FTC, Omnibus |
| 15 | Tout label affiché renvoie vers l'organisme qui le délivre. | clic | aucun | DGCCRF |
| 16 | Un score automatique (ScamAdviser ou autre) n'est qu'un indice. | lecture du score | — | ScamAdviser, Scrutool |
| 17 | Une marque alternative propose des modèles originaux, sous licence ou payés à leurs créateurs ; pas de copie 1:1. | comparaison des catalogues, liste de Rebrickable, page du programme de créateurs | contrats réels | Eurobricks 2026, Rebrickable, BrickLink |
| 18 | Un vendeur de MOC nomme le créateur de chaque modèle et montre son accord. | recherche d'image inversée, Rebrickable | l'accord lui-même | Rebrickable, Eurobricks |
| 19 | « LEGO » dans le domaine d'un site non officiel entraîne un refus, sauf preuve contraire. | contrôle mécanique | — | Fair Play (cité par Nerdcube) |
| 20 | Un outil d'IA qui produit des modèles montre un résultat constructible. | fichier d'exemple public | construction physique | BrickNerd, CraftedBricks |
| 21 | Pas d'image produite par une IA présentée comme un set ou un MOC. | à l'œil, peu fiable | preuve formelle | LEGO Ideas, r/lego |
| 22 | Une ressource proposée en série à de nombreuses listes est examinée avec plus de soupçon. | recherche publique de GitHub, profil public | comptes jetables, propositions hors GitHub | awesome-ai-agents-2026, Gahner Larsen |
| 23 | Le ticket reste en attente tant que la personne qui propose n'a pas répondu aux questions de tri. | dialogue dans le ticket | intention réelle | sindresorhus (« be responsive »), HACS |
| 24 | Une ressource trop jeune va en liste d'attente, avec une date de nouvel examen. | registre | — | Habr, F-Droid |
| 25 | Le texte de la fiche est toujours réécrit par l'annuaire. | règle d'écriture existante | — | sindresorhus, AlternativeTo |
| 26 | Étoiles et votes ne sont jamais une preuve. | — | — | Hacker News, Product Hunt |

Les numéros 9 (délai de réaction) et 16 (score automatique) sont des pratiques plus que des critères d'admission.

Lien avec ce qu'a dit le mainteneur le 28/11/2026 (ressource de son auteur ou payante acceptée ; vérifier qu'elle fonctionne bien, que ce n'est pas une arnaque et qu'elle n'est pas redondante) :
- « fonctionne bien » correspond aux critères 2, 3 et 20 ;
- « pas une arnaque » correspond aux critères 10 à 15, 18 et 19 ;
- « pas redondante » correspond aux critères 1 et 7.

Le reste ajoute des mesures contre les propositions en série (22 à 26), absentes aujourd'hui.

---

## Sources lues

Lues en entier ou en grande partie (par Exa web_fetch, copies d'indexation de pages vivantes) :
- sindresorhus/awesome : pull_request_template.md, awesome.md.
- awesome-selfhosted-data : CONTRIBUTING.md, PULL_REQUEST_TEMPLATE.md, ISSUE_TEMPLATE/addition.md.
- F-Droid : Inclusion Policy et Anti-Features.
- Wikipedia : External links (WP:EL, ELNO 1 à 20, ELCOI, redirections).
- Mozilla : Add-on Policies (sections 1 à 3 ; la section Monetization n'a pas été lue).
- HACS : Include default repositories.
- Privacy Guides : General Criteria. public-apis : CONTRIBUTING.md.

Lues par extraits de recherche (Exa, Brave) :
- AlternativeTo (FAQ, Terms), Product Hunt, economie.gouv.fr, conso.gouv.fr, SignalConso, communiqué DGCCRF 2023, Centres européens des consommateurs (Belgique, Finlande, Pays-Bas, Lituanie), FTC, BBB.
- ScamAdviser (Algorithm Explainer, faux badges), Scrutool, EUR-Lex 2019/2161, fiche de la Commission « New Deal for Consumers », ICANN Lookup, Bellingcat.
- LEGO (fake webstore, où acheter), Nerdcube, bluehatweb, Which?, Eurobricks (Site Guidelines, Registration Terms, 4 fils), Rebrickable (Premium MOC Theft, Terms), BrickLink (Item Listing Policy), LEGO Ideas, Brick Fanatics, Ars Technica, BrickNerd (2 articles), CraftedBricks.
- KissMyPost, SubMouse, parsestream, Verticality, threadfox.
- Hacker News 50377821 et son miroir, Dimantika, dev.to (Aisling, melonape), Habr, findingaitools.app, zeroraised.com.

Fichiers locaux lus : `contributing.md`, `data/brands.toml` (fiche Mould King).

## Sources qui ont résisté, et ce qui a été tenté

- **Règles de r/lego et r/legodeal (texte complet)** :
  - Exa web_fetch sur reddit.com et old.reddit.com : `SOURCE_NOT_AVAILABLE` ;
  - curl sur old.reddit.com/…/rules.json : redirection 302 ;
  - r.jina.ai : page « Blocked », erreur 403 de Reddit, qui demande une connexion ;
  - Wayback Machine : un instantané existe (1 déc. 2024), mais curl a échoué (proxy, `ws_closed_mid_exchange`) et Exa a répondu `CONTENT_NOT_CACHED`.
  - Résultat : seuls les titres des règles sont connus, par des index tiers, ainsi que la position du modérateur sur l'art produit par une IA, citée par Ars Technica. On n'en connaît pas le texte.
- **Obsidian, conditions de soumission et politique des développeurs** :
  - docs.obsidian.md rendu vide par Exa ;
  - adresses raw.githubusercontent.com construites : `CRAWL_NOT_FOUND`.
  - Seul le résumé de la politique de confidentialité d'Obsidian a été lu ; DeepWiki n'est qu'un résumé tiers.
- **Perplexity** (perplexity_search) : erreur réelle « 401 Unauthorized… You exceeded your current quota ». Outil arrêté.
- **WebFetch** sur Wikipedia : « failed at its site (url_not_found) ». Page lue ensuite par Exa.
- **Non cherchés faute de budget** : Brickset (politique des liens), le texte de l'article 30 du règlement sur les services numériques (traçabilité des professionnels), la section Monetization de Mozilla, le fil GitHub d'awesome-ai-agents-2026 à la source.

## Contradictions entre sources

1. **Ressource proposée par son auteur.**
   - Wikipedia (ELCOI) demande d'éviter de lier son propre site.
   - HACS exige au contraire que ce soit le propriétaire qui propose.
   - AlternativeTo et F-Droid acceptent l'auteur.
   - La position du mainteneur rejoint HACS et AlternativeTo. La parade de Wikipedia (laisser décider un autre) correspond déjà au tri par une session tierce.
2. **Ressource payante.**
   - Wikipedia (ELNO 6) et public-apis l'écartent ou exigent une offre gratuite.
   - Mozilla et AlternativeTo l'admettent, à condition que ce soit dit.
   - La règle de l'annuaire suit Mozilla.
3. **Seuil d'ancienneté**.
   - Les seuils varient de 30 jours à 4 mois.
   - Le mainteneur cité par Habr met en garde : l'âge trompe dans les deux sens.
   - Aucun seuil n'est appuyé par des données.
4. **WHOIS masqué**.
   - ScamAdviser le compte comme négatif.
   - Bellingcat et le RGPD en font la norme.
   - Scrutool montre que ScamAdviser le traite de façon incohérente.
5. **Étoiles comme preuve d'usage**.
   - Un mainteneur impose 50 étoiles.
   - Un autre constate des centaines d'étoiles en quelques jours sur des projets produits par une IA.
6. **Mould King**.
   - Rebrickable le range parmi les sites qui volent des MOC (page non datée).
   - La fiche actuelle de l'annuaire le garde, en notant d'anciens designs repris sans rémunération et des modèles « désormais surtout sous licence » (baustein.info, 9 mars 2022).
   - Les deux sources ne s'excluent pas, mais la page de Rebrickable n'est pas datée, et le critère 17 obligerait à trancher. Point ouvert pour le mainteneur.
7. **Marques alternatives**.
   - BrickLink n'admet que la marque LEGO.
   - Eurobricks s'est ouvert en 2026 aux marques dont les modèles sont originaux.
   - Le périmètre de l'annuaire (marques compatibles admises) est plus proche d'Eurobricks 2026.

## Niveau de confiance

- **Question 1 : élevée.** Les règles ont été lues sur les pages officielles elles-mêmes, par copie indexée. Les dates de révision manquent souvent : aucune n'est affichée sur GitHub ni sur Wikipedia. Le contenu peut avoir changé depuis la capture d'Exa.
- **Question 2 : élevée** pour les signaux, qui sont concordants entre la DGCCRF, les Centres européens des consommateurs, la FTC et le Groupe LEGO. Elle est **moyenne** pour le poids de chaque signal : aucune source ne mesure leur pouvoir de prédiction, et ScamAdviser ne publie pas ses pondérations.
- **Question 3 : moyenne.**
  - Eurobricks, Rebrickable, BrickLink et LEGO Ideas ont été lus à la source.
  - Les règles des sous-reddits n'ont pas été lues.
  - Brickset n'a pas été couvert.
- **Question 4 : moyenne.** Ce sont surtout des retours d'usage concordants (Hacker News, Habr, Dimantika), datés de 2026. Les chiffres viennent des auteurs et n'ont pas été revérifiés ici. Le recomptage de dev.to est l'œuvre d'un agent d'IA déclaré.
- **Hypothèses gardées ouvertes.**
  - (a) Une règle stricte et mécanique (âge, étoiles, humain) suffit contre le spam. Confiance faible : la répartition est plate et les seuils sont contournables.
  - (b) Une liste d'attente, avec des questions à l'auteur et une vérification lue à la source, tient mieux. Confiance moyenne : c'est appuyé par Habr et F-Droid, mais cela coûte du temps à chaque tri.
  - (c) Une admission large, avec des étiquettes à la F-Droid, convient à un annuaire qui accepte le payant. Confiance moyenne : elle déplace le jugement vers l'utilisateur.

## Recommandation

Il faut s'arrêter pour les questions 1, 2 et 4 : la matière suffit pour rédiger les règles, et une nouvelle passe n'apporterait surtout que des variantes. Pour la question 3, une passe courte vaut la peine sur trois points :
- **texte des règles de r/lego et r/AFOL** : Brave avec `result_filter: ["discussions"]`, ou un autre instantané de la Wayback Machine par Exa quand il sera en cache ;
- **politique de Brickset** sur les liens et les marques alternatives : Exa web_search ;
- **date et origine de la liste des sites pirates de Rebrickable** : Exa web_fetch de la page et de ses liens « Others listed here », pour trancher le cas Mould King.

Perplexity est hors service (quota dépassé) jusqu'à ce que son crédit soit rechargé.
