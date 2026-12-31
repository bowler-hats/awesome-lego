#!/bin/bash
# Clôture d'un lot et passation à une nouvelle conversation — générique, piloté par passation.conf
# à la racine du dépôt (voir l'exemple en fin de fichier).
# version des outils : 1.20
#   passation.sh                       : contrôles ; code 0 « prête », 1 « incomplète » (un contrôle échoue), 2 « non jugée en
#                                        entier » (rien n'échoue, mais une part du registre n'a pas pu être lue) ou usage
#   passation.sh --suivant LOT[,LOT…]  : à la clôture, chaque lot à lancer ensuite est dans la table des lots du registre
#                                        (AVANCEMENT), ouvert, avec son cahier (LOTS) suivi par git ; rend sa ligne de
#                                        lancement. Remplace --lot et le fichier de reprise (décision du 12/10/2026)
#   passation.sh --ligne ID            : une ligne seule (registre, archive, sinon branches poussées), ses commits et le récit
#                                        du commit qui la ferme (git), sans lire le tableau ; code 1 si absente
#   passation.sh --semblable "texte"   : avant d ajouter une ligne, les lignes proches (registre, archive, branches poussées),
#                                        par les mots partagés pondérés par leur rareté ; lecture seule
#   passation.sh --strict              : à la clôture (condition pour dire « livré ») : un geste de reprise dû et une fermeture en
#                                        retard y sont signalés au lieu d'échouer
#   passation.sh --sans-reseau         : ni réseau ni écriture dans .git/ (relecteur) : dernières copies lues, dites non jugées
#   passation.sh --skills DIR          : dossier des skills à contrôler (fichiers cités présents, fichiers posés dans le
#                                        dépôt identiques à ceux des skills) ; défaut SKILLS_SOURCE, sinon les skills de version la plus haute entre
#                                        ~/.claude/skills et les plugins du compte ou installés qui portent cette skill
#   passation.sh --projet FICHIER      : compare le doc de contexte à sa recopie (projet Claude), lue en entier
#   passation.sh --projet-tete LIGNE   : recopie écrite par project_write local_path (jamais lue en entier) : sa ligne
#                                        d'en-tête lue par project_search doit être celle du contexte, comparées
#                                        jusqu'à la dernière occurrence du motif de l'étiquette (CONTEXTE_MOTIF)
#   passation.sh --annexes [--depot RACINE] : seulement les contrôles --skills / --projet / --projet-tete (sans git, côté
#                                        Claude) ; avec CITES (passation.conf), aussi les fichiers du dépôt cités par les
#                                        skills ; avec --depot, sur un dépôt sans passation.sh ni passation.conf
#   passation.sh --references X [--skills DIR] : sans dépôt : écrit dans le dossier X, ou dans l'archive X si X finit par
#                                        .tgz, les fichiers que chaque skill déclare dans son assets/DEPLOIEMENT, ce script
#                                        et leur MANIFESTE ; affiche leur empreinte
#   passation.sh --maj-outils X [--depot RACINE] [--attendu EMPREINTE] : au début de chaque conversation, lancé depuis la
#                                        copie de référence extraite (X/passation.sh) : remplace dans le dépôt chaque fichier
#                                        posé par une skill qui diffère de sa référence ; passation.conf facultatif
#   passation.sh --voisines LOT        : à la reprise, sans échec : index des lignes du registre et de son archive hors du
#                                        lot qui citent un de ses items, un fichier qu'il possède seul ou un de ses prérequis
#                                        (une ligne par correspondance, jamais la ligne entière), et la table des lots sans
#                                        les lots finis, nommés seulement ; « lire en entier » quand le
#                                        registre tient en une lecture ou n'a pas de table des lots (04/11/2026)
#   passation.sh --etiquette ÉTIQ      : avant de poser l'étiquette ÉTIQ d'un livrable (appelé par gitw.sh tag, 15/11/2026) :
#                                        --strict sur le commit courant comme s'il portait ÉTIQ, plus les contrôles de clôture
#                                        (gitleaks sur l'historique, tamis des mémoires, suite de tests TESTS) ; code 1 : refus
#   passation.sh --fermer              : ferme ici les lignes que les commits des produits de PRODUITS nomment closes
#                                        (bloc « Registre: » de leur branche par défaut, récupérée sans API ni jeton) :
#                                        statut « fait vX.Y.Z : produit#N », ligne descendue en tête de l'archive ; rien de
#                                        commité, rien d'écrit si un produit n'a pas pu être lu
#   passation.sh --suite               : lance la suite de tests TESTS sur le commit courant et garde son verdict par arbre
#                                        (.git/passation/), pour qu'une étiquette posée ensuite ne la rejoue pas
set -u
STRICT=0; SUIVANT=""; SKDIR=""; PROJ=""; PROJT=""; ANNEXES=0; REFS=""; MAJ=""; RACINE_OPT=""; ATTENDU=""; VOISINES=""; LIGNE=""; SEMBLABLE=""
CANDIDAT=""; SUITE=0; FERMER=0; SANS_RESEAU=0
while [ $# -gt 0 ]; do case "$1" in
  --strict) STRICT=1;; --annexes) ANNEXES=1;; --suite) SUITE=1;; --fermer) FERMER=1;; --sans-reseau) SANS_RESEAU=1; export GIT_OPTIONAL_LOCKS=0;;
  --etiquette) [ -n "${2:-}" ] || { echo "$1 : valeur manquante (étiquette à poser, ex. --etiquette v1.4)"; exit 2; }
    CANDIDAT="$2"; STRICT=1; shift;;
  --ligne) [ -n "${2:-}" ] || { echo "$1 : valeur manquante (identifiant d une ligne du registre, ex. --ligne X-12)"; exit 2; }
    LIGNE="$2"; shift;;
  --semblable) [ -n "${2:-}" ] || { echo "$1 : valeur manquante (texte de la ligne à ajouter, entre guillemets)"; exit 2; }
    SEMBLABLE="$2"; shift;;
  --voisines) [ -n "${2:-}" ] || { echo "$1 : valeur manquante (lot de la table des lots, ex. --voisines L3)"; exit 2; }
    VOISINES="$2"; shift;;
  --lot) echo "--lot est retiré : plus de fichier de reprise (décision du 12/10/2026 ; la reprise tient par le CLAUDE.md du dépôt,"
    echo "la ligne de lancement et le cahier du lot). À la clôture : passation.sh --strict --suivant <lot> vérifie que le lot"
    echo "suivant est dans la table des lots avec son cahier, et rend sa ligne de lancement."; exit 2;;
  --suivant) [ -n "${2:-}" ] || { echo "$1 : valeur manquante (lot de la table des lots, ex. --suivant L3)"; exit 2; }
    SUIVANT="$SUIVANT ${2//,/ }"; shift;;
  --skills) SKDIR="${2:-}"; shift;;
  --references|--maj-outils|--depot|--attendu) [ -n "${2:-}" ] || { echo "$1 : valeur manquante"; exit 2; }
    case "$1" in --references) REFS="$2";; --maj-outils) MAJ="$2";; --depot) RACINE_OPT="$2";; *) ATTENDU="$2";; esac; shift;;
  --projet|--projet-tete) [ -n "${2:-}" ] || { echo "$1 : valeur manquante"; exit 2; }   # vide : jamais un faux vert
    [ "$1" = --projet ] && PROJ="$2" || PROJT="$2"; shift;;
  *) echo "option inconnue : $1"; exit 2;; esac; shift; done
[ $SANS_RESEAU -eq 1 ] && [ "$FERMER$SUITE$CANDIDAT$MAJ" != 00 ] && { echo "--sans-reseau : refusé avec --fermer, --suite, --etiquette et --maj-outils, qui écrivent"; exit 2; }
# chemins donnés en option : lus depuis le dossier d'appel, avant de se placer à la racine
abs(){ python3 -c 'import os,sys;print(os.path.abspath(os.path.expanduser(sys.argv[1])))' "$1"; }
[ -n "$SKDIR" ] && SKDIR="$(abs "$SKDIR")"; [ -n "$PROJ" ] && PROJ="$(abs "$PROJ")"
[ -n "$MAJ" ] && MAJ="$(abs "$MAJ")"; [ -n "$RACINE_OPT" ] && RACINE_OPT="$(abs "$RACINE_OPT")"
[ -z "$MAJ" ] && [ -n "$ATTENDU" ] && { echo "--attendu ne sert qu'avec --maj-outils"; exit 2; }
[ -z "$MAJ" ] && [ $ANNEXES -eq 0 ] && [ -n "$RACINE_OPT" ] && { echo "--depot ne sert qu'avec --maj-outils ou --annexes"; exit 2; }


# dossier des skills par défaut : celui dont les outils (assets/DEPLOIEMENT) portent la version la plus haute, parmi
# ~/.claude/skills (claude.ai, Mac, cloud ; skills du compte rangées au besoin dans synced/), les plugins du compte
# (~/.claude/plugins/synced/<org>_<compte>/<dossier>/) et les plugins que Claude Code a installés (installed_plugins.json :
# le dossier de la version installée, pour une marketplace dont known_marketplaces.json ne fixe ni branche, ni commit, ni
# étiquette) ; un plugin ne compte que s'il porte la skill outils-versionnement et sa version : aucun nom de dépôt ou de
# plugin n'est écrit ici (ce script part aussi dans des dépôts publics) ; jamais le cache entier, qui garde aussi les
# branches et les marketplaces essayées ; à version égale, le premier de cette liste, puis le plus récent ; --skills et
# SKILLS_SOURCE passent avant
dossier_skills(){
  python3 - "$HOME" <<'PY'
import json, os, re, sys
home = sys.argv[1]
def json_de(f):
    try: r = json.load(open(f, encoding="utf-8"))
    except (OSError, ValueError): return {}
    return r if isinstance(r, dict) else {}
def sans_version_fixee(src):         # source d'une marketplace : ni branche, ni commit, ni étiquette (une version essayée n'est pas la publiée)
    return isinstance(src, str) or (isinstance(src, dict) and not any(src.get(k) for k in ("ref", "branch", "sha", "tag")))
def plugins_installes():             # dossiers des versions installées des plugins de marketplaces sans version fixée
    pl = home + "/.claude/plugins"
    marches, inst = json_de(pl + "/known_marketplaces.json"), json_de(pl + "/installed_plugins.json")
    out = []
    liste = inst.get("plugins", inst)
    for cle, entrees in (liste if isinstance(liste, dict) else {}).items():
        marche = cle.rsplit("@", 1)[-1] if "@" in cle else ""
        if not isinstance(marches.get(marche), dict) or not sans_version_fixee(marches[marche].get("source")): continue
        for e in (entrees if isinstance(entrees, list) else [entrees]):
            chemin = e.get("installPath") if isinstance(e, dict) else None
            if chemin and os.path.isdir(chemin): out.append(chemin)
    return out
def plugins_synchronises():          # plugins du compte : ~/.claude/plugins/synced/<org>_<compte>/<dossier>/
    base, out = home + "/.claude/plugins/synced", []
    try: orgs = sorted(os.listdir(base))
    except OSError: return out
    for o in orgs:
        try: dossiers = sorted(os.listdir(os.path.join(base, o)))
        except OSError: continue
        out += [os.path.join(base, o, d) for d in dossiers if os.path.isdir(os.path.join(base, o, d))]
    return out
racines = [[home + "/.claude/skills"], plugins_synchronises(), plugins_installes()]
meilleur, deja = None, set()
for rang, liste in enumerate(racines):
  for r in liste:
    if not os.path.isdir(r): continue
    for d, dirs, fichiers in os.walk(r, followlinks=True):
        rp = os.path.realpath(d)
        if rp in deja: dirs[:] = []; continue          # lien vers un dossier déjà lu : pas de boucle
        deja.add(rp)
        dirs[:] = sorted(x for x in dirs if not x.startswith("."))
        if os.path.relpath(d, r).count(os.sep) > 6 or "SKILL.md" in fichiers:     # une skill ne contient pas de skill
            if "SKILL.md" in fichiers and os.path.basename(d) == "outils-versionnement":
                f = os.path.join(d, "assets", "DEPLOIEMENT")
                try: t = open(f, encoding="utf-8").read(); m = os.path.getmtime(f)
                except OSError: t = ""; m = 0
                v = re.search(r"^version (\d+(?:\.\d+)*)\s*$", t, re.M)
                if v:
                    cle = (tuple(int(x) for x in v.group(1).split(".")), -rang, m)
                    if meilleur is None or cle > meilleur[0]: meilleur = (cle, r if rang == 0 else os.path.dirname(d))
            dirs[:] = []
print(meilleur[1] if meilleur else home + "/.claude/skills")        # aucune version lisible : le dossier du compte, comme avant
PY
}

# ---------- déploiement : les fichiers que les skills posent dans un dépôt, lus dans leur assets/DEPLOIEMENT ----------
# aucun nom de skill ici : une skill qui pose un fichier le déclare, et ce script la découvre
deploiement(){   # $1 : references | maj | annexes ; réglages par l'environnement
  MODE="$1" python3 - <<'PY'
import difflib, hashlib, io, os, re, shlex, subprocess, sys, tarfile
MODE, E = os.environ["MODE"], lambda k: os.environ.get(k, "")
FORMAT = 1                                  # grammaire de DEPLOIEMENT que ce script sait lire
class Ecart(Exception): pass

def skills_de(d):                           # nom -> dossiers des skills de d (une skill ne contient pas de skill)
    vus = {}
    for racine, dirs, fichiers in os.walk(d, followlinks=True):
        dirs[:] = sorted(x for x in dirs if not x.startswith("."))
        if "SKILL.md" in fichiers:
            vus.setdefault(os.path.basename(os.path.normpath(racine)), []).append(racine); dirs[:] = []
    return vus
def fichiers_de(r):                         # chemins relatifs des fichiers d'une skill
    out = []
    for racine, dirs, fichiers in os.walk(r):
        dirs[:] = sorted(x for x in dirs if not x.startswith("."))
        out += [os.path.relpath(os.path.join(racine, f), r) for f in sorted(fichiers) if f != ".DS_Store"]
    return out
def choisir(vus, nom):                      # deux copies différentes d'une skill : jamais un choix silencieux
    l = vus.get(nom, [])
    if len(l) > 1:
        emp = {hashlib.sha256(b"".join(f.encode() + open(os.path.join(r, f), "rb").read() for f in fichiers_de(r))).hexdigest() for r in l}
        if len(emp) > 1:
            raise Ecart(f"skill {nom} : {len(l)} copies différentes ({', '.join(l)}) : en désigner une par --skills")
    return l[0] if l else None
def porte(l):                               # une des copies déclare-t-elle des fichiers à poser ?
    return any(os.path.isfile(os.path.join(x, "assets", "DEPLOIEMENT")) for x in l)
def lire(texte, nom):                       # DEPLOIEMENT -> (version, [(source, destination, condition)], dossier de hooks git)
    fmt, ver, lignes, hooks = None, "", [], ""
    for n, l in enumerate(texte.splitlines(), 1):
        c = l.split()
        if not c or c[0].startswith("#"):
            continue
        if c[0] == "format" and len(c) == 2 and c[1].isdigit(): fmt = int(c[1])
        elif c[0] == "version" and len(c) == 2: ver = c[1]
        elif c[0] == "hooks" and len(c) == 2 and re.fullmatch(r"\{(OUTILS|RACINE)\}/\S+", c[1]): hooks = c[1]
        elif (len(c) == 3 and re.fullmatch(r"\{(OUTILS|DOCS|BLOCS|RACINE)\}/\S*", c[1]) and c[0].endswith("/") == c[1].endswith("/")
              and re.fullmatch(r"present|pose|requis(:[A-Z_]+)?", c[2])):
            lignes.append(tuple(c))
        else:
            raise Ecart(f"{nom}/assets/DEPLOIEMENT, ligne {n} illisible : « {l.strip()[:70]} »")
    if fmt is None:
        raise Ecart(f"{nom}/assets/DEPLOIEMENT sans ligne « format N »")
    if fmt > FORMAT:
        raise Ecart(f"{nom}/assets/DEPLOIEMENT au format {fmt}, ce passation.sh lit le format {FORMAT} : republier la skill qui porte passation.sh")
    return ver, lignes, hooks
def sources(lignes, dispo):                 # une ligne de dossier vaut pour chaque fichier du dossier
    out = []
    for s, d, c in lignes:
        if s.endswith("/"):
            out += [(f, d + f[len(s):], c) for f in dispo if f.startswith(s) and "/" not in f[len(s):]]
        else:
            out.append((s, d, c))
    return out
def memes_versions(versions):               # skills enregistrées une à une : une publication à moitié faite se voit ici
    if len({v for v in versions.values() if v}) > 1:
        raise Ecart("skills de versions différentes (" + ", ".join(f"{n} {v or '?'}" for n, v in sorted(versions.items()))
                    + ") : republier les plus anciennes avant de s'en servir")
def vnum(v):                                # « 1.8 » -> (1, 8) ; None si ce n'est pas un numéro
    return tuple(int(x) for x in v.split(".")) if v and re.fullmatch(r"\d+(\.\d+)*", v) else None
def estampille(chemin):                     # « # version des outils : N.N » en tête d'un passation.sh du dépôt ; None s'il n'y en a pas
    try:
        with open(chemin, encoding="utf-8", errors="replace") as f:
            for _, l in zip(range(30), f):
                m = re.match(r"# version des outils : (\d+(?:\.\d+)*)\s*$", l)
                if m: return m.group(1)
    except OSError: pass
    return None
def depot_plus_recent(chemins, versions):   # les outils du dépôt portent-ils une version plus haute que celle des skills ? (depot, skills)
    dv = next((estampille(p) for p in chemins if os.path.basename(p) == "passation.sh" and os.path.isfile(p)), None)
    sv = next(iter(sorted({v for v in versions.values() if v})), None)
    a, b = vnum(dv), vnum(sv)
    return (dv, sv) if a and b and a > b else None
def conf():                                 # clés renseignées de passation.conf, pour « requis:CLE »
    c = {}
    try:
        for l in open("passation.conf", encoding="utf-8").read().splitlines():
            m = re.match(r"^([A-Z_]+)=(.*)$", l.strip())
            if m:
                try: v = shlex.split(m.group(2))
                except ValueError: v = [m.group(2)]
                c[m.group(1)] = v[0] if v else ""
    except OSError:
        pass
    return c
def bases():                                # valeur de chaque variable de destination dans ce dépôt
    docs = [os.path.dirname(x) or "." for x in E("DOCS").split()]
    if not docs and E("SANS_CONF"):         # sans passation.conf : un journal détaché se reconnaît à ses deux fichiers
        for racine, dirs, fichiers in os.walk("."):
            dirs[:] = sorted(x for x in dirs if not x.startswith(".") and x not in ("node_modules", "_to_delete"))
            if "journal.html" in fichiers and "journal-data.js" in fichiers:
                docs.append(os.path.normpath(racine))
    return {"OUTILS": [E("OUTILS")] if E("OUTILS") else [], "DOCS": sorted(set(docs)),
            "BLOCS": [E("BLOCS")] if E("BLOCS") else [], "RACINE": ["."]}
def destinations(d, b):
    var, reste = re.fullmatch(r"\{(\w+)\}/(.*)", d).groups()
    return [os.path.normpath(os.path.join(x, reste)) for x in b[var]]
executable = lambda n: n.endswith((".sh", ".command")) or "/hooks/" in n
def git(*a):                                # (code, sortie) d'une commande git du dépôt, par l'enveloppe du projet
    r = subprocess.run(["bash", "-c", E("GITCMD") + ' "$@"', "_", *a], capture_output=True, text=True)
    return r.returncode, r.stdout.strip()

def armes(actuel, h):                       # core.hooksPath arme-t-il les hooks de h ? h lui-même, ou un relais qui y renvoie
    if actuel == h: return True
    if not actuel: return False
    p = os.path.join(os.path.expanduser(actuel), "pre-commit")
    if not os.access(p, os.X_OK): return False              # git ignore un hook sans bit x
    try:
        with open(p, encoding="utf-8", errors="replace", newline="") as f:
            texte = f.read()
    except OSError: return False
    if "\r" in texte or texte.startswith("\ufeff"): return False   # CRLF ou BOM : git ne lance pas ce hook
    lignes = texte.split("\n")
    # Relais (sa ligne seule laissait passer pour armé un relais qui ne lance rien, 27/12/2026) : sa ligne exacte, aucune
    # ligne qui commence par exit, et une dernière commande `exec [bash|sh] <h>/pre-commit "$@"`, le chemin écrit ou
    # dans une variable posée sur une ligne qui le nomme.
    if f"# relais : {h}/pre-commit" not in lignes: return False
    code = [re.sub(r"\s+#.*$", "", l).strip() for l in lignes if l.strip() and not l.strip().startswith("#")]
    if not code or any(re.match(r"exit\b", l) for l in code): return False
    cible = re.escape(f"{h}/pre-commit")
    m = re.fullmatch(r'exec\s+(?:(?:bash|sh)\s+)?(?:"?(?:\$\([^)]*\)/)?' + cible + r'"?|"\$\{?(\w+)\}?")\s+"\$@"', code[-1])
    if not m: return False
    v = m.group(1)
    return not v or any(re.match(rf"{v}=", l) and f"{h}/pre-commit" in l for l in code[:-1])


def references():
    d, cible = E("SKDIR"), E("REFS")
    vus, refs, versions, compte = skills_de(d), {}, {}, {}
    for nom in sorted(n for n in vus if porte(vus[n])):
        r = choisir(vus, nom); p = os.path.join(r, "assets", "DEPLOIEMENT")
        if not os.path.isfile(p):
            continue
        t = open(p, encoding="utf-8").read()
        versions[nom], lignes, _ = lire(t, nom)
        for s, _, _ in sources(lignes, fichiers_de(r)):
            if not os.path.isfile(os.path.join(r, s)):
                raise Ecart(f"skill {nom} : {s} déclaré dans assets/DEPLOIEMENT, absent de la skill")
            refs[f"{nom}/{s}"] = open(os.path.join(r, s), "rb").read(); compte[nom] = compte.get(nom, 0) + 1
        refs[f"{nom}/assets/DEPLOIEMENT"] = t.encode("utf-8")
    if not compte:                          # jamais « 0 fichier » en vert : la mise à jour ne remplacerait plus rien
        raise Ecart(f"aucun fichier à déployer dans {d} : aucune skill n'y porte assets/DEPLOIEMENT")
    memes_versions(versions)
    refs["passation.sh"] = open(E("SOI"), "rb").read()      # le script qui jouera --maj-outils, hors de tout dépôt
    man = "".join(f"{hashlib.sha256(c).hexdigest()}  {n}\n" for n, c in sorted(refs.items())).encode("utf-8")
    refs["MANIFESTE"] = man
    if cible.endswith((".tgz", ".tar.gz")):
        os.makedirs(os.path.dirname(cible), exist_ok=True)
        with tarfile.open(cible, "w:gz") as tf:
            for n, c in sorted(refs.items()):
                ti = tarfile.TarInfo(n); ti.size = len(c); ti.mode = 0o755 if executable(n) else 0o644
                tf.addfile(ti, io.BytesIO(c))
    else:
        for n, c in refs.items():
            p = os.path.join(cible, n); os.makedirs(os.path.dirname(p), exist_ok=True)
            open(p, "wb").write(c); os.chmod(p, 0o755 if executable(n) else 0o644)
    print(f"✓ références écrites dans {cible} : " + ", ".join(f"{n} {k} fichier(s)" for n, k in sorted(compte.items()))
          + f" ; empreinte {hashlib.sha256(man).hexdigest()[:16]}")
    return 0

def maj():
    src, att = E("MAJ"), E("ATTENDU")
    try:
        man = open(os.path.join(src, "MANIFESTE"), "rb").read()
    except OSError:
        raise Ecart(f"{src}/MANIFESTE absent : écrire les références par passation.sh --references")
    emp = hashlib.sha256(man).hexdigest()[:16]
    if att and att != emp:
        raise Ecart(f"références d'empreinte {emp}, {att} attendue : transfert périmé, le refaire sous un nom neuf")
    refs = {}
    for l in man.decode("utf-8").splitlines():
        h, n = l.split("  ", 1)
        try:
            c = open(os.path.join(src, n), "rb").read()
        except OSError:
            c = b""
        if hashlib.sha256(c).hexdigest() != h:
            raise Ecart(f"{n} : contenu différent du MANIFESTE (transfert abîmé)")
        refs[n] = c
    noms = sorted(n[:-len("/assets/DEPLOIEMENT")] for n in refs if n.endswith("/assets/DEPLOIEMENT"))
    if not noms:
        raise Ecart(f"{src} sans aucun DEPLOIEMENT (références d'un format ancien) : les réécrire par passation.sh --references")
    b, cibles, versions, armer = bases(), [], {}, []
    for nom in noms:
        versions[nom], lignes, hooks = lire(refs[f"{nom}/assets/DEPLOIEMENT"].decode("utf-8"), nom)
        for s, d, c in sources(lignes, [n[len(nom) + 1:] for n in refs if n.startswith(nom + "/")]):
            cibles += [(f"{nom}/{s}", p, c) for p in destinations(d, b)]
        armer += destinations(hooks, b) if hooks else []
    memes_versions(versions)
    suivi = git("rev-parse", "--git-dir")[0] == 0
    def au_commit(p):                       # contenu de p au dernier commit, None s'il n'y est pas
        r = subprocess.run(["bash", "-c", E("GITCMD") + " cat-file -p \"HEAD:$1\"", "_", p], capture_output=True)
        return r.stdout if r.returncode == 0 else None
    ko, faits, vus, gardes = 0, [], 0, []
    ancien = depot_plus_recent([p for _, p, _ in cibles], versions)     # références plus anciennes que le dépôt : jamais de retour en arrière
    for n, p, cond in cibles:
        if n in refs and cond == "pose" and suivi and not os.path.exists(p):    # posé d'office dans un dépôt git
            os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
            open(p, "wb").write(refs[n]); os.chmod(p, 0o755 if executable(p) else 0o644)
            vus += 1; faits.append(p); print(f"＋ {p} posé"); continue
        if n not in refs or not os.path.isfile(p):
            continue                        # fichier que ce dépôt n'utilise pas
        vus += 1
        c = open(p, "rb").read()
        if c == refs[n]:
            continue
        if ancien and os.path.basename(p) == "passation.sh":      # seul passation.sh porte la version : un autre fichier qui diffère reste rouge
            gardes.append(p); continue
        if not suivi:
            print(f"✗ {p} diffère de sa référence, et ce dossier n'est pas un dépôt git : non remplacé (rien ne garderait l'ancien)")
            ko = 1; continue
        if au_commit(p) != c:
            print(f"✗ {p} modifié depuis le dernier commit, ou non suivi : non remplacé (commiter, ou reporter l'amélioration dans la skill)")
            ko = 1; continue
        x, y = c.decode("utf-8", "replace").splitlines(), refs[n].decode("utf-8", "replace").splitlines()
        plus = moins = 0
        for l in difflib.ndiff(x, y):
            plus += l.startswith("+ "); moins += l.startswith("- ")
        tmp = os.path.join(os.path.dirname(p) or ".", ".%s.maj-%d" % (os.path.basename(p), os.getpid()))
        try:
            with open(tmp, "wb") as f:
                f.write(refs[n])
            os.chmod(tmp, 0o755 if executable(p) else os.stat(p).st_mode & 0o777)
            os.replace(tmp, p)              # renommage : un script en cours d'exécution garde son ancien fichier
        except OSError as e:
            print(f"✗ {p} non remplacé ({e}) ; temporaire {tmp} à retirer s'il existe"); ko = 1; continue
        faits.append(p); print(f"↻ {p} remplacé par sa référence (+{plus} −{moins} lignes)")
    for h in armer if suivi else []:        # la configuration git est locale : un clone arrive désarmé
        if not os.path.isdir(h):
            continue
        actuel = git("config", "--local", "core.hooksPath")[1]
        if actuel == h: continue
        if actuel and armes(actuel, h): print(f"✓ hooks git armés par relais ({actuel} → {h})"); continue
        absent = ""
        if actuel and not os.path.exists(os.path.expanduser(actuel)):   # chemin devenu absent : aucun hook ne tournait
            absent, actuel = actuel, ""
        if actuel: print(f"✗ core.hooksPath vaut déjà « {actuel} » : hooks de {h} non armés (à trancher à la main)"); ko = 1
        elif git("config", "--local", "core.hooksPath", h)[0] == 0:
            print(f"↻ hooks git armés : core.hooksPath = {h}" + (f" (« {absent} » pointait vers un chemin absent : aucun hook ne tournait)" if absent else ""))
            gd = git("rev-parse", "--git-dir")[1]; anciens = os.path.join(gd, "hooks")
            vieux = sorted(f for f in (os.listdir(anciens) if os.path.isdir(anciens) else []) if not f.endswith(".sample") and os.access(os.path.join(anciens, f), os.X_OK))
            if vieux: print(f"! hooks de {anciens} qui ne tournent plus depuis cet armement : {', '.join(vieux)} (les reporter dans {h} s'ils servent)")
        else: print(f"✗ core.hooksPath non posé ({h})"); ko = 1
    actif = git("rev-parse", "--git-path", "hooks/pre-commit")[1] if suivi else ""       # celui que git lancera, dit s'il manque
    if not (actif and os.path.isfile(actif) and os.access(actif, os.X_OK)):
        print("! non joué ici : contrôle des secrets avant commit (hook pre-commit), "
              + ("ce dossier n'est pas un dépôt git" if not suivi else
                 "aucun dossier d'outils où le poser" if not any(os.path.isdir(h) for h in armer) else
                 f"{actif} absent ou sans droit d'exécution : git ne le lance pas"))
    if faits:
        strict = os.path.join(E("OUTILS"), "passation.sh") if E("OUTILS") and os.path.isfile(os.path.join(E("OUTILS"), "passation.sh")) else ""
        print(f"Outils remplacés : {len(faits)}. " + (f"Lancer {strict} --strict, réparer d'abord ce qui passe au rouge, puis un" if strict else "Un")
              + f" commit « Mise à jour des outils » qui ne nomme que : {' '.join(faits)}")
    if gardes:
        print(f"· références v{ancien[1]} plus anciennes que les outils du dépôt v{ancien[0]} : {len(gardes)} fichier(s) gardé(s), rien remplacé "
              f"({' '.join(gardes)}) ; publier les skills à jour, ou prendre un dossier de skills plus récent (--skills)")
    elif faits: pass
    elif not ko and not vus:
        print(f"✓ aucun fichier posé par les skills dans ce dossier (empreinte {emp}) : rien à mettre à jour")
    elif not ko:
        print(f"✓ outils à jour des skills (empreinte {emp}, {vus} fichier(s) comparé(s))")
    return ko

def annexes():
    d, ko = E("SKDIR"), 0
    vus, b, c = skills_de(d), bases(), conf()
    poses, versions, armer, a_poser = {}, {}, [], set()     # skill -> [(destination, source, requis)]
    suivi = git("rev-parse", "--git-dir")[0] == 0
    for nom in sorted(n for n in vus if porte(vus[n])):
        r = choisir(vus, nom); p = os.path.join(r, "assets", "DEPLOIEMENT")
        if not os.path.isfile(p):
            continue
        versions[nom], lignes, hooks = lire(open(p, encoding="utf-8").read(), nom)
        armer += destinations(hooks, b) if hooks else []
        for s, dst, cond in sources(lignes, fichiers_de(r)):
            requis = cond == "requis" or (cond.startswith("requis:") and bool(c.get(cond[7:])))
            poses.setdefault(nom, []).extend((p2, s, requis) for p2 in destinations(dst, b))
            if cond == "pose": a_poser.update((p2, s) for p2 in destinations(dst, b))
    memes_versions(versions)
    if not versions and b["OUTILS"] and any(os.path.isfile(os.path.join(b["OUTILS"][0], f)) for f in os.listdir(b["OUTILS"][0])):
        print(f"✗ aucune skill de {d} ne déclare de fichiers à poser (assets/DEPLOIEMENT) : copie des skills plus ancienne que ce script, outils du dépôt non comparés"); ko = 1
    ici = [n for n, l in poses.items() if any(q or os.path.exists(p) for p, _, q in l)]     # skills dont ce dépôt porte un fichier
    projet = [x.rsplit(":", 1)[-1] for x in E("SKILLS").split()]                             # « compte:nom » : le nom seul
    textes = {}
    for nom in dict.fromkeys(projet + ici):
        r = choisir(vus, nom)
        if not r:
            print(f"✗ skill {nom} introuvable dans {d}"); ko = 1; continue
        t = textes[nom] = open(os.path.join(r, "SKILL.md"), encoding="utf-8").read()
        cites = sorted(set(re.findall(r"`((?:references|scripts|assets)/[^`\s]+)`", t)))
        ailleurs = lambda x: any(os.path.exists(os.path.join(y, x)) for l in vus.values() for y in l)
        manque = [x for x in cites if not os.path.exists(os.path.join(r, x)) and not ailleurs(x)]   # citation d'une skill voisine admise
        if manque: print(f"✗ skill {nom} : fichiers cités absents : {', '.join(manque)}"); ko = 1
        else: print(f"✓ skill {nom} : {len(cites)} fichier(s) cité(s), tous présents")
    ancien = depot_plus_recent([p for l in poses.values() for p, _, _ in l], versions)   # outils du dépôt plus récents que les skills lues
    for nom in ici:
        r = choisir(vus, nom)
        for p, s, requis in poses[nom]:
            if not os.path.exists(os.path.join(r, s)): print(f"✗ skill {nom} : {s} déclaré dans assets/DEPLOIEMENT, absent de la skill"); ko = 1
            elif not os.path.exists(p):
                if requis: print(f"✗ {p} absent (copier {s} de {nom})"); ko = 1
                elif (p, s) in a_poser: print(f"· {p} absent : passation.sh --maj-outils le pose" + (" et l'arme" if "/hooks/" in p else ""))
                else: print(f"· {p} absent du dépôt (non utilisé ici)")
            elif open(p, "rb").read() == open(os.path.join(r, s), "rb").read(): print(f"✓ {p} identique à {nom}")
            elif ancien and os.path.basename(p) == "passation.sh": print(f"✗ {p} plus récent que {s} de {nom} (outils v{ancien[0]}, skills lues v{ancien[1]}) : publier les skills ; --maj-outils ne le remplace pas"); ko = 1
            else: print(f"✗ {p} diffère de {s} de {nom} : reporter le plus complet des deux, la skill d'abord"); ko = 1
    for h in armer if suivi else []:
        if not os.path.isdir(h): continue
        if armes(git("config", "--local", "core.hooksPath")[1], h): print(f"✓ hooks git armés ({h})")
        else: print(f"✗ hooks de {h} désarmés (clone, ou dépôt jamais mis à jour) : passation.sh --maj-outils les arme"); ko = 1
    # fichiers du dépôt cités par les skills du projet (CITES) : un fichier cité qui disparaît ne passe pas au vert
    _noms = []
    def noms_depot():                       # noms de fichiers du dépôt (hors dossiers cachés), lus une fois
        if not _noms:
            n = set()
            for _, ds, fs in os.walk("."):
                ds[:] = [x for x in ds if not x.startswith(".")]
                n |= set(fs)
            _noms.append(n)
        return _noms[0]
    for P in E("CITES").split():
        P = P.rstrip("/") + "/"
        if not os.path.isdir(P): print(f"✗ {P} (CITES de passation.conf) absent du dépôt"); ko = 1; continue
        exts = {os.path.splitext(f)[1] for f in os.listdir(P) if os.path.isfile(os.path.join(P, f))}
        cites, manque = set(), []
        for nom in projet:
            t = textes.get(nom, "")
            jetons = set(re.findall(r"`([^`\s]+)`", t))
            if not any(j.startswith(P) for j in jetons): continue          # skill qui ne cite pas le dossier
            for j in sorted({re.sub(r"(#.*|:\d+(-\d+)?)$", "", x) for x in jetons if "*" not in x}):   # sans ancre ni ligne ; motifs écartés
                if j.startswith(P) and j != P: x = j                  # chemin complet
                elif "/" not in j and os.path.splitext(j)[1] in exts: x = P + j      # nom seul : dans le dossier, sinon ailleurs
                else: continue
                if os.path.exists(x): cites.add(os.path.normpath(x))
                elif not ("/" not in j and j in noms_depot()): manque.append(f"{j} ({nom})")
        if manque: print(f"✗ {P} : fichiers cités par une skill absents du dépôt : {', '.join(manque)}"); ko = 1
        else: print(f"✓ {P} : {len(cites)} fichier(s) cité(s) par les skills, tous présents")
        seuls = sorted(f for f in os.listdir(P) if os.path.isfile(os.path.join(P, f)) and os.path.normpath(P + f) not in cites)
        if seuls: print(f"· {P} : fichier(s) cité(s) par aucune skill : {', '.join(seuls)}")
    return ko

try:
    sys.exit({"references": references, "maj": maj, "annexes": annexes}[MODE]())
except Ecart as e:
    print(f"✗ {e}"); sys.exit(1)
PY
}

