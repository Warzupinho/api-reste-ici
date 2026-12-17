# Radar – fiche d'exposition par reconnaissance passive

Projet « API REST pour l'administration réseau » (RootIT Lab, M1 SI et M1 SRC).

Radar produit la **fiche d'exposition** d'un nom de domaine à partir de **sources publiques tierces uniquement**, grâce à une collection Postman (format v2.1) pilotée par deux variables : `domaine`, puis `ip`.

- Domaine étudié par le groupe : **`anssi.gouv.fr`** (annoncé à l'enseignant et accepté).
- Pour rejouer sur un autre domaine, **seule la variable `domaine` change**.

## Cadre et règles respectées

Le projet est strictement **passif** :

- aucune requête vers les systèmes de la cible, hormis la résolution DNS et l'affichage de sa page d'accueil ;
- aucun scan, aucun test d'intrusion, aucune tentative de connexion ;
- délais imposés entre appels : **NVD ≥ 6 s**, **crt.sh ≥ 5 s** (appliqués automatiquement par la collection, voir ci-dessous) ;
- `sourceapp` renseigné pour RIPEstat, User-Agent explicite sur chaque requête (`radar-groupe-anssi/1.0`), InternetDB utilisé hors usage commercial ;
- **aucun secret** dans le dépôt, aucune donnée personnelle republiée (noms et courriels de contacts trouvés dans les registres, contacts d'abus) ;
- toute découverte sérieuse n'est pas exploitée : elle est signalée à l'enseignant.

## Contenu du dépôt

```
radar.postman_collection.json      Collection complète à importer (dossiers assemblés)
dossiers/                          Un fichier par dossier, pour la relecture et le suivi Git
  dossier-0-configuration.postman_collection.json
  dossier-1-dns.postman_collection.json
  dossier-2-rdap.postman_collection.json
  dossier-3-ripestat.postman_collection.json
  dossier-4-crtsh.postman_collection.json
  dossier-5-internetdb.postman_collection.json
  dossier-6-vulnerabilites.postman_collection.json
environnements/
  radar-anssi.gouv.fr.postman_environment.json   Environnement d'exemple (aucun secret)
livrables/                         Ce que le sujet demande de remettre (voir livrables/LISEZ-MOI.md)
  fiche-exposition-anssi.gouv.fr.pdf             Fiche d'exposition (6 pages)
  anssi.gouv.fr_2026-12-17_1342/                 Listes CSV : sous-domaines, certificats, CVE (avec dates de collecte), InternetDB
  LISEZ-MOI.md
docs/
  fiabilite-sources.md             Tableau de fiabilité des sources (six critères), même contenu que la fiche
  test-postman.md                  Tester la collection dans Postman, pas à pas
  guide-requetes.md                Explication de toutes les requêtes (préparation de la soutenance)
  plan-soutenance.md               Plan de la soutenance de 15 minutes et répartition
openapi/
  radar.openapi.yaml               Contrat OpenAPI 3 de l'API Radar (module choisi)
  securite.md                      Lecture OWASP API Security Top 10 du contrat
  radar-openapi.postman_collection.json   Collection générée par l'import de la spécification dans Postman
rejeu/
  rejeu-newman.sh                  Rejeu en ligne de commande avec Newman
  extraire-livrables.py            Extrait les listes de sous-domaines et de CVE (avec dates) du journal
.gitignore / .gitattributes        Rapports et secrets exclus, fins de ligne normalisées
```

Le fichier `radar.postman_collection.json` est celui à importer. Les fichiers de `dossiers/` sont les mêmes dossiers pris séparément : ils servent à relire et à attribuer les contributions dossier par dossier.

## Importer et rejouer dans Postman

1. Postman → **Import** → `radar.postman_collection.json`.
2. Postman → **Import** → `environnements/radar-anssi.gouv.fr.postman_environment.json`.
3. Choisir l'environnement **« Radar – anssi.gouv.fr »** en haut à droite.
4. Ouvrir la collection → **Run** (Collection Runner), exécuter **dans l'ordre**, sans réordonner. Aucun délai n'est à régler dans le Runner : la collection attend toute seule.
5. Lire les résultats dans l'onglet *Test Results* et dans la console Postman (lignes `[collecte] …`).

Un rejeu complet dure environ **deux minutes** : le délai de 6,5 s entre deux appels à la NVD (une CVE par appel) en fait l'essentiel. crt.sh peut répondre en 20 à 30 secondes : dans Postman, régler **Settings → General → Request timeout** sur 120000 ms (Newman le fait déjà).

### Rejouer sur un autre domaine

Deux possibilités, une seule variable à modifier :

- dans Postman : changer la valeur de `domaine` dans l'environnement (ou dupliquer l'environnement, un par domaine) ;
- en ligne de commande : `bash rejeu/rejeu-newman.sh <domaine>`.

## Ordre de rejeu

La collection est organisée en dossiers numérotés, à rejouer de haut en bas : chaque dossier réutilise les variables posées par les précédents.

| Dossier | Contenu | Source | État |
|---|---|---|---|
| 0 – Configuration | Contrôle des variables, remise à zéro de l'état | Cloudflare DoH (SOA) | Fait |
| 1 – DNS | A, AAAA, MX, NS, TXT, SPF, DMARC, comparaison Cloudflare / Google | Cloudflare DoH, Google DNS | Fait |
| 2 – RDAP | Bureau d'enregistrement, dates, statuts, DNSSEC, cohérence avec les NS du DNS, alertes d'expiration | rdap.org | Fait |
| 3 – RIPEstat | Préfixe, AS, nature de l'hébergeur, contact d'abus (non republié), validation RPKI | RIPEstat | Fait |
| 4 – crt.sh | Certificats (valides, émetteurs, dates), noms de machines, résolution DNS d'un échantillon de sous-domaines (20 au plus, arrêt à 8 résolus) | crt.sh, Cloudflare DoH | Fait |
| 5 – InternetDB | Ports, logiciels et CVE connus de l'IP (le 404 est un résultat) | InternetDB | Fait |
| 6 – Vulnérabilités | 10 CVE au plus (InternetDB, sinon lot A de l'enseignant), CVSS, EPSS groupé, CISA KEV, règle de priorité P1/P2/P3 | NVD, FIRST EPSS, CISA | Fait |

Les dossiers 2 et 3 ne lisent jamais les contacts personnels des registres : seuls sont conservés le nom du bureau d'enregistrement (une société), les dates, les statuts, les serveurs de noms, l'état DNSSEC, l'AS et la validité RPKI. Le contact d'abus du réseau est simplement noté « publié : oui ou non ».

## Variables

| Variable | Rôle | Qui la renseigne |
|---|---|---|
| `domaine` | Domaine étudié | Environnement (seule variable à changer) |
| `sourceapp` | Identifiant envoyé à RIPEstat (`radar-groupe-anssi`) | Collection |
| `user_agent` | User-Agent de toutes les requêtes (`radar-groupe-anssi/1.0`) | Collection |
| `delais_ms` | Délai minimal entre deux appels, par hôte (défaut 500 ms, crt.sh 5 500 ms, NVD 6 500 ms) | Collection |
| `ip` | IP principale du domaine | Posée par la requête 1.1 |
| `sous_domaine` | Sous-domaine en cours de résolution | Posée par le dossier 4 |
| `cidr`, `asn`, `as_holder`, `as_type` | Préfixe annoncé, AS annonceur, son détenteur et sa nature probable | Posées par le dossier 3 |
| `sous_domaine`, `sd_file` | Sous-domaine en cours de résolution, file des suivants | Posées par le dossier 4 |
| `cves`, `cve_courante`, `cve_origine` | CVE retenues, CVE en cours d'analyse, origine du choix | Posées par le dossier 6 |
| `journal` | Journal de collecte (requête, source, code HTTP, date) | Script de la collection |

Les autres variables (MX/NS/TXT, SPF, DMARC, données RDAP, RIPEstat, etc.) sont posées automatiquement par les requêtes et **effacées par la requête 0.1** au début de chaque rejeu. Aucune valeur n'est recopiée à la main.

## Conception de la collection

- **Un script commun** (collection) ajoute le User-Agent et attend le délai propre à chaque hôte avant l'appel. Les délais NVD et crt.sh ne dépendent donc pas de la personne qui rejoue.
- **Un journal** consigne pour chaque requête : nom, source, code HTTP et date de collecte.
- **Chaque requête** porte un nom numéroté (« 1.3 – MX du domaine ») et une documentation : ce qu'elle cherche, comment lire la réponse, les cas à signaler.
- Les hôtes sont écrits en clair dans les URL, pour qu'on voie d'un coup d'œil à qui chaque requête s'adresse.

## Répartition des tâches et contributions

Les deux membres SRC portent plutôt l'infrastructure et le réseau, le membre SI porte la sécurité et les risques. Chacun relit et sait expliquer toute requête de la collection ; les commits sont faits sous le nom de chacun.

| Membre | Filière | GitHub | Responsabilités |
|---|---|---|---|
| Thomas | SRC | `tstg-sudo` | Infrastructure : dossiers 1 et 2, machines de rejeu, section « cartographie » de la fiche, relectures des dossiers 4 et 5 |
| Jess | SRC | `roussjes` | Qualité et réseau : dossiers 0 et 3, assemblage de la collection, README, dépôt Git, mise en page de la fiche, endpoints et schémas OpenAPI, relecture du dossier 6 |
| Antoine | SI | `Warzupinho` | Risques et sécurité : dossiers 4, 5 et 6, tableau de fiabilité, contrôle du respect du cadre, sections 3 à 5 de la fiche, partie sécurité OpenAPI, relectures des dossiers 1 à 3 |

Les sections 1 (synthèse) et 6 (limites et recommandations) de la fiche sont rédigées à trois.

## Module choisi : contrat d'API OpenAPI 3

Le module retenu est la **spécification OpenAPI 3** d'une API « Radar » qui exposerait la fiche d'exposition. C'est un **contrat seulement : rien n'est implémenté**.

- `openapi/radar.openapi.yaml` : 13 opérations (lancer, suivre et supprimer une analyse ; lire la fiche en JSON ou en PDF, ou par section : cartographie, certificats, expositions, vulnérabilités, fiabilité ; règle de priorité ; santé). Paramètres, schémas, exemples tirés de la fiche d'`anssi.gouv.fr`, authentification OAuth 2.0 (*client credentials*) avec trois portées, codes d'erreur au format `application/problem+json`.
- `openapi/securite.md` : lecture du contrat selon l'OWASP API Security Top 10 (2023).
- `openapi/radar-openapi.postman_collection.json` : la collection obtenue en important la spécification dans Postman (13 requêtes, classées par étiquette).

Pour la regénérer : Postman → **Import** → `openapi/radar.openapi.yaml` → générer une collection. La spécification a été validée avec `openapi-spec-validator`, et ses exemples contrôlés contre ses schémas.

## Livrables

- `radar.postman_collection.json` (v2.1) et l'environnement d'exemple sans secret ;
- listes des sous-domaines et des CVE, avec leurs dates de collecte (`livrables/anssi.gouv.fr_2026-12-17_1342/`) ;
- fiche d'exposition en PDF (6 pages, `livrables/`) : synthèse, cartographie, certificats et sous-domaines, services et vulnérabilités, tableau de fiabilité sur les six critères du cours (éditeur, fraîcheur, méthode, couverture, cohérence, conditions d'usage), limites et recommandations ;
- spécification OpenAPI 3 (`openapi/`) ;
- ce README.

## Rejeu avec Newman (secours)

Prérequis : Node.js et `npm install -g newman@6.2.3`.

```bash
bash rejeu/rejeu-newman.sh anssi.gouv.fr
```

Le script vérifie le format du domaine, lance la collection et écrit un rapport JSON et le journal de la console, datés, dans `rapports/` (dossier ignoré par Git). Il extrait ensuite, dans `livrables/<domaine>_<date>/`, les listes à rendre : noms vus dans les certificats, sous-domaines résolus, état InternetDB et CVE avec leurs priorités et dates de collecte. Un environnement différent peut être passé en second argument.

## Usage responsable

Radar ne s'utilise que sur des domaines dont l'étude a été annoncée et acceptée. Les accès non autorisés à un système d'information sont punis par le Code pénal (art. 323-1 et suivants) : en cas de doute, ne pas lancer de requête et demander à l'enseignant.

---

Tout ou partie de ce projet est réalisé à l'aide d'un assistant IA.
