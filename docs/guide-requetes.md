# Guide des requêtes Radar

Ce guide explique, dans l'ordre de la collection, **ce que fait chaque requête, ce qu'on lit dans la réponse, ce qu'on a trouvé sur `anssi.gouv.fr` et ce qu'il faut savoir dire si le jury pose la question**. Il est fait pour que chacun des trois puisse expliquer n'importe quelle requête, comme le demande le sujet.

Les résultats cités sont ceux de la collecte du **17/12/2026, 13 h 42 UTC** (rejeu sur la VM `rd-run01`). Les numéros (1.3, 4.2…) sont ceux de la collection.

## 1. L'idée générale en cinq minutes

On cherche à répondre à la question : **« qu'est-ce qu'un inconnu peut apprendre sur ce domaine sans jamais toucher à ses serveurs ? »** On le fait uniquement en interrogeant des services publics tiers.

La collection avance comme une enquête, en six étapes. Chaque étape réutilise ce que la précédente a trouvé, grâce aux **variables** :

| Étape | Question posée | Source | Variable produite |
|---|---|---|---|
| 1. DNS | Quelle adresse, quels serveurs de noms, quelle messagerie ? | Cloudflare et Google (DNS par HTTPS) | `ip` |
| 2. RDAP | Qui a enregistré le domaine, jusqu'à quand, avec quel verrou ? | rdap.org | (lecture seule) |
| 3. RIPEstat | À qui appartient le réseau de cette IP ? Est-il protégé contre le détournement ? | RIPEstat | `cidr`, `asn` |
| 4. crt.sh | Quels noms l'organisation a-t-elle mis dans ses certificats ? | crt.sh puis DNS | `sous_domaine` |
| 5. InternetDB | Que sait-on déjà des ports et logiciels de cette IP ? | InternetDB (Shodan) | `idb_vulns` |
| 6. Vulnérabilités | Quelles CVE comptent vraiment, et dans quel ordre ? | CISA KEV, NVD, FIRST EPSS | `cves`, tableau final |

**La seule valeur saisie à la main est `domaine`.** Tout le reste est récupéré dans les réponses par des scripts. C'est ce qui permet de rejouer la même collection sur un autre domaine en changeant une seule ligne.

### La règle d'or : passif uniquement
Aucune requête ne part vers les serveurs du domaine étudié. On ne parle qu'à des tiers. Le DNS par HTTPS interroge Cloudflare ou Google, pas `anssi.gouv.fr`. On n'a jamais ouvert le site, testé un port ou une connexion. Si le jury demande « pourquoi pas un scan ? » : parce que c'est interdit par le sujet et par le Code pénal (articles 323-1 et suivants), et parce que les bases publiques répondent déjà à la question.

## 2. Les deux scripts communs (niveau collection)

Ils s'exécutent pour **chaque** requête. Il faut savoir les expliquer, ils sont au cœur du respect du cadre.

### Script avant requête : User-Agent et délais
1. Il lit l'hôte visé (par exemple `services.nvd.nist.gov`).
2. Il ajoute l'en-tête **`User-Agent: radar-groupe-anssi/1.0`**. Le sujet demande un User-Agent explicite : si une source veut contacter le groupe, elle sait qui appelle.
3. Il lit la variable `delais_ms` (un petit JSON : 500 ms par défaut, **5 500 ms pour crt.sh, 6 500 ms pour la NVD**). Ce sont les délais imposés (5 s et 6 s) avec une marge.
4. Il regarde **quand on a appelé cet hôte la dernière fois** (variable `_dernier_appel_<hôte>`). S'il faut attendre, il le dit dans la console (`[délai] … attente de … ms`) et attend avec `setTimeout`.
5. Le délai est **par hôte** : on peut enchaîner des appels vers des hôtes différents sans attendre, mais pas deux appels à la NVD à la suite.

> Pourquoi c'est important : « on ne clique pas sur Send en rafale » (sujet). Le délai est dans la collection, donc il ne dépend pas de la personne qui rejoue.