# ---------- copies de référence : lues dans les skills par ce script, jamais dans la conversation ----------
if [ -n "$REFS" ]; then
  [ -n "$SKDIR" ] || SKDIR="$(dossier_skills)"
  [ -d "$SKDIR" ] || { echo "✗ --skills : dossier introuvable ($SKDIR)"; exit 2; }
  SKDIR="$SKDIR" REFS="$(abs "$REFS")" SOI="$(abs "$0")" deploiement references
  exit $?
fi

# chemins physiques des deux côtés : sous un lien (/var, /tmp sur macOS), git rend le chemin réel
ICI="$(cd "$(dirname "$0")" && pwd -P)"
if [ -n "$RACINE_OPT" ]; then RACINE="$(git -C "$RACINE_OPT" rev-parse --show-toplevel 2>/dev/null || (cd "$RACINE_OPT" && pwd -P))"
else
RACINE="$(git -C "$ICI" rev-parse --show-toplevel 2>/dev/null)"
[ -n "$RACINE" ] || { RACINE="$ICI"; while [ "$RACINE" != / ] && [ ! -f "$RACINE/passation.conf" ]; do RACINE="$(dirname "$RACINE")"; done; }
fi
cd "$RACINE" || exit 1
SANS_CONF=""
if [ ! -f passation.conf ]; then
  [ -n "$MAJ" ] || [ $ANNEXES -eq 1 ] || { echo "passation.conf absent à la racine du dépôt ($RACINE)"; exit 2; }
  SANS_CONF=1                   # dépôt sans suivi (une pièce, un document révisé) : ses outils se mettent à jour quand même
fi
# Valeurs par défaut, surchargées par passation.conf
PROJET="$(basename "$RACINE")"
GIT="git"                       # ou un wrapper (gitw.sh)
CONTEXTE="dev/CONTEXTE.md"      # doc de contexte, à jour en place, dans dev/ (16/11/2026), recopié dans le projet Claude
                                #   FEUILLE et FEUILLE_TAG (feuille de route) : clés retirées le 16/11/2026, refusées ; registre (AVANCEMENT)
LIVRABLES=""                    # "préfixe_tag:fichier_journal:fichier_version" séparés par des espaces
                                #   ex. "app-v:app/CHANGELOG.md:app/config/settings.py"
JOURNAL_MAX=600                 # longueur maximale (caractères, espaces réduits) de l'entrée de la dernière étiquette de chaque
                                #   journal de LIVRABLES : « deux phrases » (passation, étape 4) ; 0 : non contrôlé
SYNTHESE_MAX=300                # longueur maximale de chaque synthèse de série « # vN.x — … » de ces journaux ; 0 : non contrôlé
DOCS=""                         # documents web suivis par un journal détaché (journal.html et journal-data.js à côté)
BLOCS=""                        # dossier des sources où vivent les blocs réutilisables de document-versionne (assets/blocs/),
                                #   ex. "dev/src" : chaque bloc présent doit être identique à celui de la skill
CONTEXTE_MOTIF='étiquette **%s**'  # comment le contexte et le registre nomment l'étiquette livrée (printf) ; vide : refusé (16/11/2026)
AVANCEMENT=""                   # registre unique de ce qui reste à faire (ex. dev/AVANCEMENT.md), exigé (16/11/2026) : en-tête à l'étiquette livrée (CONTEXTE_MOTIF),
                                #   identifiants uniques, et le contexte ne tient plus de liste à faire (sections Reporté, Prochaines étapes…)
ARCHIVE_AVANCEMENT=""           # archive des lignes closes du registre (facultatif, ex. dev/AVANCEMENT-clos.md) : un identifiant
                                #   déclarée, elle active aussi le contrôle des lignes closes restées au registre (05/12/2026) ;
                                #   n'existe qu'une fois sur le registre et son archive (06/10/2026)
LISTES_PERMISES=""              # fichiers versionnés autorisés à tenir des cases à cocher malgré le registre (exception nommée, chemins séparés par des espaces)
INDEX_PIECES=""                 # index tabulé numero,date,type,dossier,montant,sha,fichier (facultatif)
SKILLS="document-versionne passation"
CITES=""                        # dossiers du dépôt dont les skills de SKILLS citent les fichiers (ex. "dev/methode/") : --annexes
                                #   vérifie que chaque fichier cité existe (chemin complet, ou nom seul dans une skill qui cite le
                                #   dossier) et signale les fichiers du dossier qu'aucune skill ne cite
CONTROLES=""                    # contrôles avant relecture du projet (noms séparés par des espaces, ex. "différentiel sonde fuzz") :
                                #   à partir de CONSTATS_DEPUIS, le commit étiqueté porte une ligne « Contrôles: » qui donne le
                                #   résultat de chacun (« différentiel rien ; sonde 1 (<ID>) ; fuzz rien ») ; vide : non exigée
REVUE_MOTIFS=10                 # revue des motifs (règle de passation) due toutes les N étiquettes livrées
                                #   depuis la dernière revue (étiquette REVUE_TAG<étiquette du lot>), ou depuis CONSTATS_DEPUIS, et
                                #   après toute majeure (vN.0 ou vN.0.0) livrée sans revue ; 0 : non suivie (ni l'un ni l'autre)
REVUE_TAG="revue-motifs-"
LOTS="dev/lots"                 # dossier des cahiers de lots (--suivant, vue d'avancement)
VUE_PORT=""                     # force le port de la vue d'avancement (calculé depuis PROJET sinon) ; renseigné, les copies de la
                                #   vue deviennent requises (condition « requis:VUE_PORT » d'un DEPLOIEMENT)
                                # OUTILS (dossier d'outils) : clé retirée le 16/11/2026, refusée (« ! » sous
                                #   FORME_STRICTE=0) ; outils dans dev/outils/ ou outils/
FORME_STRICTE=""                # contrôles de forme (OUTILS, contexte hors de dev/, dossier d'outils, origin GitHub non déclaré,
                                #   colonnes, statut d'une ligne, convention des Items, titre d'une entrée neuve) : refusés par défaut
                                #   (31/12/2026, fin de la tolérance du 08/12) ; 0, seul retour : « ! » sans échec ; toute autre valeur : refus
PROPRIETAIRE=""                 # nom du propriétaire du dépôt (10/12/2026, facultatif) : affiché dans les messages à la place de
                                #   « le propriétaire », et reconnu comme auteur d'une décision dans le champ « qui » d'une ligne V ;
                                #   un nom ne s'écrit jamais dans le code des outils, que reçoivent aussi les dépôts publics
SKILLS_SOURCE=""                # dossier des skills dans le dépôt qui en est la source (ex. "skills") : --skills par défaut
REPRISE=""                      # commande lancée à chaque passage (04/11/2026), ex. un contrôle de veille : code 0 à jour ; code 1
                                #   (geste dû) ou autre (contrôle impossible) : échec sans --strict (la reprise), « ! » sous
                                #   --strict, si bien qu'elle ne bloque jamais une livraison ; vide : rien
PRODUITS=""                     # dépôts (« owner/nom », séparés par des espaces) dont les PR ferment des lignes de ce registre
                                #   (18/12/2026) : dépôt privé compagnon d un produit public, ou dépôts voisins qui se ferment des lignes ;
                                #   le produit ne nomme jamais ce dépôt. Lus par --fermer et listés à chaque passe
COMPAGNON_DE=""                 # produit (« owner/nom ») dont ce dépôt est le compagnon privé (19/12/2026) : ce dépôt tient
                                #   les notes (contexte, registre) d un produit public qui n en a plus ; la version du produit, lue dans
                                #   le CHANGELOG.md de sa branche par défaut récupérée (comme PRODUITS), est celle que contexte et
                                #   registre annoncent (CONTEXTE_MOTIF), et la carte des fichiers couvre aussi ses fichiers ; le
                                #   produit ne nomme jamais ce dépôt
FERMER_DEPUIS=""                # horodatage (secondes) des premiers commits lus dans les produits ; vide : PREUVE_DEPUIS
LIGNE_MAX=""                    # retiré le 17/12/2026 (lot GR) : n est plus lu, une note demande de le retirer de passation.conf
STATUT_SIGNAL=350               # statut d une ligne ouverte (lot GR, calibré le 17/12/2026 sur 24 lignes réécrites : p90 323, max 482) :
STATUT_MAX=600                  #   signalé au-delà de STATUT_SIGNAL ; au-delà de STATUT_MAX, refusé pour une ligne née après
STATUT_REFUS=""                 #   PREUVE_DEPUIS, signalé pour une ligne plus ancienne tant que STATUT_REFUS n est pas à 1 (posé par la
                                #   PR qui migre le registre : récit versé, puis statuts raccourcis)
SAVOIR_LIGNES=60                # section « Savoir » du contexte (06/11/2026) : au plus tant de lignes de liste, de tant de caractères
                                #   (valeurs posées le 06/11/2026, sans mesure)
SAVOIR_CAR=300                  #   chacune ; au-delà, « ! » sans échec ; 0 : non contrôlé ; non numérique ou négatif : échec
TESTS=""                        # commande de la suite de tests du projet (15/11/2026), ex. "tests/tout.sh" : 0 vert, 1 faute du
                                #   dépôt, 2 constat de la machine ; jouée avant d'étiqueter (--etiquette, --suite), verdict gardé par
                                #   arbre dans .git/passation/ ; vide : « suite non contrôlée », jamais un succès
ETIQUETTE_SAUTS=""              # étiquettes admises hors de la suite vX.Y → vX.Y+1 ou vX+1.0 (renumérotation décidée, exception nommée)
DEPOTS_DISTANTS=""              # dépôts distants déclarés (noms de « git remote », ex. "origin") : tout autre fait échouer chaque passe,
                                #   origin sur GitHub selon FORME_STRICTE ; vide : aucun dépôt distant (16/11/2026)
AJOUT_SEUL=""                   # fichiers où l'on ajoute sans retirer (chemins) : à l'étiquette, une ligne retirée depuis la précédente
                                #   va au journal des contrôles, en observation (rien dans la sortie) ; entrées de CHANGELOG de même
REECRITURES=""                  # étiquettes dont l'intervalle porte une réécriture décidée (entrée de CHANGELOG déjà étiquetée, fichier
                                #   d'AJOUT_SEUL) : exception nommée, consignée comme telle au journal
CHANGELOG_HORS=""               # préfixes de chemins hors du livré, pour l'entrée de CHANGELOG due quand un chemin livré est retiré ou
                                #   renommé (ex. "data/") ; dev/, _to_delete/ et les .gitkeep le sont toujours
ENTRETIEN=""                    # fichiers de règles (motifs, ex. "skills/*/SKILL.md") dont un commit qui ajoute des lignes porte une
                                #   ligne de message commençant par « Entretien » (constat à l'étiquette) ; vide : non contrôlé
REGLES_FICHIERS=""              # fichiers de règles du projet au-delà de CLAUDE.md et .claude/rules/ (motifs) : diff et citations
                                #   retirées rendus à l'étiquette, en constat
PORTEURS=".claude/"             # préfixes des porteurs de gestes à risque (réglages, règles, agents) : un intervalle qui en touche un sans
                                #   ligne V neuve ou modifiée du registre est signalé (constat à l'étiquette)
ARCHITECTURE=""                 # page d'architecture du projet (ex. "dev/architecture.html") et préfixes des composants qu'elle décrit
COMPOSANTS=""                   #   (ex. "skills/ outils/") : un intervalle qui touche un composant sans elle est signalé (constat)
VOISINES_OCTETS=50000           # --voisines : un registre de cette taille ou moins tient en une lecture : plafond de 25000 jetons de
                                #   l'outil de lecture, à 2.14 à 2.67 octets par jeton (registre de 146 à 182 Ko pour 68058 jetons
                                #   le 23/10/2026, contexte de 76291 octets pour 33338 jetons le 04/11/2026), avec marge
[ -n "$SANS_CONF" ] || . ./passation.conf

[ -z "$SKDIR" ] && [ -n "$SKILLS_SOURCE" ] && SKDIR="$RACINE/$SKILLS_SOURCE"
# aucune skill sur cette machine (un runner de CI, par exemple) : le passage ordinaire le note ; --annexes, qui les compare, refuse
[ -z "$SKDIR" ] && { SKDIR="$(dossier_skills)"; [ $ANNEXES -eq 1 ] || [ -d "$SKDIR" ] || SKDIR=""; }

ko=0; nko=0; echec(){ printf '✗ %s\n' "$*"; ko=1; nko=$((nko + 1)); }; ok(){ printf '✓ %s\n' "$*"; }; note(){ printf '· %s\n' "$*"; }
# part du registre ou de son histoire qui n'a pas pu être lue : jamais un échec, jamais « prête » non plus (code 2)
nj=0; nonjuge(){ printf '! non jugé : %s\n' "$*"; nj=$((nj + 1)); }
T0="${EPOCHREALTIME:-}"
# Une ligne par passe au journal des contrôles (15/11/2026 ; l'occasion d'un contrôle de clôture est une
# passe) : date UTC, mode, contrôle, verdict (0, 1), durée en ms, raison, projet. Le chemin est
# absolu ; une panne d'écriture ne change ni la sortie ni le code. Format : references/controles-passation.md.
occasion(){
  local d ms="" v=0 why=""
  [ "$ko" -eq 0 ] || { v=1; why="$nko échec(s)"; [ "$nko" -gt 0 ] || why="échec"; }
  [ "$nj" -eq 0 ] || why="${why:+$why, }$nj part(s) non jugée(s)"
  [ -n "${2:-}" ] && why="$2"
  if [ -n "$T0" ] && [ -n "${EPOCHREALTIME:-}" ]; then
    ms=$(LC_ALL=C awk -v a="${T0/,/.}" -v b="${EPOCHREALTIME/,/.}" 'BEGIN { printf "%d", (b - a) * 1000 }' 2>/dev/null)
  fi
  d="${XDG_STATE_HOME:-$HOME/.local/state}/gardes"
  { mkdir -p "$d" && printf '%s\tscript\t%s\t%s\t%s\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1" "$v" "$ms" "$why" \
      "$(git rev-parse --show-toplevel 2>/dev/null || pwd -P)" >> "$d/gardes.tsv"; } 2>/dev/null || true
}
# identifiant en tête d'une ligne du registre, pour l'unicité et la disparition : préfixe, tiret, puis une partie ou
# plusieurs, séparées par des tirets (16/11/2026) ; ID_L de registre() admet de même les parties suivantes, sur son propre motif
ID_LIGNE='^\| [A-Z]{2,4}-[A-Z0-9]+(-[A-Z0-9]+)* \|'
chemins_claude(){               # $1 CLAUDE.md, $2 racine : « <n cités><TAB><absents> » (fonction : bash 3.2 lit mal un heredoc dans $(…))
  python3 -I - "$@" <<'PY'
import glob, os, re, sys
claude, racine = sys.argv[1], sys.argv[2]
cites, absents = [], []
for c in re.findall(r"`([^`]+)`", open(claude, encoding="utf-8").read()):
    for w in c.split():
        w = w.strip(",;:()")
        if not w or "<" in w or ">" in w or w.startswith("-") or "=" in w or "$" in w or "://" in w:
            continue
        if not ("/" in w.rstrip("/") or w.startswith("~") or (w.endswith("/") and os.path.isdir(os.path.join(racine, w)))):
            continue
        if w in cites:
            continue
        cites.append(w)
        p = os.path.expanduser(w) if w.startswith("~") else os.path.join(racine, w)
        if not (os.path.exists(p) or glob.glob(p)):
            absents.append(w)
print("%d\t%s" % (len(cites), ", ".join(absents[:8]) + (" (+%d)" % (len(absents) - 8) if len(absents) > 8 else "")))
PY
}
colonnes_registre(){            # fichiers du registre : lignes dont le nombre de cellules diffère de l'en-tête
  python3 -I - "$@" <<'PY'
import re, sys
out = []
for f in sys.argv[1:]:
    ent = None
    for n, l in enumerate(open(f, encoding="utf-8").read().splitlines(), 1):
        if not l.startswith("|"):
            ent = None; continue
        c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip()[1:-1] if l.strip().endswith("|") else l.strip()[1:])]
        if ent is None:
            ent = len(c) if c and c[0].lower() in ("id", "identifiant") else 0; continue
        if not ent or re.fullmatch(r"[-: |]+", l.strip()):
            continue
        if len(c) != ent:
            out.append("%s:%d (%s : %d cellules pour %d)" % (f, n, c[0][:20], len(c), ent))
print(" ".join(out[:6]) + (" (+%d)" % (len(out) - 6) if len(out) > 6 else ""), end="")
PY
}
premieres_cellules(){           # entrée : texte du registre ; sortie : première cellule de chaque ligne des tables à identifiants, triées
  python3 -I -c '
import re, sys
ent, vus = None, set()
for l in sys.stdin.read().splitlines():
    if not l.startswith("|"):
        ent = None; continue
    c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip()[1:-1] if l.strip().endswith("|") else l.strip()[1:])]
    if ent is None:
        ent = bool(c) and c[0].lower() in ("id", "identifiant"); continue
    if ent and not re.fullmatch(r"[-: |]+", l.strip()) and c and c[0]:
        vus.add(c[0])
print("\n".join(vus))' | LC_ALL=C sort -u
}
statut_lignes(){                # registre : lignes dont le statut ne commence par aucun mot que lit la vue d'avancement
  python3 -I - "$1" <<'PY'
import re, sys
# mots de classe_statut (vue d'avancement), en tête du statut ; « attente » où qu'il soit ; une forme accordée passe
MOTS = re.compile(r"(ouvert|en cours|à\s|veille|conditionnel|fait|livré|abandonné|fusionné|remplacé|décidé|clos|tranché)")
out, ent, ist = [], None, None
for n, l in enumerate(open(sys.argv[1], encoding="utf-8").read().splitlines(), 1):
    if not l.startswith("|"):
        ent = None; continue
    c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip()[1:-1] if l.strip().endswith("|") else l.strip()[1:])]
    if ent is None:
        ent = c if c and c[0].lower() in ("id", "identifiant") else []
        ist = next((k for k, x in enumerate(ent) if x.lower().startswith("statut")), len(ent) - 1) if ent else None
        continue
    if not ent or re.fullmatch(r"[-: |]+", l.strip()) or len(c) != len(ent):   # colonnes fausses : déjà signalées
        continue
    s = c[ist].lower().strip()
    if not (MOTS.match(s) or "attente" in s):
        out.append("%s:%d (%s : « %s »)" % (sys.argv[1], n, c[0][:20], c[ist][:30]))
print(" ".join(out[:6]) + (" (+%d)" % (len(out) - 6) if len(out) > 6 else ""), end="")
PY
}
intervalle(){                 # contrôles de l'intervalle depuis l'étiquette précédente, réglages par l'environnement
  python3 -I - <<'PY'
import datetime, fnmatch, os, re, subprocess
E = lambda k: os.environ.get(k, "")
PI, CAND = E("PI"), E("CANDIDAT")
PROP = E("PROPRIETAIRE").strip()                       # nom lu dans passation.conf ; vide : formule neutre
AVEC_PROP = PROP or "le propriétaire"
def de(n):                                              # « de » devant un nom, comme DE() de la vue d'avancement
    if re.match(r"le [^A-Z]", n): return "du " + n[3:]
    if n.startswith("les "): return "des " + n[4:]
    return ("d'" if re.match(r"[aeiouhàâäéèêëîïôöùûü]", n, re.I) else "de ") + n
DE_PROP = de(AVEC_PROP)
def git(*a):
    r = subprocess.run(["bash", "-c", E("GITCMD") + ' "$@"', "_", *a], capture_output=True)
    return r.returncode, r.stdout.decode("utf-8", "replace")
def dire(etat, texte):
    print(etat + "\t" + " ".join(str(texte).split()))
def obs(controle, verdict, raison=""):     # raison préfixée de l'étiquette : les occasions se comptent par étiquette distincte
    print("obs\t%s\t%s\t%s" % (controle, verdict, " ".join((CAND + (" : " + raison if raison else "")).split())))
def show(rev, chemin):
    c, t = git("show", "%s:%s" % (rev, chemin))
    return t if c == 0 else None
def entrees(texte, pref):                  # entrées « ## <préfixe>X.Y[.Z] » ou « - **<préfixe>X.Y » ; synthèses « # » exclues
    debut = re.compile(r"^(?:## |- \*\*)" + re.escape(pref) + r"(\d+\.\d+(?:\.\d+)?)\b")
    blocs, cle, lignes = {}, None, []
    for l in (texte or "").splitlines():
        m = debut.match(l)
        if m or l.startswith("# "):
            if cle is not None:
                blocs[cle] = "\n".join(x.rstrip() for x in lignes).strip("\n")
            cle, lignes = (m.group(1), [l]) if m else (None, [])
            continue
        if cle is not None:
            lignes.append(l)
    if cle is not None:
        blocs[cle] = "\n".join(x.rstrip() for x in lignes).strip("\n")
    return blocs
motifs = lambda k: E(k).split()
couvre = lambda f, ms: any(fnmatch.fnmatch(f, m) or (m.endswith("/") and f.startswith(m)) for m in ms)
_, ns = git("-c", "core.quotePath=false", "diff", "--name-status", "-M", PI, "HEAD")
changes = [l.split("\t") for l in ns.splitlines() if l.strip()]
touches = {f for c in changes for f in c[1:]}
_, lg = git("log", "--format=%x1e%H%x1f%B%x1f", "--name-only", "--no-renames", "%s..HEAD" % PI)
commits = []                               # (hash, message, fichiers)
for bloc in lg.split("\x1e")[1:]:
    h, msg, fich = (bloc.split("\x1f") + ["", ""])[:3]
    commits.append((h, msg, [x for x in fich.split("\n") if x.strip()]))
reecrit = CAND in motifs("REECRITURES")
# 1. entrée de CHANGELOG due quand un chemin livré est retiré ou renommé (échec) ; 2. entrées déjà étiquetées intouchées
vus_journal = False
for liv in motifs("LIVRABLES"):
    pref, journal = (liv.split(":") + ["", ""])[:2]
    if not CAND.startswith(pref) or not journal:
        continue
    vus_journal = True
    base = os.path.dirname(journal)
    eh, ep = entrees(show("HEAD", journal), pref), entrees(show(PI, journal), pref)
    entree = eh.get(CAND[len(pref):])
    # titre d'une entrée neuve (16/11/2026) : « ## <étiquette> (AAAA-MM-JJ) », forme de changie (règle 7 des dépôts,
    # document-versionne § 2, 10/12/2026) ; l'ancienne « ## <étiquette> — <texte> » (une date le plus souvent) refusée
    # (31/12/2026, fin de la transition), « ! » et « toléré » au journal sous FORME_STRICTE=0 ; les entrées déjà étiquetées restent lues.
    # Journal : la ligne « obs » est écrite telle quelle, sans obs(), qui préfixerait l'étiquette : rendre() la passe à
    # observer() avec la raison « toléré » seule, comme tolere() du shell et la convention des Items (compte : $6=="toléré")
    if entree is not None:
        t = entree.splitlines()[0].rstrip()
        m = re.fullmatch(r"## %s \((\d{4}-\d{2}-\d{2})\)" % re.escape(CAND), t, re.ASCII)
        try:
            datee = bool(m) and bool(datetime.date.fromisoformat(m.group(1)))
        except ValueError:
            datee = False
        forme = "« ## %s (AAAA-MM-JJ) » (règle 7 des dépôts, document-versionne § 2)" % CAND
        if datee:
            pass
        elif re.match(r"## %s — \S" % re.escape(CAND), t) and E("FS") == "0":
            dire("signal", "%s : entrée %s écrite « %s », forme ancienne : une entrée neuve s'écrit %s — toléré (FORME_STRICTE=0 dans passation.conf)" % (journal, CAND, t[:40], forme))
            print("obs\tchangelog forme ancienne\t1\ttoléré")
        else:
            dire("ko", "%s : entrée %s écrite « %s » : une entrée neuve s'écrit %s" % (journal, CAND, t[:40], forme))
    hors = ["dev/", "_to_delete/", "Claude outputs/"] + motifs("CHANGELOG_HORS")
    bouges = [(c[0][0], c[1]) for c in changes if c[0][:1] in ("D", "R") and (not base or c[1].startswith(base + "/"))
              and not any(c[1].startswith(h) for h in hors) and not c[1].endswith(".gitkeep")]
    if entree is None:
        dire("note", "%s : entrée %s absente ou illisible (forme « ## %sX.Y.Z (AAAA-MM-JJ) » attendue ; « ## %sX.Y — <texte> » et « - **%sX.Y », formes anciennes, restent lues) : chemins retirés ou renommés non contrôlés, ce n'est pas un succès" % (journal, CAND, pref, pref, pref))
    else:
        sans = [f for _, f in bouges if not (f in entree or os.path.basename(f) in entree
                or (len(os.path.splitext(os.path.basename(f))[0]) >= 4 and os.path.splitext(os.path.basename(f))[0] in entree))]
        if sans:
            dire("ko", "%s : chemin(s) livré(s) retiré(s) ou renommé(s) depuis %s, absent(s) de l'entrée %s : %s (le CHANGELOG dit ce qui est retiré ; hors du livré : CHANGELOG_HORS de passation.conf)" % (journal, PI, CAND, ", ".join(sans[:8])))
        else:
            dire("ok", "%s : %s" % (journal, "chaque chemin retiré ou renommé depuis %s est nommé dans l'entrée %s" % (PI, CAND) if bouges else "aucun chemin livré retiré ou renommé depuis %s" % PI))
    if not ep:
        dire("note", "%s : aucune entrée par version lisible à %s : entrées déjà étiquetées non contrôlées, ce n'est pas un succès" % (journal, PI))
    else:
        touchees = [k for k, v in ep.items() if eh.get(k) != v]
        obs("changelog entrées étiquetées", "exception" if touchees and reecrit else (1 if touchees else 0),
            "%s : %s" % (journal, ", ".join(pref + k for k in touchees[:6])) if touchees else journal)
if not vus_journal:
    dire("note", "%s : aucun CHANGELOG de LIVRABLES pour cette étiquette : chemins retirés ou renommés et entrées étiquetées non contrôlés, ce n'est pas un succès" % CAND)
for f in motifs("AJOUT_SEUL"):
    a, b = show(PI, f), show("HEAD", f)
    if a is None:
        continue
    reste = list((b or "").splitlines())
    perdues = 0
    for l in a.splitlines():
        if l in reste:
            reste.remove(l)
        else:
            perdues += 1
    obs("ajout seul " + f, "exception" if perdues and reecrit else (1 if perdues else 0), "%d ligne(s) retirée(s)" % perdues if perdues else "")
# 3. textes de règles (constats) : règle d'entretien, diff des fichiers de règles, citations retirées
regles = ["CLAUDE.md", ".claude/CLAUDE.md", ".claude/rules/"] + motifs("REGLES_FICHIERS")
if motifs("ENTRETIEN"):
    _, nu = git("log", "--numstat", "--format=%x1e%H", "%s..HEAD" % PI)
    sans = []
    for bloc in nu.split("\x1e")[1:]:
        lignes = bloc.strip().split("\n"); h = lignes[0]
        ajoute = any(int(x.split("\t")[0]) > 0 for x in lignes[1:] if x.count("\t") >= 2 and x.split("\t")[0].isdigit()
                     and couvre(x.split("\t")[2], motifs("ENTRETIEN")))
        msg = next((m for hh, m, _ in commits if hh == h), "")
        if ajoute and not any(l.startswith("Entretien") for l in msg.splitlines()):
            sans.append(h[:7])
    if sans:
        dire("signal", "règle d'entretien (constat) : commit(s) qui ajoutent des lignes à %s sans ligne « Entretien … » dans leur message : %s (dire ce que la règle neuve retire ou fusionne, ou « rien » avec la raison)" % (" ".join(motifs("ENTRETIEN")), " ".join(sans[:8])))
    else:
        dire("ok", "règle d'entretien : chaque commit qui ajoute des lignes à %s porte sa ligne « Entretien »" % " ".join(motifs("ENTRETIEN")))
mod = sorted(f for f in touches if couvre(f, regles))
if mod:
    dire("signal", "fichiers de règles modifiés depuis %s (constat, à relire, avec les mémoires que liste le tamis) : %s (git diff %s -- <fichier>)" % (PI, ", ".join(mod[:10]) + (" (+%d)" % (len(mod) - 10) if len(mod) > 10 else ""), PI))
    _, d = git("-c", "core.quotePath=false", "diff", "-U0", PI, "HEAD", "--", *mod)
    retirees = {c for l in d.splitlines() if l.startswith("-") and not l.startswith("---") for c in re.findall(r"«\s*([^»]{12,}?)\s*»", l)}
    _, trouve = git("grep", "-h", "-F", *[x for c in retirees for x in ("-e", c)], "HEAD") if retirees else (0, "")
    perdues = [c for c in retirees if c not in trouve]   # lignes entières : un seul appel à git, une citation contenue dans une autre comprise
    if perdues:
        dire("signal", "citation(s) retirée(s) d'un fichier de règles et absente(s) du dépôt (constat : une règle déplacée garde les mots %s) : %s" % (DE_PROP, " ; ".join("« %s »" % c[:60] for c in perdues[:5])))
    elif retirees:
        dire("ok", "%d citation(s) retirée(s) des fichiers de règles, chacune présente ailleurs dans le dépôt" % len(retirees))
# 4. registre et porteurs (constats)
def tables(texte):
    out, ent = [], None
    for l in (texte or "").splitlines():
        if not l.startswith("|"):
            ent = None; continue
        c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip().strip("|"))]
        if ent is None:
            ent = [x.lower() for x in c]; out.append((ent, [])); continue
        if not re.fullmatch(r"[-: |]+", l.strip()):
            out[-1][1].append((c, l))
    return out
def lignes(texte):
    d = {}
    for ent, rows in tables(texte):
        if ent and ent[0] in ("id", "identifiant"):
            ip = next((k for k, x in enumerate(ent) if x in ("p", "prio", "priorité")), None)
            il = next((k for k, x in enumerate(ent) if x == "lot"), None)
            ist = next((k for k, x in enumerate(ent) if x.startswith("statut")), len(ent) - 1)
            for c, brut in rows:
                if c and re.fullmatch(r"[A-Z][A-Z0-9]{1,5}-[A-Z0-9]*\d[A-Z0-9]*(?:-[A-Z0-9]+)*", c[0]):
                    g = lambda i: c[i] if i is not None and i < len(c) else ""
                    d[c[0]] = {"p": g(ip), "lot": g(il), "statut": g(ist), "brut": brut, "lu_lot": il is not None}
    return d
