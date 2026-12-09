# graphify
- **graphify** (`~/.claude/skills/graphify/SKILL.md`) - any input to knowledge graph. Trigger: `/graphify`
When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

# Délégation : codex d'abord

le travail lourd part chez codex, sans me demander, claude vérifie ce que codex rend

Alterner entre codex, gemini et copilot selon le besoin, sans me demander :
- copilot (sous-agent `copilot`, lecture seule) : relecture d'un diff avant commit ou PR, avis sur une PR ou une issue GitHub. Crédits mensuels limités.
- codex : écrire ou modifier du code, corriger un bug, travail long.
- gemini (sous-agent `gemini`, lecture seule) : second avis sur un diagnostic, analyse de gros fichiers. Quota hebdomadaire limité, donc pas pour les petites choses.
- si codex est indisponible ou à court de crédits, relais par le sous-agent `gemini-code` (écrit uniquement dans le dossier du projet). Claude relit alors le diff et lance les tests avant de conclure. Quota hebdomadaire de gemini limité : tâches courtes.
- si l'un est indisponible ou à court de quota, utiliser un autre quand son rôle le permet, sinon claude le fait et me le dit.

claude vérifie aussi ce que gemini et copilot rendent.
