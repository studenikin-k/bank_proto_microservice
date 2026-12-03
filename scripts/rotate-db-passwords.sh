#!/usr/bin/env bash
# PostgreSQL applies POSTGRES_PASSWORD automatically only when creating a volume.
set -euo pipefail

for service in postgres_auth postgres_accounts postgres_transactions; do
    docker compose exec -T "$service" sh -ec '
        [ "${#POSTGRES_PASSWORD}" -eq 64 ]
        case "$POSTGRES_PASSWORD" in *[!0-9a-fA-F]*) exit 2 ;; esac
        exec psql -X -q -w -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"
    ' <<'SQL'
\getenv new_password POSTGRES_PASSWORD
SELECT format('ALTER ROLE %I PASSWORD %L', current_user, :'new_password') \gexec
SQL
    printf '%s: пароль обновлён\n' "$service"
done