if E("AV"):
    avant = lignes((show(PI, E("AV")) or "") + "\n" + (show(PI, E("AR")) or "" if E("AR") else ""))
    maint = lignes(show("HEAD", E("AV")))
    neuves = [i for i in maint if i not in avant]
    vneuves = [i for i, d in maint.items() if d["p"] == "V" and (i not in avant or avant[i]["brut"] != d["brut"])]
    champs = (("qui", r"\b(Claude|oui de|décid|décision|accord d|accepté par|mainteneur|propriétaire" + ("|" + re.escape(PROP) if PROP else "") + ")"), ("pourquoi", r"\bRaison\b|\bpourquoi\b"), ("effet", r"Effet négatif"),
              ("signal", r"Signal"), ("porteurs", r"Porteurs?\b"), ("retour", r"(?<!de )\b(revenir|retour)\s*:|retour arrière"))
    manque = []
    for i in vneuves:
        if "geste à risque" in maint[i]["brut"].lower():
            m = [n for n, rx in champs if not re.search(rx, maint[i]["brut"], re.I)]
            if m:
                manque.append("%s (%s)" % (i, ", ".join(m)))
    if manque:
        dire("signal", "ligne(s) V de geste à risque sans tous leurs champs (constat : qui, pourquoi, effet négatif, signal, porteurs, retour) : %s" % " ; ".join(manque[:6]))
    sanslot = [i for i in neuves if maint[i]["lu_lot"] and maint[i]["lot"] in ("", "—", "-") and "sans lot" not in maint[i]["statut"]
               and not re.match(r"(fait|abandonné|fusionné)\b", maint[i]["statut"]) and "échéance" not in maint[i]["statut"]]
    if sanslot:
        dire("signal", "ligne(s) neuve(s) depuis %s sans lot ni échéance ni « sans lot » dans leur statut (constat) : %s" % (PI, ", ".join(sanslot[:10])))
    porteurs = sorted(f for f in touches if couvre(f, motifs("PORTEURS")))
    if porteurs and not vneuves:
        dire("signal", "porteur(s) d'un geste à risque touché(s) depuis %s sans ligne V neuve ou modifiée au registre (constat) : %s" % (PI, ", ".join(porteurs[:6])))
    L = {}
    for ent, rows in tables(show("HEAD", E("AV"))):
        if ent and ent[0] == "lot":
            ist = next((k for k, x in enumerate(ent) if x.startswith("statut")), len(ent) - 1)
            L.update({c[0]: (c[ist] if ist < len(c) else "") for c, _ in rows if c})
        if L:
            break
    now = datetime.datetime.now()
    vieux = []
    for n, st in L.items():
        m = re.match(r"en cours \((\d{2})/(\d{2}) (\d{2}):(\d{2})\)", st)
        if m:
            try:
                t = datetime.datetime(now.year, int(m[2]), int(m[1]), int(m[3]), int(m[4]))
            except ValueError:
                vieux.append("%s (date illisible : %s/%s %s:%s)" % (n, m[1], m[2], m[3], m[4])); continue
            if t > now + datetime.timedelta(days=1):
                t = t.replace(year=now.year - 1)
            if now - t > datetime.timedelta(hours=12):
                vieux.append("%s (depuis le %s/%s %s:%s)" % (n, m[1], m[2], m[3], m[4]))
    if vieux:
        dire("signal", "lot(s) en cours depuis plus de 12 h (constat : à vérifier avec %s) : %s" % (AVEC_PROP, ", ".join(vieux)))
    lots = E("LOTS_DIR")
    pieces = sorted(f for f in touches if (lots and f.startswith(lots + "/") and f.endswith(".md")) or os.path.basename(f).startswith("page-de-decision"))
    nonrelues = [f for f in pieces if not any(f in fs and re.search(r"\b(relu|relue|relecture|contre-vérif)", m, re.I) for _, m, fs in commits)]
    if nonrelues:
        dire("signal", "cahier(s) ou page(s) de décision modifié(s) depuis %s sans commit qui dise une relecture (constat) : %s" % (PI, ", ".join(nonrelues[:6])))
if E("ARCHITECTURE"):
    comp = sorted({m for m in motifs("COMPOSANTS") for f in touches if f.startswith(m)})
    if comp and E("ARCHITECTURE") not in touches:
        dire("signal", "composant(s) touché(s) depuis %s sans %s (constat : architecture à revoir) : %s" % (PI, E("ARCHITECTURE"), ", ".join(comp)))
