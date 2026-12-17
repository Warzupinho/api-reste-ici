# Sécurité du contrat Radar (lecture OWASP API Security Top 10, 2023)

Ce document accompagne `openapi/radar.openapi.yaml`. Il relie chaque risque de l'OWASP API Security Top 10 (2023) à une décision du contrat.
Le contrat décrit ce qu'une implémentation devrait respecter ; il ne l'implémente pas.

| Risque | Application à Radar | Décision dans le contrat |
|---|---|---|
| API1, autorisation au niveau objet | Une analyse d'un autre groupe ne doit pas être lisible en devinant un identifiant. | Identifiants UUID (`format: uuid`). Une analyse n'est visible que par son groupe, sinon `404` et jamais `403`. |
| API2, authentification défaillante | Un accès sans jeton ou avec un jeton périmé. | OAuth 2.0 *client credentials*, jeton de 15 minutes. `401` avec `WWW-Authenticate`. Seule `/sante` est publique (`security: []`). |
| API3, autorisation au niveau propriété | Fuite de données personnelles ou de champs internes. | Schémas explicites, `additionalProperties: false` sur l'entrée. Aucun nom ni courriel de contact de registre, aucune adresse d'abus, aucune adresse de rapports DMARC : seules des présences booléennes sont exposées. |
| API4, consommation de ressources sans limite | Un client qui lance des analyses en boucle ou lit sans fin. | `429` avec `Retry-After` et `X-RateLimit-*`. `limite` plafonnée à 50, `maxItems` sur chaque tableau, `maxLength` sur chaque chaîne. Une analyse à la fois par domaine (`409 analyse_en_cours`). |
| API5, autorisation au niveau fonction | Un client en lecture qui supprime ou lance une analyse. | Portées `fiches:read`, `analyses:write`, `analyses:admin`, déclarées opération par opération. `403 portee_insuffisante`. |
| API6, flux métier sensibles | `POST /analyses` déclenche des appels vers des tiers : abus possible comme relais de reconnaissance. | Liste blanche des domaines autorisés (`422 domaine_non_autorise`, aucune requête émise). Aucune route de scan actif : le contrat reste passif. |
| API7, falsification de requête côté serveur | Faire contacter au serveur une cible choisie par l'appelant. | L'entrée est un **nom de domaine** validé par motif, jamais une URL. Les sources interrogées sont une liste fixe de huit services publics. |
| API8, mauvaise configuration | Messages d'erreur trop bavards, HTTP en clair. | Serveur en HTTPS uniquement. Erreurs `application/problem+json` sans détail interne. Un identifiant de requête (`instance`) sert au support. |
| API9, gestion d'inventaire | Routes oubliées, anciennes versions exposées. | Version dans le chemin (`/v1`). Contrat versionné dans Git. Chaque route est décrite, aucune route non documentée. |
| API10, consommation non sûre d'API tierces | Les réponses de crt.sh, InternetDB ou RDAP sont des données non fiables (un nom d'hôte peut contenir du code). | Types et motifs stricts (`pattern` des CVE, bornes des ports), longueurs maximales, provenance et code HTTP de chaque donnée. Les réponses tierces ne sont jamais renvoyées telles quelles. |

## Hors du périmètre d'un contrat
Le contrat ne peut pas garantir : la rotation des secrets des clients, les en-têtes de sécurité HTTP, la journalisation et la supervision,
le chiffrement au repos, ni le respect réel des délais imposés aux sources (NVD 6 s, crt.sh 5 s). Ces points relèvent d'une implémentation
et d'une exploitation, qui n'existent pas ici.
