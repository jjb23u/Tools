#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

DC="sudo docker-compose"

[[ -f secrets.env ]] || cp secrets.env.example secrets.env

$DC build

read -rp  "Frontend username: " FUSER
read -rsp "Frontend password: " FPASS; echo
read -rsp "Confirm password:  " FPASS2; echo
[[ "$FPASS" == "$FPASS2" ]] || { echo "Passwords do not match."; exit 1; }

# bcrypt via python: exact bytes (no stray newline), $2b$ (Caddy verifies this),
# self-checked so a wrong hash can't slip through. Password stays on stdin.
HASH="$(printf '%s' "$FPASS" | sudo docker run --rm -i --entrypoint python3 toolkit-frontend -c '
import bcrypt, sys
pw = sys.stdin.buffer.read()
h = bcrypt.hashpw(pw, bcrypt.gensalt(rounds=14))
assert bcrypt.checkpw(pw, h), "self-check failed"
sys.stdout.write(h.decode())
')"
unset FPASS FPASS2

CRED="$(printf '%s' "$HASH" | base64 -w0)"   # Caddy wants the hash base64-encoded

sed -e "s|REPLACE_WITH_USERNAME|$FUSER|" \
    -e "s|REPLACE_WITH_CREDENTIAL|$CRED|" \
    docker/frontend/Caddyfile.example > docker/frontend/Caddyfile
chmod 600 docker/frontend/Caddyfile

$DC up -d

read -rp "LAN subnet to fence off (e.g. 192.168.1.0/24, Enter to skip): " LAN
[[ -n "$LAN" ]] && sudo env LAN_SUBNET="$LAN" bash scripts/lan-fence.sh

echo
echo "Up. Open https://localhost:8443/vnc.html and log in as '$FUSER'."

