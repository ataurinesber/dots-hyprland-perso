#!/usr/bin/env bash
# Spotify perso : Spotify officiel + Spicetify (thème « Matugen » aux couleurs du fond d'écran, anti-pub)
# + paroles dans le terminal (commande « paroles »). Utilisé par install.sh, et relançable à tout moment :
#   ~/Projet/dots-hyprland-perso/scripts/spotify.sh
# À relancer aussi si une mise à jour de Spotify fait disparaître le thème.
set -euo pipefail

SPOTIFY_DIR="$HOME/.local/share/spotify-launcher/install/usr/share/spotify"
PREFS="$HOME/.config/spotify/prefs"

echo "== Logiciels (seulement s'ils manquent)"
if ! yay -S --needed --answerclean None --answerdiff None --removemake spotify-launcher spicetify-cli; then
    echo "Échec de l'installation. Souvent, la liste des paquets est trop ancienne : lance « sudo pacman -Syu » puis relance ce script."
    exit 1
fi
command -v lyricsooo >/dev/null || uv tool install lyrics-tool==0.2.4

echo "== Premier lancement de Spotify (téléchargement + connexion)"
if [ ! -d "$SPOTIFY_DIR" ] || [ ! -f "$PREFS" ]; then
    spotify-launcher >/dev/null 2>&1 &
    read -rp "Connecte-toi dans Spotify, puis appuie sur Entrée… "
fi
pkill -x spotify 2>/dev/null || true
sleep 2

echo "== Thème Matugen + anti-pub"
spicetify config spotify_path "$SPOTIFY_DIR" prefs_path "$PREFS"
spicetify config current_theme Matugen color_scheme Base
spicetify config extensions adblock.js
spicetify config experimental_features 0 home_config 0   # moins de code injecté : on ne garde que thème + anti-pub
# Cache disque de Spotify plafonné à 1 Go (sinon il grossit sans limite)
grep -q '^storage.size=' "$PREFS" && sed -i 's/^storage.size=.*/storage.size=1024/' "$PREFS" || echo 'storage.size=1024' >> "$PREFS"
# Première fois : sauvegarde de Spotify d'origine puis application. Ensuite : simple réapplication.
spicetify backup apply 2>/dev/null || spicetify apply

echo "== Lancement"
spotify-launcher >/dev/null 2>&1 & disown
echo "Terminé. Spotify suit maintenant les couleurs de ton fond d'écran ; tape « paroles » pendant une musique."
