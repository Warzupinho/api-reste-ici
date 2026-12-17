#!/usr/bin/env bash
# Rejoue la collection Radar avec Newman et conserve, dans rapports/, un rapport JSON et le journal de la console (daté).
# Usage : bash rejeu/rejeu-newman.sh <domaine> [environnement.json]
# Exemple : bash rejeu/rejeu-newman.sh anssi.gouv.fr
# Seule la variable "domaine" change d'un domaine à l'autre. Les délais entre appels sont imposés par la collection.
# Les listes de sous-domaines et de CVE (avec dates de collecte) sont extraites du journal vers livrables/.
set -euo pipefail
cd "$(dirname "$0")/.."
DOM="${1:?usage : bash rejeu/rejeu-newman.sh <domaine> [environnement.json]}"
ENVF="${2:-environnements/radar-anssi.gouv.fr.postman_environment.json}"
[[ "$DOM" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,}$ ]] || { echo "domaine invalide : $DOM" >&2; exit 1; }
command -v newman >/dev/null || { echo "newman introuvable (npm install -g newman@6.2.3)" >&2; exit 1; }
mkdir -p rapports
BASE="rapports/radar-${DOM}-$(date +%Y-%m-%d_%H%M)"
# --timeout-request : crt.sh peut mettre 20 à 30 secondes à répondre.
NO_COLOR=1 newman run radar.postman_collection.json -e "$ENVF" --env-var "domaine=$DOM" \
  --timeout-request 120000 --reporters cli,json --reporter-json-export "$BASE.json" | tee "$BASE.txt"
echo "Rapports : $BASE.json et $BASE.txt"
command -v python3 >/dev/null && python3 rejeu/extraire-livrables.py "$BASE.txt" "$DOM" || echo "python3 absent : extraction des livrables ignorée"
