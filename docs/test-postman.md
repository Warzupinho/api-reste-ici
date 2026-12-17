# Tester la collection dans Postman

Ce guide permet de valider la collection **en dix minutes**, depuis un PC, sans le HomeLab. Il sert aussi de procédure pour la démonstration de la soutenance.

## 1. Importer

1. Ouvrir Postman (application de bureau, version récente).
2. **Import** (en haut à gauche) puis glisser-déposer ces deux fichiers du dépôt :
   - `radar.postman_collection.json`
   - `environnements/radar-anssi.gouv.fr.postman_environment.json`
3. Vérifier à gauche, dans *Collections*, que **Radar** contient 7 dossiers (0 à 6).
4. En haut à droite, choisir l'environnement **Radar – anssi.gouv.fr** dans la liste déroulante (par défaut : *No environment*). **Sans cette étape, le test « domaine renseigné » échoue.**

## 2. Régler le délai d'attente (une seule fois)

*Settings* (engrenage) → *General* → **Request timeout in ms** = `120000`.
crt.sh répond parfois en 20 à 30 secondes : avec le réglage par défaut, la requête 4.1 peut être coupée à tort.

## 3. Lancer toute la collection

> **Il faut utiliser le Runner. Un clic sur *Send* ne fait pas tourner les boucles (4.2 et 6.2).**

1. Clic droit sur la collection **Radar** → **Run collection** (ou le bouton *Run*).
2. Vérifier : l'environnement **Radar – anssi.gouv.fr** est sélectionné, **Delay** = 0 (le délai est déjà dans les scripts), *Persist responses* : sans importance.
3. Cliquer **Run Radar**.

**Durée attendue : environ 1 min 30 à 2 min.** C'est normal : la NVD impose 6 s entre deux appels et crt.sh 5 s.

## 4. Résultat attendu

| Indicateur | Valeur attendue |
|---|---|
| Itérations | 1 |
| Requêtes exécutées | environ 29 à 31 (les boucles 4.2 et 6.2 varient) |
| Tests réussis | **78 sur 78** (parfois 76 si crt.sh a répondu 404, voir ci-dessous) |
| Échecs | 0 |

Valeurs métier à retrouver :

| Requête | Ce qu'on doit voir |
|---|---|
| 1.1 | IP `193.70.123.152` |
| 1.6 / 1.7 | SPF `-all` ; DMARC `p=reject` |
| 2.1 | NAMESHIELD, expire le 18/05/2027, DNSSEC signé |
| 3.1 / 3.2 | `193.70.0.0/17`, AS16276, OVH SAS |
| 3.4 | RPKI `valid` |
| 4.1 | 2 noms, 0 certificat valide |
| 4.2 | 1 sous-domaine résolu (`www`) |
| 5.1 | HTTP 404 (IP inconnue d'InternetDB) |
| 6.x | 10 CVE du lot A, 9 en P1 et 1 en P2 |

Pour lire les résultats détaillés (tableau de CVE, constats, alertes) : ouvrir la **Console Postman** (*View → Show Postman Console*, ou `Ctrl+Alt+C`) **avant** de lancer le Run. Chaque requête y écrit une ligne `[collecte]` (requête, source, code HTTP, date) et ses constats.

## 5. Si quelque chose est rouge

| Symptôme | Cause probable | Que faire |
|---|---|---|
| `domaine renseigné` rouge en 0.1 | Environnement non sélectionné | Choisir **Radar – anssi.gouv.fr** en haut à droite, relancer |
| Variable `ip` vide, 3.x et 5.1 rouges | La 1.1 n'a pas tourné (une requête a été lancée seule) | Relancer **toute la collection** depuis la 0.1 |
| 4.1 en erreur (404, 502, 503, timeout) | crt.sh instable, ou délai d'attente trop court | Vérifier le réglage `120000`, relancer le Run. À signaler comme fiabilité de la source |
| 6.2 en 403 ou 429 | La NVD limite les appels | Attendre 30 secondes puis relancer. **Ne jamais baisser les délais** |
| 4.2 ou 6.2 ne tournent qu'une fois | Lancé avec *Send* au lieu du Runner | Utiliser *Run collection* |
| Réponses vides, erreur réseau | Réseau qui bloque (école) | Partager la connexion du téléphone (4G/5G) |

Un 404 de crt.sh fait échouer 2 assertions sur 78 : ce n'est pas un défaut de la collection. Relancer suffit.

## 6. Changer de domaine (demande du jury)

Le jury impose un domaine : on ne change **que** la variable `domaine`.

1. Cliquer l'œil en haut à droite (*Environment quick look*) → **Edit** à côté de l'environnement.
2. Remplacer `anssi.gouv.fr` par le domaine du jury, en minuscules, sans `https://` ni `/`.
3. **Save**, puis relancer le Runner (étape 3).

Rien d'autre à modifier : `ip`, `asn`, `cidr`, la file de sous-domaines et les CVE sont recalculés. La requête 0.1 remet à zéro tout ce que le rejeu précédent avait écrit.

## 7. Rejeu avec Newman (plan B, sans interface)

Si Postman pose problème pendant la soutenance : dans un terminal du PC, depuis le dossier du dépôt.

```bash
npm install -g newman
newman run radar.postman_collection.json \
  -e environnements/radar-anssi.gouv.fr.postman_environment.json \
  --timeout-request 120000
```

Ou, pour obtenir aussi les fichiers de livrables : `bash rejeu/rejeu-newman.sh`. Ils sont écrits dans `livrables/<domaine>_<date>/`.

## 8. Contrôle d'intégrité des fichiers

Pour se rassurer avant le rendu, ces fichiers doivent s'ouvrir dans Postman sans message d'erreur :

- `radar.postman_collection.json` : collection complète ;
- `dossiers/dossier-0…6-*.postman_collection.json` : un fichier par dossier, utilisable seul à condition d'avoir rejoué les précédents ;
- `openapi/radar-openapi.postman_collection.json` : la spécification OpenAPI importée comme collection (illustration du module, pas utilisée pour la collecte).