PY
}
# contrôle en observation (16/11/2026) : son verdict va au journal des contrôles, rien dans la sortie ni dans le code ;
# mode « observation », verdict 0 (tenu), 1 (déclenché) ou « exception » (nommée dans passation.conf)
observer(){
  local d="${XDG_STATE_HOME:-$HOME/.local/state}/gardes"
  { mkdir -p "$d" && printf '%s\tobservation\t%s\t%s\t\t%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1" "$2" "$3" \
      "$(git rev-parse --show-toplevel 2>/dev/null || pwd -P)" >> "$d/gardes.tsv"; } 2>/dev/null || true
}
# contrôle de forme : refusé (défaut depuis le 31/12/2026, les dépôts suivis étant en forme) ; FORME_STRICTE=0 dans passation.conf,
# le temps qu'un dépôt se mette en forme : « ! » sans échec, déclenchement écrit au journal (mode observation, verdict 1, raison
# « toléré » ; les compter : awk -F'\t' '$2=="observation" && $6=="toléré"' sur le journal)
TOL_TXT=" — toléré (FORME_STRICTE=0 dans passation.conf)"
tolere(){                       # $1 nom du contrôle au journal, $2 message, $3 raison propre : toléré quel que soit FORME_STRICTE
                                #   (une étiquette déjà posée ne se reprend pas : la refuser serait un rouge sans remède)
  if [ "${FORME_STRICTE:-}" = 0 ] || [ -n "${3:-}" ]; then echo "! $2${3:-$TOL_TXT}"; observer "$1" 1 "toléré"; else echec "$2"; fi
}
derniere(){ $GIT tag -l "$1*" --sort=-v:refname 2>/dev/null | head -1; }
# --etiquette : l'étiquette à poser tient lieu de dernière étiquette de son livrable, et se lit sur le commit courant
derniere_liv(){ if [ -n "$CANDIDAT" ] && [ "${CANDIDAT#"$1"}" != "$CANDIDAT" ]; then echo "$CANDIDAT"; else derniere "$1"; fi; }
rev(){ if [ -n "$CANDIDAT" ] && [ "$1" = "$CANDIDAT" ]; then echo HEAD; else echo "$1"; fi; }
precedente(){                   # $1 préfixe : la dernière étiquette réelle vX.Y du livrable (sans l'étiquette à poser)
  $GIT tag -l "$1*" --sort=-v:refname 2>/dev/null | grep -E "^$(printf '%s' "$1" | sed 's/[.[\*^$]/\\&/g')[0-9]+\.[0-9]+(\.[0-9]+)?$" | grep -vxF -- "${CANDIDAT:-@@}" | head -1; }
# dossier d'outils : celui de ce script quand il vit dans le dépôt, sinon dev/outils/ ou outils/ (forme des skills,
# contrôlée plus bas, 16/11/2026). À la mise à jour seulement, la clé OUTILS (retirée) et le dossier de l'enveloppe GIT
# se lisent encore : un dépôt pas encore en conformité reçoit ainsi le script qui la lui demande
OUTILS="${OUTILS:-}"; OUTILS_CLE="${OUTILS%/}"; OUTILS=""
case "$ICI/" in "$RACINE"/*) [ "$ICI" != "$RACINE" ] && OUTILS="${ICI#"$RACINE"/}";; esac   # ce script vit dans le dépôt
[ "$ICI" = "$RACINE" ] && OUTILS="."
if [ -n "$MAJ" ] && [ -z "$OUTILS" ]; then
  [ -n "$OUTILS_CLE" ] && [ -d "$OUTILS_CLE" ] && OUTILS="$OUTILS_CLE"
  G="${GIT##* }"                                # enveloppe git du dépôt : le dossier d'outils est le sien
  [ -z "$OUTILS" ] && [ "$G" != "${G%/*}" ] && [ -f "$G" ] && OUTILS="${G%/*}"
fi
[ -n "$OUTILS" ] || for c in dev/outils outils; do [ -d "$c" ] && { OUTILS="$c"; break; }; done

# ---------- mise à jour des outils à la reprise ----------
# lancé depuis la copie de référence (--references, extraite hors du dépôt), avec --depot : un script ancien ne connaît
# pas cette option. Un fichier du dépôt modifié depuis le dernier commit n'est jamais écrasé (amélioration à reporter
# d'abord dans la skill).
if [ -n "$MAJ" ]; then
  [ -n "$OUTILS" ] || note "aucun dossier d'outils (OUTILS de passation.conf, dev/outils/ ou outils/) dans $RACINE : scripts non comparés"
  MAJ="$MAJ" ATTENDU="$ATTENDU" OUTILS="$OUTILS" DOCS="$DOCS" BLOCS="$BLOCS" GITCMD="$GIT" SANS_CONF="$SANS_CONF" deploiement maj
  exit $?
fi

# ---------- annexes : skills et recopie du contexte (sans git) ----------
# borne SECONDES COMMANDE… : la commande, interrompue au bout du délai (code 124) ; sans la commande timeout (macOS sans coreutils), python3 la tient
borne(){ local s=$1; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$s" "$@"
  else python3 -I -c 'import subprocess, sys
try:
    sys.exit(subprocess.run(sys.argv[2:], timeout=int(sys.argv[1])).returncode)
except subprocess.TimeoutExpired:
    sys.exit(124)
except OSError:
    sys.exit(127)' "$s" "$@"; fi; }
annexes(){
  if [ -n "$SKDIR" ] && [ -d "$SKDIR" ]; then
    SKDIR="$SKDIR" SKILLS="$SKILLS" CITES="$CITES" OUTILS="$OUTILS" DOCS="$DOCS" BLOCS="$BLOCS" GITCMD="$GIT" SANS_CONF="$SANS_CONF" deploiement annexes || ko=1
  elif [ -n "$SKDIR" ]; then echec "--skills : dossier introuvable ($SKDIR)"
  else note "skills non contrôlées ici (--skills DIR ; ni ~/.claude/skills ni plugin installé) : lancer --annexes côté Claude"; fi
  if [ -n "$PROJ" ]; then
    if python3 -c 'import sys;a,b=(open(f,encoding="utf-8").read().rstrip("\n") for f in sys.argv[1:]);sys.exit(a!=b)' "$CONTEXTE" "$PROJ" 2>/dev/null; then
      ok "$CONTEXTE identique à sa recopie ($PROJ)"
    else echec "$CONTEXTE diffère de sa recopie ($PROJ), ou l'un des deux est illisible : la refaire (project_write)"; fi
  fi
  # 06/10/2026 : la recopie s'écrit par project_write local_path (octets du fichier, jamais lus dans la conversation) ;
  # project_search en rend le premier morceau : sa ligne d'en-tête (celle qui porte CONTEXTE_MOTIF) doit être
  # celle du contexte. created_at de project_info n'est pas rafraîchi quand un doc est remplacé (06/10/2026).
  if [ -n "$PROJT" ]; then
    R=$(CONTEXTE_MOTIF="$CONTEXTE_MOTIF" python3 - "$CONTEXTE" "$PROJT" <<'PY'
import os, re, sys
try:
    lignes = [l.strip() for l in open(sys.argv[1], encoding="utf-8").read().splitlines()]
except (OSError, UnicodeDecodeError) as e:
    print("illisible\t%s" % e); sys.exit()
m = os.environ.get("CONTEXTE_MOTIF", "")
n = lambda x: " ".join(x.split())
if m:                                   # motif de la version, chaque %s pris en entier (sans espace)
    rx = re.compile(r"\S+".join(re.escape(x) for x in m.split("%s")))
    def coupe(l):                       # ligne coupée après la dernière occurrence du motif, None sans motif
        f = [x.end() for x in rx.finditer(l)]
        return n(l[:f[-1]]) if f else None
    tete = next((coupe(l) for l in lignes if coupe(l)), None)
    autre = coupe(sys.argv[2])
else:                                   # sans motif : première ligne non vide après le titre, entière
    tete = next((n(l) for l in lignes if l and not l.startswith("#")), None)
    autre = n(sys.argv[2])
if tete is None: print("illisible\taucune ligne portant le motif dans le contexte"); sys.exit()
print("%s\t%s" % ("ok" if autre == tete else "autre", tete))
PY
)
    IFS=$'\t' read -r E T <<< "$R"
    case "$E" in
      ok) ok "recopie de $CONTEXTE à jour (en-tête : « $T »)";;
      autre) echec "recopie de $CONTEXTE : son en-tête ne commence pas par « $T » : la refaire (project_write local_path)";;
      *) echec "--projet-tete : $CONTEXTE illisible ou sans en-tête ($T)";;
    esac
  fi
  if [ -z "$PROJ$PROJT" ] && [ -f "$CONTEXTE" ]; then note "empreinte de $CONTEXTE : $(shasum -a 256 "$CONTEXTE" | cut -c1-16) (recopie du projet Claude : --projet-tete, ou --projet)"; fi
}
# ---------- étiquette à poser et suite de tests (15/11/2026) ----------
# la suite (TESTS) ne se joue jamais à un --strict ordinaire, que lancent la reprise et les sous-agents : seulement avant
# d'étiqueter (--etiquette) ou à la demande (--suite) ; son verdict se garde par arbre du commit dans .git/passation/
suite_fichier(){ local k; k=$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null) || return 1; printf '%s/passation/suite-%s' "$($GIT rev-parse --git-dir)" "$k"; }
suite(){                        # $1 : « force » pour relancer ; rend le code de la suite (0, 1, 2…) sur la sortie
  local f c=1 k0; f=$(suite_fichier) || { echo 1; return; }; k0=$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null)
  if [ "${1:-}" != force ] && [ -f "$f" ]; then head -1 "$f"; return; fi
  mkdir -p "$(dirname "$f")" 2>/dev/null; rm -f "$f"   # une passe forcée efface le verdict d'avant de cet arbre
  env -u PASSATION_CIBLE -u PASSATION_ETIQUETTE bash -c "$TESTS" > "$f.log" 2>&1; c=$?   # la suite ne juge pas l'étiquette demandée
  # verdict gardé pour un arbre propre, et resté celui du début : une passe pendant laquelle l'arbre change (un commit, par
  # exemple) n'a pas joué l'arbre de la fin en entier (17/11/2026 : un vert gardé pour un arbre rouge)
  if [ -z "$($GIT status --porcelain 2>/dev/null)" ] && [ "$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null)" = "$k0" ]; then echo "$c" > "$f"; fi
  echo "$c"
}
if [ $SUITE -eq 1 ]; then
  [ -n "$TESTS" ] || { echo "! TESTS vide dans passation.conf : aucune suite à lancer"; ko=1; occasion "passation.sh --suite" "TESTS vide"; exit 2; }
  f=$(suite_fichier); k0=$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null); c=$(suite force)
  tail -3 "$f.log" 2>/dev/null
  if [ -f "$f" ]; then echo "· verdict gardé pour l'arbre du commit courant : $f"
  elif [ "$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null)" != "$k0" ]; then
    echo "! arbre changé pendant la passe : verdict non gardé, et rattaché à aucun arbre ($f.log) : ce n'est pas un succès"; c=2
  else echo "· dépôt non propre : verdict non gardé ($f.log)"; fi
  ko=0; [ "$c" -eq 0 ] || ko=1; occasion "passation.sh --suite" "code $c"; exit "$c"
fi
# --etiquette sur une étiquette qui n'est celle d'aucun livrable (revue des motifs, étude, pièce) : rien à contrôler
if [ -n "$CANDIDAT" ]; then
  liv=0
  for L in $LIVRABLES; do p="${L%%:*}"; r="${CANDIDAT#"$p"}"; [ "$r" != "$CANDIDAT" ] && [[ "$r" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && liv=1; done
  [ -n "$DOCS" ] && [[ "$CANDIDAT" =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && liv=1
  [ $liv -eq 1 ] || { echo "· $CANDIDAT n'est l'étiquette d'aucun livrable (LIVRABLES, DOCS) : non contrôlée"; exit 0; }
  if [ -n "${PASSATION_CIBLE:-}" ] && [ "$($GIT rev-parse -q --verify "${PASSATION_CIBLE}^{commit}" 2>/dev/null)" != "$($GIT rev-parse HEAD 2>/dev/null)" ]; then
    echo "✗ étiquette $CANDIDAT demandée sur $PASSATION_CIBLE, autre que le commit courant : les contrôles ne jugent que le commit courant ; s'y placer d'abord"
    ko=1; occasion "passation.sh --etiquette" "commit cible autre que le courant"; exit 1
  fi
  $GIT rev-parse -q --verify "refs/tags/$CANDIDAT" >/dev/null 2>&1 && { echo "✗ l'étiquette $CANDIDAT existe déjà : le refus de git attribue le numéro suivant"; ko=1; occasion "passation.sh --etiquette" "étiquette existante"; exit 1; }
fi
if [ $ANNEXES -eq 1 ]; then [ -n "$SUIVANT" ] && note "--suivant ignoré avec --annexes (le lot suivant se contrôle sur le dépôt)"; annexes; occasion "passation.sh --annexes"; [ $ko -eq 0 ] && echo "Annexes à jour." || echo "Annexes à reprendre."; exit $ko; fi

# ---------- registre : passe ligne à ligne, « fait » des lots d'étude, voisines (04/11/2026) ----------
# colonnes lues par le nom de leur en-tête, jamais par leur position : l'archive d'un dépôt peut ranger ses colonnes
# autrement que son registre. Sortie : une ligne « ok|ko|note|signal<TAB>texte » par constat
REGISTRE_DEPUIS=1793746800      # 04/11/2026 00:00 heure de Paris : bloc « Registre: » exigé à partir de là (étiquette, ou
                                #   commit qui écrit « fait JJ/MM » d'un lot d'étude)
FAIT_DEPUIS=1793574000          # 02/11/2026 00:00 heure de Paris : « fait JJ/MM » d'un lot d'étude porte « ; arrivé : <lieu> »
PREUVE_DEPUIS=${PREUVE_DEPUIS:-1797548400}   # 18/12/2026 00:00 heure de Paris (lot GR) : une ligne close après cette date cite sa preuve ; les
                                #   lignes déjà closes au dernier commit d avant restent exemptées (passation.conf peut la reculer)
SUITE_DEPUIS=1793977200         # 06/11/2026 16:00 heure de Paris, entrée de la règle : lignes « non joué : » des cahiers suivies
                                #   à partir de là (les plus anciennes sont l histoire des lots)
registre(){                     # $1 : etiquette <T> | etudes | voisines <lot> | longueurs | items | suite | savoir | preuves | masse <base> | genres | ligne <ID> | semblable <texte> | fermer lister|ecrire
  MODE="$1" CIBLE="${2:-}" CANDIDAT="$CANDIDAT" AV="$AVANCEMENT" AR="$ARCHIVE_AVANCEMENT" CTX="$CONTEXTE" LOTS_DIR="${LOTS%/}" GITCMD="$GIT" \
  PRODS="$PRODUITS" PNL="${PRODUITS_NON_LUS:-}" PGIT="${PRODUITS_GIT:-}" CGIT="${COMPAGNON_GIT:-}" FDEP="${FERMER_DEPUIS:-$PREUVE_DEPUIS}" STRICT="$STRICT" RD="$REGISTRE_DEPUIS" FD="$FAIT_DEPUIS" PD="$PREUVE_DEPUIS" VO="$VOISINES_OCTETS" LM="$LIGNE_MAX" SS="$STATUT_SIGNAL" SM="$STATUT_MAX" SR="${STATUT_REFUS:-}" \
  FS="${FORME_STRICTE:-}" TOLTXT="$TOL_TXT" CD="${CONSTATS_DEPUIS:-0}" SD="$SUITE_DEPUIS" RELD="${ETIQUETTE_REL_DEPUIS:-0}" PREFS="${SUITE_PREFS:-}" SL="$SAVOIR_LIGNES" SC="$SAVOIR_CAR" AC0="${AC0:-}" python3 - <<'PY'
import datetime, os, re, subprocess, sys
E = lambda k: os.environ.get(k, "")
AV, AR, CTX, LOTS = E("AV"), E("AR"), E("CTX"), E("LOTS_DIR")
ID = r"[A-Z][A-Z0-9]{1,5}-[A-Z0-9]*\d[A-Z0-9]*"        # préfixe de capitales, tiret, numéro (lettres admises après le tiret)
ID_L = ID + r"(?:-[A-Z0-9]+)*"            # identifiant d'une ligne de table : parties suivantes admises, 16/11/2026
CLOS = re.compile(r"(fait|abandonné|fusionné)\b")       # les trois statuts clos de passation
REPARER = "à corriger avant d'étiqueter ; une étiquette posée ne se reprend pas : la suivante porte le bloc"
def dire(etat, texte):
    print(etat + "\t" + " ".join(str(texte).split()))
def git(*a, entree=None):
    r = subprocess.run(["bash", "-c", E("GITCMD") + ' "$@"', "_", *a], capture_output=True, input=entree)
    return r.returncode, r.stdout.decode("utf-8", "replace")
def non_juge_si_tronque(quoi):             # clone superficiel : le premier commit y est une frontière sans parent, et tout y paraît « fait par » lui
    c, t = git("rev-parse", "--is-shallow-repository")
    if c == 0 and t.strip() == "true":
        dire("signal", "historique git tronqué (clone superficiel) : %s non jugé ; git fetch --unshallow le juge" % quoi); sys.exit(0)
def lire(chemin, rev=None):
    if not chemin:
        return ""
    if rev is None:
        try:
            return open(chemin, encoding="utf-8").read()
        except OSError:
            return ""
    c, t = git("show", "%s:%s" % (rev, chemin))
    return t if c == 0 else ""
def lire_lot(revs, chemin):                # plusieurs révisions d un fichier en un seul appel à git (cat-file --batch)
    if not revs:
        return {}
    r = subprocess.run(["bash", "-c", E("GITCMD") + ' "$@"', "_", "cat-file", "--batch"], capture_output=True,
                       input="".join("%s:%s\n" % (x, chemin) for x in revs).encode("utf-8"))
    out, b, i = {}, r.stdout, 0
    for x in revs:
        j = b.index(b"\n", i); tete = b[i:j].split(); i = j + 1
        if len(tete) == 3:
            n = int(tete[2]); out[x] = b[i:i + n].decode("utf-8", "replace"); i += n + 1
        else:
            out[x] = ""                        # « missing » : fichier absent à cette révision
    return out
def cellules(l):
    return [x.strip() for x in re.split(r"(?<!\\)\|", l.strip().strip("|"))]
def tables(texte):                         # [(en-tête en minuscules, lignes en cellules, lignes brutes)]
    out, ent = [], None
    for l in texte.splitlines():
        if not l.startswith("|"):
            ent = None; continue
        if ent is None:
            ent = [x.lower() for x in cellules(l)]; out.append((ent, [], [])); continue
        if re.fullmatch(r"[-: |]+", l.strip()):
            continue
        out[-1][1].append(cellules(l)); out[-1][2].append(l)
    return out
def col(ent, *noms):                       # première colonne dont l en-tête commence par un des noms
    return next((k for k, x in enumerate(ent) if any(x.startswith(n) for n in noms)), None)
val = lambda c, i: c[i] if i is not None and i < len(c) else ""
def lots_de(texte):                        # table des lots : nom -> cellules utiles ; None sans table (lecture arrêtée après elle)
    ent, rows = None, []
    for l in texte.splitlines():
        if ent is None:
            if l.startswith("|") and cellules(l)[0].lower() == "lot":
                ent = [x.lower() for x in cellules(l)]
            continue
        if not l.startswith("|"):
            break
        if not re.fullmatch(r"[-: |]+", l.strip()):
            rows.append(cellules(l))
    if ent is None:
        return None
    it, st, fi, pr = col(ent, "item"), col(ent, "statut"), col(ent, "fichier"), col(ent, "prér", "prer")
    st = len(ent) - 1 if st is None else st
    return {c[0]: {"items": val(c, it), "statut": val(c, st), "fichiers": val(c, fi), "prereq": val(c, pr)} for c in rows if c and c[0]}
def lignes_de(texte):                      # tables dont la première colonne est ID : ID -> ligne
    out = {}
    for ent, rows, bruts in tables(texte):
        if ent and ent[0] == "id":
            st, li, de = col(ent, "statut"), col(ent, "ligne"), col(ent, "dépend", "dép.", "dep")
            st = len(ent) - 1 if st is None else st
            for c, b in zip(rows, bruts):
                if c and re.fullmatch(ID_L, c[0]):
                    texte_l = val(c, li) if li is not None else max((x for k, x in enumerate(c) if k not in (0, st, de)), key=len, default="")
                    out.setdefault(c[0], {"statut": val(c, st), "ligne": texte_l, "dep": val(c, de), "brut": b})
    return out
def ids(texte):                            # identifiants cités ; une plage « X-3 à X-6 » ou « X-3 à 6 » est dépliée
    vus = []
    for m in re.finditer(r"\b(%s)\b(?:\s+à\s+(?:([A-Z][A-Z0-9]{1,5})-)?(\d+)\b(?!\s*%%|[.,]\d))?" % ID, texte):
        a = m.group(1); vus.append(a)
        pa, na = a.rsplit("-", 1)
        if m.group(3) and na.isdigit():
            pb, nb = m.group(2) or pa, int(m.group(3))
            if pb == pa and int(na) < nb <= int(na) + 200:
                vus += ["%s-%d" % (pa, n) for n in range(int(na) + 1, nb + 1)]
            elif m.group(2):
                vus.append("%s-%d" % (pb, nb))
    return list(dict.fromkeys(vus))
def cahiers(statut):                       # chemins de cahiers cités dans un statut
    return re.findall(r"(?:^|[\s`(])(" + re.escape(LOTS) + r"/[^`\s)]+\.md)", statut)
def premier_cahier(lot, statut):           # même règle que --suivant : le cahier au nom du lot, sinon le premier cité
    c = cahiers(statut)
    siens = [x for x in c if os.path.basename(x).startswith(lot + "-") or os.path.basename(x) == lot + ".md"]
    return (siens or c or [None])[0]
def bloc(msg):                             # bloc « Registre: » d un message de commit : (verdicts, écarts) ; None absent
    VERDICTS = {"close": "close", "ouverte": "ouverte", "inchangée": "inchangée",   # forme de passation, et ses équivalents
                "closed": "close", "opened": "ouverte", "open": "ouverte",          #   anglais pour les corps de PR des
                "unchanged": "inchangée", "updated": "inchangée"}                   #   dépôts publics (18/12/2026) ; dans
    #   la fonction : un outil d un dépôt en extrait le seul texte de bloc() (de « def bloc(msg): » à « def passe(»)
    l = msg.splitlines()
    i = next((k for k, x in enumerate(l) if x.startswith("Registre:")), None)
    if i is None:
        return None, []
    v, mal = {}, []
    reste = l[i][len("Registre:"):].rstrip()
    if re.fullmatch(r" +(?:none|aucun|aucune|rien)\.?", reste):   # aucune ligne touchée (grammaire commune avec
        return v, mal                                             #   le contrôle de la demande du kit, 20/12/2026)
    if reste:
        mal.append("« Registre: » suivi de texte sur sa ligne (une ligne par identifiant en dessous, ou « Registre: aucun »)")
    for x in l[i + 1:]:
        if not x.startswith("- ") and x.rstrip() != "-":
            break
        m = re.fullmatch(r"- ([A-Za-z0-9][A-Za-z0-9._-]*) : (%s)(?:\s+\S.*)?" % "|".join(VERDICTS), x.rstrip())   # détail après une espace
        if not m:
            mal.append("ligne « %s » illisible (- <ID> : close | ouverte | inchangée[ — remesuré : …] ; en anglais : closed | opened | unchanged)" % x[:60])
        elif m.group(1) in v:
            mal.append("%s : deux verdicts" % m.group(1))
        else:
            v[m.group(1)] = VERDICTS[m.group(2)]
    if not v and not mal:
        mal.append("bloc « Registre: » vide")
    return v, mal
def passe(rev, avant, msg, fermes, quoi):  # (écarts, signaux) du bloc Registre: d un commit qui passe des lots à « fait »
    av = lire(AV, rev)
    L, lg, la = lots_de(av) or {}, lignes_de(av), lignes_de(lire(AR, rev))
    connus = set(L) | set(lg) | set(la)
    attendus = list(dict.fromkeys(x for n in fermes for x in [n] + ids(L.get(n, {}).get("items", ""))))
    signaux = ["%s : %s cité dans les items de %s, absent de la table des lots, du registre et de l'archive : sans verdict exigé"
               % (quoi, x, ", ".join(fermes)) for x in attendus if x not in connus]
    attendus = [x for x in attendus if x in connus]
    ecarts = []
    if AR:                                 # lignes descendues depuis la révision d avant : closes ; les plus anciennes, signalées
        anciennes = set(lignes_de(lire(AR, avant))) if avant else set()
        ouvertes = [x for x, d in la.items() if not CLOS.match(d["statut"])]
        neuves = [x for x in ouvertes if x not in anciennes]
        if neuves:
            ecarts.append("%s : %s reçoit des lignes au statut non clos (fait, abandonné, fusionné) : %s" % (quoi, AR, ", ".join(neuves[:8])))
        # les plus anciennes refusées aussi (16/11/2026) pour un commit né après l arrivée de la règle dans le projet (le
        # premier commit du script qui porte la marque ARCHIVE-CLOS-1 en est l ancêtre), ou pour l étiquette à poser ; un
        # commit plus ancien, figé, garde le signal
        c0 = E("AC0")
        recent = (rev == "HEAD" and bool(E("CANDIDAT"))) or (bool(c0) and git("merge-base", "--is-ancestor", c0, rev)[0] == 0)
        if len(ouvertes) > len(neuves) and recent:
            ecarts.append("%s : %s garde %d ligne(s) au statut non clos (fait, abandonné, fusionné en tête) : %s" % (quoi, AR,
                          len(ouvertes) - len(neuves), ", ".join(x for x in ouvertes if x in anciennes)[:200]))
        elif len(ouvertes) > len(neuves):
            signaux.append("%s : %s garde %d ligne(s) plus ancienne(s) au statut non clos : %s" % (quoi, AR, len(ouvertes) - len(neuves),
                           ", ".join(x for x in ouvertes if x in anciennes)[:200]))
    v, mal = bloc(msg)
    if v is None:
        ecarts.append("%s : bloc « Registre: » absent (une ligne par item de %s et par lot : « - <ID> : close | ouverte | inchangée »)"
                      % (quoi, ", ".join(fermes)))
        return ecarts, signaux
    ecarts += ["%s : %s" % (quoi, x) for x in mal]
    sans = [x for x in attendus if x not in v]
    if sans:
        ecarts.append("%s : sans verdict dans « Registre: » : %s%s" % (quoi, ", ".join(sans[:12]), " (+%d)" % (len(sans) - 12) if len(sans) > 12 else ""))
    for x, verdict in v.items():
        st = L[x]["statut"] if x in L else (lg.get(x) or la.get(x) or {}).get("statut")
        if st is None:
            ecarts.append("%s : %s absent de la table des lots, du registre et de l'archive" % (quoi, x)); continue
        if (verdict == "close") != bool(CLOS.match(st)):
            ecarts.append("%s : %s « %s » contre son statut « %s »" % (quoi, x, verdict, st[:40]))
    return ecarts, signaux
def rendre_passe(e, s, quoi_ok, conseil):
    for x in s:
        dire("signal", x)
    for x in e:
        dire("ko", "%s (passe ligne à ligne de passation ; %s)" % (x, conseil))
    if not e:
        dire("ok", quoi_ok)

MODE, CIBLE = E("MODE"), E("CIBLE")
# rangement « clos » d une ligne : celui de classe_statut de la vue d avancement (skill vue-avancement), recopié ici
# parce qu un projet sans la vue n a pas son script
CLASSE_CLOS = re.compile(r"(fait|livré|abandonné|fusionné|remplacé|décidé|clos)")
def close(st):
    s = st.lower().strip()
    return bool(CLASSE_CLOS.match(s)) or (s.startswith("tranché") and "en partie" not in s)
if MODE == "etiquette":                    # étiquette livrée : les lots passés à « fait <étiquette> »
    REV = "HEAD" if CIBLE == E("CANDIDAT") else CIBLE   # --etiquette : l étiquette à poser se lit sur le commit courant
    L = lots_de(lire(AV, REV)) or {}
    fermes = [n for n, d in L.items() if re.match(r"fait %s(?![\w.])" % re.escape(CIBLE), d["statut"])]
    if not fermes:
        dire("note", "%s : aucun lot « fait %s » dans la table des lots : bloc Registre: non exigé" % (CIBLE, CIBLE))
    else:
        c, avant = git("describe", "--tags", "--abbrev=0", REV + "^")
        e, s = passe(REV, avant.strip() if c == 0 else None, git("log", "-1", "--format=%B", REV)[1], fermes, CIBLE)
        rendre_passe(e, s, "%s : bloc Registre conforme (%s)" % (CIBLE, ", ".join(fermes)), REPARER)
        # critère de correction écrit d'avance au cahier de chaque lot clos (16/11/2026, bloquant ; un lot sans cahier,
        # palier 0 ou 1, est noté comme exception)
        if int(git("log", "-1", "--format=%ct", REV)[1].strip() or 0) >= int(E("RELD") or 0):
            for n in fermes:
                c = premier_cahier(n, L[n]["statut"])
                if not c:
                    dire("note", "%s : lot %s sans cahier : critère de correction non exigé (exception : palier 0 ou 1)" % (CIBLE, n)); continue
                if re.search(r"(?mi)^#+ .*critère de correction|^Pour la (relecture|contre-vérification)", lire(c, REV)):
                    dire("ok", "%s : lot %s, critère de correction écrit au cahier (%s)" % (CIBLE, n, c))
                else:
                    dire("ko", "%s : lot %s : cahier %s sans critère de correction écrit d'avance (section « Critère de correction », ou paragraphe « Pour la relecture … ») ; %s" % (CIBLE, n, c, REPARER))
elif MODE == "etudes":                     # lots d étude : le commit qui écrit « fait JJ/MM »
    non_juge_si_tronque("lots d'étude")
    actuels = lots_de(lire(AV)) or {}
    # lot d étude : « fait JJ/MM » sans version ; un lot livré par PR (« fait JJ/MM : PR #N », modèle « C », ancienne forme « demande #N » des archives) n en est pas un (décision du 08/12/2026)
    etude = lambda st: re.match(r"fait \d{2}/\d{2}\b(?!\s*:\s*(?:PR|demande) #\d)", st or "")
    depuis = min(int(E("RD")), int(E("FD")))
    # seuls les commits qui ajoutent ou retirent une ligne portant « fait JJ/MM » (git log -G) : le coût ne suit pas
    # le nombre de commits du registre
    _, journal = git("log", "--reverse", "-G", "fait [0-9][0-9]/[0-9][0-9]", "--format=%H %ct", "--", AV)
    # dates filtrées ici, pas par --since, qui arrête le parcours au premier commit plus ancien (06/11/2026)
    commits = [c for c in (l.split() for l in journal.splitlines() if l.strip()) if int(c[1]) >= depuis]
    textes = lire_lot([h for h, _ in commits] + [h + "^" for h, _ in commits], AV)
    ecrit = {}
    for h, ct in commits:
        avant, apres = lots_de(textes[h + "^"]) or {}, lots_de(textes[h]) or {}
        for n, d in apres.items():
            if etude(d["statut"]) and not avant.get(n, {}).get("statut", "").startswith("fait"):
                ecrit[n] = (h, int(ct))
    vus = 0
    for n, (h, ct) in sorted(ecrit.items()):
        if n not in actuels or not etude(actuels[n]["statut"]):
            continue                           # rouvert depuis
        vus += 1; quoi = "lot d'étude %s (fait par %s)" % (n, h[:7])
        L = lots_de(textes[h]) or {}; st = L[n]["statut"]
        if ct >= int(E("FD")):
            m = re.search(r";\s*arrivé\s*:(.*)", st)
            if not m:
                dire("ko", "%s : « fait JJ/MM » sans « ; arrivé : <lieu> » (règle « fait » des lots d'étude, 02/11/2026 ; rouvrir le lot puis l'écrire « fait » dans un commit conforme)" % quoi)
            else:
                chemins = re.findall(r"`([^`\s]+)`", m.group(1))
                touches = git("-c", "core.quotePath=false", "diff-tree", "--no-commit-id", "--name-only", "-r", "--root", h)[1].split("\n")
                siens = set(cahiers(st[:m.start()])) | {x for x in chemins if x.startswith(LOTS + "/") and os.path.basename(x).startswith(n + "-")}
                autres = {premier_cahier(k, d["statut"]) for k, d in L.items() if k != n and not CLOS.match(d["statut"])}
                raisons, bon = [], None
                for p in chemins:
                    q = p.rstrip("/")
                    if q in (AV, AR):
                        raisons.append("%s : le registre ne compte pas" % p)
                    elif git("cat-file", "-e", "%s:%s" % (h, q))[0] != 0:
                        raisons.append("%s : absent au commit" % p)
                    elif not any(f == q or f.startswith(q + "/") for f in touches if f):
                        raisons.append("%s : non modifié par le commit" % p)
                    elif q in siens and q not in autres:
                        raisons.append("%s : cahier cité par le statut du lot, premier cahier d'aucun autre lot ouvert" % p)
                    else:
                        bon = p; break
                if bon:
                    dire("ok", "%s : arrivé à %s" % (quoi, bon))
                else:
                    dire("ko", "%s : aucun lieu d'arrivée valable (%s ; rouvrir le lot puis l'écrire « fait » dans un commit conforme)"
                         % (quoi, " ; ".join(raisons) or "aucun chemin entre accents graves après « arrivé : »"))
        if ct >= int(E("RD")):
            e, s = passe(h, h + "^", git("log", "-1", "--format=%B", h)[1], [n], quoi)
            rendre_passe(e, s, "%s : bloc Registre conforme" % quoi, "rouvrir le lot puis l'écrire « fait » dans un commit conforme")
    if not vus:
        dire("note", "aucun lot d'étude passé à « fait JJ/MM » depuis les dates de contrôle")
elif MODE == "longueurs":                  # geste 1 (lot GR, 17/12/2026) : le statut d une ligne ouverte dit l état présent et le geste suivant
    non_juge_si_tronque("longueur des statuts")
    try:
        sig, mx, depuis = int(E("SS") or 350), int(E("SM") or 600), int(E("PD") or 0)
        if min(sig, mx, depuis) < 0:
            raise ValueError
    except ValueError:
        dire("ko", "STATUT_SIGNAL, STATUT_MAX ou PREUVE_DEPUIS non numérique ou négatif : « %s », « %s », « %s »" % (E("SS"), E("SM"), E("PD"))); sys.exit(0)
    tous = E("SR") == "1"                  # STATUT_REFUS=1 : posé par la PR qui migre le registre ; les anciens statuts sont alors refusés aussi
    OUVERT_PAS = re.compile(r"(fait|livré|abandonné|fusionné|remplacé|décidé|clos|tranché)\b")
    c, r0 = git("rev-list", "-1", "--before=%d" % depuis, "HEAD") if depuis > 0 else (1, "")
    avant = {x: d["statut"] for x, d in lignes_de(lire(AV, r0.strip())).items()} if c == 0 and r0.strip() else {}
    longs, anciens, refus = [], [], []
    for x, d in lignes_de(lire(AV)).items():
        st = " ".join(d["statut"].split())
        if OUVERT_PAS.match(st) or len(st) <= sig:
            continue
        if len(st) <= mx:
            longs.append((len(st), x))
        elif not tous and x in avant:       # ligne déjà là à la date : signalée jusqu à la migration du dépôt (STATUT_REFUS)
            anciens.append((len(st), x))
        else:
            refus.append((len(st), x))
    liste = lambda v: ", ".join("%s (%d)" % (x, n) for n, x in sorted(v, reverse=True)[:8]) + (" (+%d)" % (len(v) - 8) if len(v) > 8 else "")
    if refus:
        dire("ko", "%s : %d statut(s)%s de plus de %d caractères : %s ; un statut dit l état présent et le geste suivant (qui le fait) ; verser d abord le récit dans le corps de la PR (ou le message du commit) et le savoir durable dans la section Savoir, puis raccourcir" % (AV, len(refus), "" if tous else " de lignes ouvertes après la date du contrôle,", mx, liste(refus)))
    if anciens:
        dire("signal", "%s : %d statut(s) de lignes antérieures à la date du contrôle, de plus de %d caractères, à raccourcir à la migration (récit versé d abord dans la PR ou le Savoir, puis STATUT_REFUS=1) : %s, toléré" % (AV, len(anciens), mx, liste(anciens)))
    if longs:
        dire("signal", "%s : %d statut(s) de %d à %d caractères, à raccourcir : %s, toléré" % (AV, len(longs), sig + 1, mx, liste(longs)))
    if not (refus or anciens or longs):
        dire("ok", "%s : statuts des lignes ouvertes de %d caractères au plus" % (AV, sig))
elif MODE == "items":                      # convention des Items (règle « Convention des Items » de passation, 16/11/2026)
    def ids_items(t):                      # identifiants cités, lus comme le Plan (préfixe de 2 à 4 lettres : « (X9-1) »,
        # renvoi à un point de veille, n en est pas un), ceux à plusieurs parties lus en entier (préfixe, numéro, numéro)
        multi = [m for m in re.findall(r"(?<![A-Za-z0-9-])(%s)(?![A-Za-z0-9-])" % ID_L, t) if m.count("-") > 1]
        un = [x for x in ids(t) if re.fullmatch(r"[A-Z]{2,4}-[A-Z0-9]+", x) and not any(y.startswith(x + "-") for y in multi)]
        return list(dict.fromkeys(un + [m for m in multi if re.match(r"[A-Z]{2,4}-", m)]))
    ENT_AR = ["id", "ligne", "p", "qui", "coût", "lot", "statut"]
    PRIO = re.compile(r"P[0-4]|V")
    texte = lire(AV)
    L = lots_de(texte) or {}
    ouvert = {n: not re.match(r"(fait|abandonné)", d["statut"].lower().strip()) for n, d in L.items()}
    items = {n: ids_items(d["items"]) for n, d in L.items()}
    lignes = {}
    def lire_lignes(t, archive):
        for ent, rows, bruts in tables(t):
            if not ent or ent[0] != "id":
                continue
            lo, st = col(ent, "lot"), col(ent, "statut")
            st = len(ent) - 1 if st is None else st
            for c in rows:
                if c and re.fullmatch(ID_L, c[0]):
                    lignes.setdefault(c[0], {"lot": val(c, lo), "sans_lot": lo is None, "clos": archive or close(val(c, st)), "archive": archive})
    lire_lignes(texte, False)
    ecarts = []
    if AR:
        ta = lire(AR)
        lire_lignes(ta, True)
        tabs = [(ent, rows) for ent, rows, _ in tables(ta) if ent and ent[0] == "id"]
        if not tabs:
            ecarts.append("%s : aucun tableau « | ID | Ligne | P | Qui | Coût | Lot | Statut | »" % AR)
        for ent, rows in tabs:
            if ent != ENT_AR:
                ecarts.append("%s : en-tête « %s », attendu « ID | Ligne | P | Qui | Coût | Lot | Statut »" % (AR, " | ".join(ent))); continue
            for c in rows:
                if c and re.fullmatch(ID_L, c[0]) and (len(c) != 7 or PRIO.fullmatch(c[1]) or not PRIO.fullmatch(c[2])):
                    ecarts.append("%s : %s, cellules hors de l ordre de l en-tête (Ligne puis P)" % (AR, c[0]))
    def lots_cites(cell):
        c = cell.strip()
        if c == "—":
            return [], []
        toks = [x.strip() for x in c.split(",")]
        return [x for x in toks if x in L], [x for x in toks if x not in L]
    for i, l in lignes.items():
        if l["archive"]:
            continue
        bons, mauvais = lots_cites(l["lot"])
        if l["sans_lot"]:
            ecarts.append("%s : table sans colonne Lot" % i)
        elif mauvais or (not bons and l["lot"].strip() != "—"):
            ecarts.append("%s : colonne Lot « %s » (attendu : lot(s) de la table, séparés par des virgules, ou « — »)" % (i, l["lot"][:40]))
        if l["clos"]:
            continue
        for x in bons:
            if not ouvert[x]:
                ecarts.append("%s : non close, sur le lot clos %s" % (i, x))
            elif i not in items[x]:
                ecarts.append("%s : colonne Lot %s, absente des Items de %s" % (i, x, x))
    for x in L:
        for i in items[x]:
            if i not in lignes:
                ecarts.append("%s : %s cité aux Items, absent du registre et de l archive" % (x, i)); continue
            if ouvert[x] and x not in lots_cites(lignes[i]["lot"])[0]:
                ecarts.append("%s : %s aux Items, ligne %s dont la colonne Lot dit « %s »" % (x, i, "close" if lignes[i]["clos"] else "non close", lignes[i]["lot"][:30]))
    if not L:                              # palier 2 sans lots : la convention est sans objet
        dire("note", "%s : aucune table des lots (première colonne « Lot ») : rien à croiser pour la convention des Items (palier 2)" % AV)
    elif ecarts:
        m = "convention des Items (passation, « Registre d avancement ») : %d écart(s) : %s" % (len(ecarts),
             " ; ".join(ecarts[:8]) + (" (+%d)" % (len(ecarts) - 8) if len(ecarts) > 8 else ""))
        if E("FS") != "0":                 # comme tolere() du shell : FORME_STRICTE=0 seul tolère
            dire("ko", m)
        else:
            dire("signal", m + E("TOLTXT"))
            print("obs\tconvention des Items\t1\ttoléré")
    else:
        dire("ok", "%s : convention des Items tenue (%d lots, %d lignes)%s" % (AV, len(L), len(lignes), ", archive en ordre" if AR else ""))
elif MODE == "suite":          # suite des constats (06/11/2026) : chaque constat suivi jusqu'à un changement de sa cible
    import statistics, time
    jour = time.strftime("%Y%m%d")
    SANS_LOT = {"", "—", "–", "-"}
    def regl(texte):                       # ID -> (statut, lot, priorité) des tables dont la première colonne est ID
        out = {}
        for ent, rows, bruts in tables(texte):
            if ent and ent[0] == "id":
                st, lo = col(ent, "statut"), col(ent, "lot")
                pr = next((k for k, x in enumerate(ent) if x == "p"), None)   # colonne « P », nom exact
                st = len(ent) - 1 if st is None else st
                for c in rows:
                    if c and re.fullmatch(ID_L, c[0]):
                        out.setdefault(c[0], (val(c, st), val(c, lo), val(c, pr)))
        return out
    HAUTES = {"P0", "P1", "P2"}            # décision du 06/11/2026 : seules ces cibles sont signalées
    basses = set()                         # lignes sans suite de priorité P3, P4 ou V : comptées, pas signalées
    memo = {None: (regl(lire(AV)), regl(lire(AR)))}
    def etat(x, rev=None):
        if rev not in memo:
            memo[rev] = (regl(lire(AV, rev)), regl(lire(AR, rev)))
        a, b = memo[rev]
        return a.get(x) or b.get(x)
    date = lambda t: time.strftime("%d/%m/%Y", time.localtime(t))
    def juge_id(x, rev, quand, profondeur=0):   # None : suivie ; sinon la raison du signal
        e = etat(x)
        if e is None:
            return "%s introuvable au registre et à l'archive" % x
        st, lot, prio = e
        def sans_suite(raison):            # une priorité basse est comptée, pas signalée ; priorité absente : signalée
            if prio and prio not in HAUTES and prio not in SANS_LOT:   # « — » vaut priorité absente (14/11)
                basses.add(x)
                return None
            return raison
        if st.startswith("fusionné"):          # une ligne fusionnée vaut ce que vaut la ligne qui la reçoit
            vers = [y for y in ids(st) if y != x]
            return juge_id(vers[0], rev, quand, profondeur + 1) if vers and profondeur < 3 else None
        if CLOS.match(st) or lot not in SANS_LOT:
            return None
        m = re.search(r"échéance (\d{2})/(\d{2})/(\d{4})", st)
        if m and m[3] + m[2] + m[1] >= jour:
            return None
        if m:
            return sans_suite("%s : échéance du %s/%s/%s passée, sans lot" % (x, m[1], m[2], m[3]))
        avant, depuis = etat(x, rev), quand
        if avant is None:                      # ligne née après le constat : jugée depuis sa naissance
            c, t = git("log", "--reverse", "--format=%H %ct", "-G", r"^[|] %s [|]" % x, "--", AV, *([AR] if AR else []))
            nee = next((y.split() for y in t.splitlines() if y.strip() and int(y.split()[1]) >= quand), None)
            if nee is None:
                return None
            avant, depuis = etat(x, nee[0]), int(nee[1])
        if avant is None or avant[:2] != e[:2]:
            return None                        # statut ou lot changés depuis le constat ; la priorité seule ne vaut pas suite (14/11)
        return sans_suite("%s : ni lot ni échéance, statut inchangé depuis le %s" % (x, date(depuis)))
    def juge_chemin(p, quand):
        p = p.strip("`").split(":")[0]
        if not os.path.exists(p):
            return "%s : chemin absent du dépôt" % p
        c, t = git("log", "--format=%ct", "--", p)   # dates filtrées ici : git ne lit pas « --since=@<horodatage> »
        if any(int(x) > quand for x in t.split()):
            return None
        return "%s : aucun commit depuis le %s" % (p, date(quand))
    CHEMIN = r"`[^`\s]+`"
    def juge(cible, rev, quand):           # raisons des signaux d une cible (liste vide : suivie, ou sans suite voulue)
        if re.match(r"\s*(corrigé|écarté\s*:)", cible):
            return []
        # chaque ligne citée est jugée seule ; les chemins sont suivis si l un d eux a reçu un commit depuis le constat,
        # ou si une ligne citée par la même cible est suivie (elle porte le changement)
        li = [juge_id(x, rev, quand) for x in ids(cible)]
        ch = [juge_chemin(p, quand) for p in re.findall(CHEMIN, cible)]
        r = li + (ch if ch and all(ch) and (not li or all(li)) else [])
        if not ids(cible) and not re.findall(CHEMIN, cible):
            nus = re.findall(r"(?<![\w/.~-])[\w.-]+(?:/[\w.-]+)+(?::\d+)?", cible)
            r = [juge_chemin(p, quand) for p in nus] or ["cible illisible « %s » (identifiant, `chemin`, corrigé, ou écarté : raison)"
                                                         % " ".join(cible.split())[:50]]
        return [x for x in r if x]
    # 1. blocs Constats: des étiquettes livrées depuis CONSTATS_DEPUIS
    p = [re.escape(x) for x in E("PREFS").split()]
    rx = re.compile("^(" + "|".join(p) + r")[0-9]+\.[0-9]+(\.[0-9]+)?$") if p else None
    c, t = git("for-each-ref", "--sort=creatordate", "--format=%(refname:short) %(committerdate:unix) %(*committerdate:unix)", "refs/tags")
    etiq = [(x[0], int(x[-1])) for x in (l.split() for l in t.splitlines()) if rx and len(x) >= 2 and rx.match(x[0]) and int(x[-1]) >= int(E("CD") or 0)]
    vus, compte, delais, signaux = set(), {"corrigé": 0, "renvoyé": 0, "fait": 0, "écarté": 0}, [], []
    for tag, quand in etiq:
        c, msg = git("log", "-1", "--format=%B", tag)
        l = msg.splitlines()
        i = next((k for k, x in enumerate(l) if x.startswith("Constats:")), None)
        if i is None:
            continue
        for x in l[i + 1:]:
            if not x.startswith("- "):
                break
            m = re.match(r"^(bloquant|à corriger|mineur) : (.+)$", x[2:].strip())
            parts = m[2].rsplit(" — ", 2) if m else []
            if len(parts) < 3:
                continue                       # forme contrôlée par la règle « Constats »
            cle = (m[1], " ".join(parts[0].split()), parts[2].strip())
            if cle in vus:
                continue                       # constat recopié d une étiquette à l autre
            vus.add(cle)
            devenir = parts[2].strip()
            if m[1] == "à corriger":
                if re.match(r"corrigé", devenir) and not ids(devenir): compte["corrigé"] += 1
                elif devenir.startswith("écarté"): compte["écarté"] += 1
                else:
                    compte["renvoyé"] += 1
                    faits = [y for y in ids(devenir) if etat(y) and etat(y)[0].startswith("fait")]
                    if faits and len(faits) == len(ids(devenir)):
                        compte["fait"] += 1
                        premiers = []                  # pour chaque ligne, le premier commit qui l écrit « fait » après le constat
                        for y in faits:
                            c, d = git("log", "--format=%ct", "-G", r"^[|] %s [|].*[|] *fait" % y,
                                       "--", AV, *([AR] if AR else []))   # barre entre crochets : « \\| » est une alternative pour git -G
                            apres = sorted(int(z) for z in d.split() if int(z) >= quand)
                            premiers.append(apres[0] if apres else None)
                        if all(premiers):
                            delais.append((max(premiers) - quand) / 86400)
            reste = re.sub(r"^corrigé\s*(,\s*|$)", "", devenir)
            if m[1] in ("bloquant", "à corriger") and reste and not reste.startswith("écarté"):
                for r in juge(reste, tag, quand):
                    signaux.append("constat de %s « %s » : %s" % (tag, parts[0].strip()[:60], r))
    # 2. lignes « non joué : » des cahiers, écrites depuis SUITE_DEPUIS
    nj = 0
    if LOTS and os.path.isdir(LOTS):
        c, t = git("-c", "core.quotePath=false", "ls-files", "--", LOTS)
        for f in sorted(x for x in t.splitlines() if x.endswith(".md")):
            if not re.search(r"(?i)non jou(é|ée|és|ées)\s*:", lire(f)):
                continue
            c, b = git("blame", "--line-porcelain", "--", f)
            quand, rev = 0, None
            for k, x in enumerate(b.splitlines()):
                if re.match(r"^[0-9a-f]{40} ", x):
                    rev = x.split()[0]
                elif x.startswith("author-time "):
                    quand = int(x.split()[1])
                elif x.startswith("\t"):
                    for m in re.finditer(r"(?i)non jou(?:é|ée|és|ées)\s*:\s*(.*)", x[1:]):
                        avant_m = x[1:m.start()]
                        if quand < int(E("SD") or 0) or avant_m.count("«") > avant_m.count("»") or avant_m.count("`") % 2:
                            continue                   # ligne d avant la règle, ou mention citée entre « » ou accents graves
                        nj += 1
                        reste = m[1]
                        cible = re.split(r"[.;](?:\s|$)", reste, maxsplit=1)[0]   # fin de phrase, après un identifiant compris (14/11)
                        lieu = "%s (ligne du %s)" % (f, date(quand))
                        if not re.match(r"\s*(\*\*)?\s*(%s\b|%s|écarté\s*:\s*\S)" % (ID, CHEMIN), reste):
                            signaux.append("%s : « non joué : %s » sans cible (identifiant, `chemin`, ou écarté : raison)" % (lieu, " ".join(reste.split())[:50]))
                            continue
                        for r in juge(cible, None if rev and rev.startswith("0000000") else rev, quand):
                            signaux.append("%s : « non joué » : %s" % (lieu, r))
    for s in signaux:
        dire("signal", "suite : " + s)
    med = statistics.median(delais) if delais else None
    dire("note", "suite des constats « à corriger » (étiquettes depuis le %s, en double comptés une fois) : %d corrigé(s) dans leur lot ; "
         "%d renvoyé(s) à une ligne, dont %d fait(s)%s ; %d écarté(s) ; %d condition(s) « non joué » contrôlée(s) depuis le %s ; %d sans suite signalé(s)%s"
         % (date(int(E("CD") or 0)), compte["corrigé"], compte["renvoyé"], compte["fait"],
            " (délai médian %.0f j)" % med if med is not None else "", compte["écarté"], nj, date(int(E("SD") or 0)), len(signaux),
            " ; %d ligne(s) sans suite de priorité P3, P4 ou V, comptée(s) sans signal (%s)" % (len(basses), ", ".join(sorted(basses))) if basses else ""))
elif MODE == "savoir":                     # section « Savoir » du contexte (06/11/2026) : pointeurs datés, une ligne par sujet
    import time
    ctx = lire(CTX).splitlines()
    L = lots_de(lire(AV)) or {}
    def nu(p):                             # chemin:12 ou chemin:3-9 -> chemin ; ./ de tête et / de fin retirés
        p = re.sub(r":\d+(?:-\d+)?$", "", p.strip())
        return (p[2:] if p.startswith("./") else p).rstrip("/")
    def chemin(x):                         # un chemin, pas un mot de code ; une espace seulement dans un chemin qui existe
        return ("*" not in x and ("/" in x or "." in x) and not re.fullmatch(ID, x)
                and (" " not in x or os.path.exists(nu(x))))
    def web(p):                            # adresse web : schéma, ou premier segment en nom de domaine (pas un dossier à point)
        tete = p.split("/")[0]
        return bool(re.match(r"[a-z][a-z0-9+.-]*://", p)) or ("/" in p and not os.path.exists(tete) and bool(
            re.fullmatch(r"(?:localhost|(?:[a-z0-9-]+\.)+[a-z]{2,})(?::\d+)?", tete, re.I)))
    hors = {AV, AR, CTX} - {""}
    def couvre(a, b):                      # b (pièce d une ligne) est le chemin a, ou un fichier du dossier a
        return b == a or b.startswith(a + "/")
    cites_par = {}                         # chemin -> lots dont le statut le cite : un lieu commun ne fait pas la ligne d une étude
    for n, d in L.items():
        for x in re.findall(r"`([^`]+)`", d["statut"]):
            if chemin(x):
                cites_par.setdefault(nu(x), set()).add(n)
    etudes = {}
    for n, d in L.items():
        if re.match(r"fait \d{2}/\d{2}\b(?!\s*:\s*(?:PR|demande) #\d)", d["statut"]):          # lot livré par PR exclu (08/12/2026)
            ch = [nu(x) for x in re.findall(r"`([^`]+)`", d["statut"]) if chemin(x) and nu(x) not in hors]
            propres = [x for x in ch if cites_par.get(x, set()) == {n}]
            etudes[n] = propres or ch
    debut = next((k for k, l in enumerate(ctx) if re.fullmatch(r"#{1,6}\s*Savoir\s*", l.strip())), None)
    if debut is None:
        if etudes:
            dire("signal", "savoir : section « Savoir » absente de %s ; %d étude(s) close(s) sans ligne : %s (règle « Savoir d'un projet » de passation)"
                 % (CTX, len(etudes), ", ".join(etudes)))
        sys.exit(0)
    niveau = len(ctx[debut].strip()) - len(ctx[debut].strip().lstrip("#"))
    fin = next((k for k in range(debut + 1, len(ctx)) if re.match(r"#{1,%d}\s" % niveau, ctx[k])), len(ctx))
    lignes = [(k + 1, ctx[k]) for k in range(debut + 1, fin) if ctx[k].startswith("- ")]
    try:
        sl, sc = int(E("SL") or 0), int(E("SC") or 0)
        if sl < 0 or sc < 0:
            raise ValueError
    except ValueError:
        dire("ko", "SAVOIR_LIGNES ou SAVOIR_CAR de passation.conf non numérique ou négatif : « %s », « %s »" % (E("SL"), E("SC"))); sys.exit(0)
    if sl and len(lignes) > sl:
        dire("signal", "savoir : %s, section « Savoir » : %d lignes, au-delà du plafond de %d (remplacer plutôt qu'empiler)" % (CTX, len(lignes), sl))
    longues = [(n, len(l)) for n, l in lignes if sc and len(l) > sc]
    if longues:
        dire("signal", "savoir : %s, section « Savoir » : %d ligne(s) de plus de %d caractères : %s" % (CTX, len(longues), sc,
             ", ".join("l. %d (%d)" % x for x in longues[:8]) + (" (+%d)" % (len(longues) - 8) if len(longues) > 8 else "")))
    dernier = {}                               # chemin suivi -> date du dernier commit (unix), en un seul passage de git log
    _, journal = git("-c", "core.quotePath=false", "log", "--format=@%ct", "--name-only")
    ct = 0
    for l in journal.splitlines():
        if l.startswith("@"):
            ct = int(l[1:] or 0)
        elif l.strip() and ct > dernier.get(l.strip(), 0):
            dernier[l.strip()] = ct
    def date_commit(p):                        # fichier ou dossier : le plus récent des commits qui le touchent
        return max([c for f, c in dernier.items() if f == p or f.startswith(p + "/")] or [0])
    jour = lambda c: time.strftime("%d/%m/%Y", time.localtime(c))
    cites, comparees, dehors, non_suivies = [], 0, 0, 0
    produit, au_produit = set(), 0         # compagnon (COMPAGNON_DE) : une pièce du produit n est pas un pointeur cassé
    if E("CGIT"):
        r = subprocess.run(["git", "--git-dir=" + E("CGIT"), "ls-tree", "-r", "-z", "--name-only", "refs/heads/defaut"], capture_output=True)
        fs = [f for f in r.stdout.decode("utf-8", "replace").split("\0") if f] if r.returncode == 0 else []
        produit = set(fs) | {"/".join(f.split("/")[:k]) for f in fs for k in range(1, f.count("/") + 1)}
    for n, l in lignes:
        pieces = [nu(x) for x in re.findall(r"`([^`]+)`", l) if chemin(x)]
        cites += pieces
        m = ([None] + list(re.finditer(r"vérifié (\d{2})/(\d{2})/(\d{4})\b", l)))[-1]   # la dernière, en fin de ligne
        if not m:
            dire("signal", "savoir : %s:%d : ligne sans « vérifié JJ/MM/AAAA »" % (CTX, n))
        for p in pieces:
            if p.startswith(("~", "/")) or web(p):
                dehors += 1; continue                  # hors du dépôt : `~/…`, `/…`, adresse web
            if p in hors or ("/" not in p and not os.path.exists(p)):
                continue                       # registre, archive, contexte ; ou un nom sans dossier (`confronter.py`, `template/`)
            if not os.path.exists(p) and p.rstrip("/") in produit:
                au_produit += 1; continue          # pièce du produit : sa date n est pas comparée ici
            if not os.path.exists(p):
                dire("signal", "savoir : %s:%d : `%s` absent du dépôt (pointeur cassé)" % (CTX, n, p)); continue
            c = date_commit(p)
            if not c:
                non_suivies += 1; continue
            comparees += 1
            if m and time.localtime(c)[:3] > (int(m.group(3)), int(m.group(2)), int(m.group(1))):
                dire("signal", "savoir : %s:%d : `%s` modifié le %s, après la vérification du %s/%s/%s : relire la pièce, remplacer la ligne ou sa date"
                     % (CTX, n, p, jour(c), m.group(1), m.group(2), m.group(3)))
    sans = [x for x, ch in etudes.items() if not any(couvre(a, b) for a in ch for b in cites)]
    if sans:
        dire("signal", "savoir : %d étude(s) close(s) sans ligne dans la section « Savoir » de %s : %s (une ligne qui cite un chemin propre à son statut, cahier, étude ou lieu d'arrivée, ou un fichier de son dossier ; un chemin que cite aussi un autre lot ne compte que si l'étude n'en a pas d'autre)"
             % (len(sans), CTX, ", ".join(sans)))
    dire("note", "savoir : section « Savoir » de %s : %d ligne(s), %d pièce(s) comparée(s) à leur dernier commit, %d hors du dépôt (`~/…`, `/…`, adresse web), %d non suivie(s) par git%s ; %d étude(s) close(s), %d avec leur ligne"
         % (CTX, len(lignes), comparees, dehors, non_suivies, (", %d dans le produit (date non comparée)" % au_produit) if produit else "", len(etudes), len(etudes) - len(sans)))
elif MODE == "voisines":
    lot, av = CIBLE, lire(AV)
    if not av:
        print("Registre %s absent ou illisible : rien à indexer." % (AV or "(AVANCEMENT vide)")); sys.exit(0)
    taille = len(av.encode("utf-8"))
    L = lots_de(av)
    if taille <= int(E("VO") or 0):
        print("%s : %d octets, tient en une lecture : le lire en entier." % (AV, taille)); sys.exit(0)
    if L is None:
        print("%s : pas de table des lots : le lire en entier." % AV); sys.exit(0)
    if lot not in L:
        print("%s : lot %s absent de la table des lots : le lire en entier." % (AV, lot)); sys.exit(0)
    items = set(ids(L[lot]["items"]))
    prereq = set(ids(L[lot]["prereq"])) - items
    norm = lambda x: x.strip()[2:] if x.strip().startswith("./") else x.strip()
    jetons = lambda t: {norm(x) for x in re.findall(r"`([^`]+)`", t)}
    chemin = lambda x: (" " not in x and "*" not in x and ("/" in x or "." in x) and not re.fullmatch(ID, x))
    def couvre(a, b):                      # a et b désignent le même fichier, ou l un est un dossier qui contient l autre
        return a == b or (a.endswith("/") and b.startswith(a)) or (b.endswith("/") and a.startswith(b))
    autres = [x for n, d in L.items() if n != lot and not CLOS.match(d["statut"]) for x in filter(chemin, jetons(d["fichiers"]))]   # lots ouverts : un lot clos ne garde rien
    hors = {AV, AR, CTX, "CLAUDE.md", ".claude/CLAUDE.md"} - {""}
    tous = sorted(filter(chemin, jetons(L[lot]["fichiers"])))
    siens = [x for x in tous if x not in hors and not any(couvre(x, y) for y in autres)]
    ecartes = [x for x in tous if x not in siens]
    motifs = [(p, re.compile(r"(?<![\w./~-])" + re.escape(p) + ("" if p.endswith("/") else r"(?![\w/-])"))) for p in siens]
    trouve = []
    for lieu, texte in (("registre", av), ("archive", lire(AR))):
        for x, d in lignes_de(texte).items():
            if x in items:
                continue
            deps = set(ids(d["dep"]))
            cites = set(ids(d["brut"].replace(d["dep"], "", 1) if d["dep"] else d["brut"])) - {x}
            r = ["dépend de %s" % i for i in sorted(deps & (items | prereq))]
            r += ["cite %s (item)" % i for i in sorted((cites - deps) & items)]
            r += ["cite `%s` (fichier du lot)" % p for p, rx in motifs if rx.search(d["brut"])]
            r += ["cite %s (prérequis)" % i for i in sorted((cites - deps) & prereq)]
            if r:
                trouve.append((lieu, x, d["ligne"], r))
    print("Voisines du lot %s dans %s%s : %d ligne(s) hors du lot. Clés : %d item(s), %d fichier(s) du lot seul, %d prérequis%s."
          % (lot, AV, " et " + AR if AR else "", len(trouve), len(items), len(siens), len(prereq),
             " ; non comptés (aussi à un autre lot ouvert, registre, contexte, CLAUDE.md) : " + ", ".join(ecartes) if ecartes else ""))
    # the lots table without its finished rows: they stay in the backlog, only their names are read at each start
    ent, finis = False, []
    for l in av.splitlines():
        if not l.startswith("|"):
            if ent:
                break
            continue
        c = cellules(l)
        nom = c[0]
        if not ent:
            if nom.lower() != "lot":
                continue
            ent, st = True, col([x.lower() for x in c], "statut")
            st = len(c) - 1 if st is None else st
            print("Table des lots, sans les lots finis :")
        elif nom != lot and len(c) > st and CLOS.match(c[st]):
            finis.append(nom)
            continue
        print(l)
    if finis:
        print("Lots finis, non affichés (grep -m1 -F '| <lot> |' sur le registre au besoin) : " + ", ".join(finis))
    print("Index seulement : ouvrir une ligne au besoin (grep -m1 '^| <ID> ' sur le fichier).")
    for lieu, x, ligne, r in trouve:
        debut = " ".join(ligne.split())
        print("- %s (%s) : %s — %s" % (x, lieu, debut[:90] + ("…" if len(debut) > 90 else ""),
              ", ".join(r[:3]) + (" (+%d)" % (len(r) - 3) if len(r) > 3 else "")))
elif MODE in ("preuves", "ligne", "semblable", "genres"):   # gestes du registre (lot GR) : preuve à la clôture, ligne seule, ligne semblable
    TERMES = r"(?:faite?s?|closed|clos|done)"
    def ferme(i, msg):                     # le message nomme la ligne comme close (bloc Registre:, titre de lot, « X-3 closed »)
        x = r"(?<![\w-])%s(?![\w-])" % re.escape(i)
        autre = r"[A-Z][A-Z0-9]{1,5}-[A-Z0-9]*\d[A-Z0-9]*"
        return any(re.search(m, msg, re.M) for m in (
            r"^- %s : close\b" % x,                                        # bloc « Registre: » de passation
            r"%s(?:,\s*%s)*\s*[:,]?\s*%s\b" % (x, autre, TERMES),         # « ID fait », « (ID1, ID2, fait 16/12) », « ID closed »
            r"\b(?:[Cc]lose[sd]?|[Ff]erme)\s+%s" % x))                     # « Close ID »
    def journal(*refs):                    # [(sha, date, sujet, corps)] des commits, du plus récent au plus ancien
        c, t = git("log", "--format=%H%x1f%cs%x1f%s%x1f%B%x1e", *(refs or ("HEAD",)))
        if c != 0:
            return []
        return [tuple(x.strip("\n").split("\x1f", 3)) for x in t.split("\x1e") if x.strip()]
    def branches():                        # branches poussées (refs/remotes), sauf HEAD
        c, t = git("for-each-ref", "--format=%(refname:short)", "refs/remotes")
        return [x for x in t.split() if c == 0 and not x.endswith("/HEAD")]
if MODE == "preuves":                      # geste 2 : une ligne close depuis PREUVE_DEPUIS cite sa preuve
    depuis = int(E("PD") or 0)
    c, t = git("rev-parse", "--is-shallow-repository")
    if c != 0:
        sys.exit(0)                        # hors git : rien à contrôler
    if t.strip() == "true":
        dire("signal", "historique git tronqué (clone superficiel) : preuves des lignes closes non contrôlées, toléré"); sys.exit(0)
    c, r0 = git("rev-list", "-1", "--before=%d" % depuis, "HEAD") if depuis > 0 else (1, "")
    r0 = r0.strip() if c == 0 else ""
    def closes(texte):
        return {i for i, d in lignes_de(texte).items() if CLOS.match(d["statut"])}
    exemptes = (closes(lire(AV, r0)) | closes(lire(AR, r0))) if r0 else set()
    a_head = closes(lire(AV, "HEAD")) | closes(lire(AR, "HEAD"))
    PR = r"#\d+|\bPR\s?#?\d+|/pull/\d+|\bv\d+(?:\.\d+)+\b|(?<![\w/])(?=[0-9a-f]*[a-f])(?=[0-9a-f]*\d)[0-9a-f]{7,40}(?![\w/])"
    a_voir = {}
    for texte in (lire(AV), lire(AR)):
        for i, d in lignes_de(texte).items():
            if CLOS.match(d["statut"]) and i not in exemptes:
                a_voir.setdefault(i, d["statut"])
    msgs = [x[3] for x in journal()] if a_voir else []
    sans, attente = [], []
    for i, st in sorted(a_voir.items()):
        if re.search(PR, st):
            continue
        if st.startswith("fusionné") and set(ids(st)) - {i}:
            continue
        if st.startswith("abandonné") and re.match(r"abandonné\s*(?:le\s+[\d/]+\s*)?[:,—-]\s*\S", st):
            continue
        if any(ferme(i, m) for m in msgs):
            continue
        (sans if i in a_head else attente).append(i)
    try:
        from zoneinfo import ZoneInfo
        quand = datetime.datetime.fromtimestamp(depuis, ZoneInfo("Europe/Paris")).strftime("%d/%m/%Y")
    except Exception:
        quand = datetime.datetime.fromtimestamp(depuis).strftime("%d/%m/%Y")
    if attente:
        dire("note", "%d ligne(s) close(s) dans la copie de travail, sans preuve dans leur statut : %s ; le message du commit qui les ferme doit les nommer closes (ex. « - %s : close »), sinon citer la PR, le commit ou la version dans le statut"
             % (len(attente), " ".join(attente[:15]), attente[0]))
    if sans:
        dire("ko", "%d ligne(s) close(s) depuis le %s sans preuve : %s%s ; citer dans le statut la PR (#N), le commit ou la version (vX.Y.Z), `fusionné → ID` ou `abandonné : raison`, ou nommer la ligne close dans le message du commit qui la ferme"
             % (len(sans), quand, " ".join(sans[:15]), " (+%d)" % (len(sans) - 15) if len(sans) > 15 else ""))
    else:
        dire("ok", "lignes closes depuis le %s : %d, toutes avec leur preuve (statut ou commit qui les ferme)" % (quand, len(a_voir) - len(attente)))
elif MODE == "masse":                      # mass closing (31/12/2026): lines open at CIBLE (merge-base with origin/main) and closed
    # here. On 30/12/2026, 41 closings out of 338 did not hold, ten of them losing a request: only a reading of the original
    # request found them. Lines closed by a delivered pull request of PRODUITS (form written by --fermer) are not counted.
    SEUIL = 5
    livre = re.compile(r"fait \S+ : (?:%s)[#@]" % "|".join(map(re.escape, E("PRODS").split()))) if E("PRODS").split() else None
    ici, archive = lignes_de(lire(AV)), lignes_de(lire(AR))
    closes = []
    for i, d in lignes_de(lire(AV, CIBLE)).items():
        if close(d["statut"]):
            continue
        st = (ici.get(i) or archive.get(i) or {"statut": ""})["statut"]
        if (close(st) if i in ici else i in archive) and not (livre and livre.match(st)):   # archived: closed, whatever its word
            closes.append(i)
    if len(closes) >= SEUIL:
        c, msgs = git("log", "--format=%B", "%s..HEAD" % CIBLE)
        relues = sum(int(n) for n in re.findall(r"clôtures Opus — (\d+) lignes?\b", msgs))
        if relues >= len(closes):
            dire("ok", "clôture en masse : %d lignes closes sur cette branche, déclarées relues à leur demande d'origine" % len(closes))
        else:
            dire("ko" if E("STRICT") == "1" else "signal",
                 "clôture en masse : %d lignes closes sur cette branche (%s%s), %d relues. Un relecteur neuf (Opus) remonte, pour chacune, "
                 "à la demande d'origine (passation.sh --ligne ID, git log -S ID, dossiers du sujet), jamais à son résumé, et dit si la raison "
                 "de clôture y répond : demande perdue, décision citée qui parle d'autre chose, « fusionné » vers une ligne qui ne la "
                 "porte pas, « fait » en partie. Corriger, puis écrire dans la ligne Relecture: d'un commit de la branche : clôtures Opus — %d lignes"
                 % (len(closes), ", ".join(closes[:6]), "…" if len(closes) > 6 else "", relues, len(closes)))
elif MODE == "genres":                     # geste 5 (décision de l'auteur des outils du 17/12/2026) : colonne « Genre » facultative, lue par son nom
    GENRES = ("tâche", "décision", "attente", "plus tard")
    fautes, n, place = [], 0, []
    for f in (AV, AR):
        for ent, rows, bruts in tables(lire(f)):
            if not ent or ent[0] != "id" or "genre" not in ent:
                continue
            k = ent.index("genre")
            if k == len(ent) - 1 or k < 3:
                place.append(f)
            for c in rows:
                if c and re.fullmatch(ID_L, c[0]):
                    v = val(c, k).strip().lower()
                    n += v != ""
                    if v and v not in GENRES:
                        fautes.append("%s (« %s »)" % (c[0], val(c, k)[:20]))
    if place:
        dire("ko", "colonne Genre mal placée dans %s : ni dans les trois premières colonnes, ni en dernière" % " et ".join(sorted(set(place))))
    if fautes:
        dire("ko", "%d genre(s) inconnu(s) : %s%s ; valeurs admises : %s, ou vide (la vue devine)" % (len(fautes), ", ".join(fautes[:10]), " (+%d)" % (len(fautes) - 10) if len(fautes) > 10 else "", ", ".join(GENRES)))
    elif n:
        dire("ok", "colonne Genre : %d ligne(s) renseignée(s), toutes de valeur admise" % n)
elif MODE == "ligne":                      # geste 3 : une ligne seule, où elle est, et son récit dans git
    i = CIBLE.strip().upper()
    trouve = []
    def chercher(lieu, texte):
        tete = None
        for l in texte.splitlines():
            if not l.startswith("|"):
                tete = None; continue
            if tete is None:
                tete = l.strip(); continue
            c = cellules(l)
            if c and c[0] == i:
                trouve.append((lieu, tete, l.strip()))
    chercher(AV, lire(AV)); chercher(AR, lire(AR))
    if not trouve:
        for br in branches():
            for f in (AV, AR):
                chercher("%s (branche %s)" % (f, br), lire(f, br))
    if not trouve:
        print("%s : absente de %s%s et des branches poussées (git fetch pour les rafraîchir)." % (i, AV, " et " + AR if AR else "")); sys.exit(1)
    for lieu, ent, b in trouve:
        print("%s — %s\n%s\n%s\n" % (i, lieu, ent, b))
    commits = [x for x in journal("--all") if re.search(r"(?<![\w-])%s(?![\w-])" % re.escape(i), x[3])]
    if not commits:
        print("Aucun commit ne nomme %s." % i); sys.exit(0)
    print("Commits qui nomment %s (%d, du plus récent) :" % (i, len(commits)))
    for sha, d, s, b in commits[:20]:
        print("- %s %s %s" % (sha[:9], d, s))
    clot = next((x for x in commits if ferme(i, x[3])), None)
    if clot:
        corps = clot[3].strip().splitlines()
        print("\nRécit du commit qui la ferme (%s) :" % clot[0][:9])
        print("\n".join(corps[:60]) + ("\n… (%d lignes de plus : git show %s)" % (len(corps) - 60, clot[0][:9]) if len(corps) > 60 else ""))
elif MODE == "semblable":                  # geste 4 : lignes proches d un texte, avant d en ajouter une
    import unicodedata, math
    VIDES = set("avec dans pour sans sous plus moins une des les aux par sur est sont pas que qui quoi dont cette ces son ses leur leurs elle elles ils tout tous toute toutes être fait faire comme mais donc entre vers chez lors avant après aussi même encore déjà ligne lignes with from that this have into when then they".split())
    def mots(t):
        t = unicodedata.normalize("NFD", t.lower())
        t = "".join(ch for ch in t if unicodedata.category(ch) != "Mn")
        return {w[:6] for w in re.findall(r"[a-z0-9]{4,}", t) if w not in VIDES}
    corpus = []
    vus = set()
    def prendre(lieu, texte):
        for i, d in lignes_de(texte).items():
            cle = (i, d["ligne"])
            if cle not in vus:
                vus.add(cle); corpus.append((lieu, i, d["statut"], d["ligne"], mots(d["ligne"])))
    prendre("registre", lire(AV)); prendre("archive", lire(AR))
    brs = branches()
    for br in brs:
        prendre("branche " + br, lire(AV, br)); prendre("branche " + br, lire(AR, br))
    q = mots(CIBLE)
    if not q:
        print("--semblable : texte sans mot de 4 lettres ou plus : rien à chercher."); sys.exit(2)
    n = len(corpus) or 1
    df = {}
    for x in corpus:
        for w in x[4]:
            df[w] = df.get(w, 0) + 1
    idf = lambda w: math.log((n + 1) / (df.get(w, 0) + 1)) + 1
    poids = sum(idf(w) for w in q)
    res = sorted(((sum(idf(w) for w in q & x[4]) / poids, x) for x in corpus), key=lambda r: -r[0])
    SEUIL = 0.35
    res = [r for r in res if r[0] >= SEUIL][:8]
    print("Lignes semblables à « %s » : %d ligne(s) lues (registre, archive, %d branche(s) poussée(s) ; git fetch pour les rafraîchir), seuil %.2f."
          % (" ".join(CIBLE.split())[:80], len(corpus), len(brs), SEUIL))
    if not res:
        print("Aucune ligne semblable : la nouvelle ligne peut s ajouter.")
    for s, (lieu, i, st, l, _) in res:
        debut = " ".join(l.split())
        print("- %.2f %s (%s, %s) : %s" % (s, i, lieu, " ".join(st.split())[:30], debut[:110] + ("…" if len(debut) > 110 else "")))
    if res:
        print("Lire une ligne : passation.sh --ligne <ID>. Un sujet déjà ouvert se complète ; un sujet clos qui revient prend une ligne neuve qui cite l ancienne.")
elif MODE == "fermer":                     # fermeture d une ligne depuis un autre dépôt (18/12/2026) : bloc « Registre: » des
    # commits de la branche par défaut de chaque produit de PRODUITS, récupérée dans <dossier git>/produits/<produit>.git ;
    # CIBLE « lister » : retards seulement, sans rien écrire ; « ecrire » : statut « fait … : <produit>#N » et descente
    # en tête de l archive (registre et archive seuls, rien de commité)
    ecrire, strict = CIBLE == "ecrire", E("STRICT") == "1"
    depuis = int(E("FDEP") or 0)
    try:
        from zoneinfo import ZoneInfo
        PARIS = ZoneInfo("Europe/Paris")
    except Exception:                      # sans base des fuseaux : heure d hiver
        PARIS = datetime.timezone(datetime.timedelta(hours=1))
    def git_p(d, *a):                      # git du dépôt nu d un produit
        r = subprocess.run(["git", "--git-dir=" + d, *a], capture_output=True)
        return r.returncode, r.stdout.decode("utf-8", "replace")
    def journal_de(d):                     # [(sha, horodatage, sujet, corps)], du plus récent au plus ancien
        c, t = git_p(d, "log", "--format=%H%x1f%ct%x1f%s%x1f%B%x1e", "refs/heads/defaut")
        if c != 0:
            return None
        out = []
        for x in t.split("\x1e"):
            if x.strip():
                h, ct, s, b = x.strip("\n").split("\x1f", 3)
                if int(ct) >= depuis:
                    out.append((h, int(ct), s, b))
        return out
    def version_a(d, rev):                 # version qu ouvre le CHANGELOG.md du produit à rev, ou None
        c, t = git_p(d, "show", "%s:CHANGELOG.md" % rev)
        m = re.search(r"^## v(\d+\.\d+\.\d+)\b", t if c == 0 else "", re.M)
        return m.group(1) if m else None
    av_t, ar_t = lire(AV), lire(AR)
    ouvertes = {i: d for i, d in lignes_de(av_t).items() if not CLOS.match(d["statut"])}
    connus = {**lignes_de(ar_t), **lignes_de(av_t)}
    commits = []                           # (horodatage, produit, sha, sujet, corps), tous produits confondus
    for p in E("PRODS").split():
        j = journal_de(os.path.join(E("PGIT"), p + ".git")) if E("PGIT") else None
        if j is None:
            dire("signal", "%s : jamais récupéré (réseau, nom ou accès) : fermetures non lues" % p); continue
        commits += [(ct, p, h, s, b) for h, ct, s, b in j]
    commits.sort(key=lambda x: x[0], reverse=True)   # du plus récent au plus ancien ; tri stable : l ordre du journal est gardé
    ref_de = lambda p, h, s: (lambda n: "%s#%s" % (p, n.group(1)) if n else "%s@%s" % (p, h[:12]))(re.search(r"\(#(\d+)\)\s*$", s))
    dernier, annules = {}, set()           # ID -> (verdict, commit) ; annulés : (produit, sha) ou « produit#N »
    for x in commits:                      # le verdict le plus récent l emporte ; « inchangée » n en est pas un
        ct, p, h, s, b = x
        if (p, h) in annules or ref_de(p, h, s) in annules:
            continue                       # annulé par un commit plus récent, lui-même en vigueur : ni ses verdicts, ni ce qu il annulait
        annules |= {(p, y) for y in re.findall(r"^This reverts commit ([0-9a-f]{40})\b", b, re.M)}
        annules |= {(q or p) + "#" + n for q, n in re.findall(r"^Reverts (?:([\w.-]+/[\w.-]+))?#(\d+)\s*$", b, re.M)}
        v, mal = bloc(b)
        if mal and any(re.search(r"(?<![\w-])%s(?![\w-])" % re.escape(i), b) for i in connus):
            for m in mal:                  # bloc illisible : signalé seulement s il nomme une ligne d ici
                dire("signal", "%s %s : %s" % (p, h[:7], m))
        for i, verdict in (v or {}).items():
            if i not in dernier or dernier[i][0] == "inchangée":
                dernier[i] = (verdict, x)
    for ct, p, h, s, b in commits:         # demande annulée après coup, sa ligne déjà close ici
        if (p, h) in annules or ref_de(p, h, s) in annules:
            for i in bloc(b)[0] or {}:
                st = connus.get(i, {"statut": ""})["statut"]
                if re.search(re.escape(ref_de(p, h, s)) + r"(?!\d)", st) and CLOS.match(st) and "annulée" not in st and dernier.get(i, ("",))[0] != "close":
                    dire("signal", "%s close ici par %s, demande annulée depuis : rouvrir le sujet par une ligne neuve qui la cite, et écrire « annulée » à son statut" % (i, ref_de(p, h, s)))
    prefixes = {i.split("-")[0] for i in connus}
    a_fermer, inconnue, retard = [], False, "signal" if strict and not ecrire else "ko"   # (ID, statut neuf, produit)
    for i, (verdict, (ct, p, h, s, b)) in sorted(dernier.items(), key=lambda k: -k[1][1][0]):
        if i in connus and (verdict != "close" or i not in ouvertes) or i.split("-")[0] not in prefixes:
            continue                       # rien à fermer, ou identifiant d un autre registre
        if verdict != "close":
            dire("signal", "%s nommée par %s, absente du registre et de son archive : l y inscrire" % (i, ref_de(p, h, s))); continue
        dp = os.path.join(E("PGIT"), p + ".git")
        apres, avant = version_a(dp, h), version_a(dp, h + "^")
        quand = ("v" + apres) if apres and apres != avant else datetime.datetime.fromtimestamp(ct, PARIS).strftime("%d/%m")
        st = "fait %s : %s" % (quand, ref_de(p, h, s))
        if i in ouvertes:
            a_fermer.append((i, st, p))
        else:                              # le script n a pas son texte, que seule connaît la session qui a fait le travail
            dire(retard, "%s fermée par %s (%s), sans ligne au registre ni à l archive : l inscrire à l archive avec son texte et ce statut" % (i, p, st))
            inconnue = True
    if not a_fermer:
        if not inconnue and not E("PNL"):
            dire("ok", "fermetures depuis %s : aucune en retard" % (E("PRODS")))
        sys.exit(0)
    if not ecrire:
        for i, st, p in a_fermer:
            dire(retard, "%s fermée par %s (%s), encore ouverte ici : passation.sh --fermer" % (i, p, st))
        sys.exit(0)
    def remplace_statut(brut, ent, st):    # ligne brute du registre, statut remplacé (cellule lue par son en-tête)
        k = col(ent, "statut")
        k = len(ent) - 1 if k is None else k
        parts = re.split(r"(?<!\\)\|", brut)   # ['', ' ID ', …, ''] : la cellule k est parts[k + 1]
        parts[k + 1] = " %s " % st.replace("|", "\\|")
        return "|".join(parts)
    def ent_de(texte, brut):               # en-tête de la table qui porte la ligne brute
        for ent, rows, bruts in tables(texte):
            if brut in bruts:
                return ent
        return None
    TEXTES = ("ligne", "quoi", "texte", "objet", "description")   # colonne du texte de la ligne, nommée autrement d'un fichier à l'autre
    def vers_archive(ligne, ent_av, texte_ar):   # la ligne rangée selon les colonnes de l archive, insérées en tête ; ValueError : rien à écrire
        L = texte_ar.split("\n")
        for k, l in enumerate(L):
            if l.startswith("|") and cellules(l)[0].lower() == "id" and k + 1 < len(L) and re.fullmatch(r"[-: |]+", L[k + 1].strip()):
                ent_ar = [x.lower() for x in cellules(l)]
                if ent_ar != ent_av:
                    c = cellules(ligne)
                    libres = list(range(len(ent_ar)))
                    dest = {}
                    for j, n in enumerate(ent_av):             # même nom : la première colonne libre de l'archive qui le porte
                        m = next((q for q in libres if ent_ar[q] == n), None)
                        if m is not None:
                            dest[j] = m; libres.remove(m)
                    src_t = next((j for j, n in enumerate(ent_av) if n in TEXTES), None)
                    if src_t is not None and src_t not in dest:    # le texte de la ligne, sous son autre nom
                        m = next((q for q in libres if ent_ar[q] in TEXTES), None)
                        if m is not None:
                            dest[src_t] = m; libres.remove(m)
                    tous_t = [q for q, n in enumerate(ent_ar) if n in TEXTES]
                    cible = dest[src_t] if src_t in dest else (tous_t[0] if tous_t else None)
                    reste = ["%s : %s" % (ent_av[j], c[j]) for j in range(len(ent_av)) if j not in dest and c[j]]
                    sortie = [""] * len(ent_ar)
                    for j, m in dest.items():
                        sortie[m] = c[j]
                    if reste:                                  # une colonne sans équivalent ne se perd pas : elle suit le texte de la ligne
                        if cible is None:
                            raise ValueError("les colonnes %s sont sans colonne d'arrivée dans l'archive" % ", ".join(r.split(" : ")[0] for r in reste))
                        sortie[cible] = (sortie[cible] + " (" + " ; ".join(reste) + ")").strip()
                    ligne = "| " + " | ".join(sortie) + " |"
                L.insert(k + 2, ligne)
                return "\n".join(L)
        return None
    msgs, refus = [], None
    for i, st, p in reversed(a_fermer):  # la plus ancienne d abord : la plus récente finit en tête de l archive
        d = lignes_de(av_t)[i]
        ent = ent_de(av_t, d["brut"])
        try:
            c = cellules(d["brut"])
            if len(c) != len(ent):
                raise ValueError("la ligne a %d cellules pour %d colonnes (une barre non échappée dans le texte ?)" % (len(c), len(ent)))
            if col(ent, "statut") is None:
                raise ValueError("le registre n'a pas de colonne Statut à remplacer")
            neuve = remplace_statut(d["brut"], ent, st)
            nouv_ar = vers_archive(neuve, ent, ar_t) if AR else None
        except ValueError as e:                # les fichiers ne s'écrivent qu'après la boucle : rien n'est écrit
            refus = "%s : fermeture refusée, %s ; rien n'est écrit (mettre le registre et l'archive d'accord)" % (i, e)
            break
        if nouv_ar is None:                # pas d archive déclarée (ou sans table ID) : la ligne se ferme en place
            av_t = av_t.replace(d["brut"], neuve, 1)
            msgs.append("%s fermée en place (%s) : %s" % (i, "archive sans table ID" if AR else "pas d archive", st))
        else:
            av_t = av_t.replace(d["brut"] + "\n", "", 1) if d["brut"] + "\n" in av_t else av_t.replace(d["brut"], "", 1)
            ar_t = nouv_ar
            msgs.append("%s fermée et descendue en tête de %s : %s" % (i, AR, st))
    perdus = set(connus) - set(lignes_de(av_t)) - set(lignes_de(ar_t))   # compte avant et après : aucun identifiant perdu en route
    if refus or perdus:
        dire("ko", refus or "fermeture refusée, %s y disparaîtrai(en)t ; rien n'est écrit" % ", ".join(sorted(perdus)))
        sys.exit(0)
    open(AV, "w", encoding="utf-8").write(av_t)
    if AR:
        open(AR, "w", encoding="utf-8").write(ar_t)
    for m in msgs:
        dire("ok", m)
    dire("note", "à commiter avec le bloc « Registre: » (une ligne « - <ID> : close » par ligne fermée), puis livrer comme toute retouche du registre")
PY
}
rendre(){                       # lignes « ok|ko|note|signal<TAB>texte » de registre(), lues dans le shell courant
  local etat texte
  while IFS=$'\t' read -r etat texte; do
    case "$etat" in ok) ok "$texte";; ko) echec "$texte";; note) note "$texte";; signal) echo "! $texte";; "") ;;
      obs) IFS=$'\t' read -r oc ov orr <<< "$texte"; observer "$oc" "$ov" "$orr";;
      *) echec "registre : sortie inattendue « $etat $texte »";; esac
  done <<< "$1"
}
if [ -n "$LIGNE" ] || [ -n "$SEMBLABLE" ]; then   # gestes 3 et 4 du registre (lot GR) : lecture seule, sans contrôle
  [ -n "$AVANCEMENT" ] || { echo "--ligne, --semblable : aucun registre (AVANCEMENT de passation.conf vide)"; exit 2; }
  [ -n "$LIGNE" ] && [ -n "$SEMBLABLE" ] && { echo "--ligne et --semblable : un seul à la fois"; exit 2; }
  [ "$($GIT rev-parse --is-shallow-repository 2>/dev/null)" = true ] && echo "· clone superficiel : les commits plus anciens ne se voient pas, « aucun commit » peut être faux (git fetch --unshallow)"
  [ $STRICT -eq 1 ] || [ -n "$SUIVANT" ] && echo "· --strict et --suivant ignorés avec --ligne et --semblable (lecture seule, sans contrôle)"
  if [ -n "$LIGNE" ]; then registre ligne "$LIGNE"; else registre semblable "$SEMBLABLE"; fi; exit $?
fi
produits_recuperer(){           # branche par défaut de chaque produit de PRODUITS (et de COMPAGNON_DE), récupérée dans un dépôt nu à part,
  local u p cible d               #   <dossier git>/produits/<owner>/<nom>.git (hors des refs du dépôt : ni gitleaks ni git log --all
                                  #   ne les lisent), par l'URL d'origin (mêmes hôte, schéma et accès) ; échec : non jugé, la dernière
                                  #   récupération est lue ; une seule récupération par passe
  PRODUITS_GIT=$($GIT rev-parse --path-format=absolute --git-common-dir 2>/dev/null)/produits
  [ -n "${PRODUITS_RECUPERES:-}" ] && return 0; PRODUITS_RECUPERES=1
  [ $SANS_RESEAU -eq 0 ] || { PRODUITS_NON_LUS=1; nonjuge "PRODUITS : non récupérés (--sans-reseau) : lecture de la dernière récupération"; return 0; }
  u=$($GIT remote get-url origin 2>/dev/null) || { PRODUITS_NON_LUS=1; nonjuge "PRODUITS : pas d'origin, produits non récupérés (dernière récupération lue)"; return 0; }
  for p in $(printf '%s\n' $PRODUITS $COMPAGNON_DE | awk 'NF && !vu[$0]++'); do
    [[ $p =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] && [[ $p != *..* ]] || { echec "PRODUITS : « $p » n'est pas de la forme owner/nom"; continue; }
    cible=$(printf '%s\n' "$u" | sed -E "s#[^/:]+/[^/:]+(\.git)?/?\$#$p\1#")
    d="$PRODUITS_GIT/$p.git"
    { [ -d "$d" ] || git init -q --bare "$d"; } 2>/dev/null
    # git rend 0 sans déplacer la branche quand la source est un clone superficiel : la branche lue est comparée à ce qui vient d'arriver
    { borne "${BORNE_PRODUITS:-60}" git --git-dir="$d" fetch -q --no-tags "$cible" "+HEAD:refs/heads/defaut" \
      && [ "$(git --git-dir="$d" rev-parse -q --verify refs/heads/defaut || echo absente)" = "$(git --git-dir="$d" rev-parse -q --verify FETCH_HEAD)" ]; } 2>/dev/null \
      || { PRODUITS_NON_LUS=1; nonjuge "PRODUITS : $p non récupéré (réseau, nom, accès ou source superficielle) : lecture de la dernière récupération"; }
  done
}
if [ $FERMER -eq 1 ]; then      # --fermer (18/12/2026) : ferme les lignes que les PR des produits nomment closes
  [ -n "$AVANCEMENT" ] || { echo "--fermer : aucun registre (AVANCEMENT de passation.conf vide)"; exit 2; }
  [ -n "$PRODUITS" ] || { echo "--fermer : PRODUITS vide dans passation.conf (dépôts dont les PR ferment des lignes d'ici)"; exit 2; }
  produits_recuperer
  [ $((nj + ko)) -eq 0 ] || { echo "--fermer : rien n'est écrit, un produit non lu a pu rouvrir une ligne depuis"; exit 2; }
  S=$(registre fermer ecrire) || { echo "--fermer : en erreur (python3)"; exit 2; }; rendre "$S"; exit $ko
fi
if [ -n "$VOISINES" ]; then
  [ -n "$AVANCEMENT" ] || { echo "--voisines : aucun registre (AVANCEMENT de passation.conf vide) : rien à indexer."; exit 0; }
  [ $STRICT -eq 1 ] || [ -n "$SUIVANT" ] && echo "· --strict et --suivant ignorés avec --voisines (index seul, sans contrôle)"
  registre voisines "$VOISINES"; exit $?
fi

# clone superficiel : les clones des sessions distantes n'ont que 50 à 60 commits, et sans le reste de l'historique les contrôles
# qui lisent les commits (lots d'étude, longueur des statuts, preuves des lignes closes, savoir, suites, étiquettes) échouent à tort
# ou se taisent ; l'approfondir prend quelques secondes (mesuré : 3 s, 27 Mo pour un dépôt de 1 900 commits). S'il n'y arrive pas
# (réseau, accès), les trois premiers disent « non jugé » ou « toléré » et la note dit que les autres lisent un historique partiel.
# Avant tout contrôle qui lit l'historique.
PARTIEL="lots d'étude et longueur des statuts non jugés, preuves des lignes closes non contrôlées (toléré) ; savoir, suites et étiquettes lisent un historique partiel : ne pas s'y fier"
approfondir(){
  [ "$($GIT rev-parse --is-shallow-repository 2>/dev/null)" = true ] || return 0
  $GIT remote get-url origin >/dev/null 2>&1 || { nonjuge "clone superficiel sans origin : $PARTIEL"; return 0; }
  [ $SANS_RESEAU -eq 1 ] || borne 60 $GIT fetch --quiet --unshallow origin >/dev/null 2>&1
  if [ "$($GIT rev-parse --is-shallow-repository 2>/dev/null)" = true ]; then
    nonjuge "clone superficiel non approfondi (réseau, accès ou --sans-reseau) : $PARTIEL"
  else note "clone superficiel approfondi (git fetch --unshallow) : l'historique est jugé en entier"; fi
}
approfondir

# ---------- fichier de reprise retiré (décision du 12/10/2026) : la reprise tient par le CLAUDE.md du dépôt, la ligne de
# lancement et le cahier du lot. Dépôt ancien refusé depuis le 16/11/2026 (forme fixée par les skills) : clés du fichier de
# reprise et CLAUDE.md absent en échec, mis à niveau à la reprise ; le fichier de reprise reste signalé, sans échec, sa
# suppression attendant l'accord de l'utilisateur
VIEILLES=$(grep -oE '^[[:space:]]*(PROMPT|REGLES|DEPOT)=' passation.conf 2>/dev/null | tr -d ' \t=' | tr '\n' ' ')
case " $VIEILLES " in *" REGLES "*) QUOI="les phrases de REGLES vont dans le CLAUDE.md du dépôt, puis retirer ces clés";; *) QUOI="les retirer";; esac
[ -n "$VIEILLES" ] && echec "passation.conf porte ${VIEILLES}: clés du fichier de reprise retiré, que ce script ne lit plus : $QUOI (dépôt ancien, Reprise, étape 4 de passation)"
CLAUDE_MD=""; for c in CLAUDE.md .claude/CLAUDE.md; do [ -f "$c" ] && { CLAUDE_MD="$c"; break; }; done   # Claude Code lit l'un et l'autre
[ -n "$CLAUDE_MD" ] || echec "CLAUDE.md absent, ni à la racine ni dans .claude/ : avec la ligne de lancement et le cahier du lot, il porte seul la reprise ; l'écrire (ce qu'est le projet, où sont contexte, registre et cahiers, skills, marche de reprise, règles propres au projet)"
{ case " $VIEILLES " in *" PROMPT "*) printf '%s\n' "${PROMPT:-}";; esac; printf '%s\n' PROMPT-REPRISE.md dev/PROMPT-REPRISE.md; } | awk 'NF && !vu[$0]++' |
while IFS= read -r F; do
  [ -f "$F" ] || continue
  if [ -n "$CLAUDE_MD" ]; then echo "! $F : fichier de reprise figé, plus réécrit ni lu à la reprise : à supprimer sur l'accord de l'utilisateur, avec sa ligne de .gitignore"
  else echo "! $F : fichier de reprise figé, plus réécrit : gardé jusqu'à ce que le CLAUDE.md du dépôt soit écrit"; fi
done
# forme du dépôt (16/11/2026 ; forme fixée par les skills, chaque refus dit le geste de la mise en conformité, faite à la
# reprise) : registre exigé, feuille de route versée au registre ; contexte dans dev/, nommant l'étiquette par le motif
# des skills ; outils dans dev/outils/ ou outils/. La clé OUTILS, le contexte hors de dev/ et un autre dossier
# d'outils passent par tolere() (refusés, « ! » sous FORME_STRICTE=0)
RETIREES=$(grep -oE '^[[:space:]]*(FEUILLE|FEUILLE_TAG|OUTILS)=' passation.conf 2>/dev/null | tr -d ' \t=' | sort -u | tr '\n' ' ')
case " $RETIREES " in *" FEUILLE"*) echec "passation.conf porte une clé de feuille de route (FEUILLE, FEUILLE_TAG) : retirée, la feuille de route se verse au registre (AVANCEMENT) ; ses étiquettes restent l'histoire";; esac
case " $RETIREES " in *" OUTILS "*) tolere "forme du dépôt : clé OUTILS" "passation.conf porte OUTILS : clé retirée, les outils vivent dans dev/outils/ ou outils/ ; y déplacer les scripts, puis GIT de passation.conf et chaque renvoi";; esac
[ -n "$AVANCEMENT" ] || echec "AVANCEMENT vide dans passation.conf : registre d'avancement exigé (ex. dev/AVANCEMENT.md, règle « Registre d'avancement » de passation ; une feuille de route s'y verse)"
case "${CONTEXTE#./}" in dev/?*) ;; *) tolere "forme du dépôt : contexte hors de dev/" "contexte $CONTEXTE hors de dev/ : le déplacer dans dev/ (ex. dev/CONTEXTE.md), puis CONTEXTE de passation.conf";; esac
[ -n "$CONTEXTE_MOTIF" ] || echec "CONTEXTE_MOTIF vide dans passation.conf : le contexte et le registre nomment l'étiquette livrée par le motif de passation, 'étiquette **%s**' (valeur par défaut : retirer la clé)"
case "$OUTILS" in dev/outils|outils) ;;
  "") echec "aucun dossier d'outils : les scripts d'outils-versionnement vivent dans dev/outils/ ou outils/";;
  *) tolere "forme du dépôt : dossier d'outils" "outils dans $OUTILS/ : hors de dev/outils/ et outils/ ; y déplacer les scripts (dev/outils/ garde deux niveaux sous la racine), puis GIT de passation.conf, chaque renvoi et les hooks (git config core.hooksPath <dossier>/hooks)";;
esac
# aucun script suivi ne déplace une étiquette (16/11/2026 : « étiquette sans -f » de document-versionne) : gitw.sh refuse
# le geste, mais un script qui tait son échec casserait sans bruit. Hors de tests/ et des copies de gitw.sh. Conception revue
# le 16/11 (décision de l'auteur des outils, « Revoir la conception », après l'arrêt des corrections d'une lecture ligne à ligne) : chaque
# script se lit avec un vrai analyseur, shfmt pour le shell (arbre --to-json : un heredoc ou un calcul ne trompent plus la
# lecture ; le corps d'un heredoc et le texte de -c donnés à un shell se relisent comme du code), ast de Python pour Python
# (liste ["git", …], chaîne passée à os.system ou avec shell=True relue par shfmt). Un script illisible, ou shfmt absent :
# « non lu », jamais un succès (shfmt d'avant 3.14 : lu quand même, avec une ligne « non lu » qui dit ce que ses opérateurs en nombres font manquer). Fonction, pas de heredoc dans $(…) : bash 3.2 de macOS l'y lit mal
scripts_tag_f(){
  $GIT -c core.quotePath=false ls-files -z 2>/dev/null > "$1"
  python3 -I - "$1" <<'PY'
import ast, json, os, re, shutil, subprocess, sys
sys.setrecursionlimit(20000)               # un script très enchaîné (500 « && ») fait une arbre profond
SHFMT = shutil.which("shfmt")
ANCIEN = False
if SHFMT:                                  # shfmt jusqu'à 3.13 écrit les opérateurs de l'arbre en nombres : « | » vaudrait 13 et rien ne serait vu
    try: ANCIEN = json.loads(subprocess.run([SHFMT, "--to-json"], input=b"a | b\n", capture_output=True, timeout=10).stdout)["Stmts"][0]["Cmd"].get("Op") != "|"
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, IndexError, TypeError, AttributeError): ANCIEN = True
SHELLS = {"bash", "sh", "zsh", "dash", "ksh"}
ENVELOPPES = {"env", "command", "exec", "xargs", "sudo", "nice", "time", "nohup", "doas"}
VALEUR = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--config-env", "--exec-path"}
def force(args):                           # arguments de tag : -f, --force, grappe courte qui contient f
    prend = False
    for t in args:
        if prend: prend = False; continue
        if t is None: continue
        if t == "--force": return True
        if t in ("--message", "--file", "--local-user", "--cleanup", "-m", "-F", "-u"): prend = True; continue
        if t.startswith("--"): continue
        if re.fullmatch(r"-[A-Za-z]+", t):
            for i, c in enumerate(t[1:]):
                if c == "f": return True
                if c in "mFu": prend = i == len(t) - 2; break
    return False
def git_ou_shell(t):
    return t is not None and (t == "git" or t.endswith("/git") or t.endswith("gitw.sh") or os.path.basename(t) in SHELLS)
def sans_enveloppe(mots):                  # env -i, sudo -n -u x, xargs -P 4, nice -n 5 … : derrière une enveloppe, la commande
    while mots and mots[0] is not None and os.path.basename(mots[0]) in ENVELOPPES:   # est le premier mot qui est git, gitw.sh
        k = next((i for i, t in enumerate(mots[1:], 1) if git_ou_shell(t) or os.path.basename(t or "") in ENVELOPPES), None)
        mots = mots[k:] if k else []       # ou un shell, quelles que soient les options et leurs valeurs
    return mots
def code_de_c(m):                          # bash -c '<code>' (grappes -ec, -lc ; options avant le premier mot seulement)
    for k, t in enumerate(m[1:], 1):
        if t is None or not t.startswith("-"): return None
        if re.fullmatch(r"-[A-Za-z]*c[A-Za-z]*", t): return m[k + 1] if k + 1 < len(m) else None
    return None
def appel_tag_f(mots):                     # mots : valeurs littérales, None pour une expansion ; vrai pour git … tag -f
    mots = sans_enveloppe(mots)
    if len(mots) > 1 and os.path.basename(mots[0] or "") in SHELLS and (mots[1] is None or mots[1].endswith("gitw.sh")):
        mots = mots[1:]                    # bash outils/gitw.sh tag …, bash "$GITW" tag …
    if not mots: return False
    nom = mots[0]
    if nom is not None and not (nom == "git" or nom.endswith("/git") or nom.endswith("gitw.sh")): return False
    j = 1                                  # options globales et expansions (« "${G[@]}" ») avant « tag »
    while j < len(mots) and (mots[j] is None or mots[j].startswith("-")):
        j += 2 if mots[j] in VALEUR else 1
    return j < len(mots) and mots[j] == "tag" and force(mots[j + 1:])
def litteral(w):                           # valeur d un mot shfmt, None s il porte une expansion
    s = []
    for p in w.get("Parts") or []:
        t = p.get("Type")
        if t in ("Lit", "SglQuoted"): s.append(p.get("Value", ""))
        elif t == "DblQuoted":
            for q in p.get("Parts") or []:
                if q.get("Type") != "Lit": return None
                s.append(q.get("Value", ""))
        else: return None
    return "".join(s)
def arbre(code, dialecte):
    r = subprocess.run([SHFMT, "-ln", dialecte, "--to-json"], input=code.encode("utf-8"), capture_output=True)
    if r.returncode != 0: raise ValueError((r.stderr.decode("utf-8", "replace").strip().splitlines() or ["erreur"])[0])
    return json.loads(r.stdout)
def shell_de(stmt):                        # le shell qui exécute une instruction (sudo bash, bash -s…), ou ""
    cmd = (stmt or {}).get("Cmd") or {}
    if cmd.get("Type") != "CallExpr": return ""
    mots = sans_enveloppe([litteral(w) for w in cmd.get("Args") or []])
    return os.path.basename(mots[0] or "") if mots and os.path.basename(mots[0] or "") in SHELLS else ""
def lignes_shell(code, dialecte, decalage, nonlus, quoi):
    vus = []
    octets = code.encode("utf-8")
    def corps(stmt):                       # heredocs d une instruction, relus comme du code
        for r in stmt.get("Redirs") or []:
            h = r.get("Hdoc")
            if h and h.get("Pos") and h.get("End"):     # corps relu dans le texte source, par ses positions (octets)
                texte = octets[h["Pos"]["Offset"]:h["End"]["Offset"]].decode("utf-8", "replace")
                vus.extend(lignes_shell(texte, "bash", h["Pos"]["Line"] - 1 + decalage, nonlus, quoi))
    def marche(n):
        if isinstance(n, list):
            for x in n: marche(x)
            return
        if not isinstance(n, dict): return
        if n.get("Type") == "CallExpr" and n.get("Args"):
            mots = [litteral(w) for w in n["Args"]]
            ligne = decalage + (n.get("Pos") or {}).get("Line", 1)
            if appel_tag_f(mots): vus.append(ligne)
            m = sans_enveloppe(mots)
            if m and os.path.basename(m[0] or "") in SHELLS and code_de_c(m):
                vus.extend(lignes_shell(code_de_c(m), "bash", ligne - 1, nonlus, quoi))
        if "Cmd" in n and n.get("Redirs") and shell_de(n):     # heredoc donné à un shell : son corps est du code
            corps(n)
        if n.get("Type") == "BinaryCmd" and n.get("Op") in ("|", "|&"):   # cat <<FIN | tee l | bash : heredoc d un étage
            etages = []                    # que lit un shell placé plus loin dans le même tube
            def aplatit(x):
                c = (x or {}).get("Cmd") or {}
                if c.get("Type") == "BinaryCmd" and c.get("Op") in ("|", "|&"): aplatit(c.get("X")); aplatit(c.get("Y"))
                else: etages.append(x or {})
            aplatit(n.get("X")); aplatit(n.get("Y"))
            for i, e in enumerate(etages):
                if any(shell_de(f) for f in etages[i + 1:]): corps(e)
        for k, v in n.items():
            if k != "Pos": marche(v)
    try:
        marche(arbre(code, dialecte))
    except ValueError as e:
        nonlus.append("%s (%s%s)" % (quoi, "code incorporé dès la ligne %d : " % (decalage + 1) if decalage else "", str(e)[:80]))
    return vus
def texte_py(a):                           # chaîne de shell écrite en Python : littérale, concaténée ou f-string ; une part
    if isinstance(a, ast.Constant) and isinstance(a.value, str): return a.value   # non littérale devient le mot VAR
    if isinstance(a, ast.JoinedStr): return "".join(v.value if isinstance(v, ast.Constant) else "VAR" for v in a.values)
    if isinstance(a, ast.BinOp) and isinstance(a.op, ast.Add):
        g, d = texte_py(a.left), texte_py(a.right)
        return None if g is None and d is None else (g or "VAR") + (d or "VAR")
    return None
def lignes_py(code, nonlus, quoi):
    vus = []
    def shell_txt(t, ligne):
        if SHFMT: vus.extend(lignes_shell(t, "bash", ligne - 1, nonlus, quoi))
        else: nonlus.append(quoi + " (chaîne de shell, shfmt absent)")
    for n in ast.walk(ast.parse(code)):
        # toute liste littérale qui écrit une commande git … tag -f (rangée dans une variable, passée en args=…)
        if isinstance(n, (ast.List, ast.Tuple)) and n.elts:
            mots = [e.value if isinstance(e, ast.Constant) and isinstance(e.value, str) else None for e in n.elts]
            if appel_tag_f(mots): vus.append(n.lineno)
            m = sans_enveloppe(mots)       # ["bash", "-c", "<code>"]
            if m and os.path.basename(m[0] or "") in SHELLS and code_de_c(m): shell_txt(code_de_c(m), n.lineno)
        if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute) and n.func.attr == "split" \
                and isinstance(n.func.value, ast.Constant) and isinstance(n.func.value.value, str):   # "git tag -f x".split()
            if appel_tag_f(n.func.value.value.split()): vus.append(n.lineno)
        if isinstance(n, ast.Call) and n.args:
            f = n.func; nom = f.attr if isinstance(f, ast.Attribute) else getattr(f, "id", "")
            shell = any(k.arg == "shell" and isinstance(k.value, ast.Constant) and k.value.value is True for k in n.keywords)
            if nom in ("system", "popen", "getoutput", "getstatusoutput") or shell:
                t = texte_py(n.args[0])
                if t: shell_txt(t, n.lineno)
    return vus
vus, nonlus = [], []
if ANCIEN: nonlus.append("shfmt trop ancien (< 3.14 : opérateurs de l'arbre en nombres, tubes et redirections non lus ; brew upgrade shfmt)")
for f in open(sys.argv[1], "rb").read().decode("utf-8", "replace").split("\0"):
    if not f or f.startswith("tests/") or os.path.basename(f) == "gitw.sh" or not os.path.isfile(f):
        continue
    try:
        brut = open(f, "rb").read()
    except OSError as e:
        nonlus.append("%s (%s)" % (f, e.strerror)); continue
    try: txt = brut.decode("utf-8")
    except UnicodeDecodeError: txt = brut.decode("latin-1")   # un script qui n est pas en UTF-8 se lit quand même
    premiere = txt.split("\n", 1)[0]
    py = f.endswith(".py") or (premiere.startswith("#!") and "python" in premiere)
    shebang_shell = premiere.startswith("#!") and re.search(r"\b(ba|z|da|k)?sh\b", premiere)
    if not (py or f.endswith((".sh", ".bash", ".zsh", ".command")) or shebang_shell):
        continue                           # autre interpréteur (node, ruby, perl…) : hors de la lecture
    try:
        if py: l = lignes_py(txt, nonlus, f)
        elif not SHFMT: nonlus.append(f); continue
        else: l = lignes_shell(txt, "zsh" if f.endswith(".zsh") or "zsh" in premiere else "bash", 0, nonlus, f)
    except (SyntaxError, ValueError, RecursionError, json.JSONDecodeError) as e:
        nonlus.append("%s (%s)" % (f, (str(e) or type(e).__name__)[:80])); continue
    vus.extend("%s:%d" % (f, x) for x in sorted(set(l)))
print("vu\t" + " ".join(vus))
print("nonlu\t" + ("shfmt absent (brew install shfmt) : " if not SHFMT and nonlus else "") + " ; ".join(nonlus[:8]) + (" (+%d)" % (len(nonlus) - 8) if len(nonlus) > 8 else ""))
PY
}
SF_LISTE=$(mktemp); SF=$(scripts_tag_f "$SF_LISTE"); rm -f "$SF_LISTE"
SCRIPTS_F=$(printf '%s\n' "$SF" | sed -n 's/^vu	//p'); SF_NONLU=$(printf '%s\n' "$SF" | sed -n 's/^nonlu	//p')
if [ -z "$SF" ]; then printf '! scripts qui déplacent une étiquette : contrôle en erreur (python3) : ce n'"'"'est pas un succès\n'
elif [ -n "$SCRIPTS_F" ]; then echec "script(s) qui déplacent une étiquette (tag -f ou --force, que gitw.sh refuse) : $SCRIPTS_F ; poser une étiquette neuve sans -f (supprimer puis recréer, ou le numéro suivant)"
elif [ -z "$SF_NONLU" ]; then ok "aucun script suivi ne déplace une étiquette"; fi
[ -n "$SF_NONLU" ] && printf '! scripts non lus par le contrôle des étiquettes déplacées (ce n'"'"'est pas un succès) : %s\n' "$SF_NONLU"
# relevé des refus de tag -f (17/11/2026, décision de l'auteur des outils du 16/11 « Livrer avec relevé ») : le détecteur ci-dessus devine dans
# le code, le journal des contrôles de ce Mac garde l'effet : chaque refus de tag -f par gitw.sh y laisse une ligne (raison
# « tag -f », « refus » avant le 17/11). Ceux du projet depuis sa dernière étiquette se disent, quelle que soit la forme de
# l'appel ; constat (décision 3 du lot IR : le journal vit sur la machine), jamais un succès s'il n'a pas pu être lu
# départ : la création de l'étiquette réelle la plus récente des livrables (ou des documents) ; une étiquette légère, sans
# date de création, prend celle de son commit
RJ="${XDG_STATE_HOME:-$HOME/.local/state}/gardes/gardes.tsv"; RT=""; R0=0
RP=""; for L in $LIVRABLES; do RP="$RP ${L%%:*}"; done; [ -n "$DOCS" ] && RP="$RP v"
for p in $RP; do
  t=$(precedente "$p"); [ -n "$t" ] || continue
  d=$($GIT for-each-ref --format='%(taggerdate:unix)' "refs/tags/$t" 2>/dev/null); [ -n "$d" ] || d=$($GIT log -1 --format=%ct "$t" 2>/dev/null || echo 0)
  [ "${d:-0}" -gt "$R0" ] 2>/dev/null && { R0="$d"; RT="$t"; }
done
if [ ! -r "$RJ" ]; then printf '! relevé des refus de tag -f non joué : journal des contrôles absent ou illisible (%s) : ce n'"'"'est pas un succès\n' "$RJ"
elif RR=$(RJ="$RJ" R0="$R0" RAC="$RACINE" python3 -I -c '
import calendar, os, time
vus = []
for l in open(os.environ["RJ"], encoding="utf-8", errors="replace"):
    c = l.rstrip("\n").split("\t")
    if len(c) < 7 or c[1] != "script" or c[2] != "gitw.sh tag" or c[3] != "1" or c[5] not in ("tag -f", "refus"): continue
    if os.path.realpath(c[6]) != os.path.realpath(os.environ["RAC"]): continue
    try: t = calendar.timegm(time.strptime(c[0], "%Y-%m-%dT%H:%M:%SZ"))
    except ValueError: continue
    if t >= int(os.environ["R0"] or 0): vus.append(t)
vus.sort()
print(len(vus), ", ".join(time.strftime("%d/%m/%Y %H:%M", time.localtime(t)) for t in vus[-5:]))' 2>/dev/null); then
  if [ "${RR%% *}" -gt 0 ] 2>/dev/null; then
    printf '! refus de tag -f par gitw.sh relevés au journal de ce Mac depuis %s (constat) : %s, dont le(s) dernier(s) le %s (heure de ce Mac) : un script ou une commande a voulu déplacer une étiquette ; chercher lequel, même si le contrôle des scripts ne voit rien\n' "${RT:-le début du journal}" "${RR%% *}" "${RR#* }"
  else ok "aucun refus de tag -f relevé au journal de ce Mac depuis ${RT:-le début du journal}"; fi
else printf '! relevé des refus de tag -f : lecture du journal en erreur (python3) : ce n'"'"'est pas un succès\n'; fi

# ---------- dépôt ----------
if [ -n "$($GIT status --short 2>/dev/null)" ]; then
  echec "fichiers non commités :"; $GIT status --short 2>/dev/null | sed 's/^/    /'
else ok "dépôt propre"; fi
Z=$(find . -path ./.git -prune -o -type d -name _to_delete -print 2>/dev/null | while read -r z; do [ -n "$(ls -A "$z" 2>/dev/null)" ] && echo "$z"; done)
[ -n "$Z" ] && echec "à jeter, oublié : $Z (à vider par l'utilisateur)" || ok "aucun _to_delete/ en attente"
# contrôle de reprise du projet (REPRISE, 04/11/2026) : il dit un geste à faire avant le lot, jamais un défaut de livraison
if [ -n "$REPRISE" ] && [ $SANS_RESEAU -eq 1 ]; then note "reprise ($REPRISE) : non lancée (--sans-reseau)"
elif [ -n "$REPRISE" ]; then
  SR=$(bash -c "$REPRISE" 2>&1); CR=$?
  [ -n "$SR" ] && printf '%s\n' "$SR" | sed 's/^/    /'
  case "$CR" in 0) QUOI="à jour";; 1) QUOI="geste dû, à faire avant le lot (sortie ci-dessus)";; *) QUOI="contrôle impossible (code $CR) : à réparer";; esac
  if [ "$CR" -eq 0 ]; then ok "reprise ($REPRISE) : $QUOI"
  elif [ $STRICT -eq 1 ]; then echo "! reprise ($REPRISE) : $QUOI ; sans effet sur la livraison"
  else echec "reprise ($REPRISE) : $QUOI"; fi
fi
# npm trop ancien (29/12/2026) : avant la 11.10, npm ignore sans le dire min-release-age, le délai d'attente des versions neuves
NPM_V=$(npm --version 2>/dev/null)
if [[ "$NPM_V" =~ ^([0-9]+)\.([0-9]+)\. ]] && [ $((10#${BASH_REMATCH[1]} * 1000 + 10#${BASH_REMATCH[2]})) -lt 11010 ]; then
  echo "! npm $NPM_V : il ignore le délai d'attente des versions neuves (respecté depuis npm 11.10) ; le mettre à jour (session en ligne : dans le script de l'environnement)"; fi
# fermetures en retard (18/12/2026) : lignes que les PR des produits de PRODUITS nomment closes, encore ouvertes ici ;
# listées seulement (échec sans --strict, « ! » sous --strict, comme REPRISE), le geste est passation.sh --fermer
if [ -n "$PRODUITS" ] && [ -n "$AVANCEMENT" ]; then
  produits_recuperer
  S=$(registre fermer lister) || echec "fermetures depuis PRODUITS : contrôle en erreur (python3)"; rendre "$S"
fi
# compagnon d'un produit public (19/12/2026) : contexte et registre annoncent la version que le CHANGELOG.md du
# produit ouvre (CONTEXTE_MOTIF) ; une version plus haute est admise (notes en avance sur une PR du produit pas encore
# fusionnée), avec une note ; plus basse ou absente : échec. La carte des fichiers lit aussi ses fichiers (fichiers_suivis)
COMPAGNON_GIT=""
if [ -n "$COMPAGNON_DE" ]; then
  if ! [[ $COMPAGNON_DE =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || [[ $COMPAGNON_DE == *..* ]] || [[ $COMPAGNON_DE == *" "* ]]; then
    echec "COMPAGNON_DE : « $COMPAGNON_DE » n'est pas un seul dépôt de la forme owner/nom"
  else
    produits_recuperer
    COMPAGNON_GIT="$PRODUITS_GIT/$COMPAGNON_DE.git"
    if ! git --git-dir="$COMPAGNON_GIT" rev-parse -q --verify refs/heads/defaut >/dev/null 2>&1; then
      echo "! COMPAGNON_DE : $COMPAGNON_DE jamais récupéré (nom, réseau ou accès) : version et fichiers du produit non contrôlés"; COMPAGNON_GIT=""
    else
      S=$(git --git-dir="$COMPAGNON_GIT" show refs/heads/defaut:CHANGELOG.md 2>/dev/null | PROD="$COMPAGNON_DE" MOTIF="$CONTEXTE_MOTIF" \
        CTX="$CONTEXTE" AV="$AVANCEMENT" AR="$ARCHIVE_AVANCEMENT" python3 -I -c '
import os, re, sys
E = lambda k: os.environ.get(k, "")
prod, motif = E("PROD"), E("MOTIF") or "%s"
m = re.search(r"^## v(\d+\.\d+\.\d+)\b", sys.stdin.read(), re.M)
if not m:
    print("ko\t" + prod + " : aucune version « ## vX.Y.Z » en tête de son CHANGELOG.md : version et statuts non contrôlés"); sys.exit(0)
v = m.group(1)
cle = lambda s: tuple(int(x) for x in (s.split(".") + ["0", "0"])[:3])
x, y, z = cle(v)
suivantes = {(x, y, z + 1), (x, y + 1, 0), (x + 1, 0, 0)}   # les seules versions que la prochaine PR du produit peut ouvrir
def lire(f):
    try:
        return open(f, encoding="utf-8").read() if f else None
    except OSError:
        return None
a, _, b = motif.partition("%s")
expr = re.compile(re.escape(a) + r"v(\d+\.\d+\.\d+)" + re.escape(b))
for f in (E("CTX"), E("AV")):
    t = lire(f)
    if t is None:
        continue
    vus = expr.findall(t)
    if not vus:
        print("ko\t%s : aucune version annoncée (« %s ») ; le produit %s est en v%s" % (f, motif % ("v" + v), prod, v)); continue
    w = vus[0]
    if cle(w) == cle(v):
        print("ok\t%s à jour de v%s, version du produit %s" % (f, v, prod))
    elif cle(w) in suivantes:
        print("note\t%s annonce v%s, version suivante du produit %s (v%s) : notes en avance sur une PR du produit à fusionner" % (f, w, prod, v))
    elif cle(w) > cle(v):
        print("ko\t%s annonce v%s, que la prochaine version du produit %s (après v%s) ne peut pas être" % (f, w, prod, v))
    else:
        print("ko\t%s annonce v%s, en dessous de la version du produit %s (v%s) : statuts et contexte à mettre à jour" % (f, w, prod, v))
# statuts lus contre la version du produit (contrôles repris du test du produit public) : dernière cellule de chaque ligne
CLOS = re.compile(r"(fait|abandonné|fusionné)(\s|$)", re.I)
cellules = lambda l: [c.strip() for c in re.sub(r"^\||\|\s*$", "", l.replace("\\|", "\0")).split("|")]
def lignes(t):                             # (ID, statut, tête du statut) ; colonne « Statut » de l en-tête, sinon la dernière
    col = -1
    for l in (t or "").split("\n"):
        if re.match(r"^\|\s*ID\s*\|", l):
            en = [c.lower() for c in cellules(l)]
            col = en.index("statut") if "statut" in en else -1
        elif re.match(r"^\|\s*[A-Z][A-Z0-9]*-\d+\s*\|", l):
            cs = cellules(l)
            st = (cs[col] if -len(cs) <= col < len(cs) else cs[-1]).replace("\0", "|")
            yield cs[0], st, st.split(" : ")[0]
ouv, arc = list(lignes(lire(E("AV")))), list(lignes(lire(E("AR"))))
vers = lambda h: [w for w in re.findall(r"\bv(\d+\.\d+(?:\.\d+)?)\b", h)]
pas_clos = [i for i, st, h in arc if not CLOS.match(h)]
if pas_clos:
    print("ko\t%s : ligne(s) non closes (fait, abandonné ou fusionné) dans l archive : %s ; les remettre au registre" % (E("AR"), ", ".join(pas_clos)))
encours = [i for i, st, h in ouv + arc if re.match(r"en cours\b", h, re.I) and any(cle(w) <= cle(v) for w in vers(h))]
if encours:
    print("ko\tligne(s) « en cours » pour une version déjà publiée par %s (v%s) : %s ; les clore (fait, abandonné ou fusionné)" % (prod, v, ", ".join(encours)))
avance = [i for i, st, h in ouv + arc if re.match(r"fait\b", h, re.I) and any(cle(w) > cle(v) and cle(w) not in suivantes for w in vers(h))]
if avance:
    print("ko\tligne(s) « fait » dans une version que %s n a pas publiée et que sa prochaine ne peut pas être (v%s) : %s" % (prod, v, ", ".join(avance)))
if (ouv or arc) and not (pas_clos or encours or avance):
    print("ok\tstatuts du registre et de l archive cohérents avec v%s de %s (archive close, aucune « en cours » d une version publiée, aucun « fait » au-delà de la suivante)" % (v, prod))
') || echec "COMPAGNON_DE : contrôle de version en erreur (python3)"
      rendre "$S"
    fi
  fi
fi
fichiers_suivis(){              # fichiers suivis de ce dépôt, puis ceux du produit de COMPAGNON_DE (séparés par NUL)
  $GIT ls-files -z 2>/dev/null
  [ -n "$COMPAGNON_GIT" ] && git --git-dir="$COMPAGNON_GIT" ls-tree -r -z --name-only refs/heads/defaut 2>/dev/null
  return 0
}

# longueur de l entrée de la dernière étiquette et des synthèses de série (08/10/2026) : les entrées passées ne
# sont jamais réécrites, les synthèses sont tenues à jour en place
longueurs(){
  J="$1" T="$2" JM="$JOURNAL_MAX" SM="$SYNTHESE_MAX" python3 - <<'PY' || ko=1
import os, re, sys
j, t = os.environ["J"], os.environ["T"]
try:
    jm, sm = int(os.environ["JM"] or 0), int(os.environ["SM"] or 0)
    if jm < 0 or sm < 0:
        raise ValueError
except ValueError:
    print("✗ JOURNAL_MAX ou SYNTHESE_MAX de passation.conf non numérique ou négatif : " + os.environ["JM"] + ", " + os.environ["SM"])
    sys.exit(1)
txt = open(j, encoding="utf-8").read()
ko = 0
if jm:
    m = re.search(r"^#{2,3} \[?" + re.escape(t) + r"(?![\w.])[^\n]*\n(.*?)(?=^#{1,2} |\Z)", txt, re.M | re.S)
    n = len(" ".join(m.group(1).split())) if m else None
    if n is None:
        print(f"· {j} : entrée de {t} introuvable (titre « ## {t} … ») : longueur non contrôlée")
    elif n > jm:
        print(f"✗ {j} : entrée de {t} trop longue ({n} caractères, au plus {jm} : deux phrases, le détail va au contexte ou au cahier du lot ; JOURNAL_MAX)"); ko = 1
    else:
        print(f"✓ {j} : entrée de {t} en {n} caractères (au plus {jm})")
if sm:
    longues = [(m.group(1), len(" ".join(m.group(2).split()))) for m in re.finditer(r"^# (\S+)\.x\s*[—–-]\s*(.+)$", txt, re.M)]
    trop = [f"{s}.x ({n})" for s, n in longues if n > sm]
    if trop:
        print(f"✗ {j} : synthèse de série trop longue, au plus {sm} caractères (une ou deux phrases ; SYNTHESE_MAX) : " + ", ".join(trop)); ko = 1
    elif longues:
        print(f"✓ {j} : {len(longues)} synthèse(s) de série, au plus {sm} caractères")
sys.exit(ko)
PY
}
# CHANGELOG que tient changie (modèle « D » de document-versionne, 15/12/2026) : `changie merge` le réécrit en entier
# depuis `.changes/` et efface la ligne de synthèse de série, dont tient lieu la première phrase de l'entrée vN.0.0. Config suivie
# par git, `.changie.yaml` puis `.changie.yml` (ordre de changie) ; fichiers tenus : les `changelog` de ses `projects` s'il en a
# (changie n'écrit alors qu'eux), sinon son `changelogPath`
CHANGIE_CONF=""; for c in .changie.yaml .changie.yml; do $GIT ls-files --error-unmatch -- "$c" >/dev/null 2>&1 && { CHANGIE_CONF="$c"; break; }; done
CHANGIE_LOGS=""; [ -n "$CHANGIE_CONF" ] && CHANGIE_LOGS=$(awk '/^[^[:space:]#-]/ { sec = $0; sub(/:.*/, "", sec) }
  /^changelogPath:/ { r = $0; sub(/^changelogPath:[[:space:]]*/, "", r) }
  sec == "projects" && /^[[:space:]-]+changelog:/ { v = $0; sub(/^[[:space:]-]+changelog:[[:space:]]*/, "", v); print v; np++ }
  END { if (!np && r != "") print r }' "$CHANGIE_CONF" | sed -e 's/[[:space:]]#.*$//' -e 's/[[:space:]]*$//' -e "s/^[\"']//" -e "s/[\"']\$//" -e 's#^\./##')
