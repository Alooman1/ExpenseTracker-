#!/bin/bash
# Run on the EC2 instance to deploy / redeploy the expense tracker.
# Usage: cd ~/expense-tracker && bash scripts/deploy.sh
#
# Flags:
#   --wipe   Also delete all volumes (database + redis data). Use for a clean slate.

set -euo pipefail

WIPE=false
for arg in "$@"; do
  [[ "$arg" == "--wipe" ]] && WIPE=true
done

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$APP_DIR"

if [[ ! -f .env ]]; then
  echo "ERROR: .env file not found in $APP_DIR"
  echo "Copy .env.example to .env and fill in the values."
  exit 1
fi

echo "=== Stopping existing containers ==="
docker compose down --remove-orphans

if [[ "$WIPE" == "true" ]]; then
  echo "=== Wiping volumes (--wipe flag set) ==="
  docker compose down -v
fi

echo "=== Pulling latest code ==="
git pull origin "$(git rev-parse --abbrev-ref HEAD)"

echo "=== Pulling latest images ==="
docker compose pull

echo "=== Starting services ==="
docker compose up -d

echo "=== Waiting for health check ==="
sleep 5
curl -sf http://localhost:8080/health && echo " API is up" || echo " WARNING: API health check failed"

echo ""
echo "=== Done ==="
echo "Site: https://expense.pratyushgupta.dev"
docker compose ps
