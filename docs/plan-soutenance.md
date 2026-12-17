# Plan de soutenance (15 minutes)

Soutenance le **18/12/2026** (créneau entre 9 h 45 et 13 h). Format : **5 min de démonstration, 5 min de présentation de la fiche, 5 min de questions croisées.**

Ce plan répartit la parole entre les trois membres. Chacun parle, chacun doit pouvoir répondre sur tout (voir `guide-requetes.md`).

## 1. Répartition

| Qui | Rôle pendant la soutenance | Temps de parole |
|---|---|---|
| **Jess** | Aux commandes de Postman (manipulation, écran partagé), ouvre et clôt la soutenance | ~2 min |
| **Thomas** | Commente la démonstration : DNS, RDAP, réseau, certificats (infrastructure) | ~4 min |
| **Antoine** | Commente la partie risques (InternetDB, CVE, règle de priorité), présente les trois constats et les recommandations | ~5 min |
| Questions | Voir §5 | ~4 min en tout |

> Jess ne parle pas pendant les temps d'attente du Runner : elle manipule, les deux autres commentent. C'est ce qui évite le silence.

Règle d'équipe : **celui qui est interrogé répond ; un autre ne complète que si on lui demande.** On ne se coupe pas.

## 2. Déroulé minute par minute

### 0:00 – 0:30 · Ouverture (Jess)
- Nom du groupe, domaine annoncé : `anssi.gouv.fr`.
- Une phrase de cadrage : *« Notre outil recueille ce qu'on peut savoir sur un domaine uniquement avec des API publiques tierces. Aucune requête ne part vers le domaine étudié. »*
- Passer la parole à Thomas.

### 0:30 – 5:00 · Démonstration (4 min 30)

**Étape A – Sur notre domaine (0:30 – 2:30).**
1. Jess montre Postman : l'environnement `Radar – anssi.gouv.fr` est sélectionné, une seule variable (`domaine`).
2. Jess lance le **Runner** (Run collection) **tout de suite**. Le Run dure environ 1 min 30 : on commente pendant qu'il tourne.
3. Thomas commente en direct, dossier par dossier, ce qui passe au vert :
   - DNS : « on interroge Cloudflare et Google par HTTPS, pas le domaine » ;
   - RDAP : registre, DNSSEC, expiration ;
   - RIPEstat : l'IP est chez OVH, annonce protégée par RPKI.
4. Antoine intervient sur la **boucle NVD** : « on attend 6,5 secondes entre deux appels, c'est imposé, c'est le gros du temps ».

**Étape B – Domaine imposé par le jury (2:30 – 5:00).**
1. Jess ouvre l'environnement et **change uniquement `domaine`** (voir `test-postman.md` §6). Elle le dit à voix haute : « une seule variable change ».
2. Elle relance le Runner immédiatement (même durée de 1 min 30 environ).
3. Pendant que ça tourne : Antoine explique pourquoi le reste suit tout seul (les variables `ip`, `asn`, `sous_domaine` sont posées par les scripts, la requête 0.1 remet tout à zéro).
4. À la fin : lire **deux ou trois constats** du nouveau domaine, sans conclure trop vite.

> Si le temps manque, on laisse le second Run se terminer pendant la présentation de la fiche et on y revient à la fin.

### 5:00 – 10:00 · Présentation de la fiche (5 min, Antoine puis Thomas)

| Minute | Contenu | Qui |
|---|---|---|
| 5:00 – 5:30 | **Synthèse** : ce qu'on a trouvé en trois phrases | Antoine |
| 5:30 – 6:30 | **Constat 1 – Certificats et sous-domaines** : aucun certificat valide visible, 2 noms, 1 seul sous-domaine résolu sur les 5 demandés. Expliquer que c'est une limite de couverture, pas un échec | Thomas |
| 6:30 – 7:15 | **Constat 2 – Un seul hébergeur** : toute l'exposition (IP, réseau) dépend d'OVH, annonce RPKI valide. Distinguer organisation et hébergeur | Thomas |
| 7:15 – 8:00 | **Constat 3 – Messagerie verrouillée** : SPF `-all`, DMARC `reject`, aucun MX. Cohérent : domaine qui n'envoie ni ne reçoit | Antoine |
| 8:00 – 9:00 | **CVE et règle de priorité** : lot A d'étude, 9 P1 et 1 P2. Exemple Terrapin : CVSS moyen mais EPSS 0,94 donc P1. **Insister : cas d'étude, aucune conclusion sur le domaine** | Antoine |
| 9:00 – 9:30 | **Fiabilité et limites** : crt.sh instable, InternetDB sans date, NVD limité | Thomas |
| 9:30 – 10:00 | **Recommandations** (les 5, une phrase chacune, chacune reliée à un constat daté) | Antoine |

### 10:00 – 15:00 · Questions croisées (5 min)
Le sujet impose : **un SI explique une partie infrastructure ; un SRC explique la priorisation des vulnérabilités.** Voir §5.

## 3. Les trois constats à retenir (si on en perd le fil)

1. **Certificats et sous-domaines** : seulement 2 noms et aucun certificat valide dans crt.sh (dernier émis le 02/10/2021) ; un seul sous-domaine résolu. À dire : la surface visible est minimale, mais crt.sh ne voit que ce qui est journalisé.
2. **Dépendance à un seul hébergeur** : IP `193.70.123.152`, AS16276 OVH SAS. L'annonce BGP est protégée (RPKI valide), mais l'exposition réseau relève d'un seul opérateur.
3. **Messagerie verrouillée** : SPF `-all`, DMARC `reject` sur 100 % du courrier, aucun MX. Bonne posture. Recommandation : publier un MX nul pour dire explicitement que le domaine ne reçoit pas de courrier.

