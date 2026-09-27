#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

python_quote() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$1"
}

if [[ -z "${SUPABASE_DB_URL:-}" && -n "${SUPABASE_DB_PASSWORD:-}" && -n "${SUPABASE_PROJECT_REF:-}" && -n "${SUPABASE_POOLER_HOST:-}" ]]; then
  ENCODED="$(python_quote "$SUPABASE_DB_PASSWORD")"
  SUPABASE_DB_URL="postgresql://postgres.${SUPABASE_PROJECT_REF}:${ENCODED}@${SUPABASE_POOLER_HOST}:5432/postgres"
fi

if [[ -n "${SUPABASE_DB_URL:-}" ]]; then
  echo "Pushing migrations with database URL…"
  supabase db push --db-url "$SUPABASE_DB_URL" --yes
  exit 0
fi

if [[ -n "${SUPABASE_PROJECT_REF:-}" && -n "${SUPABASE_DB_PASSWORD:-}" ]]; then
  echo "Pushing migrations to project ${SUPABASE_PROJECT_REF}…"
  supabase db push --project-ref "$SUPABASE_PROJECT_REF" --password "$SUPABASE_DB_PASSWORD" --yes
  exit 0
fi

cat <<'EOF'
Missing database password.

The sb_secret_ key is the Data API secret. It cannot CREATE TABLE.
Put the Postgres password (Dashboard → Connect, or Settings → Database) in .env:

  SUPABASE_DB_PASSWORD=your_database_password

or a full URI:

  SUPABASE_DB_URL=postgresql://postgres.PROJECT_REF:PASSWORD@POOLER_HOST:5432/postgres
EOF
exit 1