### Script après requête : le journal de collecte
Pour chaque appel, il enregistre un petit enregistrement : **nom de la requête, source, code HTTP, date** (variable `journal`) et l'écrit dans la console (`[collecte] 1.1 – … | cloudflare-dns.com | HTTP 200 | 2026-12-17T…`). Le sujet exige « pour chaque résultat retenu, le code HTTP, la source et la date de collecte » : c'est ça.

## 3. Les variables

| Variable | Rôle | Posée par |
|---|---|---|
| `domaine` | Le domaine étudié. **Seule valeur à changer.** | L'environnement |
| `sourceapp` | Identifiant exigé par RIPEstat | Collection |
| `user_agent` | User-Agent de toutes les requêtes | Collection |
| `delais_ms` | Délais minimaux par hôte | Collection |
| `ip` | IP principale du domaine | **1.1** |
| `cidr`, `asn`, `as_holder`, `as_type` | Préfixe, numéro d'AS, détenteur, nature probable | **3.1 et 3.2** |
| `sd_file`, `sous_domaine` | File des sous-domaines et sous-domaine en cours | **4.1** et **4.2** |
| `idb_vulns` | CVE vues par InternetDB | **5.1** |
| `cves`, `cve_courante`, `cve_origine` | CVE retenues, CVE en cours, d'où elles viennent | **6.1** |
| `journal` | Journal de collecte | Script commun |

La requête **0.1** vide toutes les variables écrites par un rejeu précédent. Sans elle, on pourrait lire le résultat d'un autre domaine.

## 4. Requête par requête

### 0. Configuration

