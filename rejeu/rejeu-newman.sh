#!/usr/bin/env bash
# Rejoue la collection Radar avec Newman et conserve un rapport date (JSON) dans rapports/.
# Usage : bash rejeu/rejeu-newman.sh <domaine> [environnement.json]
# Exemple : bash rejeu/rejeu-newman.sh anssi.gouv.fr
# Seule la variable "domaine" change d'un domaine a l'autre. Les delais entre appels sont imposes par la collection.
set -euo pipefail
cd "$(dirname "$0")/.."
DOM="${1:?usage : bash rejeu/rejeu-newman.sh <domaine> [environnement.json]}"
ENVF="${2:-environnements/radar-anssi.gouv.fr.postman_environment.json}"
[[ "$DOM" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$ ]] || { echo "domaine invalide : $DOM" >&2; exit 1; }
command -v newman >/dev/null || { echo "newman introuvable (npm install -g newman@6.2.3)" >&2; exit 1; }
mkdir -p rapports
RAPPORT="rapports/radar-${DOM}-$(date +%Y-%m-%d_%H%M).json"
newman run radar.postman_collection.json -e "$ENVF" --env-var "domaine=$DOM" \
  --reporters cli,json --reporter-json-export "$RAPPORT"
echo "Rapport : $RAPPORT"
