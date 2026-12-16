#!/usr/bin/env bash
# Creates (or reuses) and starts an Edgegap matchmaker and server browser through API v3,
# then prints the URL + token to paste into the SDK samples (BaseUrl / AuthToken).
#
#   export EDGEGAP_API_TOKEN="token <your API token>"   # Edgegap dashboard > Account > API tokens
#   ./scripts/edgegap-setup.sh [--name my-game] [--app my-game-server] [--app-version 20261216-1200]
#                              [--only matchmaker|server-browser] [--delete]
#
# Needs curl and jq. Free tier instances run 3 h; re-run the script to start them again.
# URL and tokens are printed only, never written to tracked files.
set -euo pipefail
NAME="${EDGEGAP_NAME:-sdk-samples}"; APP="${EDGEGAP_APP:-my-game-server}"; VER="${EDGEGAP_APP_VERSION:-my-version}"
ONLY=both; DELETE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name) NAME="$2"; shift 2;; --app) APP="$2"; shift 2;; --app-version) VER="$2"; shift 2;;
    --only) ONLY="$2"; shift 2;; --delete) DELETE=1; shift;; *) echo "unknown option $1" >&2; exit 2;;
  esac
done
: "${EDGEGAP_API_TOKEN:?Set EDGEGAP_API_TOKEN (value starts with \"token \")}"
AUTH="$EDGEGAP_API_TOKEN"; case "$AUTH" in token\ *|Bearer\ *) ;; *) AUTH="token $AUTH";; esac
BASE=https://api.edgegap.com/v3/managed-services
CFG="$(cd "$(dirname "$0")" && pwd)/configs"
api() { curl -sS --fail-with-body -H "Authorization: $AUTH" -H "Content-Type: application/json" "$@"; }

ensure() {
  local kind="$1" version="$2" file="$3" inst id status url token
  inst=$(api "$BASE/$kind/instances?limit=100" | jq -c --arg n "$NAME" '[.data[] | select(.name==$n)][0] // empty')
  if [ "$DELETE" = 1 ]; then
    if [ -n "$inst" ]; then
      id=$(jq -r .id <<<"$inst")
      api -X POST "$BASE/$kind/instances/$id/stop" >/dev/null || true
      for _ in $(seq 60); do [ "$(api "$BASE/$kind/instances/$id" | jq -r .status)" = stopped ] && break; sleep 5; done
      api -X DELETE "$BASE/$kind/instances/$id" >/dev/null && echo "$kind '$NAME' deleted"
    fi
    return 0
  fi
  if [ -z "$inst" ]; then
    local body
    body=$(sed "s/__EDGEGAP_APP__/$APP/;s/__EDGEGAP_APP_VERSION__/$VER/" "$CFG/$file" |
      jq -c --arg n "$NAME" --arg v "$version" '{name:$n,description:"Edgegap Unity SDK samples",config:.,tier:"free",location:null,service_version:$v}')
    inst=$(api -X POST -d "$body" "$BASE/$kind/instances")
    echo "$kind '$NAME' created"
  else echo "$kind '$NAME' reused"; fi
  id=$(jq -r .id <<<"$inst"); status=$(jq -r '.status // empty' <<<"$inst")
  [ "$status" = running ] || api -X POST "$BASE/$kind/instances/$id/start" >/dev/null
  for _ in $(seq 60); do
    acc=$(api "$BASE/$kind/instances/$id/access"); url=$(jq -r '.url // empty' <<<"$acc")
    [ -n "$url" ] && break; sleep 5
  done
  [ -n "$url" ] || { echo "$kind '$NAME' did not start in time" >&2; exit 1; }
  echo "  $kind URL:   $url"; jq -r 'to_entries[] | select(.key != "name" and .key != "url") | "  '"$kind"' \(.key): \(.value)"' <<<"$acc"
}

[ "$ONLY" = server-browser ] || ensure matchmaking 3.3.3 matchmaker.json
[ "$ONLY" = matchmaker ] || ensure server-browser 1.3.1 server-browser.json