ETIQ=""
for L in $LIVRABLES; do
  IFS=: read -r pref journal version <<<"$L"
  T=$(derniere_liv "$pref"); ETIQ="$ETIQ $T"
  [ -z "$T" ] && { echec "aucune étiquette $pref*"; continue; }
  # le CHANGELOG d'un livrable est un fichier écrit et suivi (16/11/2026) : un fichier généré (journal-data.js) ou non
  # suivi par git n'en tient pas lieu, l'entrée y est écrite d'abord (document-versionne)
  if [ -n "$journal" ] && { [ "$(basename "$journal")" = journal-data.js ] || ! $GIT ls-files --error-unmatch -- "$journal" >/dev/null 2>&1; }; then
    echec "$journal comme CHANGELOG de $pref : fichier généré ou non suivi par git ; LIVRABLES vers le CHANGELOG.md suivi, qui reçoit l'entrée de chaque version"; journal=""
  fi
  [ -n "$journal" ] && { grep -q "$T" "$journal" 2>/dev/null && ok "$journal mentionne $T" || echec "$journal ne mentionne pas $T"; }
  [ -n "$journal" ] && [ -f "$journal" ] && longueurs "$journal" "$T"
  # une synthèse de série « # <préfixe>N.x — … » par majeure étiquetée du livrable (16/11/2026, document-versionne) ; les
  # synthèses se récrivent en place, elles ne sont pas figées ; sauf dans un CHANGELOG que tient changie (CHANGIE_LOGS, plus haut)
  if [ -n "$journal" ] && [ -n "$CHANGIE_LOGS" ] && printf '%s\n' "$CHANGIE_LOGS" | grep -qxF -- "${journal#./}"; then
    note "$journal : tenu par changie ($CHANGIE_CONF, modèle « D ») : synthèse de série non exigée, première phrase de l'entrée vN.0.0"
  elif [ -n "$journal" ] && [ -f "$journal" ]; then
    MAJS=$( { $GIT tag -l "$pref*" 2>/dev/null; [ -n "$CANDIDAT" ] && printf '%s\n' "$CANDIDAT"; } | PREF="$pref" python3 -I -c '
import os, re, sys
p = re.escape(os.environ["PREF"])
print(" ".join(sorted({m.group(1) for l in sys.stdin if (m := re.fullmatch(p + r"(\d+)\.\d+(?:\.\d+)?", l.strip()))}, key=int)))')
    MANQ=""; for n in $MAJS; do grep -qE "^# $(printf '%s' "$pref" | sed 's/[.[\*^$]/\\&/g')$n\.x[[:space:]]*(—|–|-)" "$journal" || MANQ="$MANQ $pref$n.x"; done
    if [ -n "$MANQ" ]; then echec "$journal : synthèse de série absente pour$MANQ (une ligne « # ${pref}N.x — … » par majeure étiquetée, document-versionne)"
    elif [ -n "$MAJS" ]; then ok "$journal : une synthèse de série par majeure ($(printf '%s' "$MAJS" | wc -w | tr -d ' '))"; fi
  fi
  [ -n "$version" ] && { grep -q "$T" "$version" 2>/dev/null && ok "$version porte $T" || echec "$version ne porte pas $T"; }
  M="$T"; [ -n "$CONTEXTE_MOTIF" ] && M="$(printf "$CONTEXTE_MOTIF" "$T")"
  grep -qF -- "$M" "$CONTEXTE" 2>/dev/null && ok "$CONTEXTE à jour de $T (« $M »)" || echec "$CONTEXTE n'annonce pas « $M » — le mettre à jour en place puis le recopier dans le projet Claude"
done
# documents web (DOCS) : étiquettes vX.Y de document-versionne, contrôlés même sans LIVRABLES
if [ -n "$DOCS" ]; then
  T=""; [[ "$CANDIDAT" =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && T="$CANDIDAT"
  [ -n "$T" ] || T=$($GIT tag -l 'v[0-9]*' --sort=-v:refname 2>/dev/null | grep -E '^v[0-9]+\.[0-9]+(\.[0-9]+)?$' | head -1)
  if [ -z "$T" ]; then echec "aucune étiquette vX.Y pour les documents : $DOCS"
  else
    case " $ETIQ " in *" $T "*) ;; *) ETIQ="$ETIQ $T"
      M="$T"; [ -n "$CONTEXTE_MOTIF" ] && M="$(printf "$CONTEXTE_MOTIF" "$T")"
      grep -qF -- "$M" "$CONTEXTE" 2>/dev/null && ok "$CONTEXTE à jour de $T (« $M »)" || echec "$CONTEXTE n'annonce pas « $M » — le mettre à jour en place puis le recopier dans le projet Claude";;
    esac
    for D in $DOCS; do
      if $GIT diff --quiet "$(rev "$T")" HEAD -- "$D" 2>/dev/null && $GIT diff --quiet HEAD -- "$D" 2>/dev/null; then ok "$D identique à l'étiquette $T"
      else echec "$D a changé depuis $T : étiqueter la livraison"; fi
      [ -f "$(dirname "$D")/journal.html" ] || echec "$(dirname "$D")/journal.html absent"
      J="$(dirname "$D")/journal-data.js"
      if [ ! -f "$J" ]; then echec "$J absent : journal-build.sh $D"
      elif [ "$T" = "$CANDIDAT" ]; then note "$J : régénéré après l'étiquette $T (journal-build.sh $D), contrôlé au passage suivant"
      elif ! grep -q "\"tag\": *\"$T\"" "$J"; then echec "$J n'embarque pas $T : régénérer après l'étiquette"
      elif [ "$(stat -c %Y "$J" 2>/dev/null || stat -f %m "$J")" -lt "$($GIT log -1 --format=%ct "$(rev "$T")")" ]; then echec "$J antérieur à $T : régénérer"
      else ok "$J régénéré après $T"; fi
    done
  fi
fi
if [ -n "$AVANCEMENT" ]; then
  if [ ! -f "$AVANCEMENT" ]; then echec "$AVANCEMENT absent (registre d'avancement)"
  else
    for T in $ETIQ; do
      M="$T"; [ -n "$CONTEXTE_MOTIF" ] && M="$(printf "$CONTEXTE_MOTIF" "$T")"
      grep -qF -- "$M" "$AVANCEMENT" && ok "$AVANCEMENT à jour de $T" || echec "$AVANCEMENT n'annonce pas « $M » : statuts et lignes à mettre à jour"
    done
    # identifiants uniques sur le registre et son archive (ARCHIVE_AVANCEMENT, 06/10/2026)
    A=""; if [ -n "$ARCHIVE_AVANCEMENT" ]; then [ -f "$ARCHIVE_AVANCEMENT" ] && A="$ARCHIVE_AVANCEMENT" || echec "$ARCHIVE_AVANCEMENT absent (archive du registre, ARCHIVE_AVANCEMENT)"; fi
    D=$(grep -hoE "$ID_LIGNE" "$AVANCEMENT" ${A:+"$A"} | sort | uniq -d | tr -d '| ' | tr '\n' ' ')
    N="$(grep -cE "$ID_LIGNE" "$AVANCEMENT") lignes"; [ -n "$A" ] && N="$N, $A : $(grep -cE "$ID_LIGNE" "$A") lignes"
    [ -n "$D" ] && echec "$AVANCEMENT${A:+ et $A} : identifiants en double : $D" || ok "$AVANCEMENT : $N, identifiants uniques"
    L=$(grep -nE '^#+ *(Reporté|Prochaines étapes|À faire|A faire|Feuille de route|TODO)' "$CONTEXTE" 2>/dev/null | head -3 | tr '\n' ' ')
    [ -n "$L" ] && echec "$CONTEXTE tient encore une liste à faire ($L) : la reporter dans $AVANCEMENT" || ok "$CONTEXTE sans liste à faire (source unique : $AVANCEMENT)"
    # aucune liste à faire concurrente (02/10/2026) : ni case à cocher ni consigne de relecture d'un fichier hors du registre
    # (script python entre apostrophes : n'y écrire aucune apostrophe)
    L=$($GIT ls-files -z 2>/dev/null | AVANCEMENT="$AVANCEMENT" ARCHIVE="$ARCHIVE_AVANCEMENT" LISTES_PERMISES="$LISTES_PERMISES" python3 -c '
import os, re, sys
garde = {os.environ["AVANCEMENT"], os.environ["ARCHIVE"], *os.environ["LISTES_PERMISES"].split()}
case = re.compile(r"^\s*[-*] \[[ xX]\]")
relit = re.compile("relit" + " ce fichier")          # écrit en deux morceaux : ce script est lui-même versionné
cite = re.compile("«[^»]*relit" + " ce fichier[^«]*»")  # une citation entre guillemets n est pas une consigne
vus = []
for f in sys.stdin.buffer.read().decode("utf-8", "replace").split("\0"):
    if not f or f in garde or not os.path.isfile(f):
        continue
    b = open(f, "rb").read()
    if b"\0" in b[:8192]:
        continue
    try:
        t = b.decode("utf-8")
    except UnicodeDecodeError:
        continue
    for n, l in enumerate(t.split("\n"), 1):
        if case.match(l) or (relit.search(l) and not cite.search(l)):
            vus.append(f"{f}:{n}")
print(" ".join(vus[:5]) + (f" (+{len(vus) - 5})" if len(vus) > 5 else ""), end=" " if vus else "")
'); rc=$?
    if [ $rc -ne 0 ]; then echec "contrôle des listes à faire hors de $AVANCEMENT en erreur (python3, code $rc)"
    elif [ -n "$L" ]; then echec "liste à faire hors de $AVANCEMENT (case à cocher ou consigne de relecture) : $L— la reporter dans le registre, ou LISTES_PERMISES"
    else ok "aucune liste à faire hors de $AVANCEMENT"; fi
    # statut de chaque lot (règle « Statut d'un lot » de passation, 10/10/2026) : premier mot lu par la vue
    # (script python entre apostrophes : n y écrire aucune apostrophe)
    L=$(AVANCEMENT="$AVANCEMENT" python3 -c '
import os, re
ok = re.compile(r"(proposé|à cadrer|préparé|en cours \(\d{2}/\d{2} \d{2}:\d{2}\)|reste\b|fait (v\d+\.\d+(?:\.\d+)?|\d{2}/\d{2})|abandonné)")
fautifs, entete = [], None
for l in open(os.environ["AVANCEMENT"], encoding="utf-8").read().splitlines():
    if not l.startswith("|"):
        entete = None; continue
    c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip().strip("|"))]
    if entete is None:
        entete = c if c and c[0] == "Lot" else []; continue
    if not entete or re.fullmatch(r"[-: |]+", l.strip()): continue
    i = next((k for k, n in enumerate(entete) if n.lower().startswith("statut")), len(entete) - 1)
    st = c[i] if i < len(c) else ""
    if not ok.match(st): fautifs.append("%s (« %s »)" % (c[0], st[:30]))
print(" ".join(fautifs), end=" " if fautifs else "")
'); rc=$?
    if [ $rc -ne 0 ]; then echec "contrôle des statuts de lots de $AVANCEMENT en erreur (python3, code $rc)"
    elif [ -n "$L" ]; then echec "statut de lot hors des mots de passation (proposé, à cadrer, préparé, en cours (JJ/MM HH:MM), reste, fait vX.Y, vX.Y.Z ou JJ/MM, abandonné) : $L"
    else ok "$AVANCEMENT : statuts des lots conformes"; fi
    # forme des lignes (16/11/2026) : chaque ligne d'une table à identifiants du registre et de son archive a autant de
    # cellules que son en-tête (une barre verticale dans un texte s'écrit \|, sans quoi elle coupe la cellule)
    L=$(colonnes_registre "$AVANCEMENT" ${A:+"$A"}); rc=$?
    if [ $rc -ne 0 ]; then echec "contrôle des colonnes du registre en erreur (python3, code $rc)"
    elif [ -n "$L" ]; then tolere "colonnes du registre" "ligne(s) du registre dont le nombre de cellules diffère de l'en-tête : $L (une barre verticale dans un texte s'écrit \\|)"
    else ok "$AVANCEMENT${A:+ et $A} : chaque ligne a les colonnes de son en-tête"; fi
    # statut d'une ligne (16/11/2026, décision de l'auteur des outils « Bloquant, avec migration ») : il commence par un mot que lit
    # la vue d'avancement, ou contient « attente » ; l'archive garde sa règle des trois mots de clôture ; une ligne hors
    # règle se migre en ajoutant le mot en tête, le reste du texte inchangé
    L=$(statut_lignes "$AVANCEMENT"); rc=$?
    if [ $rc -ne 0 ]; then echec "contrôle du statut des lignes de $AVANCEMENT en erreur (python3, code $rc)"
    elif [ -n "$L" ]; then tolere "statut des lignes du registre" "statut de ligne hors des mots que lit la vue (ouvert, en cours, à …, veille, conditionnel, fait, livré, abandonné, fusionné, remplacé, décidé, clos, tranché, ou « attente » dans le texte) : $L — ajouter le mot en tête, sans toucher au reste"
    else ok "$AVANCEMENT : statut de chaque ligne lisible par la vue"; fi
    # convention des Items (16/11/2026, décision de l'auteur des outils, choix 2 : tous les projets à registre ; un écart d'un autre
    # projet est une mise en conformité)
    S=$(registre items) || echec "contrôle de la convention des Items en erreur (python3)"; rendre "$S"
    # lignes closes restées au registre (règle « Une ligne ne disparaît jamais », 05/12/2026) : avec ARCHIVE_AVANCEMENT,
    # une ligne fait, abandonnée ou fusionnée descend dans l archive par le commit qui la ferme, sauf tant que son lot
    # (colonne Lot) est encore ouvert dans la table des lots ; sans table des lots, chaque demande tient lieu de lot
    # (script python entre apostrophes : n y écrire aucune apostrophe)
    if [ -n "$ARCHIVE_AVANCEMENT" ]; then
      L=$(AVANCEMENT="$AVANCEMENT" python3 -c '
import os, re
clos = re.compile(r"(fait\b|abandonné|fusionné)")
cel = lambda l: [x.strip() for x in re.split(r"(?<!\\)\|", l.strip().strip("|"))]
cle = lambda x: (re.split(r"[\s·,]+", x.strip("* "), maxsplit=1) + [""])[0].strip("*")
lignes = open(os.environ["AVANCEMENT"], encoding="utf-8").read().splitlines()
lots, ent = {}, None
for l in lignes:
    if not l.startswith("|"):
        ent = None; continue
    c = cel(l)
    if ent is None:
        ent = [x.lower() for x in c]; continue
    if re.fullmatch(r"[-: |]+", l.strip()): continue
    if ent and ent[0] == "lot":
        i = next((k for k, n in enumerate(ent) if n.startswith("statut")), len(ent) - 1)
        lots[cle(c[0])] = c[i] if i < len(c) else ""
fautives, ent = [], None
for l in lignes:
    if not l.startswith("|"):
        ent = None; continue
    c = cel(l)
    if ent is None:
        ent = [x.lower() for x in c]; continue
    if re.fullmatch(r"[-: |]+", l.strip()) or not ent or ent[0] != "id": continue
    i = next((k for k, n in enumerate(ent) if n.startswith("statut")), len(ent) - 1)
    st = c[i] if i < len(c) else ""
    if not clos.match(st): continue
    j = next((k for k, n in enumerate(ent) if n == "lot"), None)
    lot = c[j] if j is not None and j < len(c) else ""
    if cle(lot) in lots and not clos.match(lots[cle(lot)]): continue
    fautives.append(c[0])
print(" ".join(fautives), end="")
'); rc=$?
      if [ $rc -ne 0 ]; then echec "contrôle des lignes closes de $AVANCEMENT en erreur (python3, code $rc)"
      elif [ -n "$L" ]; then
        N=$(echo $L | wc -w); [ "$N" -gt 15 ] && L="$(echo $L | cut -d' ' -f1-15) (+$((N - 15)))"
        echec "$AVANCEMENT : $N lignes closes restées au registre (sans lot, lot clos ou absent de la table des lots) : $L ; les descendre en tête de $ARCHIVE_AVANCEMENT dans le commit qui les ferme"
      else ok "$AVANCEMENT : aucune ligne close hors d'un lot ouvert"; fi
    else echo "! ARCHIVE_AVANCEMENT non déclarée dans passation.conf : lignes closes du registre non contrôlées"
    fi
    S=$(registre preuves) || echec "contrôle des preuves des lignes closes en erreur (python3)"; rendre "$S"   # geste 2 (lot GR)
    S=$(registre genres) || echec "contrôle de la colonne Genre en erreur (python3)"; rendre "$S"           # geste 5 (lot GR)
    S=$(registre longueurs) || echec "contrôle de la longueur des statuts en erreur (python3)"; rendre "$S"   # geste 1 (lot GR)
    case "${LIGNE_MAX:-0}" in 0) ;; *) note "LIGNE_MAX n est plus lu (lot GR, 17/12/2026 : la borne porte sur le statut seul, STATUT_SIGNAL et STATUT_MAX) : le retirer de passation.conf";; esac
    # carte des fichiers (02/10/2026) : chaque fichier versionné y a un rôle (chemin, dossier finissant par /, ou motif *)
    # (script python entre apostrophes : n y écrire aucune apostrophe)
    if grep -qE '^## Carte des fichiers' "$AVANCEMENT"; then
      L=$(fichiers_suivis | AVANCEMENT="$AVANCEMENT" python3 -c '
import fnmatch, os, re, sys
t = open(os.environ["AVANCEMENT"], encoding="utf-8").read()
m = re.search(r"^## Carte des fichiers[ \t]*$(.*?)(?=^## |\Z)", t, re.M | re.S)
entrees = []
for l in m.group(1).splitlines():
    if l.startswith("|") and not re.match(r"^\|[-: |]+\|?$", l):
        entrees += re.findall(r"`([^`]+)`", l.split("|")[1])
def couvert(f):
    return any(f.startswith(e) if e.endswith("/") else (f == e or fnmatch.fnmatchcase(f, e)) for e in entrees)
hors = [f for f in sys.stdin.buffer.read().decode("utf-8", "replace").split("\0") if f and not couvert(f)]
print(" ".join(hors[:5]) + (" (+%d)" % (len(hors) - 5) if len(hors) > 5 else ""), end=" " if hors else "")
'); rc=$?
      if [ $rc -ne 0 ]; then echec "contrôle de la carte des fichiers de $AVANCEMENT en erreur (python3, code $rc)"
      elif [ -n "$L" ]; then echec "fichiers versionnés absents de la carte des fichiers de $AVANCEMENT : $L— leur donner un rôle"
      else ok "carte des fichiers de $AVANCEMENT : tous les fichiers versionnés ont un rôle"; fi
    else note "$AVANCEMENT sans section « Carte des fichiers » : couverture non contrôlée"; fi
  fi
fi
# lot suivant (--suivant, à la clôture ; il remplace le fichier de reprise, décision du 12/10/2026) : chaque lot nommé est
# une ligne de la table des lots, ni fait ni abandonné, avec son cahier présent et suivi par git ; sa ligne de lancement est
# rendue. Cahier : parmi les chemins LOTS/….md cités dans le statut, celui dont le nom commence par <lot>-, sinon le premier
# (un statut peut citer le cahier d'un autre lot) ; sans chemin, le fichier LOTS/<lot>-….md
if [ -n "$SUIVANT" ]; then
  if [ -z "$AVANCEMENT" ] || [ ! -f "$AVANCEMENT" ]; then echec "--suivant : aucun registre où lire la table des lots (AVANCEMENT de passation.conf)"
  elif ! S=$(AVANCEMENT="$AVANCEMENT" LOTS="${LOTS%/}" SUIVANT="$SUIVANT" python3 - <<'PY'
import glob, os, re
lots, entete = {}, None
for l in open(os.environ["AVANCEMENT"], encoding="utf-8").read().splitlines():
    if not l.startswith("|"):
        entete = None; continue
    c = [x.strip() for x in re.split(r"(?<!\\)\|", l.strip().strip("|"))]
    if entete is None:
        entete = [x.lower() for x in c] if c and c[0] == "Lot" else []; continue
    if not entete or re.fullmatch(r"[-: |]+", l.strip()): continue
    col = lambda n: next((k for k, x in enumerate(entete) if x.startswith(n)), None)
    i, t = col("statut"), col("type")
    i = len(entete) - 1 if i is None else i
    lots.setdefault(c[0], (c[i] if i < len(c) else "", c[t] if t is not None and t < len(c) else ""))
rep = os.environ["LOTS"]
for lot in dict.fromkeys(os.environ["SUIVANT"].split()):
    if lot not in lots:
        print("ko\tlot suivant %s absent de la table des lots de %s : lui donner sa ligne" % (lot, os.environ["AVANCEMENT"])); continue
    st, ty = lots[lot]
    if re.match(r"(fait|abandonné)\b", st):
        print("ko\tlot suivant %s déjà clos (« %s ») : nommer un lot ouvert" % (lot, st[:40])); continue
    cites = re.findall(r"(?:^|[\s`(])(" + re.escape(rep) + r"/[^`\s)]+\.md)", st)
    siens = [x for x in cites if os.path.basename(x).startswith(lot + "-") or os.path.basename(x) == lot + ".md"]
    cands = (siens or cites)[:1] or sorted(glob.glob(os.path.join(rep, glob.escape(lot) + "-*.md")) + glob.glob(os.path.join(rep, glob.escape(lot) + ".md")))
    if not cands or not os.path.isfile(cands[0]):
        print("ko\tlot suivant %s sans cahier (%s) : l’écrire dans %s/ et le nommer dans son statut" % (lot, cands[0] + " absent" if cands else "aucun", rep)); continue
    print("ok\t%s\t%s\t%s\t%s" % (lot, ty or "-", st.split(" :")[0][:40] or "-", cands[0]))   # « - » : jamais de champ vide
PY
); then echec "--suivant : contrôle en erreur (python3)"
  else
    while IFS=$'\t' read -r E A B C D; do
      [ -n "$E" ] || continue
      if [ "$E" != ok ]; then echec "$A"; continue; fi
      [ "$B" = - ] && B=""; [ "$C" = - ] && C="statut vide"
      if ! $GIT ls-files --error-unmatch -- "$D" >/dev/null 2>&1; then echec "lot suivant $A : cahier $D non suivi par git : le commiter"; continue; fi
      ok "lot suivant $A${B:+ ($B)}, $C : cahier $D"
      case "$C" in proposé*) note "lot $A proposé : il attend l'accord de l'utilisateur avant d'être lancé";; esac
      # shellcheck disable=SC2016   # accents graves voulus : ils entourent le chemin du cahier dans la ligne de lancement
      printf '    ligne de lancement : %s — lot %s. Reprise selon passation, puis uniquement `%s`.\n' "$PROJET" "$A" "$D"
    done <<< "$S"
  fi
