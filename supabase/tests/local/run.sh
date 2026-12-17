#!/usr/bin/env bash
# Local-only check of the Phase 1/2 migrations in a throwaway Postgres container
# (Supabase auth stubs; never touches the live database). Needs Docker.
#   bash supabase/tests/local/run.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; mig="$here/../../migrations"
work="$(mktemp -d)"; trap 'docker rm -f aw-pgtest >/dev/null 2>&1; rm -rf "$work"' EXIT
cp "$here"/00_stubs.sql "$here"/30_seed.sql "$here"/50_rpc_test.sql "$work"/
cp "$mig/20261218_auth_identity_map.sql" "$work/10_map.sql"
cp "$mig/20261219_shared_data_model.sql" "$work/20_model.sql"
cp "$mig/20261220_shared_data_copy.sql" "$work/40_copy.sql"
docker rm -f aw-pgtest >/dev/null 2>&1 || true
mount="$work"; command -v cygpath >/dev/null && mount="$(cygpath -m "$work")"   # Git Bash on Windows
MSYS_NO_PATHCONV=1 docker run -d --name aw-pgtest -e POSTGRES_PASSWORD=local -v "$mount:/t" postgres:16-alpine >/dev/null
until docker exec aw-pgtest pg_isready -U postgres >/dev/null 2>&1; do sleep 1; done; sleep 2
# model and copy run twice: both must be idempotent (second copy reports 0 rows).
for f in 00_stubs 10_map 20_model 20_model 30_seed 40_copy 40_copy 50_rpc_test; do
  MSYS_NO_PATHCONV=1 docker exec aw-pgtest psql -U postgres -q -v ON_ERROR_STOP=1 -f "/t/$f.sql"
done
echo "local migration checks passed"
