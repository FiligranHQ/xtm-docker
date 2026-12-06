#!/bin/sh
# Upgrades a stack of generation 0 to generation 1. Generation 0 is the stack before the first
# release of this repository: its .env has no XTM_STACK_GEN. Run it from the root of this clone,
# after `docker compose down` and `git pull`, and before the next start:
#
#   sh upgrade/gen-0-to-1.sh
#
# Under Podman: ENGINE=podman sh upgrade/gen-0-to-1.sh
#
# It changes .env and the volumes. It does not start the stack. Each step checks whether it is
# done already, so the script can run again after a failure. It writes XTM_STACK_GEN=1 last.
#   1. .env: keeps every value, renames the keys that changed name, draws the new keys and drops
#      the keys that the stack no longer reads. A copy of the previous .env stays next to it.
#   2. PostgreSQL: copies the volume pgsqlshareddata to pgdata. pgsqlshareddata stays.
#   3. Object storage: gives the volume s3data, which MinIO or Silo wrote as root, to the user
#      that runs RustFS.
#   4. OpenAEV: creates its PostgreSQL role, and gives it the database of OpenAEV and its objects,
#      which the PostgreSQL superuser owned.
set -eu

ENGINE=${ENGINE:-docker}
ALPINE=docker.io/library/alpine:3.25.0
PGVECTOR=docker.io/pgvector/pgvector:0.8.7-pg17

die() { echo "$*" >&2; exit 1; }

# The steps on .env run in an Alpine container, as init-env.sh does.
# `env`: step 1. `gen`: writes XTM_STACK_GEN=1.
if [ "${1:-}" = env ] || [ "${1:-}" = gen ]; then
  owner=$(stat -c %u:%g .env.sample)
  if [ "$1" = gen ]; then
    sed -i 's/^XTM_STACK_GEN=.*/XTM_STACK_GEN=1/' .env
    chmod 600 .env
    chown "$owner" .env 2>/dev/null || true
    exit 0
  fi

  old=.env.$(date +%Y%m%d-%H%M%S).bak
  n=0
  while [ -e "$old" ]; do n=$((n + 1)); old=.env.$(date +%Y%m%d-%H%M%S)-$n.bak; done
  cp .env "$old"
  chmod 600 "$old"

  # The values of the new keys, drawn as init-env.sh draws them for a new .env.
  fresh=$(mktemp -d)
  tr -d '\r' < .env.sample > "$fresh/.env.sample"
  tr -d '\r' < init-env.sh > "$fresh/init-env.sh"
  (cd "$fresh" && sh init-env.sh > /dev/null)

  has() { grep -q "^$1=" "$2"; }
  val() { sed -n "s/^$1=//p" "$2" | tail -n 1; }
  # The keys that generation 0 named differently, the first one found wins.
  former() {
    case "$1" in
      S3_ACCESS_KEY) echo MINIO_ROOT_USER ;;
      S3_SECRET_KEY) echo MINIO_ROOT_PASSWORD ;;
      XTM_ADMIN_EMAIL) echo XTM_ONE_ADMIN_EMAIL OPENCTI_ADMIN_EMAIL OPENAEV_ADMIN_EMAIL ;;
    esac
  }

  umask 077
  tr -d '\r' < .env.sample | while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in [A-Z]*=*) ;; *) printf '%s\n' "$line"; continue ;; esac
    key=${line%%=*}
    # Generation 1 only once every step is done.
    if [ "$key" = XTM_STACK_GEN ]; then echo XTM_STACK_GEN=0; continue; fi
    if has "$key" "$old"; then printf '%s=%s\n' "$key" "$(val "$key" "$old")"; continue; fi
    found=
    for f in $(former "$key"); do
      if has "$f" "$old"; then
        printf '%s=%s\n' "$key" "$(val "$f" "$old")"
        echo "  renamed  $f -> $key" >&2
        found=1
        break
      fi
    done
    if [ -n "$found" ]; then continue; fi
    printf '%s=%s\n' "$key" "$(val "$key" "$fresh/.env")"
    echo "  added    $key" >&2
  done > .env.new

  for key in $(sed -n 's/^\([A-Z][A-Z0-9_]*\)=.*/\1/p' "$old"); do
    grep -q "^$key=" .env.new || echo "  dropped  $key" >&2
  done
  emails=$(for k in XTM_ONE_ADMIN_EMAIL OPENCTI_ADMIN_EMAIL OPENAEV_ADMIN_EMAIL; do val "$k" "$old"; done | sort -u | grep -c . || true)
  if [ "$emails" -gt 1 ]; then
    echo "  XTM_ADMIN_EMAIL is now the admin email of every product. It takes the one of XTM One." >&2
  fi

  mv .env.new .env
  chmod 600 .env
  chown "$owner" .env "$old" 2>/dev/null || true
  echo "  The previous .env is in $old." >&2
  exit 0
fi

cd "$(dirname "$0")/.."
command -v "$ENGINE" > /dev/null || die "$ENGINE is not installed. Under Podman, run: ENGINE=podman sh $0"
[ -f .env ] || die "There is no .env in $(pwd)."
get() { sed -n "s/^$1=//p" .env | tail -n 1; }
gen=$(get XTM_STACK_GEN)
case "${gen:-0}" in
  0) ;;
  1) echo "This stack is generation 1 already: there is nothing to upgrade."; exit 0 ;;
  *) die "This script upgrades generation 0 to generation 1, and .env says generation $gen." ;;
esac