## 4. Si le jury impose un domaine : check-list

- [ ] Le domaine est en **minuscules**, sans `https://`, sans `/`.
- [ ] Seule la variable `domaine` change.
- [ ] Runner lancé **tout de suite**, avec la Console Postman ouverte.
- [ ] On commente pendant le Run (on ne reste pas silencieux).
- [ ] On annonce les limites **avant** qu'on nous les reproche : InternetDB peut répondre 404 (c'est un résultat), crt.sh peut échouer (relancer), un domaine avec CDN donne une IP peu parlante.
- [ ] On ne conclut pas sur la sécurité du domaine d'après les CVE du lot A.

## 5. Questions croisées

### Qui répond à quoi
| Question | Qui répond |
|---|---|
| Infrastructure (DNS, DNSSEC, RPKI, hébergeur, certificats) posée à un **SI** | **Antoine** |
| Priorisation des vulnérabilités (CVSS, EPSS, KEV, règle P1 à P3) posée à un **SRC** | **Thomas** ou **Jess** (l'un répond, l'autre complète seulement si on lui demande) |
| Question sur une requête précise | La personne désignée par le jury ; sinon celle qui l'a le plus travaillée (voir le guide §7) |

### Questions probables et pistes de réponse

**Infrastructure**
- *Pourquoi le DNS par HTTPS ?* → On n'interroge pas le domaine : on interroge un résolveur public, donc c'est passif.
- *Qu'est-ce que DNSSEC et comment le voit-on ?* → Signature des réponses DNS. RDAP montre que la délégation est signée ; le drapeau `AD` montre que le résolveur a validé.
- *Pourquoi deux résolveurs ?* → Comparer, et expliquer toute différence (géographie, rotation, cache).
- *Hébergeur ou organisation ?* → L'AS dit qui exploite le réseau. Ici OVH : les ports et CVE d'une IP d'hébergeur ne disent pas tout de l'organisation.
- *C'est quoi RPKI ?* → Une signature (ROA) qui autorise un AS à annoncer un préfixe, contre le détournement BGP.
- *Pourquoi pas de scan ?* → Interdit (sujet, Code pénal 323-1) ; les bases publiques répondent déjà.
- *Pourquoi aussi peu de sous-domaines ?* → Le domaine en a peu dans les journaux de certificats ; on l'écrit comme limite de couverture.

**Priorisation**
- *Différence CVSS, EPSS, KEV ?* → Gravité théorique, probabilité d'exploitation à 30 jours, exploitation constatée.
- *Pourquoi KEV passe avant le CVSS ?* → Un fait constaté pèse plus qu'une estimation de gravité.
- *Pourquoi autant de P1 ?* → Le lot A est fait de failles célèbres. La règle est celle du sujet ; sur d'autres CVE elle départagerait mieux.
- *Une CVE à CVSS 5,9 en P1 ?* → Terrapin : EPSS 0,94, très probablement exploitée. Un classement par CVSS seul la sous-estimerait.
- *Limites de votre règle ?* → Elle ignore le contexte (exposition réelle, version présente).
- *Les CVE sont-elles celles du domaine ?* → Non. InternetDB ne connaissait pas l'IP (404), donc lot A de l'enseignant : cas d'étude.

**Sur le projet**
- *Que faire si une source tombe ?* → On rejoue ; c'est consigné dans le tableau de fiabilité. Plan B : Newman.
- *Qui a fait quoi ?* → Voir l'historique Git (Antoine : dossiers 4 à 6, fiabilité, risques ; Thomas : dossiers 1 et 2 ; Jess : dossiers 0 et 3, assemblage, README).
- *Quelle part d'IA ?* → Mention en dernière ligne du README ; chacun a relu, rejoué et peut expliquer toute requête.

## 6. Plan B – si quelque chose casse

| Problème | Solution |
|---|---|
| Postman ne démarre pas | Newman en ligne de commande (`test-postman.md` §7) |
| Réseau de la salle bloque | Partage de connexion 4G/5G (le réseau de l'école bloque certaines sources) |
| crt.sh en panne pendant la démo | Dire que c'est un cas prévu et documenté (fiabilité), montrer le résultat du rejeu du 17/12 dans `livrables/` |
| Source tierce lente | Utiliser le temps pour commenter ; ne jamais baisser les délais |
| Nouveau domaine sans IP | La 1.1 s'arrête proprement ; expliquer que 3 et 5 dépendent de l'IP |

**La démonstration ne dépend pas du HomeLab** : tout tourne depuis le PC, avec internet.

## 7. Avant de partir (veille et matin)

- [ ] Dépôt cloné à jour sur le PC qui sert à la démo ; `git log` montre bien les trois contributeurs.
- [ ] Collection et environnement importés dans Postman, **timeout à 120000**.
- [ ] Un Run complet fait la veille sur `anssi.gouv.fr` (voir `test-postman.md`).
- [ ] Fiche PDF et CSV de `livrables/` ouverts et prêts.
- [ ] Console Postman ouverte.
- [ ] Partage de connexion testé.
- [ ] Chacun a relu `guide-requetes.md` en entier, au moins une fois.
- [ ] Répétition chronométrée : démonstration 5 min, fiche 5 min.
