#!/usr/bin/env bash
# Réinstalle le Hyprland perso (end-4 + toutes les modifs) sur un Arch Linux neuf, en un script.
#   git clone git@github.com:<toi>/dots-hyprland-perso.git ~/Projet/dots-hyprland-perso
#   cd ~/Projet/dots-hyprland-perso && ./install.sh
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO"
OLD_HOME="/home/ataurinesber" # dossier perso d'origine, remplacé par le tien dans les chemins des configs
END4_DIR="$HOME/.cache/dots-hyprland"

step() { printf '\n\033[1;35m== %s\033[0m\n' "$1"; }
ask() { read -rp "$1 [O/n] " r; [[ -z "$r" || "$r" =~ ^[oOyY] ]]; }

[ -f /etc/arch-release ] || { echo "Ce script est prévu pour Arch Linux."; exit 1; }

step "1/9 yay (paquets AUR)"
if ! command -v yay >/dev/null; then
    sudo pacman -S --needed git base-devel
    tmp="$(mktemp -d)"
    git clone https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si)
fi

step "2/9 end-4 (illogical-impulse), même version que la config sauvegardée"
[ -d "$END4_DIR/.git" ] || git clone https://github.com/end-4/dots-hyprland "$END4_DIR"
git -C "$END4_DIR" fetch --quiet origin
git -C "$END4_DIR" checkout --quiet "$(cat end4-commit.txt)"
(cd "$END4_DIR" && ./setup install)

step "3/9 Logiciels importants (seulement ceux qui manquent)"
list() { [ -f "$1" ] && grep -vE '^\s*(#|$)' "$1" || true; }
yay -S --needed $(list packages.txt)
flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo
for app in $(list flatpaks.txt); do
    flatpak info "$app" >/dev/null 2>&1 || flatpak install -y --user flathub "$app"
done

step "4/9 Fichiers perso (l'existant est sauvegardé avant d'être remplacé)"
backup="$HOME/.config/dots-perso-sauvegarde-$(date +%F-%H%M)"
while IFS= read -r p; do
    [[ -z "$p" || "$p" == \#* ]] && continue
    src="files/$p"; dst="$HOME/$p"
    [ -e "$src" ] || continue
    # Créer ~/Projet/songmirror ici empêcherait de cloner SongMirror ensuite
    if [[ "$p" == Projet/songmirror/* && ! -d "$HOME/Projet/songmirror" ]]; then echo "SongMirror absent, réglage DNS laissé dans files/$p"; continue; fi
    if [ -L "$dst" ]; then echo "lien, laissé tel quel : $p"; continue; fi
    if [ -e "$dst" ]; then mkdir -p "$backup/$(dirname "$p")"; cp -a "$dst" "$backup/$p"; fi
    mkdir -p "$(dirname "$dst")"
    if [ -d "$src" ]; then rsync -a "$src/" "$dst/"; else cp -p "$src" "$dst"; fi
done < paths.txt
chmod +x "$HOME/.local/bin/paroles" 2>/dev/null || true
# Si ton nom d'utilisateur a changé, on corrige les chemins écrits en dur dans les configs
if [ "$HOME" != "$OLD_HOME" ]; then
    while IFS= read -r p; do
        [[ -z "$p" || "$p" == \#* || -L "$HOME/$p" || ! -e "$HOME/$p" ]] && continue
        { grep -rIlF "$OLD_HOME" "$HOME/$p" 2>/dev/null || true; } | xargs -r -d '\n' sed -i "s#$OLD_HOME#$HOME#g"
    done < paths.txt
fi
echo "Ancienne config sauvegardée dans : $backup"
if [ -s packages/vscode-extensions.txt ] && flatpak info com.vscodium.codium >/dev/null 2>&1; then
    echo "Extensions VSCodium…"
    while IFS= read -r ext; do
        flatpak run com.vscodium.codium --install-extension "$ext" >/dev/null 2>&1 || echo "extension non installée : $ext"
    done < packages/vscode-extensions.txt
fi

step "5/9 Zen Browser (transparence + couleurs du thème)"
zen_ini="$HOME/.config/zen/profiles.ini"
if [ ! -f "$zen_ini" ]; then
    echo "Ouvre Zen une fois puis ferme-le (ça crée ton profil)."
    read -rp "Appuie sur Entrée quand c'est fait… "
fi
prof="$(awk -F= '/^\[Install/{f=1} f && /^Default=/{print $2; exit}' "$zen_ini" 2>/dev/null || true)"
if [ -n "$prof" ] && [ -d "$HOME/.config/zen/$prof" ]; then
    mkdir -p "$HOME/.config/zen/$prof/chrome"
    cp zen/user.js "$HOME/.config/zen/$prof/user.js"
    cp zen/chrome/*.css "$HOME/.config/zen/$prof/chrome/"
    # matugen écrit les couleurs de Zen dans le profil : on pointe vers le nouveau profil
    sed -i "/^\[templates.zen\]/,/^\[/ s#^output_path = .*#output_path = '$HOME/.config/zen/$prof/chrome/userChrome.css'#" "$HOME/.config/matugen/config.toml"
else
    echo "Profil Zen introuvable, étape sautée (relance ./install.sh plus tard)."
fi

step "6/9 Écran de connexion SDDM en Wayland (moins de RAM)"
if [ -f system/sddm.conf.d/10-wayland.conf ] && ask "Installer la config SDDM Wayland ?"; then
    sudo install -Dm644 system/sddm.conf.d/10-wayland.conf /etc/sddm.conf.d/10-wayland.conf
fi

step "7/9 Spotify (thème Matugen + anti-pub) et paroles dans le terminal"
if ask "Configurer Spotify maintenant ?"; then
    "$REPO/scripts/spotify.sh"
else
    echo "Plus tard : ~/Projet/dots-hyprland-perso/scripts/spotify.sh"
fi

step "8/9 Services utilisateur (manettes, rclone, nettoyage…)"
systemctl --user daemon-reload
while IFS= read -r u; do
    [[ -z "$u" || "$u" == dots-sync.timer ]] && continue
    systemctl --user cat "$u" >/dev/null 2>&1 && systemctl --user enable "$u" >/dev/null 2>&1 && echo "activé : $u" || echo "pas trouvé, ignoré : $u"
done < <(list packages/services-utilisateur.txt)
grep -q rclone packages/services-utilisateur.txt 2>/dev/null && echo "rclone : refais « rclone config » (tes identifiants Google Drive ne sont pas dans le dépôt)."

step "9/9 Synchro automatique du dépôt (toutes les 6 h)"
git config credential.helper '!gh auth git-credential'
mkdir -p "$HOME/.config/systemd/user"
sed "s#@REPO@#$REPO#g" systemd/dots-sync.service > "$HOME/.config/systemd/user/dots-sync.service"
cp systemd/dots-sync.timer "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable --now dots-sync.timer

echo
echo "Terminé ! Redémarre (ou déconnecte-toi) puis choisis Hyprland."
echo "À refaire à la main : te connecter dans Mailspring, Discord, Claude, Antigravity (réinstaller les plugins Marketplace Google/Chrome DevTools et mcp_config.json) et JetBrains Toolbox (identifiants non sauvegardés)."
echo "Change de fond d'écran une fois (Super+Ctrl+T) pour régénérer les couleurs du thème."
