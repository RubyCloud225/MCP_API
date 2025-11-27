#!/usr/bin/env bash
set -euo pipefail

# Simple developer bootstrap script
# Usage: ./setup.sh [dev|clean]
#   - dev : create venv, install python deps, start dev stack via docker-compose
#   - clean: remove created venv and stop docker-compose

MODE=${1:-dev}
VENV_DIR=".venv"
COMPOSE_FILE="docker-compose.yml"

function ensure_command() {
  command -v "$1" >/dev/null 2>&1 || (echo "Missing required command: $1" && exit 1)
}

if [[ "$MODE" == "clean" ]]; then
  echo "Cleaning dev artifacts..."
  if [ -d "$VENV_DIR" ]; then
    rm -rf "$VENV_DIR"
    echo "Removed $VENV_DIR"
  fi
  if [ -f "$COMPOSE_FILE" ]; then
    docker-compose down --volumes --remove-orphans || true
    echo "Stopped docker-compose stack"
  fi
  exit 0
fi

# dev mode
echo "Bootstrapping developer environment..."

# check prerequisites
ensure_command python3
ensure_command pip
ensure_command docker
ensure_command docker-compose

# create venv
if [ ! -d "$VENV_DIR" ]; then
  python3 -m venv "$VENV_DIR"
  echo "Created virtualenv at $VENV_DIR"
fi

# activate & install requirements
# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"
pip install --upgrade pip
pip install -r requirements.txt

# create .env from template if missing
if [ ! -f .env ]; then
  cat > .env <<EOF
# Local dev env placeholders
APP_ENV=development
DATABASE_URL=postgresql://postgres:example@postgres:5432/postgres
MINIO_ENDPOINT=http://minio:9000
MINIO_ACCESS_KEY=minio
MINIO_SECRET_KEY=minio123
JWT_SECRET=$(python - <<PY
import secrets, sys
print(secrets.token_urlsafe(32))
PY
)
EOF
  echo "Created .env with example values (please review)"
fi

# start supporting services via docker-compose if docker-compose.yml exists
if [ -f "$COMPOSE_FILE" ]; then
  echo "Starting dev stack via docker-compose..."
  docker-compose up -d --build
  echo "Waiting for postgres to initialize..."
  # simple wait for postgres
  for i in $(seq 1 30); do
    docker-compose exec -T postgres pg_isready -U postgres && break || sleep 1
  done
  echo "Dev stack started. You can tail logs: docker-compose logs -f backend"
else
  echo "No $COMPOSE_FILE found. Skipping docker-compose startup."
fi

echo "Bootstrap complete. Activate venv with: source $VENV_DIR/bin/activate"
