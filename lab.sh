#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")"

fail() {
    printf '%s\n' "$1" >&2
    exit 1
}

init_env() {
    if [ -e .env ] || [ -L .env ] || [ -d data ]; then
        fail 'Já existe .env ou data/. Preserva a configuração existente.'
    fi
    tmp=$(mktemp .env.XXXXXXXX)
    trap 'rm -f -- "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            MYSQL_PASSWORD=|MYSQL_ROOT_PASSWORD=|REDIS_PASSWORD=|ADMIN_PASSWORD=)
                secret=$(openssl rand -hex 24)
                [ "${#secret}" -eq 48 ] || fail 'Falha ao gerar credenciais.'
                line="$line$secret"
                ;;
        esac
        printf '%s\n' "$line"
    done < .env.example > "$tmp"
    ln -T -- "$tmp" .env || fail 'Não foi possível criar .env sem sobrescrever dados.'
    printf '%s\n' 'Criado .env com permissões 600. Revê os dados locais antes do arranque.'
}

check_config() {
    if [ ! -f .env ] || [ -L .env ]; then
        fail 'Falta um ficheiro .env local.'
    fi
    [ "$(stat -c %u .env)" = "$(id -u)" ] || fail 'Confirma o proprietário de .env.'
    case "$(stat -c %a .env)" in
        400|600) ;;
        *) fail 'Restringe o acesso com chmod 600 .env.' ;;
    esac
    docker compose config --quiet
    docker compose config --format json | jq -es '
        length == 1 and (.[0].services |
            .["misp-core"] as $core |
            [.db.environment.MYSQL_PASSWORD, .db.environment.MYSQL_ROOT_PASSWORD,
             .redis.environment.REDISCLI_AUTH, $core.environment.ADMIN_PASSWORD] as $secrets |
            ($secrets | all(type == "string" and test("\\S") and . != "CHANGE_ME")) and
            ($secrets | unique | length == 4) and
            ($core.environment.MYSQL_HOST == "db") and
            ($core.environment.REDIS_HOST == "redis") and
            ($core.environment.MYSQL_PASSWORD == .db.environment.MYSQL_PASSWORD) and
            ($core.environment.REDIS_PASSWORD == .redis.environment.REDISCLI_AUTH) and
            ($core.environment | has("ADMIN_KEY") | not) and
            ($core.environment.DISABLE_PRINTING_PLAINTEXT_CREDENTIALS == "true") and
            ($core.environment.AUTOGEN_ADMIN_KEY == "false") and
            ($core.environment.BASE_URL == "http://localhost:8080") and
            ($core.ports | length == 1 and .[0].host_ip == "127.0.0.1" and
                .[0].published == "8080" and .[0].target == 80) and
            ([.[] | .ports[]?] | length == 1) and
            (all(.[]; .network_mode != "host"))
        )
    ' >/dev/null || fail 'Revê as credenciais, a configuração do MISP e as portas do lab.'
    printf '%s\n' 'Configuração do laboratório validada.'
}

case "${1:-}" in
    init) init_env ;;
    check) check_config ;;
    up) check_config; docker compose up -d ;;
    *) fail 'Uso: sh lab.sh init | check | up' ;;
esac
