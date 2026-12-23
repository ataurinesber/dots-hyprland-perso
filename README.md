# Hyprland perso (end-4 / illogical-impulse modifié)

Ma config Hyprland complète, réinstallable en un script sur un Arch Linux neuf.

## Réinstaller sur un nouveau PC

```bash
sudo pacman -S --needed git github-cli
gh auth login
gh repo clone dots-hyprland-perso ~/Projet/dots-hyprland-perso
cd ~/Projet/dots-hyprland-perso && ./install.sh
```

Le script :
1. installe end-4 à la même version que celle sauvegardée (`end4-commit.txt`) ;
2. installe **seulement les logiciels importants qui manquent** : Zen, Mailspring, Discord, kitty, Claude, JetBrains Toolbox, VSCodium (Flatpak), Spotifast et ce dont la config a besoin. Liste : `packages.txt` et `flatpaks.txt` (une ligne par logiciel) ;
3. remet toute la config par-dessus (l'ancienne est sauvegardée avant) : barre, menu d'accueil, menu d'extinction, widgets et leur placement auto, compteur FPS, raccourcis, transparences, thèmes, scripts perso ;
4. réinstalle les extensions VSCodium, configure Zen, SDDM, Spotify (Spicetify) et réactive tes services utilisateur.

À refaire à la main : te reconnecter dans Mailspring, Discord, Claude et JetBrains Toolbox (les identifiants ne sont jamais sauvegardés).

## Ce qui est sauvegardé

| Quoi | Où |
|---|---|
| Barre, panneaux, widgets de bureau (Quickshell ii) | `files/.config/quickshell/ii` |
| Hyprland (raccourcis, règles, transparences) | `files/.config/hypr` |
| Réglages end-4 (positions des widgets, thème…) | `files/.config/illogical-impulse/config.json` |
| Couleurs auto (matugen) : Zen, Spotify, Hyprland | `files/.config/matugen` |
| kitty, fish, fastfetch | `files/.config/…` |
| Spotify : thème « Matugen » (couleurs du fond d'écran) + anti-pub, installé par `scripts/spotify.sh` | `files/.config/spicetify` |
| Commande `paroles` | `files/.local/bin/paroles` |
| Fonds d'écran | `files/Images/Wallpaper` |
| Scripts perso (manettes, Bluetooth…) | `files/.local/bin` |
| Services utilisateur (manettes, rclone, nettoyage) | `files/.config/systemd/user` |
| VSCodium : réglages, snippets, extensions | `files/.var/app/com.vscodium.codium/…`, `packages/vscode-extensions.txt` |
| Discord, Claude, Antigravity (réglages et skills locaux, sans identifiants ni `mcp_config.json`) | `files/.config/discord`, `files/.config/Claude`, `files/.claude`, `files/.gemini` |
| Agents et scripts Claude | `files/.claude/agents`, `files/.claude/bin` |
| Applis par défaut, btop, thème KDE/GTK | `files/.config` |
| Spotifast, panneau Pinterest, DNS de SongMirror | `files/.config/spotifast`, `files/.config/illogical-impulse`, `files/Projet/songmirror` |
| Zen Browser (transparence, couleurs) | `zen/` |
| Écran de connexion SDDM en Wayland | `system/` |

Ajouter un fichier ou un dossier à sauvegarder : une ligne dans `paths.txt`.

## Spotify

`scripts/spotify.sh` installe Spotify et Spicetify si besoin, applique le thème et l'anti-pub, et installe la commande `paroles`. À relancer si une mise à jour de Spotify fait disparaître le thème.

## Mise à jour automatique

Un timer systemd (`dots-sync.timer`) lance `sync.sh` toutes les 6 h : il recopie la config actuelle dans le dépôt, puis commit et envoie sur GitHub s'il y a du nouveau.

- Lancer une synchro tout de suite : `~/Projet/dots-hyprland-perso/sync.sh`
- Vérifier sans rien envoyer : `~/Projet/dots-hyprland-perso/sync.sh --sans-envoi`
- État du timer : `systemctl --user list-timers dots-sync.timer`

**Garde-fou secrets** : avant chaque envoi, `sync.sh` cherche des clés d'API, jetons ou clés privées (motifs dans `secret-patterns.txt`). S'il en trouve, il n'envoie rien et affiche une notification. Les clés d'IA d'end-4 restent dans le trousseau du système, et `fish_variables` (qui contient des variables secrètes) n'est jamais copié.
