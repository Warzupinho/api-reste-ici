# Livrables du projet Radar

Groupe : Antoine (`Warzupinho`), Thomas (`tstg-sudo`), Jess (`roussjes`). Domaine étudié : `anssi.gouv.fr`. Collecte du 17/12/2026.

Ce dossier réunit ce que le sujet demande de remettre, en un seul endroit.

| Fichier | Contenu |
|---|---|
| `fiche-exposition-anssi.gouv.fr.pdf` | Fiche d'exposition (6 pages) : synthèse, cartographie, certificats et sous-domaines, services et vulnérabilités, fiabilité des sources, limites et recommandations |
| `anssi.gouv.fr_2026-12-17_1342/sous-domaines-resolus.csv` | Sous-domaines trouvés dans les certificats, avec statut DNS, adresses et **date de collecte** |
| `anssi.gouv.fr_2026-12-17_1342/noms-certificats.csv` | Noms d'hôtes relevés dans les certificats (crt.sh), avec date de collecte |
| `anssi.gouv.fr_2026-12-17_1342/cve.csv` | 10 CVE du lot A : CVSS, EPSS, présence au catalogue KEV, priorité, avec **date de collecte** |
| `anssi.gouv.fr_2026-12-17_1342/internetdb.csv` | Résultat InternetDB pour l'IP principale (404 : IP inconnue) |

Les CSV ont pour séparateur le point-virgule, sont encodés en UTF-8 avec fins de ligne LF, et s'ouvrent dans un tableur.

## À lire avant d'interpréter

- **Un seul sous-domaine résolu** (`www.anssi.gouv.fr`) : le sujet en demande au moins cinq. Le domaine n'en compte pas davantage dans les journaux de certificats ; c'est une limite de couverture, indiquée dans la fiche.
- **Les CVE sont celles du lot A de l'enseignant.** InternetDB ne connaissait pas l'IP (404), donc aucune CVE n'a été remontée pour ce domaine. Ce sont des cas d'étude : elles ne permettent **aucune conclusion sur `anssi.gouv.fr`**.
- Aucune donnée personnelle n'est republiée (contacts du registre, contact d'abus, adresses de rapports DMARC).

## Refaire la collecte

Les CSV ont été produits par un rejeu complet de la collection avec Newman (29 requêtes, 78 assertions, 0 échec). Pour les régénérer : `bash rejeu/rejeu-newman.sh` ; les fichiers sont écrits dans `livrables/<domaine>_<date>/`. Pour tester dans Postman : `docs/test-postman.md`.
