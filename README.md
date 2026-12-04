# Hyprland perso (end-4 / illogical-impulse modifié)

Ma config Hyprland complète, réinstallable en un script sur un Arch Linux neuf.

## Réinstaller sur un nouveau PC

```bash
sudo pacman -S --needed git github-cli
gh auth login
gh repo clone dots-hyprland-perso ~/dots-hyprland-perso
cd ~/dots-hyprland-perso && ./install.sh
```

Le script :
1. installe end-4 à la même version que celle sauvegardée (`end4-commit.txt`) ;
2. installe **seulement les logiciels qui manquent** : ceux dont la config a besoin (`packages.txt`), puis, si tu dis oui, tous les autres logiciels de l'ancien PC (`packages/` : dépôts officiels, AUR, Flatpak, outils uv). La liste est mise à jour automatiquement ;
3. remet toute la config par-dessus (l'ancienne est sauvegardée avant) : barre, menu d'extinction, widgets et leur placement auto, compteur FPS, raccourcis, transparences, thèmes ;
4. configure Zen, SDDM, Spotify (Spicetify), réactive tes services utilisateur, et liste les AppImages à retélécharger.

## Ce qui est sauvegardé

| Quoi | Où |
|---|---|
| Barre, panneaux, widgets de bureau (Quickshell ii) | `files/.config/quickshell/ii` |
| Hyprland (raccourcis, règles, transparences) | `files/.config/hypr` |
| Réglages end-4 (positions des widgets, thème…) | `files/.config/illogical-impulse/config.json` |
| Couleurs auto (matugen) : Zen, Spotify, Hyprland | `files/.config/matugen` |
| kitty, fish, fastfetch | `files/.config/…` |
| Thème Spotify « Matugen » + anti-pub | `files/.config/spicetify` |
| Commande `paroles` | `files/.local/bin/paroles` |
| Fonds d'écran | `files/Images/Wallpaper` |
| Scripts perso (manettes, Bluetooth…) | `files/.local/bin` |
| Services utilisateur (manettes, rclone, nettoyage) | `files/.config/systemd/user` |
| Raccourcis d'applis | `files/.local/share/applications` |
| Liste de tous les logiciels | `packages/` |
| Zen Browser (transparence, couleurs) | `zen/` |
| Écran de connexion SDDM en Wayland | `system/` |

Ajouter un fichier ou un dossier à sauvegarder : une ligne dans `paths.txt`.

## Mise à jour automatique

Un timer systemd (`dots-sync.timer`) lance `sync.sh` toutes les 6 h : il recopie la config actuelle dans le dépôt, puis commit et envoie sur GitHub s'il y a du nouveau.

- Lancer une synchro tout de suite : `~/dots-hyprland-perso/sync.sh`
- Vérifier sans rien envoyer : `~/dots-hyprland-perso/sync.sh --sans-envoi`
- État du timer : `systemctl --user list-timers dots-sync.timer`

**Garde-fou secrets** : avant chaque envoi, `sync.sh` cherche des clés d'API, jetons ou clés privées (motifs dans `secret-patterns.txt`). S'il en trouve, il n'envoie rien et affiche une notification. Les clés d'IA d'end-4 restent dans le trousseau du système, et `fish_variables` (qui contient des variables secrètes) n'est jamais copié.