else note "lot suivant non contrôlé : à la clôture, passation.sh --strict --suivant <lot>"; fi
if [ -n "$INDEX_PIECES" ] && [ -f "$INDEX_PIECES" ]; then
  while IFS=$'\t' read -r num d t dossier m sha f; do
    [ -z "${num:-}" ] && continue; [ -f "$dossier/$f" ] || echec "pièce $num : fichier absent ($dossier/$f)"
  done < "$INDEX_PIECES"; ok "pièces de $INDEX_PIECES présentes"
fi
# chaque étiquette livrée dit dans son commit comment le lot a été relu (barème de passation, règle du 01/10/2026)
# et ce qu'il a coûté (règle « Mesure des tokens » de passation, 08/10/2026)
RELECTURE_DEPUIS=1790820000     # 01/10/2026 02:00 UTC : les étiquettes plus anciennes en sont dispensées
MESURE_DEPUIS=1791496800        # 09/10/2026 00:00 heure de Paris : contexte final, appels et pondéré exigés à partir de là
CHEF_APPELS_DEPUIS=1791642600   # 10/10/2026 16:30 heure de Paris : le segment « chef de
                                #   projet » porte aussi son nombre d'appels, facteur de tout gain de lecture
mesure_manquante(){             # champs de mesure absents d'une ligne Relecture: (vide si complète)
  # segment par segment (08/10/2026) : la ligne se coupe aux « ; » hors parenthèses ; chaque sous-agent (relecteur,
  # contre-vérification, segment dont la tête nomme Sonnet, Opus ou Haiku) porte son contexte final, ses appels et son
  # pondéré dans son propre segment, hors parenthèses ; le segment « chef de projet » porte son pondéré, et ses appels à
  # partir de CHEF_APPELS_DEPUIS
  python3 - "$1" "${2:-0}" <<'PY'
import re, sys
r, chef_appels = sys.argv[1], sys.argv[2] == "1"
segs, cur, prof = [], "", 0
for ch in r:
    prof = max(0, prof + (ch == "(") - (ch == ")"))
    if ch == ";" and prof <= 0:
        segs.append(cur.strip()); cur = ""
    else:
        cur += ch
segs.append(cur.strip())
segs = [x for x in segs if x]
manque, chef = (["parenthèse fermante"] if prof > 0 else []), False
for k, x in enumerate(segs):
    if k == 0:
        if x.startswith("Relecture: auteur"):
            continue
        nom = "du relecteur"
    elif x.lower().startswith("chef de projet"):
        chef = True
        y = x                              # hors parenthèses, imbriquées comprises
        while re.search(r"\([^()]*\)", y):
            y = re.sub(r"\([^()]*\)", "", y)
        if "pondéré" not in y:
            manque.append("pondéré du chef de projet")
        if chef_appels and not re.search(r"\d+ appels?\b", y):
            manque.append("appels du chef de projet")
        continue
    elif x.startswith("contre-vérification"):
        nom = "de la contre-vérification"
    elif re.match(r"^[^,—]*\b(Sonnet|Opus|Haiku)\b", x):
        nom = "de « " + re.split(r"\s*[—,(]", x)[0].strip() + " »"
    else:
        continue
    y = x                                  # mesure hors parenthèses : le texte libre des constats ne compte pas
    while re.search(r"\([^()]*\)", y):
        y = re.sub(r"\([^()]*\)", "", y)
    champs = [c for c, ok in (("contexte final", "contexte final" in y), ("appels", re.search(r"\d+ appels?\b", y)),
                              ("pondéré", "pondéré" in y)) if not ok]
    if champs:
        manque.append(", ".join(champs) + " " + nom)
if not chef:
    manque.append("pondéré du chef de projet")
print(" ; ".join(manque), end="")
PY
}
# motif de chaque constat (10/10/2026) : après la ligne Relecture:, un bloc « Constats: » d'une ligne par constat
# bloquant ou « à corriger » de la relecture, des contre-vérifications et de tout autre segment qui porte « constats :
# a / b / c », un second relecteur par exemple (05/11/2026) (« - <gravité> : <motif> — <fichier ou écran> —
# <corrigé | ID du registre | corrigé, ID | écarté : raison> »), ou « Constats: aucun » ; avec CONTROLES, une ligne « Contrôles: » qui
# donne le résultat de chaque contrôle avant relecture (« <nom> <résultat> » séparés par « ; »)
CONSTATS_DEPUIS=1791590400      # 10/10/2026 02:00 heure de Paris : bloc Constats: exigé à partir de là
constats_manquants(){           # écarts du bloc Constats: et de la ligne Contrôles: d'un corps de commit (vide si conforme)
  CONTROLES="$CONTROLES" python3 - "$1" <<'PY'
import os, re, sys
lignes = sys.argv[1].splitlines()
rel = next((l for l in lignes if re.match(r"^Relecture: (auteur|ciblée (Sonnet|Opus)|complète Opus)", l)), "")
segs, cur, prof = [], "", 0
for ch in rel:
    prof = max(0, prof + (ch == "(") - (ch == ")"))
    if ch == ";" and prof <= 0:
        segs.append(cur.strip()); cur = ""
    else:
        cur += ch
segs = [x for x in segs + [cur.strip()] if x]
def hors(x):                               # texte hors parenthèses
    while re.search(r"\([^()]*\)", x):
        x = re.sub(r"\([^()]*\)", "", x)
    return x
GRAV = ("bloquant", "à corriger")
attendu, compte, manque = dict.fromkeys(GRAV, 0), False, []
TROIS = r"(?<![\d/])(\d+) / (\d+) / (\d+)(?![\d/])"   # « a / b / c », forme de passation (16/11/2026 : la forme en mots n'est plus lue)
for k, x in enumerate(segs):               # comptes « bloquants / à corriger / mineurs » de chaque relecture
    if k == 0:
        if x.startswith("Relecture: auteur"):
            continue
        nom = "du relecteur"
    elif x.startswith("contre-vérification"):
        nom = "de la contre-vérification"
    elif re.search(r"\bconstats :", hors(x)):   # tout autre relecteur qui donne ses comptes (05/11/2026) ; comptes mal formés : « comptes manquants »
        nom = "de « " + re.split(r"\s*[—,(]", x)[0].strip() + " »"
    else:
        continue
    m = re.search(TROIS, hors(x))
    if not m:
        manque.append("comptes « bloquants / à corriger / mineurs » " + nom)
        continue
    compte = True
    attendu["bloquant"] += int(m[1]); attendu["à corriger"] += int(m[2])
r = next((j for j, l in enumerate(lignes) if l == rel), -1)
i = next((j for j, l in enumerate(lignes) if j > r and re.match(r"^Constats:", l)), None)
if i is None:
    manque.append("bloc « Constats: » après la ligne Relecture: (« Constats: aucun » s’il n’y en a pas)")
else:
    reste, items = lignes[i][len("Constats:"):].strip(), []
    for l in lignes[i + 1:]:
        if not l.startswith("- "):
            break
        items.append(l[2:].strip())
    if reste and reste != "aucun":
        manque.append("« Constats: » suivi d’autre chose que « aucun » sur sa ligne")
    elif reste and items:
        manque.append("« Constats: aucun » suivi de lignes de constat")
    elif not reste and not items:
        manque.append("bloc « Constats: » vide (« Constats: aucun » s’il n’y en a pas)")
    vus = dict.fromkeys(GRAV, 0)
    for it in items:
        m = re.match(r"^(bloquant|à corriger|mineur) : (.+)$", it)
        parts = m[2].rsplit(" — ", 2) if m else []
        if len(parts) < 3 or not all(p.strip() for p in parts):
            manque.append("constat illisible « %s » (- gravité : motif — fichier ou écran — devenir)" % it[:60])
            continue
        if not re.fullmatch(r"(corrigé|[A-Z][A-Z0-9]{1,5}-\d+)(, [A-Z][A-Z0-9]{1,5}-\d+)*|écarté : \S.*", parts[2].strip()):
            manque.append("devenir « %s » (corrigé, ID du registre, corrigé, ID, ou écarté : raison)" % parts[2].strip()[:40])
        if m[1] in vus:
            vus[m[1]] += 1
    if compte:
        for g in GRAV:
            if vus[g] != attendu[g]:
                manque.append("%d constat(s) « %s » listé(s) pour %d dans la ligne Relecture" % (vus[g], g, attendu[g]))
ctrl = os.environ.get("CONTROLES", "").split()
if ctrl:
    l = next((l for l in lignes if l.startswith("Contrôles:")), None)
    if l is None:
        manque.append("ligne « Contrôles: » (" + ", ".join(ctrl) + ")")
    else:
        res = [s.strip().split(None, 1) for s in l[len("Contrôles:"):].split(";")]
        for n in ctrl:
            if not any(len(x) == 2 and x[0].rstrip(":") == n for x in res):
                manque.append("résultat du contrôle « %s » dans « Contrôles: »" % n)
print(" ; ".join(manque), end="")
PY
}
# commit étiqueté (16/11/2026 ; bloquant, commits étiquetés datés depuis ETIQUETTE_REL_DEPUIS ; toléré pour une étiquette posée avant ETIQUETTE_REL_TOLERE) : une contre-vérification si et seulement
# si une relecture compte des bloquants ou des « à corriger » ; une majeure (vN.0 ou vN.0.0) relue « complète Opus » ; aucune relecture
# « auteur », niveau retiré du barème (décision de l'auteur des outils du 09/12/2026 : un vérificateur indépendant en contexte neuf) ;
# un intervalle qui touche une interface livrée (.html, .css, .js hors de dev/ et tests/) jamais relu « auteur » ; ces deux
# dernières règles, « auteur » hors interface et interface relue au moins « ciblée Opus », pour une étiquette posée à partir de
# ETIQUETTE_BAREME_OPUS seulement (avant, elles n'existaient pas : rien dit)
ETIQUETTE_REL_DEPUIS=1794826800 # 16/11/2026 12:00 heure de Paris
# étiquette posée avant la publication de ce contrôle aux dépôts suivis (08/12/2026 16:42 heure de Paris, décision de l'auteur des outils du
# 08/12 à 22:56, « Tolérer avant le 08/12 16h42 ») : un écart se signale par tolere() (« ! », journal), une étiquette posée ne se
# reprenant pas ; après, échec
ETIQUETTE_REL_TOLERE=1796744520 # 08/12/2026 16:42 heure de Paris
ETIQUETTE_BAREME_OPUS=1796796300 # 09/12/2026 07:05 heure de Paris : décision de l'auteur des outils, « aligner » (barème sans « auteur »)
posee(){                        # $1 étiquette, $2 date de son commit : date de pose de l'étiquette (borne ETIQUETTE_REL_TOLERE) ;
                                #   l'étiquette à poser (--etiquette) : maintenant ; une annotée : sa création ; une légère, sans
                                #   date de création : celle de son commit (limite)
  if [ -n "$CANDIDAT" ] && [ "$1" = "$CANDIDAT" ]; then date +%s; return; fi
  local d; d=$($GIT for-each-ref --format='%(taggerdate:unix)' "refs/tags/$1" 2>/dev/null); echo "${d:-$2}"
}
releve_ecarts(){                # $1 corps du commit, $2 étiquette, $3 fichiers touchés depuis l'étiquette précédente du même
                                #   livrable, $4 cette étiquette précédente (vide : première version, jamais « majeure »),
                                #   $5 « 1 » si l'étiquette est posée à partir de ETIQUETTE_BAREME_OPUS (règles du 09/12/2026)
  python3 -I - "$1" "$2" "$3" "${4:-}" "${5:-}" <<'PY'
import re, sys
corps, etiq, fichiers, avant = sys.argv[1], sys.argv[2], [f for f in sys.argv[3].split("\n") if f], sys.argv[4]
apres = sys.argv[5] == "1"
rel = next((l for l in corps.splitlines() if re.match(r"^Relecture: (auteur|ciblée (Sonnet|Opus)|complète Opus)", l)), "")
segs, cur, prof = [], "", 0
for ch in rel:
    prof = max(0, prof + (ch == "(") - (ch == ")"))
    if ch == ";" and prof <= 0:
        segs.append(cur.strip()); cur = ""
    else:
        cur += ch
segs = [x for x in segs + [cur.strip()] if x]
def hors(x):
    while re.search(r"\([^()]*\)", x):
        x = re.sub(r"\([^()]*\)", "", x)
    return x
TROIS = r"(?<![\d/])(\d+) / (\d+) / (\d+)(?![\d/])"   # « a / b / c », forme de passation (16/11/2026)
graves, cv, lu = 0, False, False
for k, x in enumerate(segs):
    t = x[len("Relecture: "):] if k == 0 else x
    if t.startswith("contre-vérification"):
        cv = True; continue
    if not (k == 0 or re.match(r"(ciblée (Sonnet|Opus)|complète Opus)\b", t)):
        continue                           # une relecture « auteur » qui compte ses constats compte aussi
    m = re.search(TROIS, hors(t))
    if m:
        lu = True; graves += int(m[1]) + int(m[2])
out = []
if lu and graves and not cv:
    out.append("la relecture compte %d bloquant(s) ou « à corriger » sans segment « contre-vérification »" % graves)
if lu and not graves and cv:
    out.append("segment « contre-vérification » alors que la relecture ne compte ni bloquant ni « à corriger »")
if rel and avant and re.search(r"(?<![\d.])\d+\.0(\.0)?$", etiq) and (not rel.startswith("Relecture: complète Opus")
                                                                       or re.match(r"Relecture: complète Opus\s*\(\s*ciblée", rel)):
    out.append("version majeure %s relue autrement que « complète Opus »" % etiq)   # « complète Opus (ciblée) » : forme de transition
                                           #   d'une relecture ciblée (barème de passation, 09/12/2026)
iface = [f for f in fichiers if re.search(r"\.(html|css|js)$", f) and not re.match(r"(dev|tests?)/", f)]
if iface and rel.startswith("Relecture: auteur"):
    out.append("intervalle qui touche une interface livrée (%s) relu « auteur »" % ", ".join(iface[:3]))
elif apres and rel.startswith("Relecture: auteur"):
    out.append("relue « auteur », niveau retiré du barème le 09/12/2026 (prendre le niveau du barème)")
if iface and apres and rel.startswith("Relecture: ciblée Sonnet"):
    out.append("intervalle qui touche une interface livrée (%s) relu « ciblée Sonnet » (au moins « ciblée Opus »)" % ", ".join(iface[:3]))
print(" ; ".join(out), end="")
PY
}
for T in $ETIQ; do
  B=$($GIT log -1 --format=%B "$(rev "$T")" 2>/dev/null)
  R=$(printf '%s\n' "$B" | grep -m1 -E '^Relecture: (auteur|ciblée (Sonnet|Opus)|complète Opus)')
  D=$($GIT log -1 --format=%ct "$(rev "$T")" 2>/dev/null || echo 0)
  if [ -z "$R" ]; then
    if [ "$D" -lt "$RELECTURE_DEPUIS" ]; then note "$T antérieure à la ligne Relecture (01/10/2026)"
    else echec "$T : pas de ligne « Relecture: ciblée Opus | ciblée Sonnet | complète Opus — mesure » dans son commit (barème de passation)"; fi
  elif [ "$D" -lt "$MESURE_DEPUIS" ]; then ok "$T : $R"
  elif ! M=$(mesure_manquante "$R" "$([ "$D" -ge "$CHEF_APPELS_DEPUIS" ] && echo 1)"); then echec "$T : contrôle de la mesure en erreur (python3)"
  else
    if [ -z "$M" ]; then ok "$T : $R"
    else echec "$T : ligne Relecture sans $M (règle « Mesure des tokens » de passation)"; fi
  fi
  if [ -n "$R" ] && [ "$D" -ge "$CONSTATS_DEPUIS" ]; then
    if ! C=$(constats_manquants "$B"); then echec "$T : contrôle des constats en erreur (python3)"
    elif [ -z "$C" ]; then ok "$T : bloc Constats conforme${CONTROLES:+, contrôles listés}"
    else echec "$T : $C (règle « Constats » de passation)"; fi
  fi
  if [ -n "$R" ] && [ "$D" -ge "$ETIQUETTE_REL_DEPUIS" ]; then
    AVT=""; for L in $LIVRABLES; do p="${L%%:*}"; r="${T#"$p"}"; [ "$r" != "$T" ] && [[ "$r" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && \
      AVT=$($GIT tag -l "$p*" --sort=-v:refname 2>/dev/null | grep -E "^$(printf '%s' "$p" | sed 's/[.[\*^$]/\\&/g')[0-9]+\.[0-9]+(\.[0-9]+)?$" | grep -vxF -- "${CANDIDAT:-@@}" | awk -v t="$T" 'f { print; exit } $0 == t { f = 1 }' | head -1) && \
      { [ "$T" = "${CANDIDAT:-}" ] && AVT=$(precedente "$p"); break; }; done
    [ -z "$AVT" ] && [ -n "$DOCS" ] && [[ "$T" =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] && AVT=$([ "$T" = "${CANDIDAT:-}" ] && precedente v || $GIT tag -l 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+(\.[0-9]+)?$' | awk -v t="$T" 'f { print; exit } $0 == t { f = 1 }')
    FT=$([ -n "$AVT" ] && $GIT -c core.quotePath=false diff --name-only "$AVT" "$(rev "$T")" 2>/dev/null)
    P=$(posee "$T" "$D"); AP=""; [ "$P" -ge "$ETIQUETTE_REL_TOLERE" ] && AP=1; AN=""; [ "$P" -ge "$ETIQUETTE_BAREME_OPUS" ] && AN=1
    if ! C=$(releve_ecarts "$B" "$T" "$FT" "$AVT" "$AN"); then echec "$T : contrôle de la relecture en erreur (python3)"
    elif [ -z "$C" ]; then ok "$T : relecture et contre-vérification conformes au barème"
    elif [ -z "$AP" ]; then tolere "barème et contre-vérification d'une étiquette posée avant le 08/12/2026 16:42" "$T : $C (barème et contre-vérification de passation)" " — toléré (décision de l'auteur des outils du 08/12/2026 : étiquette posée avant la publication de ce contrôle, le 08/12/2026 à 16:42)"
    else echec "$T : $C (barème et contre-vérification de passation)"; fi
  fi
done
# passe ligne à ligne (règle « Registre d'avancement » de passation, 12/10/2026 ; contrôle du 04/11/2026) : le commit étiqueté
# porte un bloc « Registre: », une ligne par item de chaque lot passé à « fait <étiquette> » et par lot, dont le verdict
# s'accorde au statut ; l'archive ne porte que des lignes closes. Lot d'étude : le commit qui écrit « fait JJ/MM »
if [ -n "$AVANCEMENT" ] && [ -f "$AVANCEMENT" ]; then
  # arrivée dans le projet de la règle de l'archive close (16/11/2026) : premier commit du script qui porte sa marque ;
  # ne pas la reformuler (repère ARCHIVE-CLOS-1)
  AC0=$($GIT log --reverse --format=%H -S'repère ARCHIVE-CLOS-1' -- "$ICI/$(basename "$0")" 2>/dev/null | head -1)
  for T in $ETIQ; do
    [ "$($GIT log -1 --format=%ct "$(rev "$T")" 2>/dev/null || echo 0)" -ge "$REGISTRE_DEPUIS" ] || continue
    S=$(registre etiquette "$T") || echec "$T : contrôle du bloc Registre en erreur (python3)"; rendre "$S"
  done
  S=$(registre etudes) || echec "contrôle des lots d'étude en erreur (python3)"; rendre "$S"
  # suite des constats (06/11/2026) : la cible de chaque constat (ligne du registre, chemin) a-t-elle changé depuis ?
  # signalé « ! », sans faire échouer --strict ; indicateur en note
  SUITE_PREFS=""; for L in $LIVRABLES; do SUITE_PREFS="$SUITE_PREFS ${L%%:*}"; done; [ -n "$DOCS" ] && SUITE_PREFS="$SUITE_PREFS v"
  S=$(registre suite) || echec "contrôle de la suite des constats en erreur (python3)"; rendre "$S"
fi
# section « Savoir » du contexte (06/11/2026) : étude close sans ligne, pièce plus récente que sa ligne, forme ; « ! » sans échec
if [ -n "$CONTEXTE" ] && [ -f "$CONTEXTE" ]; then
  S=$(registre savoir) || echec "contrôle de la section « Savoir » en erreur (python3)"; rendre "$S"
fi
# ---------- contrôles armés (15/11/2026 ; fiches : gardes/ du dépôt des sources des skills) ----------
# conception jugée sans la consigne fixe (31/12/2026) : une ligne « Conception: » récente dont l issue suppose un
# jugement porte l empreinte que rend consigne.py ; depuis le 02/01/2027, signalé pendant sept jours, jamais bloquant (une histoire ne se réécrit pas) ; « inchangée » : jugée dans une demande d avant, rien à redire
SANS_CONSIGNE=$($GIT log --since="7 days ago" --format='%x1e%h %ct%n%B' HEAD 2>/dev/null | LC_ALL=C awk -v depuis="${CONSIGNE_DEPUIS:-1798844400}" 'BEGIN { RS = "\036" } {
  n = split($0, l, "\n"); split(l[1], c, " "); if (c[2] < depuis) next;
  for (i = 2; i <= n; i++) if (l[i] ~ /^(- )?(\*\*)?Conception(\*\*)? ?:(\*\*)? *`?([Tt]el quel|[Cc]hangée|[Rr]efaite)/ && l[i] !~ /consigne `?[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]/) { printf "%s ", c[1]; break } }')
[ -z "$SANS_CONSIGNE" ] || echo "! conception jugée sans empreinte de consigne : $SANS_CONSIGNE(ligne « Conception: » de ces commits ; la prochaine fois, assembler la consigne par consigne.py de passation, jamais à la main)"
# aucun identifiant du registre ni de son archive ne disparaît (bloquant ; une ligne close descend à l'archive, une ligne
# fusionnée garde son identifiant) : tout identifiant que l'histoire commune avec origin/main a porté est encore là ; un
# identifiant ajouté puis retiré sur la seule branche courante est signalé (renuméroté avant la fusion, ou perdu)
if [ -n "$AVANCEMENT" ] && [ -f "$AVANCEMENT" ]; then
  ids(){ LC_ALL=C sed -nE "/$ID_LIGNE/s/^\| ([^ ]+) .*/\1/p" | LC_ALL=C sort -u; }
  ids_de(){ ( set -o pipefail; $GIT log --first-parent -m -p -U0 --format= --no-ext-diff --no-textconv --no-color "$1" -- "$AVANCEMENT" ${ARCHIVE_AVANCEMENT:+"$ARCHIVE_AVANCEMENT"} 2>/dev/null | LC_ALL=C sed -n 's/^+//p' | ids ); }
  BASE=$($GIT merge-base HEAD origin/main 2>/dev/null) || BASE=HEAD
  MAINT=$(cat "$AVANCEMENT" ${ARCHIVE_AVANCEMENT:+"$ARCHIVE_AVANCEMENT"} 2>/dev/null | ids)
  if VUS=$(ids_de "$BASE") && NEUFS=$(ids_de "$BASE..HEAD"); then
    PERDUS=$(LC_ALL=C comm -23 <(printf '%s\n' "$VUS") <(printf '%s\n' "$MAINT") | grep . | tr '\n' ' ')
    RETIRES=$(LC_ALL=C comm -23 <(printf '%s\n' "$NEUFS") <(printf '%s\n' "$VUS" "$MAINT" | LC_ALL=C sort -u) | grep . | tr '\n' ' ')
    if [ -n "$PERDUS" ]; then echec "identifiants disparus du registre${ARCHIVE_AVANCEMENT:+ et de son archive} : $PERDUS(une ligne ne disparaît jamais : fait, abandonné ou fusionné → ID ; la retrouver : git log -S <ID>)"
    else ok "aucun identifiant du registre disparu ($(printf '%s\n' "$VUS" | grep -c .) dans son histoire)"; fi
    [ -z "$RETIRES" ] || echo "! identifiants ajoutés puis retirés sur cette branche : $RETIRES(renumérotés avant la fusion, ou perdus)"
  else nonjuge "disparition des identifiants du registre (histoire illisible par git log)"; fi
  # clôture en masse (31/12/2026) : 5 lignes ou plus closes sur la branche, relues à leur demande d'origine (bloquant sous --strict)
  if [ "$BASE" != HEAD ]; then S=$(registre masse "$BASE") || echec "contrôle des clôtures en masse en erreur (python3)"; rendre "$S"; fi
  # forme d'un identifiant neuf (16/11/2026) : la première cellule d'une ligne d'une table à identifiants du registre ou
  # de son archive, absente avant l'arrivée de cette règle dans le projet (parent du premier commit qui pose ce script
  # avec la marque ci-dessous ; script pas encore commité : le dernier commit), a la forme de passation, un préfixe de 2 à
  # 4 capitales, un tiret et un numéro (bloquant) ; un identifiant plus ancien ne se renomme pas et passe ; toute cellule
  # est lue, même hors du motif des autres contrôles, qui sinon ne la verraient pas
  # marque de la règle, cherchée dans l'histoire du script : ne pas la reformuler (repère FORME-ID-1)
  C0=$($GIT log --reverse --format=%H -S'repère FORME-ID-1' -- "$ICI/$(basename "$0")" 2>/dev/null | head -1)
  if [ -n "$C0" ]; then R0=$($GIT rev-parse -q --verify "$C0^" 2>/dev/null); else R0=$($GIT rev-parse -q --verify HEAD 2>/dev/null); fi
  ANCIENS=$( [ -n "$R0" ] && { $GIT show "$R0:$AVANCEMENT" 2>/dev/null; [ -n "$ARCHIVE_AVANCEMENT" ] && $GIT show "$R0:$ARCHIVE_AVANCEMENT" 2>/dev/null; } | premieres_cellules)
  TOUS=$( { cat "$AVANCEMENT"; [ -n "$ARCHIVE_AVANCEMENT" ] && [ -f "$ARCHIVE_AVANCEMENT" ] && cat "$ARCHIVE_AVANCEMENT"; } | premieres_cellules)
  MAL=$(LC_ALL=C comm -13 <(printf '%s\n' "$ANCIENS") <(printf '%s\n' "$TOUS") | grep . | grep -vE '^[A-Z]{2,4}-[0-9]+$' | tr '\n' ' ')
  if [ -n "$MAL" ]; then echec "identifiant(s) neuf(s) hors de la forme de passation (un préfixe de 2 à 4 capitales, un tiret et un numéro) : $MAL"
  else ok "identifiants neufs depuis l'arrivée de la règle à la forme de passation"; fi
fi
# chaque étiquette suit la précédente (bloquant ; ETIQUETTE_SAUTS : exceptions nommées) ; trois niveaux depuis le 27/11/2026
# (document-versionne § 2 : une majeure remet la mineure à zéro, une mineure le correctif ; un correctif nul ne s'écrit pas,
# mais vX.Y.0 et vX.0.0 restent admis : séries déjà posées ainsi dans des dépôts suivis) :
# vX.Y.(Z+1) après vX.Y.Z (vX.Y vaut vX.Y.0), vX.(Y+1)[.0] après vX.Y.Z, v(X+1).0[.0] après vX.Y.Z
PREFS_NUM=""; for L in $LIVRABLES; do PREFS_NUM="$PREFS_NUM ${L%%:*}"; done
[ -n "$DOCS" ] && case " $PREFS_NUM " in *" v "*) ;; *) PREFS_NUM="$PREFS_NUM v";; esac
for p in $PREFS_NUM; do
  N=$(derniere_liv "$p"); P=$(precedente "$p")
  [ "$N" = "$P" ] && P=$($GIT tag -l "$p*" --sort=-v:refname 2>/dev/null | grep -E "^$(printf '%s' "$p" | sed 's/[.[\*^$]/\\&/g')[0-9]+\.[0-9]+(\.[0-9]+)?$" | sed -n 2p)
  rn="${N#"$p"}"; rp="${P#"$p"}"
  [ -n "$P" ] && [[ "$rp" =~ ^([0-9]+)\.([0-9]+)(\.([0-9]+))?$ ]] || continue
  A=${BASH_REMATCH[1]}; B=${BASH_REMATCH[2]}; C=${BASH_REMATCH[4]:-0}
  [[ "$rn" =~ ^([0-9]+)\.([0-9]+)(\.([0-9]+))?$ ]] || continue
  X=${BASH_REMATCH[1]}; Y=${BASH_REMATCH[2]}; Z=${BASH_REMATCH[4]:-0}
  if { [ "$X" -eq "$A" ] && [ "$Y" -eq "$B" ] && [ "$Z" -eq $((C + 1)) ]; } || { [ "$X" -eq "$A" ] && [ "$Y" -eq $((B + 1)) ] && [ "$Z" -eq 0 ]; } \
     || { [ "$X" -eq $((A + 1)) ] && [ "$Y" -eq 0 ] && [ "$Z" -eq 0 ]; }; then ok "$N suit $P"
  elif case " $ETIQUETTE_SAUTS " in *" $N "*) true;; *) false;; esac; then ok "$N après $P : saut admis (ETIQUETTE_SAUTS)"
  else echec "$N ne suit pas $P (attendu ${p}${A}.${B}.$((C + 1)), ${p}${A}.$((B + 1)) ou ${p}$((A + 1)).0 ; renumérotation décidée : ETIQUETTE_SAUTS de passation.conf)"; fi
