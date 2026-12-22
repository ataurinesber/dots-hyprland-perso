#!/usr/bin/env bash
# Usage : gemini.sh ask|code [ID_CONVERSATION]   (message sur stdin, lancé depuis le projet)
# ask = lecture seule ; code = écrit uniquement dans le dossier courant.
set -euo pipefail

mode=${1:-} conv=${2:-} P=$PWD
case $mode in
  ask)  bind=--ro-bind; rules='{"permissions":{"deny":["write_file(*)","command(*)","mcp(*)"]}}' ;;
  code) bind=--bind
        case $HOME/ in "${P%/}"/*) echo "refusé : lance le mode code depuis un dossier de projet, pas $P" >&2; exit 2 ;; esac
        rules=$(jq -nc --arg p "$P" '{permissions:{allow:["write_file(\($p))"],deny:["mcp(*)","command(git push)"]}}') ;;
  *)    echo "usage : gemini.sh ask|code [ID_CONVERSATION]" >&2; exit 2 ;;
esac

msg=$(cat)
[ -n "$msg" ] || { echo "message vide" >&2; exit 2; }

# Anti-boucle avec delegue.sh : gemini appelé par claude ne rappelle personne.
[ -z "${DELEGUE:-}" ] || { echo "refusé : tu es déjà un exécutant, fais le travail toi-même" >&2; exit 3; }
export DELEGUE=1
msg="Un autre agent te confie cette tâche : exécute-la toi-même, sans déléguer.
$msg"

mask=()  # secrets cachés à Gemini
for x in .ssh .aws .gnupg .config/gh; do [ -d "$HOME/$x" ] && mask+=(--tmpfs "$HOME/$x"); done
args=(--model "${GEMINI_MODEL:-gemini-4-carbon-medium}" --print-timeout 9m --output-format json --settings "$rules")
[ -n "$conv" ] && args+=(--conversation "$conv")

# bwrap est la vraie protection : les règles d'agy seules laissaient écrire dans tout le dossier personnel.
out=$(env -u GEMINI_API_KEY timeout 580 bwrap --ro-bind / / --dev /dev --proc /proc --tmpfs /tmp "${mask[@]}" \
  "$bind" "$P" "$P" --bind "$HOME/.gemini" "$HOME/.gemini" --bind "/run/user/$(id -u)" "/run/user/$(id -u)" \
  agy "${args[@]}" -p "$msg") || { printf '%s\n' "$out" >&2; exit 1; }

jq -e '.status == "SUCCESS"' <<<"$out" >/dev/null || { printf '%s\n' "$out" >&2; exit 1; }
jq -r '.response, "[conversation : \(.conversation_id)]"' <<<"$out"
