#!/usr/bin/env bash
# Copie ta config actuelle dans le dépôt, vérifie qu'aucun secret ne part, puis commit + push.
# Lancé automatiquement par le timer systemd « dots-sync » (toutes les 6 h), ou à la main : ./sync.sh
# ./sync.sh --sans-envoi : copie + vérification des secrets, sans commit ni envoi
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO"

notify() { command -v notify-send >/dev/null && notify-send -a "Dots perso" "$1" "${2:-}" || true; }

# 1. Fichiers listés dans paths.txt -> files/
while IFS= read -r p; do
    [[ -z "$p" || "$p" == \#* ]] && continue
    src="$HOME/$p"; dst="files/$p"
    if [ ! -e "$src" ]; then echo "absent, ignoré : $p"; continue; fi
    mkdir -p "$(dirname "$dst")"
    if [ -d "$src" ]; then
        rsync -a --delete --exclude-from="$REPO/.syncignore" "$src/" "$dst/"
    else
        cp -p "$src" "$dst"
    fi
done < paths.txt

# 2. Zen : le nom du profil change d'une installation à l'autre, on prend le profil par défaut
zen_ini="$HOME/.config/zen/profiles.ini"
if [ -f "$zen_ini" ]; then
    prof="$(awk -F= '/^\[Install/{f=1} f && /^Default=/{print $2; exit}' "$zen_ini")"
    if [ -n "$prof" ] && [ -d "$HOME/.config/zen/$prof" ]; then
        mkdir -p zen/chrome
        for f in user.js chrome/userChrome.css chrome/userContent.css; do
            [ -f "$HOME/.config/zen/$prof/$f" ] && cp -p "$HOME/.config/zen/$prof/$f" "zen/$f"
        done
    fi
fi

# 3. Réglages système (écran de connexion SDDM en Wayland)
if [ -f /etc/sddm.conf.d/10-wayland.conf ]; then
    mkdir -p system/sddm.conf.d && cp -p /etc/sddm.conf.d/10-wayland.conf system/sddm.conf.d/
fi

# 3b. Liste de tous les logiciels installés (install.sh réinstalle ceux qui manquent)
mkdir -p packages
pacman -Qqen > packages/natifs.txt                      # dépôts officiels
pacman -Qqem > packages/aur.txt                         # AUR et paquets construits à la main
if command -v flatpak >/dev/null; then flatpak list --app --columns=application > packages/flatpak.txt; fi
if command -v uv >/dev/null; then uv tool list 2>/dev/null | awk '!/^-/ && NF {print $1}' > packages/uv-tools.txt; fi
systemctl --user list-unit-files --state=enabled --no-legend 2>/dev/null | awk '{print $1}' > packages/services-utilisateur.txt
# AppImages : trop grosses pour GitHub, on garde juste la liste pour les retélécharger
if [ -d "$HOME/AppImages" ]; then find "$HOME/AppImages" -maxdepth 1 -iname '*.appimage' -printf '%f\n' | sort > packages/appimages.txt; fi

# 4. Garde-fou : aucun secret (clé d'API, jeton, clé privée) ne doit partir sur GitHub
# Motifs dans secret-patterns.txt (un par ligne)
if hits="$(grep -rIlE -f secret-patterns.txt files zen system packages 2>/dev/null)"; then
    echo "SECRET DÉTECTÉ, rien n'est envoyé. Fichiers :"; echo "$hits"
    notify "Synchro des dots bloquée" "Un secret a été détecté dans : $(echo "$hits" | head -3 | tr '\n' ' ')"
    exit 1
fi

[ "${1:-}" = "--sans-envoi" ] && { echo "Copie et vérification OK (--sans-envoi : pas de commit)."; exit 0; }

# 5. Commit + push seulement s'il y a du nouveau
git add -A
if git diff --cached --quiet; then
    echo "Rien de nouveau."
    exit 0
fi
git commit -q -m "Mise à jour auto $(date '+%F %H:%M')"
if git push -q; then
    echo "Envoyé sur GitHub."
else
    notify "Synchro des dots" "Commit fait, mais l'envoi sur GitHub a échoué (réseau ?). Il partira à la prochaine synchro."
    exit 1
fi