done
# dépôts distants déclarés (bloquant, 16/11/2026) : un dépôt distant voulu se nomme dans DEPOTS_DISTANTS ; tout autre peut
# recevoir le travail d'une session sans que rien ne le dise. origin non déclaré dont chaque adresse, de lecture et
# d'envoi, est sur GitHub (https://github.com/…, git@github.com:…, ssh://git@github.com/…) : contrôle de forme
# (tolere() : refusé, « ! » sous FORME_STRICTE=0)
origin_github(){
  local u n=0
  while IFS= read -r u; do [ -n "$u" ] || continue; n=$((n + 1))
    [[ "$u" =~ ^(https://github\.com/|git@github\.com:|ssh://git@github\.com/)[^/]+/[^/]+$ ]] || return 1
  done < <({ $GIT remote get-url --all origin; $GIT remote get-url --push --all origin; } 2>/dev/null)
  [ "$n" -gt 0 ]
}
if DIST=$($GIT remote 2>/dev/null); then
  NON=""; TOL=""; for r in $DIST; do case " $DEPOTS_DISTANTS " in *" $r "*) ;; *)
    if [ "$r" = origin ] && origin_github; then TOL="$TOL $r"; else NON="$NON $r"; fi;; esac; done
  [ -n "$TOL" ] && tolere "dépôts distants : origin GitHub non déclaré" "dépôt distant origin (GitHub) non déclaré : le nommer dans DEPOTS_DISTANTS de passation.conf"
  if [ -n "$NON" ]; then echec "dépôt(s) distant(s) non déclaré(s) :$NON (un dépôt distant voulu se nomme dans DEPOTS_DISTANTS de passation.conf)"
  elif [ -n "$TOL" ]; then :
  elif [ -n "$DIST" ]; then ok "dépôts distants déclarés : $(printf '%s ' $DIST)"
  else ok "aucun dépôt distant"; fi
else echec "dépôts distants non lus (git remote en erreur) : non contrôlés, donc refusés"; fi
# chemins cités entre accents graves par le CLAUDE.md du dépôt (constat, 16/11/2026) : un chemin du dépôt absent se dit ; un
# mot sans dossier absent de la racine est un nom ; un chemin à variable ($…) ou une adresse web se saute ; un chemin du
# poste (~/…) absent dépend de la machine. Constat : une étude cite à bon droit un fichier retiré
if [ -n "${CLAUDE_MD:-}" ] && [ -f "$CLAUDE_MD" ]; then
  CM=$(chemins_claude "$CLAUDE_MD" "$RACINE")
  if [ -z "$CM" ]; then printf '! chemins du %s non contrôlés (lecture en erreur) : ce n'"'"'est pas un succès\n' "$CLAUDE_MD"
  elif [ -n "${CM#*	}" ]; then printf '! %s : chemin(s) cité(s) absent(s) (constat) : %s\n' "$CLAUDE_MD" "${CM#*	}"
  else ok "$CLAUDE_MD : ${CM%%	*} chemin(s) cité(s), tous présents"; fi
fi
# chaque commande de hook déclarée vise un fichier qui existe (constat, son objet est la machine : réglages global, du
# projet, local et fichier géré ; un hook dont le fichier manque se coupe sans autre bruit qu'une notice) ; 16/11/2026
HOOKS_ABSENTS=$(python3 -I - "$RACINE" <<'P'
import json, os, shlex, sys
r = sys.argv[1]
fichiers = [os.path.expanduser("~/.claude/settings.json"), os.path.join(r, ".claude/settings.json"),
            os.path.join(r, ".claude/settings.local.json")]
# fichier géré : macOS, Linux ; PASSATION_FICHIER_GERE le remplace (essais, pour ne pas lire celui de la machine)
fichiers += [os.environ["PASSATION_FICHIER_GERE"]] if "PASSATION_FICHIER_GERE" in os.environ else \
            ["/Library/Application Support/ClaudeCode/managed-settings.json", "/etc/claude-code/managed-settings.json"]
n, absents, illisibles = 0, [], []
for f in fichiers:
    if not os.path.isfile(f): continue
    try: d = json.load(open(f, encoding="utf-8"))
    except (OSError, ValueError): illisibles.append(f); continue
    h_ = d.get("hooks") if isinstance(d, dict) else None
    if h_ is not None and not isinstance(h_, dict): illisibles.append(f + " (hooks n'est pas un objet)"); continue
    for groupes in (h_ or {}).values():
        for g in groupes if isinstance(groupes, list) else []:
            for h in g.get("hooks", []) if isinstance(g, dict) else []:
                c = h.get("command", "") if isinstance(h, dict) and h.get("type") == "command" else ""
                if not c: continue
                n += 1
                try: mots = shlex.split(c)
                except ValueError: mots = c.split()
                for m in mots:
                    p = os.path.expanduser(os.path.expandvars(m.replace("$CLAUDE_PROJECT_DIR", r)))
                    if "/" in p and "$" not in p and not os.path.exists(p): absents.append(f"{p} ({os.path.basename(f)})")
print(n, "|", " ; ".join(absents), "|", " ; ".join(illisibles))
P
)
HN=${HOOKS_ABSENTS%%|*}; HR=${HOOKS_ABSENTS#*|}; HA=${HR%%|*}; HI=${HR#*|}
HA=$(printf '%s' "$HA" | sed 's/^ *//;s/ *$//'); HI=$(printf '%s' "$HI" | sed 's/^ *//;s/ *$//')
if [ -z "$HOOKS_ABSENTS" ]; then printf '! commandes de hook non contrôlées (lecture des réglages en erreur) : ce n'"'"'est pas un succès\n'
elif [ -n "$HA" ] || [ -n "$HI" ]; then
  M="${HA:+fichier visé absent : $HA}"; [ -n "$HI" ] && M="${M:+$M ; }réglages illisibles : $HI"
  printf '! commandes de hook (constat) : %s\n' "$M"
else ok "commandes de hook : ${HN% } déclarée(s), chaque fichier visé présent"; fi
# contrôles de clôture : avant d'étiqueter (--etiquette) et au relais (--suivant), jamais à un --strict de reprise
if [ -n "$CANDIDAT$SUIVANT" ]; then
  # secret dans l'historique (bloquant, même quand gitleaks n'a pas pu tourner : un secret poussé ne se rattrape plus)
  if command -v gitleaks >/dev/null 2>&1; then
    gitleaks git --redact --no-banner --log-level error . >/dev/null 2>&1; rc=$?
    case $rc in 0) ok "gitleaks : aucun secret dans l'historique";;
      1) echec "gitleaks : secret dans l'historique (détail : gitleaks git --redact .) : le retirer avant toute poussée";;
      *) echec "gitleaks en erreur (code $rc) : historique non contrôlé, donc refusé";; esac
  else echec "gitleaks absent : historique non contrôlé, donc refusé (brew install gitleaks)"; fi
  # tamis des mémoires de Claude Code (constat : son objet est hors du dépôt)
  V="${OUTILS:-.}/verifier-memoires.sh"
  if [ -f "$V" ]; then
    SV=$(bash "$V" --depot "$RACINE" 2>&1); CV=$?
    if printf '%s' "$SV" | grep -q '^! non joué ici : '; then printf '%s\n' "$SV" | grep '^! non joué ici : '
    elif [ "$CV" -ne 0 ]; then printf '! tamis des mémoires : à reprendre (constat, code %s) : %s\n' "$CV" "$(printf '%s' "$SV" | grep -E '^(✗|!)' | head -3 | tr '\n' ' ')"
    elif printf '%s' "$SV" | grep -q 'rien à contrôler'; then printf '! tamis des mémoires non joué : %s\n' "$(printf '%s' "$SV" | grep 'rien à contrôler' | head -1 | sed 's/^· //')"
    else ok "tamis des mémoires : $(printf '%s' "$SV" | tail -1 | sed 's/^✓ //')"
      printf '%s\n' "$SV" | grep -E '^!' | sed 's/^/    /'; fi
  else printf '! non joué ici : tamis des mémoires, %s absent\n' "$V"; fi
  # une branche et un arbre de travail (constat, 16/11/2026) : une branche de plus ou un arbre de travail séparé garde du
  # travail hors du dépôt que la clôture juge ; un reste à ranger, jamais une faute à coup sûr
  NB=$($GIT for-each-ref --format='%(refname:short)' refs/heads 2>/dev/null | grep -c .)
  NW=$($GIT worktree list --porcelain 2>/dev/null | grep -c '^worktree ')
  if [ "${NB:-0}" -gt 1 ] || [ "${NW:-0}" -gt 1 ]; then
    printf '! branches et arbres de travail (constat) : %s branche(s), %s arbre(s) de travail : le travail hors de la branche courante n'"'"'est pas jugé (git branch, git worktree list)\n' "$NB" "$NW"
  else ok "une branche, un arbre de travail"; fi
