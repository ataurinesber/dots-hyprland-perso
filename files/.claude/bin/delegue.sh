#!/usr/bin/env bash
# Pour Antigravity. Usage : delegue.sh claude|codex|copilot ask|code   (message sur stdin, lancé depuis le projet)
set -euo pipefail

# Anti-boucle : un agent déjà appelé par un autre ne redélègue pas (gemini.sh pose la même variable).
[ -z "${DELEGUE:-}" ] || { echo "refusé : tu es déjà un exécutant, fais le travail toi-même" >&2; exit 3; }
export DELEGUE=1

who=${1:-} mode=${2:-}
case $who:$mode in
  claude:ask|claude:code|codex:ask|codex:code|copilot:ask) ;;
  *) echo "usage : delegue.sh claude|codex ask|code, ou copilot ask" >&2; exit 2 ;;
esac
[ "$mode" = ask ] || case $HOME/ in "${PWD%/}"/*) echo "refusé : lance le mode code depuis un dossier de projet" >&2; exit 2 ;; esac

msg=$(cat)
[ -n "$msg" ] || { echo "message vide" >&2; exit 2; }
msg="Un autre agent te confie cette tâche : exécute-la toi-même, sans déléguer, sans git commit ni push.
$msg"

case $who in
  claude)  # --safe-mode : sans CLAUDE.md, plugins ni MCP
    tools=Read,Grep,Glob extra=()
    [ "$mode" = code ] && tools=$tools,Edit,Write extra=(--permission-mode acceptEdits)
    printf '%s' "$msg" | timeout 900 claude -p --safe-mode --tools "$tools" "${extra[@]}" ;;
  codex)
    sandbox=read-only
    [ "$mode" = code ] && sandbox=workspace-write
    printf '%s' "$msg" | timeout 900 codex exec -s "$sandbox" --skip-git-repo-check - ;;
  copilot)
    timeout 540 copilot -s --no-ask-user --available-tools='view,grep,glob' --disable-builtin-mcps -p "$msg" ;;
esac