project=$(get COMPOSE_PROJECT_NAME)
[ -n "$project" ] || die ".env has no COMPOSE_PROJECT_NAME."
[ -z "$($ENGINE ps -q --filter "label=com.docker.compose.project=$project")" ] || die "The stack $project still runs: stop it with docker compose down first."
volume_exists() { $ENGINE volume inspect "$1" > /dev/null 2>&1; }
in_container() { $ENGINE run --rm --network none -v "$(pwd)":/xtm:z -w /xtm "$ALPINE" sh upgrade/gen-0-to-1.sh "$1"; }

echo "1. .env"
if grep -q '^MINIO_ROOT_USER=' .env; then
  in_container env
else
  echo "  done already"
fi

echo "2. PostgreSQL: ${project}_pgsqlshareddata -> ${project}_pgdata"
# The same cluster in both volumes when the copy is done: the same system identifier.
cluster() { $ENGINE run --rm --network none -v "$1":/data:ro "$PGVECTOR" sh -c 'pg_controldata /data 2>/dev/null | sed -n "s/^Database system identifier: *//p"'; }
if volume_exists "${project}_pgdata" && [ -n "$(cluster "${project}_pgdata")" ]; then
  if ! volume_exists "${project}_pgsqlshareddata" || [ "$(cluster "${project}_pgdata")" = "$(cluster "${project}_pgsqlshareddata")" ]; then
    echo "  done already"
  else
    die "  ${project}_pgdata holds another database than ${project}_pgsqlshareddata: the stack started before this script. Remove ${project}_pgdata, then run this script again."
  fi
else
  volume_exists "${project}_pgsqlshareddata" || die "  ${project}_pgsqlshareddata does not exist: there is no PostgreSQL data to copy."
  $ENGINE volume create "${project}_pgdata" > /dev/null
  $ENGINE run --rm --network none -v "${project}_pgsqlshareddata":/from:ro -v "${project}_pgdata":/to "$ALPINE" cp -a /from/. /to/
fi

echo "3. Object storage: ${project}_s3data to the user of RustFS"
if volume_exists "${project}_s3data"; then
  $ENGINE run --rm --network none -v "${project}_s3data":/data "$ALPINE" sh -c '[ "$(stat -c %u /data)" = 10001 ] && echo "  done already" || chown -R 10001:10001 /data'
else
  echo "  ${project}_s3data does not exist: nothing to do."
fi

echo "4. OpenAEV: its PostgreSQL role and the ownership of its database"
superuser=$(get POSTGRES_USER)
role=$(get OPENAEV_POSTGRES_USER)
password=$(get OPENAEV_POSTGRES_PASSWORD)
pg=${project}-upgrade-pgsql
$ENGINE rm -f "$pg" > /dev/null 2>&1 || true
$ENGINE run -d --name "$pg" --network none -v "${project}_pgdata":/var/lib/postgresql/data "$PGVECTOR" > /dev/null
trap '$ENGINE rm -f "$pg" > /dev/null 2>&1' EXIT
i=0
until $ENGINE exec "$pg" pg_isready -U "$superuser" -q; do
  i=$((i + 1))
  [ "$i" -lt 60 ] || die "  PostgreSQL did not start: $ENGINE logs $pg"
  sleep 1
done
# Each statement applies to what the superuser still owns, so a second run changes nothing.
$ENGINE exec -i "$pg" psql -U "$superuser" -d postgres -v ON_ERROR_STOP=1 -q -v role="$role" -v pw="$password" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN', :'role') WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'role') \gexec
SELECT format('ALTER ROLE %I PASSWORD %L', :'role', :'pw') \gexec
SELECT format('ALTER DATABASE openaev OWNER TO %I', :'role') FROM pg_database WHERE datname = 'openaev' AND datdba <> :'role'::regrole \gexec
\connect openaev
SELECT format('ALTER SCHEMA %I OWNER TO %I', nspname, :'role') FROM pg_namespace WHERE nspowner = current_user::regrole AND nspname NOT IN ('information_schema', 'public') AND nspname NOT LIKE 'pg\_%' \gexec
SELECT format('ALTER %s %I.%I OWNER TO %I', CASE c.relkind WHEN 'v' THEN 'VIEW' WHEN 'm' THEN 'MATERIALIZED VIEW' WHEN 'f' THEN 'FOREIGN TABLE' ELSE 'TABLE' END, n.nspname, c.relname, :'role') FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE c.relkind IN ('r', 'p', 'v', 'm', 'f') AND c.relowner = current_user::regrole AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname NOT LIKE 'pg\_toast%' \gexec
SELECT format('ALTER SEQUENCE %I.%I OWNER TO %I', n.nspname, c.relname, :'role') FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE c.relkind = 'S' AND c.relowner = current_user::regrole AND n.nspname NOT IN ('pg_catalog', 'information_schema') \gexec
SELECT format('ALTER ROUTINE %s OWNER TO %I', p.oid::regprocedure, :'role') FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE p.proowner = current_user::regrole AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND NOT EXISTS (SELECT FROM pg_depend d WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e') \gexec
SELECT format('ALTER TYPE %s OWNER TO %I', t.oid::regtype, :'role') FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace WHERE t.typowner = current_user::regrole AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND t.typtype IN ('d', 'e', 'r', 'm') AND NOT EXISTS (SELECT FROM pg_depend d WHERE d.classid = 'pg_type'::regclass AND d.objid = t.oid AND d.deptype = 'e') \gexec
SQL
$ENGINE stop "$pg" > /dev/null

in_container gen
cat <<MSG

The stack is generation 1. Start it:

  docker compose up -d --remove-orphans

Once every product works, remove the former PostgreSQL volume:

  $ENGINE volume rm ${project}_pgsqlshareddata
MSG