#### 0.1 – Contrôle de la configuration et remise à zéro
- **Appel** : `GET cloudflare-dns.com/dns-query?name={{domaine}}&type=SOA`.
- **À quoi ça sert** : vérifier que tout est prêt avant de collecter, et **remettre à zéro** les variables. On interroge le SOA du domaine : c'est une simple résolution DNS, qui prouve en même temps que le domaine existe.
- **Les 6 tests** : `domaine` renseigné, format valide (minuscules, pas de `https://`), `sourceapp` renseigné, User-Agent présent, HTTP 200, Status DNS = 0.
- **Si un test échoue** : « domaine renseigné » rouge = l'environnement n'est pas sélectionné ; Status 3 = NXDOMAIN (le domaine n'existe pas).
- **Question possible** : « pourquoi une requête de contrôle ? » → pour échouer tôt et proprement, et ne pas mélanger deux rejeux.

### 1. DNS par HTTPS

Le DNS par HTTPS (DoH) envoie la question DNS dans une requête HTTPS à un résolveur public. Le résolveur interroge les serveurs du domaine à notre place : **le domaine ne reçoit rien de nous**.

Dans toutes les réponses : **`Status` 0** = tout va bien (NOERROR) ; 3 = le nom n'existe pas (NXDOMAIN) ; 2 = le résolveur a échoué (SERVFAIL). **`Answer`** contient les enregistrements ; **`TTL`** est la durée de cache en secondes ; **`AD`** (*Authenticated Data*) vaut `true` si le résolveur a validé la signature DNSSEC.

#### 1.1 – A du domaine (Cloudflare)
- **Question** : quelles adresses IPv4 ?
- **Le script** range la **première adresse** dans `ip` (celle que les dossiers 3 et 5 réutiliseront) et toutes les adresses dans `ips_a`.
- **Trouvé** : `193.70.123.152`, TTL 10 800 s (3 heures), `AD=true`, pas de CNAME.
- **Cas à savoir** : un CNAME (type 5) = alias, souvent vers un CDN ; plusieurs A = répartition de charge ; sans A, `ip` reste vide et les dossiers 3 et 5 s'arrêtent.
- **Question possible** : « c'est quoi le TTL ? » → la durée pendant laquelle un résolveur garde la réponse en mémoire. 10 800 s, c'est trois heures : si l'adresse change, certains résolveurs garderont l'ancienne jusqu'à trois heures.

#### 1.2 – AAAA du domaine
- **Question** : quelles adresses IPv6 ?
- **Trouvé** : aucune. **Une réponse vide avec Status 0 n'est pas une erreur** : le nom existe mais n'a pas d'IPv6. C'est un constat (le domaine n'est joignable qu'en IPv4).
- **À savoir** : une IPv6 dans un autre préfixe que l'IPv4 pourrait trahir un second hébergeur.

#### 1.3 – MX du domaine
- **Question** : quels serveurs reçoivent le courrier du domaine ?
- **Trouvé** : **aucun MX**.
- **À savoir** : sans MX, un serveur qui veut écrire au domaine se rabat sur l'adresse A (RFC 5321), donc l'absence de MX **n'interdit pas** de recevoir du courrier. C'est le **MX nul** (`MX 0 .`, RFC 7505) qui déclare « ce domaine ne reçoit pas de courrier ». D'où notre recommandation n° 3.
- **À croiser** avec 1.6 (SPF) et 1.7 (DMARC) : ici tout est cohérent avec un domaine qui n'envoie ni ne reçoit.

#### 1.4 – NS du domaine
- **Question** : quels serveurs de noms font autorité ?
- **Le script** regroupe les serveurs par domaine parent pour compter les **opérateurs**.
- **Trouvé** : 5 serveurs, 3 opérateurs probables (`developpement-durable.gouv.fr`, `perf1.fr`, `perf1.com`). Plusieurs opérateurs = redondance voulue, pas de point de défaillance unique.
- **Attention** : le regroupement est une **heuristique** (on garde les derniers labels du nom), à présenter comme une estimation.
- **À rapprocher de 2.1** : les NS du RDAP doivent être les mêmes. Ici, identiques.

#### 1.5 – TXT du domaine
- **Question** : quels enregistrements TXT ?
- **À savoir** : les TXT disent beaucoup. Les jetons du type `google-site-verification=…` ou `MS=…` révèlent les **services tiers utilisés**. On les décrit dans la fiche par leur type, **sans republier les valeurs**.
- **Trouvé** : un seul TXT, le SPF.
- Le script recolle les morceaux : un TXT est découpé en blocs de 255 caractères.

#### 1.6 – SPF du domaine
- **Question** : qui a le droit d'envoyer du courrier au nom du domaine ?
- **Lire la fin** : `-all` = rejet strict ; `~all` = tolérance (*soft fail*) ; `?all` ou `+all` = aucune protection ; pas de `all` = politique incomplète.
- **Trouvé** : `v=spf1 -all` : le domaine déclare **n'envoyer aucun courrier**.
- **Test** : « au plus un enregistrement SPF » (deux `v=spf1` = erreur `permerror`, RFC 7208).
- **Limite à connaître** : le SPF autorise 10 résolutions DNS au plus ; le script en fait une estimation sans suivre les `include:`, ce qui demanderait d'autres requêtes.

#### 1.7 – DMARC du domaine
- **Question** : que doit faire un serveur qui reçoit un faux courrier prétendant venir du domaine ?
- **Où** : le TXT de `_dmarc.<domaine>`.
- **Lire `p=`** : `none` = observer seulement (aucune protection) ; `quarantine` = mettre en spam ; `reject` = refuser. `sp=` vaut pour les sous-domaines, `pct=` est la part de courrier concernée.
- **Trouvé** : `p=reject`, `sp=reject`, `pct=100`, rapports `rua` et `ruf` configurés. C'est la politique la plus stricte, sur tout le trafic.
- **Donnée personnelle** : les adresses de `rua` et `ruf` sont des contacts. Le script note **seulement qu'elles existent**.
- **Question possible** : « DMARC ou SPF, lequel protège ? » → ils se complètent. Le SPF dit *quels serveurs* peuvent envoyer ; DMARC dit *quoi faire* quand le contrôle échoue et lie le tout à l'adresse visible par l'utilisateur.

#### 1.8 – A du domaine (Google) et comparaison
- **Question** : Google donne-t-il la même réponse que Cloudflare ?
- **Le script** compare les deux ensembles d'adresses (`ecart_resolveurs`).
- **Trouvé** : identique, `AD=true` chez les deux.
- **Si une différence apparaît** (à expliquer, ce n'est pas une erreur) : répartition géographique, rotation d'adresses, caches à des moments différents, validation DNSSEC différente, filtrage propre à un résolveur.
- **Question possible** : « et si les deux différaient ? » → on le note comme constat et on propose la cause la plus probable (voir ci-dessus) au lieu de conclure à une anomalie.

### 2. RDAP

RDAP est le **successeur de WHOIS** : une API REST qui répond en JSON. `rdap.org` ne détient rien : il **redirige** vers le serveur RDAP du registre compétent (ici, celui du `.fr`). Postman et Newman suivent la redirection.

#### 2.1 – Enregistrement du domaine
- **Question** : qui a enregistré le domaine, quand, jusqu'à quand, dans quel état ?
- **Ce qu'on lit** : `events` (création, expiration, dernier changement), `status`, `secureDNS.delegationSigned`, `nameservers`, et l'entité de rôle `registrar`.
- **Le script** calcule les jours avant expiration, compare les NS avec 1.4, et pose deux alertes : **expiration dans moins de 60 jours** et **délégation non signée**. Une alerte est un constat, pas un échec de test.
- **Trouvé** : bureau d'enregistrement NAMESHIELD, créé le 16/03/2009, expire le 18/05/2027 (**152 jours**), statut `client transfer prohibited`, DNSSEC signé, 5 NS identiques à 1.4. **Aucune alerte.**
- **Donnée personnelle** : la réponse contient les contacts du titulaire. **Le script ne les lit pas.** On ne garde que le nom de la société (le bureau d'enregistrement).
- **À savoir** : `client transfer prohibited` est un verrou posé côté bureau d'enregistrement. Il existe aussi des verrous côté registre (*server transfer prohibited*), plus forts : c'est notre recommandation n° 2.
- **Cas** : 404 = le TLD n'a pas de RDAP, ou le nom n'est pas un domaine enregistrable (un sous-domaine n'a pas de fiche).
- **Question possible** : « DNSSEC, c'est quoi ? » → une signature cryptographique des réponses DNS, qui empêche de falsifier une réponse. `delegationSigned=true` veut dire que le registre publie la clé (enregistrement DS) qui relie le domaine à la chaîne de confiance de `.fr`.

### 3. RIPEstat (réseau)

RIPEstat est l'API du **RIPE NCC**, le registre des adresses IP pour l'Europe. On part de l'IP trouvée en 1.1. Le paramètre **`sourceapp`** identifie l'appelant : il est obligatoire pour un bon usage.

Trois rôles à ne pas confondre : le **titulaire du domaine** (RDAP), l'**hébergeur ou opérateur réseau** (celui qui détient l'AS, dossier 3), et un **CDN** (hébergeur dont l'IP sert des milliers de domaines : elle ne dit presque rien de l'organisation).

#### 3.1 – Préfixe et AS annonceur de l'IP
- **Question** : dans quel bloc d'adresses est cette IP, et qui l'annonce sur Internet ?
- **Vocabulaire** : un **préfixe** (ex. `193.70.0.0/17`) est un bloc d'adresses ; un **AS** (*Autonomous System*) est un réseau exploité par une organisation, identifié par un numéro ; le **BGP** est le protocole par lequel les AS s'annoncent leurs préfixes.
- **Trouvé** : IP `193.70.123.152` → préfixe `193.70.0.0/17` → **AS16276, OVH SAS**.
- **Le message « aligned to first-level less-specific »** est normal : l'IP seule n'est pas annoncée, RIPEstat renvoie le bloc plus large qui la contient.
- **Cas** : plusieurs AS pour un préfixe (MOAS) ; `announced=false` = pas routée à cet instant.

#### 3.2 – AS : détenteur et nature probable
- **Question** : qui est le détenteur, et est-ce un hébergeur, un CDN ou l'organisation elle-même ?
- **Le script** pose `as_type` par **heuristique** (le nom du détenteur contient-il un CDN ou un grand nuage connu ?). Aide à la lecture, pas preuve.
- **Trouvé** : OVH SAS, « hébergeur ou opérateur (à confirmer) ». Donc **ce qu'on verra aux dossiers 5 et 6 relève d'abord d'OVH, pas de l'organisation**.
- **Question possible (celle du sujet)** : « pourquoi identifier l'hébergeur ? » → parce que ça change l'interprétation : les ports et les CVE vus sur une IP d'hébergeur peuvent concerner un autre client ou l'hébergeur lui-même.

#### 3.3 – Contact d'abus du réseau
- **Question** : le réseau publie-t-il une adresse pour signaler un incident ?
- **Donnée personnelle** : l'adresse peut être nominative. **Le script ne l'affiche pas et ne la stocke pas.** Il note seulement « publié : oui » et le nombre.
- **Trouvé** : contact d'abus publié (non reproduit).

#### 3.4 – Validation RPKI de l'annonce
- **Question** : l'annonce de ce préfixe par cet AS est-elle autorisée par une signature ?
- **Vocabulaire** : une **ROA** est une autorisation signée « cet AS a le droit d'annoncer ce préfixe, jusqu'à cette longueur ». Sans elle, quelqu'un peut annoncer le préfixe à tort (**détournement BGP**) et attirer le trafic.
- **Lire `status`** : `valid` = une ROA correspond ; `invalid` = une ROA existe mais ne correspond pas (anomalie à signaler) ; `unknown` = aucune ROA, annonce non protégée.
- **Trouvé** : `valid`, 1 ROA, longueur maximale 17.
- **Piège** : la validation porte sur **le préfixe de l'hébergeur**, pas sur le domaine. `valid` rassure sur le routage d'OVH, pas sur la sécurité de l'organisation.

### 4. Certificats et sous-domaines (crt.sh)

Chaque certificat TLS public est inscrit dans des **journaux publics** (*Certificate Transparency*, CT). crt.sh les rend consultables. On y lit les **noms** que l'organisation a mis dans ses certificats, donc beaucoup de ses sous-domaines, **sans toucher à ses serveurs**.

crt.sh est **lent et parfois en panne** (20 à 30 secondes, erreurs 404, 502, 503). Notre script retente jusqu'à 2 fois, et Newman attend jusqu'à 120 s. C'est aussi un point du tableau de fiabilité.

#### 4.1 – Certificats du domaine
- **Appel** : `GET crt.sh/?q=%25.{{domaine}}&output=json` (`%25` est le `%` encodé : « tout nom finissant par le domaine »).
- **Le script** :
  1. **fusionne les doublons** (précertificat et certificat final ont le même numéro de série) ;
  2. **ne garde que les noms d'hôtes** du domaine (un certificat peut contenir un courriel : écarté, donnée personnelle) ;
  3. compte les certificats **valides à ce jour** et ceux qui expirent sous 30 jours ;
  4. résume les émetteurs ;
  5. prépare la **file de sous-domaines** (20 au plus, sans le domaine lui-même ni les noms hexadécimaux générés automatiquement).
- **Trouvé** : 6 entrées, **4 certificats distincts**, **0 valide**, dernier émis le 02/10/2021, 2 noms seulement (`anssi.gouv.fr` et `www.anssi.gouv.fr`).
- **Limite de couverture** : crt.sh ne voit que ce qui est journalisé. Peu de noms ne veut pas dire peu de services. Un joker (`*.exemple.fr`) cache des sous-domaines.
- **Retours d'expérience du 17/12** : collecte complète sur `rd-run01`, deux 404 depuis un autre réseau. À rejouer en cas d'échec.
- **Question possible** : « pourquoi 6 entrées pour 4 certificats ? » → chaque certificat apparaît souvent deux fois, sous forme de précertificat (avant émission) et de certificat final. On les fusionne par numéro de série.
- **Question possible** : « aucun certificat valide, c'est grave ? » → on ne sait pas. Trois explications possibles non vérifiées : le site est servi sous un autre domaine, les certificats actuels ne sont pas dans les journaux consultés, ou crt.sh était incomplet. Le vérifier demanderait de contacter le site, hors cadre passif : on le signale comme **recommandation à confirmer par l'organisation**.

#### 4.2 – Résolution des sous-domaines
- **Appel** : le même que 1.1, mais avec `{{sous_domaine}}` à la place du domaine.
- **Comment ça boucle** :
  1. avant l'appel, le script prend le **premier nom de la file** et le place dans `sous_domaine` ;
  2. après l'appel, s'il reste des noms, il demande à Postman de **rejouer la même requête** (`setNextRequest`) ;
  3. on s'arrête quand la file est vide **ou** dès que 8 noms sont résolus (le sujet en demande 5 au moins ; la marge évite de passer sous le seuil si certains n'existent plus).
- **Important** : cette boucle ne fonctionne que **dans le Runner de Postman** (ou Newman), pas avec un simple clic sur *Send*.
- **Lire** : `résolu` (le nom a une adresse A : même IP que le domaine = même hébergement ; autre IP = autre service), `sans A`, `inexistant` (NXDOMAIN : le nom est dans un certificat mais plus dans le DNS).
- **Trouvé** : 1 seul sous-domaine résolu, `www.anssi.gouv.fr` → `193.70.123.152`, la même IP que le domaine. **Le sujet demande au moins 5 sous-domaines : avec ce domaine, la source n'en donne qu'un.** On l'écrit comme limite de couverture, pas comme échec.
- **Question possible** : « pourquoi un script de boucle plutôt que 5 requêtes écrites à la main ? » → parce que la liste change d'un domaine à l'autre : la même collection doit marcher sur n'importe quel domaine.

### 5. InternetDB

InternetDB (Shodan) publie, pour une IP, ce que des **scanners publics ont déjà observé** : ports ouverts, logiciels (CPE), étiquettes, noms inverses et CVE déduites. **Nous ne scannons rien.** Usage gratuit, **non commercial**, sans clé. Mise à jour environ chaque semaine.

#### 5.1 – Ports, logiciels et CVE connus de l'IP
- **Appel** : `GET internetdb.shodan.io/{{ip}}`.
- **Lire** : `ports`, `cpes` (logiciels et versions), `tags` (cdn, cloud, eol-os…), `hostnames`, `vulns`.
- **Trouvé** : **HTTP 404, IP inconnue.** InternetDB répond « No information available ».
- **Le 404 est un résultat.** Le sujet le dit. Cela veut dire « inconnue », pas « sans risque », pas « erreur ». Le test accepte donc 200 **et** 404.
- **Conséquence** : aucune CVE remontée, donc le dossier 6 bascule sur le **lot A de l'enseignant**.
- **Limites à connaître** : IP partagée sur un hébergeur mutualisé ; **CVE déduites, pas vérifiées** (une version vue est rapprochée d'une liste, sans test d'exploitabilité) ; une seule IP ; réponse sans date.
- **Question possible** : « InternetDB ne connaît pas l'IP, donc elle est sûre ? » → non. Cela veut dire que Shodan ne l'a pas (ou pas récemment) observée. L'absence de donnée n'est pas l'absence de service.

### 6. Vulnérabilités (KEV, NVD, EPSS)

Trois sources, trois sens différents. **À savoir par cœur** :

| Source | Ce qu'elle mesure | Nature | Piège |
|---|---|---|---|
| **NVD, CVSS** (0 à 10) | La **gravité technique théorique** de la faille | Une évaluation | Ne dit rien de l'exploitation réelle |
| **EPSS** (0 à 1) | La **probabilité** qu'elle soit exploitée dans les 30 jours | Un modèle statistique, mis à jour chaque jour | Une probabilité, pas un constat |
| **CISA KEV** | La faille est-elle **déjà exploitée** dans la nature ? | Un fait constaté | Catalogue américain, partiel : absent ≠ non exploité |

Le **percentile** EPSS situe la CVE parmi toutes les autres : 0,99 signifie « plus probablement exploitée que 99 % des CVE ».

#### 6.1 – Catalogue CISA KEV et choix des CVE
- **Appel** : `GET cisa.gov/…/known_exploited_vulnerabilities.json`, **téléchargé une seule fois** (le sujet le demande).
- **Avant l'appel** (script de pré-requête) : il **choisit les CVE** à analyser. Si InternetDB en a remonté (`idb_vulns`), on prend les 10 premières. **Sinon, on prend le lot A fourni par l'enseignant.** L'origine est gardée dans `cve_origine`.
- **Après l'appel** : il ne garde du catalogue que les entrées des CVE retenues.
- **Trouvé** : catalogue version `2026.12.16` (1 850 entrées), **5 CVE du lot A sur 10 dans le KEV**.
- **À dire** : les CVE du lot A sont des **cas d'étude fournis pour l'exercice**. Leur présence ne permet **aucune conclusion sur le domaine**.

#### 6.2 – Description et score CVSS (NVD), en boucle
- **Appel** : `GET services.nvd.nist.gov/rest/json/cves/2.0?cveId={{cve_courante}}`, **une CVE par appel**, en boucle (comme 4.2).
- **Délai** : 6,5 s entre deux appels (le sujet impose 6 s : sans clé, la NVD limite à 5 requêtes par 30 secondes). Dix CVE prennent donc **environ une minute**, c'est l'essentiel de la durée du rejeu.
- **Le script** prend le score CVSS dans cet ordre : **v3.1, puis 3.0, puis 4.0, puis 2.0**, avec sa sévérité.
- **Cas** : 403, 429 ou 503 = la NVD limite ou est indisponible. **Rejouer plus tard, ne jamais réduire le délai.** Pas de score = CVE récente en attente d'analyse, notée « non évaluée ».
- **Question possible** : « pourquoi pas une seule requête pour les dix ? » → l'API CVE de la NVD prend un identifiant à la fois dans notre usage ; EPSS, lui, accepte une liste (voir 6.3).

#### 6.3 – EPSS en un appel groupé, puis priorisation
- **Appel** : `GET api.first.org/data/v1/epss?cve={{cves}}` avec la liste des dix CVE séparées par des virgules : **un seul appel** (le sujet l'exige).
- **Le script ensuite** assemble pour chaque CVE : CVSS (6.2), KEV (6.1), EPSS (6.3), puis applique la **règle de priorité** et trie par EPSS décroissant. Le tableau final est dans la console et dans `cve_table`.

**La règle de priorité (à savoir expliquer et justifier)**

| Priorité | Condition | Pourquoi |
|---|---|---|
| **P1** | Dans le KEV, **ou** EPSS supérieur à 0,5 | L'exploitation est avérée (KEV) ou plus probable qu'improbable (EPSS > 0,5) : le risque est réel maintenant, quelle que soit la gravité théorique |
| **P2** | Sinon, CVSS ≥ 7 | Grave sur le papier mais sans signal d'exploitation : à corriger dans le cycle normal, en surveillant |
| **P3** | Tout le reste | Faible gravité, peu de signaux |

**Pourquoi cet ordre ?** Un fait constaté (KEV) vaut mieux qu'une probabilité (EPSS), qui vaut mieux qu'une gravité théorique (CVSS). C'est pour cela que le CVSS passe en dernier.

**Résultat sur le lot A** : **9 CVE en P1, 1 en P2 (CVE-2023-0464), 0 en P3.**
- Cinq CVE sont dans le KEV (Log4Shell, Heartbleed, Apache 2.4.49, MOVEit, Spring4Shell).
- Quatre n'y sont pas mais ont un EPSS très élevé : regreSSHion 0,995 ; Terrapin 0,945 ; xz 0,909 ; curl 0,783. L'EPSS repère donc des exploitations que le KEV ne liste pas encore.
- **Terrapin (CVE-2023-48795) est l'exemple parfait** : CVSS moyen (5,9), mais EPSS 0,94, donc P1. Un classement par CVSS seul l'aurait mis en bas.
- **CVE-2023-0464** : CVSS 7,5 (élevé), EPSS 0,04, hors KEV : la seule P2. Grave sur le papier, peu exploitée.

**Limites de la règle (à dire spontanément, ça montre qu'on a compris)** : elle ignore le contexte (la machine est-elle exposée ? la version est-elle présente ?), car on ne sait rien de l'organisation ; elle sépare mal un lot de failles très célèbres ; une CVE trop récente n'a pas encore d'EPSS.

**Question possible** : « votre règle met presque tout en P1, elle est mauvaise ? » → non : le lot A est fait de failles célèbres, presque toutes exploitées. La règle est celle donnée par le sujet. Sur des CVE moins connues, elle départagerait mieux. Nous la gardons.

## 5. Lexique rapide

| Terme | En une phrase |
|---|---|
| **DNS par HTTPS (DoH)** | Poser une question DNS dans une requête HTTPS à un résolveur public. |
| **Résolveur** | Serveur qui répond aux questions DNS à votre place (Cloudflare, Google). |
| **TTL** | Durée de cache d'une réponse DNS, en secondes. |
| **DNSSEC / AD** | Signature des réponses DNS ; `AD` = le résolveur a validé la signature. |
| **MX / SPF / DMARC** | Qui reçoit le courrier / qui a le droit d'envoyer / que faire d'un faux courrier. |
| **RDAP** | Successeur de WHOIS : données d'enregistrement d'un domaine, en JSON. |
| **AS / BGP** | Réseau exploité par une organisation, et protocole par lequel les AS s'annoncent leurs préfixes. |
| **RPKI / ROA** | Signature qui autorise un AS à annoncer un préfixe ; protège contre le détournement. |
| **CT / crt.sh** | Journaux publics des certificats émis, et le site qui les rend consultables. |
| **CPE** | Identifiant normalisé d'un logiciel et de sa version. |
| **CVE** | Identifiant unique d'une vulnérabilité (`CVE-année-numéro`). |
| **CVSS / EPSS / KEV** | Gravité théorique / probabilité d'exploitation / liste des failles déjà exploitées. |
| **Runner / Newman** | Façons de rejouer la collection dans l'ordre : l'écran Run de Postman, et son outil en ligne de commande. |

## 6. Les chiffres à connaître sur `anssi.gouv.fr` (collecte du 17/12/2026)

| Sujet | Chiffre |
|---|---|
| Adresse | `193.70.123.152` (IPv4 seule) |
| Réseau | `193.70.0.0/17`, AS16276, OVH SAS, RPKI valide (1 ROA) |
| Serveurs de noms | 5, chez 3 opérateurs |
| DNSSEC | Signé (RDAP) et validé (AD=true chez Cloudflare et Google) |
| Messagerie | Aucun MX, SPF `-all`, DMARC `reject` |
| Registre | NAMESHIELD, créé le 16/03/2009, expire le 18/05/2027 (152 jours) |
| Certificats | 6 entrées, 4 distincts, 0 valide, dernier le 02/10/2021, 2 noms |
| Sous-domaines résolus | 1 (`www`) sur les 5 demandés |
| InternetDB | 404, IP inconnue |
| CVE | Lot A : 10 CVE, 5 dans le KEV, 9 P1, 1 P2 |
| Rejeu | 29 requêtes, 78 assertions, 0 échec, 1 min 21 s |

## 7. Qui doit pouvoir expliquer quoi

Le sujet impose des **questions croisées** : un SI explique une partie infrastructure, un SRC explique la priorisation des vulnérabilités. **Chacun doit donc lire tout le guide**, mais voici les parties à maîtriser en priorité :

| Personne | À maîtriser à fond | À savoir expliquer simplement |
|---|---|---|
| **Antoine** (SI) | Dossiers 4, 5, 6 ; règle de priorité ; scripts communs | Dossiers 1 à 3, surtout DNS, DNSSEC, RPKI |
| **Thomas** (SRC) | Dossiers 1, 2 ; VM de rejeu et Newman | Dossier 6 : CVSS / EPSS / KEV et la règle P1 à P3 |
| **Jess** (SRC) | Dossiers 0, 3 ; assemblage, README, OpenAPI | Dossier 6 : même chose que Thomas ; dossier 4 |
