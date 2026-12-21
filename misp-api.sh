#!/usr/bin/env bash
set +x
set -euo pipefail

case "${1:-}" in
    events|feeds|demo) ;;
    search) [[ -n ${2:-} ]] || { echo 'Indica o valor a procurar.' >&2; exit 2; } ;;
    *) echo 'Uso: bash misp-api.sh events | feeds | search VALOR | demo' >&2; exit 2 ;;
esac

unset lab_key
IFS= read -rs -p 'Chave da conta de laboratório: ' lab_key
printf '\n' >&2
[[ $lab_key =~ ^[a-zA-Z0-9]{40}$ ]] || { echo 'Formato de chave inválido.' >&2; exit 1; }

request() {
    local route=$1
    shift
    printf 'Authorization: %s\n' "$lab_key" |
        curl -q --silent --show-error --fail --max-time 30 --noproxy '*' --ipv4 \
            --header @- --header 'Accept: application/json' --header 'Content-Type: application/json' \
            "$@" "http://localhost:8080/$route"
}

case "$1" in
    events)
        request events/restSearch --data '{"returnFormat":"json","limit":20,"metadata":true}' |
            jq -e '.response | if type == "array" then map(.Event | {id, info, date}) else error("Resposta inesperada") end'
        ;;
    feeds)
        request feeds/index |
            jq -e '(.response? // .) | map((.Feed // .) | {id, name, enabled})'
        ;;
    search)
        body=$(jq -nc --arg value "$2" '{returnFormat:"json",value:$value,limit:50}')
        request attributes/restSearch --data "$body" |
            jq -e '.response.Attribute | if type == "array" then map({event_id, type, value}) else error("Resposta inesperada") end'
        ;;
    demo)
        id=$(request events/add --data '{"Event":{"info":"LAB - Indicador sintético","analysis":0,"threat_level_id":4,"distribution":0,"published":false}}' |
            jq -er '(.Event.id // .response.Event.id) | tostring | select(test("^[1-9][0-9]*$"))')
        printf 'Evento local %s criado.\n' "$id" >&2
        request "attributes/add/$id" --data '{"Attribute":{"type":"ip-dst","value":"192.0.2.42","category":"Network activity","to_ids":false,"distribution":0}}' |
            jq -e '(.Attribute // .response.Attribute) | select(.id != null) | {id, event_id, value, to_ids}'
        ;;
esac
