#!/usr/bin/env python3
"""Extrait du journal de console de Newman les listes à rendre : noms vus dans les certificats, sous-domaines
résolus, état InternetDB et CVE (avec leurs dates de collecte). Aucune donnée n'est inventée : seules les lignes
« [LIVRABLE-...] » écrites par la collection sont lues.
Usage : python3 rejeu/extraire-livrables.py rapports/<journal>.txt <domaine>"""
import re, sys, pathlib

if len(sys.argv) != 3:
    sys.exit(__doc__)
journal, domaine = sys.argv[1], sys.argv[2]
texte = pathlib.Path(journal).read_text(encoding="utf-8")
# Newman coupe les lignes longues dans un cadre : on retire le cadre et les retours à la ligne, puis on lit les balises.
a_plat = re.sub(r"\n[ \t]*[│|] ?", "", texte)
motif = re.compile(r"\[LIVRABLE-(NOM|SD|IDB|CVE)\]\s*([^\s'\"]+)")
lignes = {"NOM": [], "SD": [], "IDB": [], "CVE": []}
for genre, contenu in motif.findall(a_plat):
    lignes[genre].append(contenu.split(";"))

date = re.search(r"(\d{4}-\d{2}-\d{2}_\d{4})", journal)
dossier = pathlib.Path("livrables") / (domaine + "_" + (date.group(1) if date else "sans-date"))
dossier.mkdir(parents=True, exist_ok=True)

def ecrire(nom, entete, rows):
    chemin = dossier / nom
    with chemin.open("w", encoding="utf-8", newline="\n") as f:
        f.write(";".join(entete) + "\n")
        for r in rows:
            f.write(";".join(r) + "\n")
    print("livrable :", chemin, "(" + str(len(rows)) + " lignes)")

ecrire("noms-certificats.csv", ["nom", "date_collecte"], lignes["NOM"])
ecrire("sous-domaines-resolus.csv", ["nom", "statut_dns", "adresses", "alias_cname", "date_collecte"], lignes["SD"])
ecrire("internetdb.csv", ["ip", "statut", "ports", "nb_cve", "date_collecte"], lignes["IDB"])
ecrire("cve.csv", ["cve", "cvss", "severite", "epss", "percentile_epss", "kev", "priorite", "publiee", "date_epss", "date_collecte"], lignes["CVE"])
