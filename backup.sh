#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")"

if ! docker compose ps --all --format json | jq -es '
    flatten |
    (any(.[]; .Service == "db" and .State == "running")) and
    (any(.[]; .Service == "misp-core")) and
    (all(.[]; .Service != "misp-core" or .State == "exited"))
' >/dev/null; then
    echo 'A cópia exige db em execução e misp-core parado com docker compose stop misp-core.' >&2
    exit 1
fi
if [ ! -f .env ] || [ ! -d data/misp-config ] || [ ! -d data/misp-files ]; then
    echo 'Confirma o diretório do projeto e os dados persistentes.' >&2
    exit 1
fi
mkdir -p backups
dir=$(mktemp -d "backups/$(date -u +%Y%m%dT%H%M%SZ)-XXXXXXXX")
printf 'Destino privado: %s\n' "$dir"
touch "$dir/INCOMPLETO"
docker compose exec -T db sh -ec '
    export MYSQL_PWD="$MYSQL_PASSWORD"
    exec mariadb-dump --single-transaction --quick --hex-blob --no-tablespaces -u "$MYSQL_USER" "$MYSQL_DATABASE"
' > "$dir/database.sql"
test -s "$dir/database.sql"
tar -czf "$dir/ficheiros.tar.gz" .env docker-compose.yml data/
tar -tzf "$dir/ficheiros.tar.gz" >/dev/null
(
    cd "$dir"
    sha256sum database.sql ficheiros.tar.gz > SHA256SUMS
    sha256sum -c SHA256SUMS
    rm INCOMPLETO
)
echo 'Cópia concluída. Testa o restauro numa instância separada.'
