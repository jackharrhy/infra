#!/usr/bin/env bash
set -euo pipefail

ip=100.123.66.70
address_ready() { ip -4 -o addr show dev tailscale0 2>/dev/null | grep -F " $ip/" >/dev/null; }
for ((i=0; i<60; i++)); do
  if address_ready; then break; fi
  sleep 2
done
address_ready || { echo 'Newport Tailnet address did not become ready' >&2; exit 1; }

compose=(docker compose -p newport -f hosts/newport/compose.yml)
bound() { docker port "$1" | grep -F -- "-> $ip:$2" >/dev/null; }
failed=0
for entry in jack-auth-api:18085 jack-auth-ui:18086 lore:41337; do
  service=${entry%:*}
  port=${entry#*:}
  id=$("${compose[@]}" ps -aq "$service")
  if [[ -z $id ]]; then
    echo "$service: no existing container; skipping"
    continue
  fi
  state=$(docker inspect -f '{{.State.Status}}' "$id")
  if [[ $state == running ]] && bound "$id" "$port"; then
    echo "$service: binding already present"
    continue
  fi
  error=$(docker inspect -f '{{.State.Error}}' "$id")
  if [[ $state != running && $error != *"failed to bind host port $ip:$port/tcp: cannot assign requested address"* ]]; then
    echo "$service: not running, no matching boot bind failure; skipping"
    continue
  fi
  echo "$service: restoring missing Tailnet binding"
  if ! "${compose[@]}" up -d --no-deps --no-build --pull never --force-recreate "$service"; then
    failed=1
    continue
  fi
  id=$("${compose[@]}" ps -q "$service")
  if [[ -z $id ]] || ! bound "$id" "$port"; then
    echo "$service: binding still missing" >&2
    failed=1
  fi
done
exit "$failed"
