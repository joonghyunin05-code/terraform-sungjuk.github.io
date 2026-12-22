#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
[[ ! -e vault.yml ]] || { echo '기존 vault.yml 유지'; exit 0; }
tmp=$(mktemp ./.secret.XXXXXX)
trap 'rm -f "$tmp"' EXIT
python3 -c 'import secrets,json; print(json.dumps({"score_password":secrets.token_hex(24),"score_salt":secrets.token_hex(10)}))' | ansible-vault encrypt --output "$tmp" -
grep -q '^\$ANSIBLE_VAULT;' "$tmp"
mv "$tmp" vault.yml