fi
# contrôles de l'intervalle depuis l'étiquette précédente (16/11/2026), à --etiquette seulement : entrée de CHANGELOG due
# quand un chemin livré bouge (échec) ; fichiers en ajout seul (observation) ; textes de règles, registre et porteurs
# (constats). Sortie : lignes « ok|ko|note|signal|obs<TAB>texte » lues par rendre()
if [ -n "$CANDIDAT" ]; then
  PI=""; for L in $LIVRABLES; do p="${L%%:*}"; r="${CANDIDAT#"$p"}"; [ "$r" != "$CANDIDAT" ] && PI=$(precedente "$p") && break; done
  [ -z "$PI" ] && [ -n "$DOCS" ] && PI=$(precedente v)
  if [ -z "$PI" ]; then note "aucune étiquette précédente : contrôles de l'intervalle non joués"
  else
    S=$(CANDIDAT="$CANDIDAT" PI="$PI" LIVRABLES="$LIVRABLES" AV="$AVANCEMENT" AR="$ARCHIVE_AVANCEMENT" LOTS_DIR="${LOTS%/}" \
        AJOUT_SEUL="$AJOUT_SEUL" REECRITURES="$REECRITURES" CHANGELOG_HORS="$CHANGELOG_HORS" ENTRETIEN="$ENTRETIEN" \
        REGLES_FICHIERS="$REGLES_FICHIERS" PORTEURS="$PORTEURS" ARCHITECTURE="$ARCHITECTURE" COMPOSANTS="$COMPOSANTS" \
        PROPRIETAIRE="${PROPRIETAIRE:-}" FS="${FORME_STRICTE:-}" GITCMD="$GIT" intervalle); rc=$?
    [ $rc -eq 0 ] || echec "contrôles de l'intervalle depuis $PI en erreur (python3, code $rc)"
    rendre "$S"
  fi
fi
if [ -n "$CANDIDAT" ]; then
  if [ -z "$TESTS" ]; then printf '! suite de tests non contrôlée (TESTS vide dans passation.conf) : ce n'"'"'est pas un succès\n'
  elif [ $ko -ne 0 ] && ! [ -f "$(suite_fichier)" ]; then note "suite de tests non lancée : l'étiquette est déjà refusée par les échecs ci-dessus"
  else
    f=$(suite_fichier); deja=0; [ -f "$f" ] && deja=1; k0=$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null)
    c=$(suite)
    q=""; [ $deja -eq 1 ] && q=", verdict gardé pour cet arbre"
    # un arbre changé pendant la passe (un commit, par exemple) : la suite n'a pas joué en entier celui qui serait
    # étiqueté (17/11/2026)
    [ "$($GIT rev-parse 'HEAD^{tree}' 2>/dev/null)" = "$k0" ] || c=arbre
    case "$c" in arbre) echec "suite de tests ($TESTS) : arbre changé pendant la passe, étiquette refusée : relancer sur l'arbre à étiqueter";;
      0) ok "suite de tests ($TESTS) : verte$q";;
      2) printf '! suite de tests (%s) : constat de la machine, code 2%s : %s.log\n' "$TESTS" "$q" "$f";;
      *) echec "suite de tests ($TESTS) : faute du dépôt, code $c$q : $f.log";; esac
  fi
fi
printf '  étiquettes :%s\n' "$ETIQ"
# revue des motifs (règle de passation, 10/10/2026) : due toutes les REVUE_MOTIFS étiquettes livrées
# depuis la dernière revue (étiquette REVUE_TAG<étiquette du lot>, posée sur le commit étiqueté du lot qui l'a faite), ou
# depuis le premier bloc Constats (CONSTATS_DEPUIS) ; signalée, sans faire échouer --strict
if [ "$REVUE_MOTIFS" -gt 0 ] 2>/dev/null; then
  PREFS=""; for L in $LIVRABLES; do PREFS="$PREFS ${L%%:*}"; done; [ -n "$DOCS" ] && PREFS="$PREFS v"
  RV=$($GIT for-each-ref --sort=-creatordate --count=1 --format='%(refname:short)' "refs/tags/$REVUE_TAG*" 2>/dev/null)
  N=$($GIT for-each-ref ${RV:+--no-merged "$RV"} --format='%(refname:short) %(committerdate:unix) %(*committerdate:unix)' refs/tags 2>/dev/null |
      PREFS="$PREFS" DEPUIS="$CONSTATS_DEPUIS" python3 -c '
import os, re, sys
p = [re.escape(x) for x in os.environ["PREFS"].split()]
rx = re.compile("^(" + "|".join(p) + r")[0-9]+\.[0-9]+(\.[0-9]+)?$") if p else None
n, majeures = 0, []
for l in sys.stdin:
    c = l.split()
    if rx and len(c) >= 2 and rx.match(c[0]) and int(c[-1]) >= int(os.environ["DEPUIS"]):
        n += 1
        if re.search(r"(?<![0-9.])[0-9]+\.0(\.0)?$", c[0]):   # majeure : vN.0 ou vN.0.0, jamais vX.Y.0
            majeures.append(c[0])
print(n, " ".join(majeures))')
  MAJ_SANS=${N#* }; N=${N%% *}
  [ -n "$RV" ] && DEP="la revue $RV" || DEP="le premier bloc Constats (10/10/2026)"
  if [ "${N:-0}" -ge "$REVUE_MOTIFS" ] || [ -n "$MAJ_SANS" ]; then
    [ -n "$MAJ_SANS" ] && POURQUOI="version majeure livrée sans revue ($MAJ_SANS)" || POURQUOI="$N étiquettes depuis $DEP"
    printf '! revue des motifs due : %s : la faire dans ce lot (règle « Revue des motifs » de passation), puis étiqueter %s<étiquette du lot>\n' "$POURQUOI" "$REVUE_TAG"
  else note "revue des motifs : ${N:-0} étiquette(s) sur $REVUE_MOTIFS depuis $DEP"; fi
fi
annexes

if [ -n "$CANDIDAT" ]; then occasion "passation.sh --etiquette"; elif [ -n "$SUIVANT" ] && [ $STRICT -eq 1 ]; then occasion "passation.sh --strict --suivant"
elif [ -n "$SUIVANT" ]; then occasion "passation.sh --suivant"
elif [ $STRICT -eq 1 ]; then occasion "passation.sh --strict"; else occasion "passation.sh"; fi
[ $ko -eq 0 ] || { echo "Passation incomplète."; exit 1; }
[ $nj -eq 0 ] || { echo "Passation non jugée en entier : $nj part(s) (« non jugé » ci-dessus) ; ni prête, ni « livré »."; exit 2; }
echo "Passation prête."; exit 0

# ---- exemple de passation.conf (racine du dépôt) ----
# PROJET="Exemple"
# GIT="dev/outils/gitw.sh"        (outils dans dev/outils/ ou outils/)
# CONTEXTE="dev/CONTEXTE.md"       (contexte dans dev/ ; CONTEXTE_MOTIF par défaut 'étiquette **%s**')
# LIVRABLES="app-v:app/CHANGELOG.md:app/config/settings.py"
# DOCS=""                          (ex. "comparatif.html" : document web et son journal-data.js)
# AVANCEMENT="dev/AVANCEMENT.md"  (registre exigé)
# ARCHIVE_AVANCEMENT=""          (ex. "dev/AVANCEMENT-clos.md" : lignes closes du registre, identifiants uniques sur les deux, aucune ligne close restée au registre hors lot ouvert)
# LISTES_PERMISES=""             (fichiers autorisés à tenir des cases à cocher, exception nommée)
# CITES=""                       (ex. "dev/methode/" : annexes des skills tenues dans le dépôt, contrôlées par --annexes)
# CONTROLES=""                   (ex. "différentiel sonde fuzz" : résultat de chacun exigé dans la ligne « Contrôles: » du commit étiqueté)
# REVUE_MOTIFS=10               (revue des motifs due toutes les 10 étiquettes depuis la dernière étiquette revue-motifs-…, et après une majeure livrée sans revue ; 0 : non suivie)
# LOTS="dev/lots"                (dossier des cahiers de lots : --suivant, vue d'avancement)
# VUE_PORT=""                    (ex. 8850 : force le port de la vue d'avancement, sinon calculé depuis PROJET ; renseigné, ses copies sont requises)
# SKILLS_SOURCE=""               (ex. "skills" : le dépôt est la source de ses skills, contrôlées là plutôt que dans la copie installée)
# TESTS=""                       (ex. "tests/tout.sh" : suite jouée avant d'étiqueter, verdict gardé par arbre ; vide : « non contrôlée »)
# ETIQUETTE_SAUTS=""             (ex. "v3.0" : étiquettes admises hors de la suite vX.Y → vX.Y+1 ou vX+1.0)
# NOMS_SECRETS_PERMIS=""         (ex. ".npmrc" : fichiers suivis à dessein malgré un nom de secret, lus par le hook de commit ; exception nommée, fichier par fichier)
# DEPOTS_DISTANTS=""             (ex. "origin" : dépôts distants voulus ; tout autre fait échouer chaque passe)
# PROPRIETAIRE=""                (ex. le prénom du propriétaire : nommé dans les messages et reconnu dans le champ « qui » des lignes V ; vide : « le propriétaire »)
# FORME_STRICTE=""               (ex. "0" : un écart de forme se signale par « ! » au lieu de refuser, le temps de mettre le dépôt en forme)
# AJOUT_SEUL=""  REECRITURES=""  (ex. "references/historique.md", "v2.4" : fichiers en ajout seul ; étiquettes à réécriture décidée)
# CHANGELOG_HORS=""              (ex. "data/" : chemins hors du livré pour l'entrée due quand un chemin bouge)
# ENTRETIEN=""  REGLES_FICHIERS="" (ex. "skills/*/SKILL.md" : règle d'entretien ; fichiers de règles au-delà de CLAUDE.md et .claude/rules/)
# PORTEURS=".claude/"  ARCHITECTURE=""  COMPOSANTS="" (porteurs de gestes à risque ; page d'architecture et composants qu'elle décrit)
# PRODUITS=""                    (ex. "org/produit" : dépôts dont les PR ferment des lignes d'ici, bloc « Registre: » ;
#                                  retards listés à chaque passe, fermés par --fermer ; FERMER_DEPUIS : premiers commits lus)
# REPRISE=""                     (ex. "outils/reprise.sh" : commande de reprise, code 1 = geste dû ; échec sans --strict, « ! » sous --strict)
# STATUT_SIGNAL=350 STATUT_MAX=600 STATUT_REFUS="" (statut d une ligne ouverte : signalé au-delà du premier ; au-delà du second, refusé
#                                  pour une ligne neuve, et pour toutes une fois STATUT_REFUS=1 posé par la PR qui migre le registre)
# VOISINES_OCTETS=50000          (--voisines : en dessous, le registre se lit en entier)
# SAVOIR_LIGNES=60  SAVOIR_CAR=300   (section « Savoir » du contexte : plafonds signalés, sans échec ; 0 : non contrôlé ; non numérique ou négatif : échec)
# INDEX_PIECES="dev/pieces.index"
# Les règles propres au projet vont dans le CLAUDE.md du dépôt (PROMPT, REGLES et DEPOT, clés du fichier de reprise retiré
# le 12/10/2026, ne sont plus lues : refusées depuis le 16/11/2026, comme FEUILLE et FEUILLE_TAG ; OUTILS, refusée aussi, l'est selon FORME_STRICTE).
