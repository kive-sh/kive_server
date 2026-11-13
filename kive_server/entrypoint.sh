#!/bin/bash
set -euo pipefail

token_file="/etc/kive/serve_token"
if [[ ! -r "$token_file" ]]; then
  echo "kive-server: missing bearer token at $token_file" >&2
  exit 1
fi
export KIVE_SERVE_TOKEN
KIVE_SERVE_TOKEN="$(tr -d '\n' <"$token_file")"
if [[ -z "$KIVE_SERVE_TOKEN" ]]; then
  echo "kive-server: serve_token is empty" >&2
  exit 1
fi

exec kive server --root /var/lib/kive
