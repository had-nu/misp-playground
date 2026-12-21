#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -f -- "$work/.env" "$work/.env.example" "$work/docker-compose.yml" "$work/lab.sh"; rmdir -- "$work"' EXIT
trap 'exit 1' HUP INT TERM
cp .env.example docker-compose.yml lab.sh "$work/"
(
    cd "$work"
    unset COMPOSE_FILE COMPOSE_ENV_FILES COMPOSE_PROJECT_NAME COMPOSE_DISABLE_ENV_FILE
    unset ADMIN_PASSWORD MYSQL_PASSWORD MYSQL_ROOT_PASSWORD REDIS_PASSWORD
    unset MYSQL_HOST MYSQL_DATABASE MYSQL_USER REDIS_HOST ADMIN_ORG ADMIN_EMAIL BASE_URL

    reject() {
        if "$@" >/dev/null 2>&1; then
            echo 'Uma configuração inválida passou na validação.' >&2
            exit 1
        fi
    }

    reject sh lab.sh check
    sh lab.sh init
    before=$(sha256sum .env)
    reject sh lab.sh init
    [ "$before" = "$(sha256sum .env)" ]
    [ "$(stat -c %a .env)" = 600 ]
    sh lab.sh check
    chmod 644 .env
    reject sh lab.sh check
    chmod 600 .env
    for name in ADMIN_PASSWORD MYSQL_PASSWORD MYSQL_ROOT_PASSWORD REDIS_PASSWORD; do
        reject env "$name=" docker compose config --quiet
        reject env "$name=CHANGE_ME" sh lab.sh check
    done
    reject env ADMIN_PASSWORD=duplicate REDIS_PASSWORD=duplicate sh lab.sh check
    reject env MYSQL_HOST=db.example sh lab.sh check
    sed -i 's/127\.0\.0\.1:8080:80/0.0.0.0:8080:80/' docker-compose.yml
    reject sh lab.sh check
)
echo 'Testes de configuração concluídos sem arrancar serviços.'
