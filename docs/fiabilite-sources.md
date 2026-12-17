# Fiabilité des sources — anssi.gouv.fr

Évaluation de chaque API selon les six critères du cours (éditeur, fraîcheur, méthode, couverture, cohérence, conditions). Collecte du 17/12/2026. Même contenu que la section 5 de la fiche d'exposition.

Confiance : **Haute** = source d'autorité, recoupée ou sans contradiction observée ; **Moyenne** = fiable mais limitée par la couverture, la disponibilité ou la nature probabiliste de la donnée.

## Résolveurs DNS par HTTPS
_Cloudflare (cloudflare-dns.com) et Google (dns.google) · dossier 1_

| Critère | Évaluation |
|---|---|
| Éditeur | Cloudflare et Google : grands opérateurs de résolveurs publics. Ils relaient les serveurs de noms du domaine, qui restent la source d'autorité. |
| Fraîcheur | Quasi temps réel, bornée par le TTL : 10 800 s (3 h) sur l'enregistrement A observé. |
| Méthode | Résolution récursive avec validation DNSSEC (bit AD à true chez les deux). |
| Couverture | Ne montre que les noms interrogés : pas de liste de sous-domaines, pas de transfert de zone. |
| Cohérence | Cloudflare et Google concordent (même IP, AD=true) ; les 5 NS du DNS sont ceux du RDAP. |
| Conditions | Gratuit, sans compte ; appels espacés de 0,5 s. |
| **Confiance** | **Haute** |

## RDAP
_rdap.org, qui redirige vers le registre compétent · dossier 2_

| Critère | Évaluation |
|---|---|
| Éditeur | rdap.org n'est qu'un aiguilleur ; l'autorité est le registre du domaine (.fr). |
| Fraîcheur | État du registre au moment de l'appel ; dates de création et d'expiration fiables. |
| Méthode | Données déclaratives du registre ; contacts masqués, donc normalement vides. |
| Couverture | Pas d'historique ni de titulaire ; rien sur les sous-domaines ou l'hébergement. |
| Cohérence | NS identiques au DNS ; DNSSEC « signée » cohérent avec AD=true. |
| Conditions | Gratuit, sans compte ; aucun contact personnel lu ni republié. |
| **Confiance** | **Haute** |

## RIPEstat
_stat.ripe.net (prefix-overview, as-overview, abuse-contact-finder, rpki-validation) · dossier 3_

| Critère | Évaluation |
|---|---|
| Éditeur | RIPE NCC, registre Internet régional pour l'Europe : autorité sur les adresses et le RPKI. |
| Fraîcheur | Routage observé récemment ; état à la date d'appel (17/12/2026). |
| Méthode | Observation BGP par des collecteurs, base des attributions et validation RPKI. |
| Couverture | Vue limitée aux collecteurs du RIPE. Le préfixe /17 est « aligné » sur le moins spécifique (message normal). |
| Cohérence | AS16276 (OVH) cohérent avec un hébergeur ; RPKI valide (1 ROA). Non recoupé avec une autre source de routage. |
| Conditions | Gratuit ; paramètre sourceapp renseigné (radar-groupe-anssi) ; adresse d'abus non republiée. |
| **Confiance** | **Haute** |

## crt.sh
_crt.sh, agrégateur de journaux Certificate Transparency · dossier 4_

| Critère | Évaluation |
|---|---|
| Éditeur | Service public de Sectigo, sans engagement de disponibilité. Les journaux CT sont la vraie source. |
| Fraîcheur | Les nouveaux certificats apparaissent avec un délai. Ici le dernier date du 02/10/2021. |
| Méthode | Agrégation de journaux publics : précertificats et certificats finaux font des doublons (6 entrées pour 4 certificats). |
| Couverture | Seulement les certificats publiés en CT. Ici 2 noms (domaine et www) : moins de 5 sous-domaines. |
| Cohérence | Instable : 17/12, collecte complète sur rd-run01 ; autre réseau, 404 deux fois, 0 entrée. À rejouer. |
| Conditions | Gratuit, sans compte ; pause de 5,5 s entre appels ; reprises limitées à 2. |
| **Confiance** | **Moyenne** |

## InternetDB
_internetdb.shodan.io · dossier 5_

| Critère | Évaluation |
|---|---|
| Éditeur | Shodan, société privée spécialisée dans l'indexation des équipements exposés. |
| Fraîcheur | Mise à jour chaque semaine ; collecte du 17/12/2026. |
| Méthode | Scans réalisés par Shodan, pas par nous. Les CVE sont déduites des versions annoncées, sans vérification. |
| Couverture | IP inconnue (404) : absence de donnée n'est pas absence de service. Une seule IP, noms virtuels invisibles. |
| Cohérence | Aucun recoupement possible sans sonder la cible, ce qui est interdit. |
| Conditions | Gratuit en usage non commercial, sans clé ; usage pédagogique conforme. |
| **Confiance** | **Moyenne** |

## NVD
_services.nvd.nist.gov, API CVE 2.0 · dossier 6_

| Critère | Évaluation |
|---|---|
| Éditeur | NIST (agence américaine) : base de référence des CVE, avec les scores CVSS. |
| Fraîcheur | Mise à jour continue ; statuts d'analyse variables (« Analyzed », « Modified » vus). |
| Méthode | CVSS : gravité théorique, indépendante du contexte et de l'exploitation réelle. |
| Couverture | Toutes les CVE publiées, mais certaines sans score : repli v3.1, 3.0, 4.0 puis 2.0. |
| Cohérence | Non recoupé avec les bulletins des éditeurs ; l'écart CVSS / EPSS est visible dans la fiche. |
| Conditions | Sans clé : 5 requêtes par 30 s, donc 6,5 s entre deux appels (une CVE par appel). |
| **Confiance** | **Haute** |

## EPSS
_api.first.org/data/v1/epss · dossier 6_

| Critère | Évaluation |
|---|---|
| Éditeur | FIRST, association internationale d'équipes de réponse aux incidents. |
| Fraîcheur | Recalculé chaque jour ; scores du 16/12/2026. |
| Méthode | Modèle statistique : probabilité d'exploitation à 30 jours. C'est une estimation, pas un constat. |
| Couverture | CVE publiées ; une CVE très récente peut manquer quelques jours. |
| Cohérence | Les 5 CVE du KEV ont un EPSS ≥ 0,99 ; 4 des 5 autres CVE (hors KEV) dépassent aussi 0,75. |
| Conditions | Gratuit, sans clé ; un seul appel groupé pour les 10 CVE. |
| **Confiance** | **Moyenne** |

## CISA KEV
_cisa.gov, catalogue des vulnérabilités exploitées · dossier 6_

| Critère | Évaluation |
|---|---|
| Éditeur | CISA, agence américaine de cybersécurité : autorité sur ce catalogue. |
| Fraîcheur | Mise à jour continue ; version 2026.12.16 (1 850 entrées), téléchargée une fois. |
| Méthode | Ajout sur preuve d'exploitation : un constat. Critères tournés vers les agences américaines. |
| Couverture | Partielle : absent du KEV ne veut pas dire non exploité (CVE-2024-6387, CVE-2023-38545). |
| Cohérence | Concorde avec l'EPSS ; ne le contredit sur aucune des 10 CVE. |
| Conditions | Données ouvertes, sans compte ; téléchargement unique. |
| **Confiance** | **Haute** |
