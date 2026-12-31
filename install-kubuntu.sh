#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
elif [[ $# -gt 0 ]]; then
  printf 'Usage : %s [--dry-run]\n' "$0" >&2
  exit 2
fi
if (( ! DRY_RUN )); then
  if [[ ! -f /etc/os-release ]] || ! grep -qiE '^(ID|ID_LIKE)=.*(ubuntu|debian)' /etc/os-release; then
    printf 'Ce script est prévu pour Kubuntu / Ubuntu. Utilisez --dry-run pour prévisualiser.\n' >&2
    exit 1
  fi
fi

software_names=(kitty fish fastfetch cli_utils starship nerd_font zen vscodium discord mailspring spotifast paroles default_fish)
software_labels=('kitty' 'fish' 'fastfetch' 'Utilitaires CLI (eza, fd-find, fzf, btop)' 'starship' 'Police JetBrainsMono Nerd Font' 'Zen Browser (Flatpak)' 'VSCodium (Flatpak)' 'Discord (Flatpak)' 'Mailspring (Flatpak)' 'Spotifast (script officiel)' 'Paroles (uv + lyrics-tool)' 'Shell par défaut : fish')
software=(1 1 1 1 1 1 0 0 0 0 0 0 0)

config_names=(kitty fish fastfetch starship btop kde_gtk zen vscodium discord spotifast paroles wallpapers)
config_labels=('kitty' 'fish (adapté Kubuntu/apt)' 'fastfetch (adapté Ubuntu + GIF)' 'starship (Catppuccin Mocha)' 'btop' 'KDE / GTK (Dolphin, Konsole, couleurs)' 'Zen Browser (transparence + CSS)' 'VSCodium (settings, snippets, extensions)' 'Discord (settings)' 'Spotifast (thèmes + settings nettoyé)' 'Paroles (script + .desktop)' 'Fonds d’écran (~142 Mo)')
configs=(1 1 1 1 1 0 0 0 0 0 0 0)

menu() {
  local title="$1"; shift
  local -n selected="$1"; shift
  local -a labels=("$@")
  local input token n i
  while :; do
    printf '\n%s\n' "$title"
    for i in "${!labels[@]}"; do
      printf ' %2d [%s] %s\n' "$((i+1))" "$([[ ${selected[i]} == 1 ]] && printf x || printf ' ')" "${labels[i]}"
    done
    printf 'Numéros séparés par des espaces pour basculer, t = tout, r = rien, Entrée = valider : '
    IFS= read -r input || exit 1
    [[ -z "$input" ]] && return
    if [[ "$input" == t ]]; then
      for i in "${!selected[@]}"; do selected[i]=1; done
    elif [[ "$input" == r ]]; then
      for i in "${!selected[@]}"; do selected[i]=0; done
    else
      for token in $input; do
        if [[ "$token" =~ ^[0-9]+$ ]] && (( token >= 1 && token <= ${#selected[@]} )); then
          n=$((token-1)); selected[n]=$((1-selected[n]))
        else
          printf 'Entrée ignorée : %s\n' "$token"
        fi
      done
    fi
  done
}

menu 'Étape 1 — Logiciels à installer' software "${software_labels[@]}"
menu 'Étape 2 — Configs à appliquer (indépendantes des logiciels)' configs "${config_labels[@]}"

printf '\nRécapitulatif\nLogiciels :'
for i in "${!software[@]}"; do (( software[i] )) && printf ' %s' "${software_names[i]}"; done
printf '\nConfigs   :'
for i in "${!configs[@]}"; do (( configs[i] )) && printf ' %s' "${config_names[i]}"; done
printf '\n'
if (( DRY_RUN )); then
  printf 'Mode dry-run : aucune installation, copie, modification ni chsh.\n'
fi
printf 'Continuer ? [O/n] '
IFS= read -r answer || exit 1
[[ "$answer" =~ ^[Nn] ]] && exit 0

run() {
  if (( DRY_RUN )); then
    printf '[dry-run]'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}
note() { printf '%s\n' "$*"; }
has_source() { [[ -e "$ROOT/$1" ]]; }
has_flatpak() { command -v flatpak >/dev/null 2>&1 && flatpak info "$1" >/dev/null 2>&1; }
apt_has() { command -v apt-cache >/dev/null 2>&1 && apt-cache show "$1" >/dev/null 2>&1; }

backup_root="$HOME/.config/dots-kubuntu-sauvegarde-$(date +%F-%H%M)"
backup_done=0

backup_target() {
  local target="$1"
  [[ -L "$target" ]] && return 1
  if [[ -e "$target" ]]; then
    local rel="${target#"$HOME"/}"
    [[ "$rel" == "$target" ]] && rel="_abs/${target#/}"
    local bdest="$backup_root/$rel"
    if (( DRY_RUN )); then
      note "[dry-run] Sauvegarde $target -> $bdest"
    else
      mkdir -p "$(dirname -- "$bdest")"
      mv -- "$target" "$bdest"
      backup_done=1
    fi
  fi
  return 0
}

copy_file() {
  local src="$1" dst="$2"
  if ! has_source "$src"; then note "Source absente, ignorée : $src"; return; fi
  if ! backup_target "$dst"; then note "Lien symbolique laissé intact : $dst"; return; fi
  if (( DRY_RUN )); then
    note "[dry-run] Copie $src -> $dst"
  else
    mkdir -p "$(dirname -- "$dst")"
    cp -a -- "$ROOT/$src" "$dst"
  fi
}

copy_tree() {
  local src="$1" dst="$2"
  if ! has_source "$src"; then note "Source absente, ignorée : $src"; return; fi
  if ! backup_target "$dst"; then note "Lien symbolique laissé intact : $dst"; return; fi
  if (( DRY_RUN )); then
    note "[dry-run] Copie dossier $src -> $dst"
  else
    mkdir -p "$(dirname -- "$dst")"
    if command -v rsync >/dev/null 2>&1; then
      rsync -a -- "$ROOT/$src/" "$dst/"
    else
      cp -a -- "$ROOT/$src" "$dst"
    fi
  fi
}

apt_packages=()
flatpak_selected=0
need_starship_script=0
need_fastfetch_ppa=0
need_eza_repo=0

for i in "${!software[@]}"; do
  (( software[i] )) || continue
  case "${software_names[i]}" in
    kitty|fish) apt_packages+=("${software_names[i]}") ;;
    fastfetch)
      apt_packages+=(fastfetch)
      if (( DRY_RUN )) || ! apt_has fastfetch; then need_fastfetch_ppa=1; fi
      ;;
    cli_utils)
      apt_packages+=(eza fd-find fzf btop)
      if (( DRY_RUN )) || ! apt_has eza; then need_eza_repo=1; fi
      ;;
    starship)
      if (( ! DRY_RUN )) && apt_has starship; then
        apt_packages+=(starship)
      else
        need_starship_script=1
      fi
      ;;
    zen|vscodium|discord|mailspring) flatpak_selected=1 ;;
  esac
done

if (( flatpak_selected )) && ! command -v flatpak >/dev/null 2>&1; then
  apt_packages+=(flatpak)
fi

if ((${#apt_packages[@]})); then
  run sudo apt update
fi

if (( need_fastfetch_ppa )); then
  if (( DRY_RUN )); then
    note '[dry-run] Si fastfetch absent d’apt (Ubuntu 24.04) : sudo add-apt-repository -y ppa:zhangsongcui3371/fastfetch'
  else
    command -v add-apt-repository >/dev/null 2>&1 || run sudo apt install -y software-properties-common
    run sudo add-apt-repository -y ppa:zhangsongcui3371/fastfetch
    run sudo apt update
  fi
fi

if (( need_eza_repo )); then
  if (( DRY_RUN )); then
    note '[dry-run] Si eza absent d’apt (Ubuntu 24.04) : ajout du dépôt signé deb.gierens.de'
  else
    run sudo apt install -y gpg curl
    run sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/gierens.gpg
    printf 'deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main\n' | sudo tee /etc/apt/sources.list.d/gierens.list >/dev/null
    run sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
    run sudo apt update
  fi
fi

if ((${#apt_packages[@]})); then
  run sudo apt install -y "${apt_packages[@]}"
fi

if (( software[3] )); then
  if (( DRY_RUN )); then
    note '[dry-run] Lien ~/.local/bin/fd -> $(command -v fdfind) (si fdfind présent et fd absent)'
  elif command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
    mkdir -p "$HOME/.local/bin"
    ln -sf -- "$(command -v fdfind)" "$HOME/.local/bin/fd"
  fi
fi

if (( need_starship_script )); then
  printf 'Installer Starship via le script officiel (https://starship.rs/install.sh) ? [O/n] '
  IFS= read -r answer || answer=''
  if [[ ! "$answer" =~ ^[Nn] ]]; then
    if (( DRY_RUN )); then
      note '[dry-run] curl -fsSL https://starship.rs/install.sh | sh -s -- -y'
    else
      command -v curl >/dev/null 2>&1 || run sudo apt install -y curl
      curl -fsSL https://starship.rs/install.sh | sh -s -- -y
    fi
  fi
fi

if (( flatpak_selected )); then
  run flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  for pair in '6:app.zen_browser.zen' '7:com.vscodium.codium' '8:com.discordapp.Discord' '9:com.getmailspring.Mailspring'; do
    idx="${pair%%:*}"
    id="${pair#*:}"
    (( software[idx] )) && run flatpak install -y --user flathub "$id"
  done
fi

if (( software[5] )); then
  font_dir="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
  if (( DRY_RUN )); then
    note "[dry-run] Téléchargement dernière release JetBrainsMono.tar.xz (fallback .zip) -> $font_dir + fc-cache -f"
  else
    command -v curl >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1 || note 'curl et python3 requis pour installer JetBrainsMono Nerd Font.'
    if command -v curl >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
      api='https://api.github.com/repos/ryanoasis/nerd-fonts/releases/latest'
      url="$(curl -fsSL "$api" | python3 -c 'import json,sys; a=json.load(sys.stdin)["assets"]; print(next((x["browser_download_url"] for x in a if x["name"]=="JetBrainsMono.tar.xz"), next((x["browser_download_url"] for x in a if x["name"]=="JetBrainsMono.zip"), "")))')"
      if [[ -n "$url" ]]; then
        tmp_dir="$(mktemp -d)"
        mkdir -p "$font_dir"
        if [[ "$url" == *.tar.xz ]] && command -v tar >/dev/null 2>&1; then
          curl -fsSL "$url" -o "$tmp_dir/JetBrainsMono.tar.xz"
          tar -xJf "$tmp_dir/JetBrainsMono.tar.xz" -C "$font_dir"
        elif command -v unzip >/dev/null 2>&1; then
          curl -fsSL "$url" -o "$tmp_dir/JetBrainsMono.zip"
          unzip -oq "$tmp_dir/JetBrainsMono.zip" -d "$font_dir"
        else
          note 'tar/unzip absent : police non extraite.'
        fi
        rm -rf "$tmp_dir"
        command -v fc-cache >/dev/null 2>&1 && fc-cache -f
      else
        note 'Aucun asset JetBrainsMono trouvé.'
      fi
    fi
  fi
fi

if (( software[10] )); then
  printf 'Installer Spotifast via le script officiel distant (https://spotifast.rocks/install) ? [o/N] '
  IFS= read -r answer || answer=''
  if [[ "$answer" =~ ^[oOyY] ]]; then
    if (( DRY_RUN )); then
      note '[dry-run] curl -fsSL https://spotifast.rocks/install | sh'
    else
      command -v curl >/dev/null 2>&1 || run sudo apt install -y curl
      curl -fsSL https://spotifast.rocks/install | sh
    fi
  fi
fi

if (( software[11] )); then
  if (( DRY_RUN )); then
    note '[dry-run] Installation uv (si absent) puis uv tool install lyrics-tool==0.2.4'
  else
    if ! command -v uv >/dev/null 2>&1; then
      printf 'Installer uv via le script officiel (https://astral.sh/uv/install.sh) ? [O/n] '
      IFS= read -r answer || answer=''
      if [[ ! "$answer" =~ ^[Nn] ]]; then
        command -v curl >/dev/null 2>&1 || run sudo apt install -y curl
        curl -LsSf https://astral.sh/uv/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
      fi
    fi
    if command -v uv >/dev/null 2>&1; then
      uv tool install lyrics-tool==0.2.4
    else
      note 'uv absent : lyrics-tool non installé.'
    fi
  fi
fi

if (( software[12] )); then
  if command -v fish >/dev/null 2>&1 || (( DRY_RUN && software[1] )); then
    run chsh -s "$(command -v fish 2>/dev/null || printf /usr/bin/fish)"
  else
    note 'fish absent : changement de shell ignoré.'
  fi
fi

if (( configs[0] )); then
  copy_file files/.config/kitty/kitty.conf "$HOME/.config/kitty/kitty.conf"
  dst="$HOME/.config/kitty/kitty.conf"
  if has_source files/.config/kitty/kitty.conf && [[ ! -L "$dst" ]]; then
    use_fish=0
    { [[ -x /usr/bin/fish ]] || (( software[1] )); } && use_fish=1
    if (( DRY_RUN )); then
      note "[dry-run] Adaptation kitty.conf (doublon shell fish retiré, use_fish=$use_fish, include quickshell commenté)"
    elif [[ -f "$dst" ]]; then
      tmp_file="$(mktemp)"
      awk -v use_fish="$use_fish" '
        $0 == "shell /usr/bin/fish" {
          if (!seen_fish) {
            seen_fish = 1
            print (use_fish ? $0 : "# " $0)
          }
          next
        }
        $0 == "include ~/.local/state/quickshell/user/generated/terminal/kitty-theme.conf" {
          print "# " $0
          next
        }
        { print }
      ' "$dst" > "$tmp_file"
      mv -- "$tmp_file" "$dst"
    fi
  fi
fi

if (( configs[1] )); then
  copy_file files/.config/fish/config.fish "$HOME/.config/fish/config.fish"
  dst="$HOME/.config/fish/config.fish"
  if has_source files/.config/fish/config.fish && [[ ! -L "$dst" ]]; then
    if (( DRY_RUN )); then
      note '[dry-run] Adaptation Kubuntu de config.fish (yay->apt, gardes command -q, nettoyage alias perso, fish_add_path)'
    elif [[ -f "$dst" ]]; then
      sed -i -E \
        -e 's/^(.*Paquets \()yay(\).*)$/\1apt\2/' \
        -e "s/abbr -a maj 'yay -Syu'/abbr -a maj 'sudo apt update \&\& sudo apt upgrade'/" \
        -e "s/abbr -a ins 'yay -S'/abbr -a ins 'sudo apt install'/" \
        -e "s/abbr -a rem 'yay -Rns'/abbr -a rem 'sudo apt remove'/" \
        -e "s/abbr -a cherche 'yay -Ss'/abbr -a cherche 'apt search'/" \
        -e "s/abbr -a orphelins 'yay -Yc'/abbr -a orphelins 'sudo apt autoremove'/" \
        -e 's/^([[:space:]]*)fastfetch$/\1command -q fastfetch; and fastfetch/' \
        -e 's/^([[:space:]]*)onefetch$/\1command -q onefetch; and onefetch/' \
        -e 's/^([[:space:]]*)fzf --fish \| source$/\1command -q fzf; and fzf --fish >\/dev\/null 2>\&1; and fzf --fish | source/' \
        -e 's/^([[:space:]]*)starship init fish \| source$/\1command -q starship; and starship init fish | source/' \
        -e 's|^set -gx PATH "/home/ataurinesber/\.local/bin" \$PATH$|fish_add_path ~/.local/bin|' \
        -e '/echo fake smile/d' \
        -e '/alias code=/d' \
        -e '/alias negro=/d' \
        "$dst"
    fi
  fi
  for f in mkcd.fish fastfetch.fish; do
    copy_file "files/.config/fish/functions/$f" "$HOME/.config/fish/functions/$f"
  done
fi

if (( configs[2] )); then
  for f in config.jsonc fastgif.fish avatar_rounded.png; do
    copy_file "files/.config/fastfetch/$f" "$HOME/.config/fastfetch/$f"
  done
  copy_tree files/.config/fastfetch/gif_frames_square "$HOME/.config/fastfetch/gif_frames_square"
  dst="$HOME/.config/fastfetch/config.jsonc"
  if (( DRY_RUN )); then
    note '[dry-run] Adaptation config.jsonc : {dpkg} dpkg · {flatpak-all} flatpak et icône Ubuntu'
  elif [[ -f "$dst" && ! -L "$dst" ]]; then
    sed -i 's/{pacman} pacman · {flatpak-all} flatpak/{dpkg} dpkg · {flatpak-all} flatpak/g; s/󰣇//g' "$dst"
  fi
fi

(( configs[3] )) && copy_file files/.config/starship.toml "$HOME/.config/starship.toml"
(( configs[4] )) && copy_file files/.config/btop/btop.conf "$HOME/.config/btop/btop.conf"

if (( configs[5] )); then
  for f in dolphinrc konsolerc kdeglobals; do
    copy_file "files/.config/$f" "$HOME/.config/$f"
  done
  for d in gtk-3.0 gtk-4.0; do
    copy_tree "files/.config/$d" "$HOME/.config/$d"
  done
  if (( DRY_RUN )); then
    note '[dry-run] Remplacement de /home/ataurinesber par $HOME dans les fichiers texte KDE/GTK'
  else
    while IFS= read -r -d '' f; do
      if LC_ALL=C grep -Iq . "$f" && grep -qF '/home/ataurinesber' "$f"; then
        sed -i "s|/home/ataurinesber|$HOME|g" "$f"
      fi
    done < <(find "$HOME/.config/dolphinrc" "$HOME/.config/konsolerc" "$HOME/.config/kdeglobals" "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" -type f -print0 2>/dev/null)
  fi
fi

if (( configs[6] )); then
  profile_ini=''
  for p in "$HOME/.var/app/app.zen_browser.zen/.zen/profiles.ini" "$HOME/.config/zen/profiles.ini" "$HOME/.zen/profiles.ini"; do
    [[ -f "$p" ]] && { profile_ini="$p"; break; }
  done
  profile=''
  if [[ -n "$profile_ini" ]]; then
    profile="$(awk -F= '/^\[Install/{install=1;next} /^\[/{install=0} install && /^Default=/{print substr($0,index($0,"=")+1);exit}' "$profile_ini")"
    [[ -n "$profile" ]] || profile="$(awk -F= '/^Path=/{print substr($0,index($0,"=")+1);exit}' "$profile_ini")"
  fi
  if [[ -n "$profile" ]]; then
    if [[ "$profile" == /* ]]; then profile_dir="$profile"; else profile_dir="$(dirname -- "$profile_ini")/$profile"; fi
    if [[ -d "$profile_dir" ]]; then
      copy_file zen/user.js "$profile_dir/user.js"
      copy_tree zen/chrome "$profile_dir/chrome"
    else
      note "Dossier de profil Zen introuvable : $profile_dir"
    fi
  else
    note 'Profil Zen introuvable : lance Zen une fois puis relance ce script pour sa config.'
  fi
fi

if (( configs[7] )); then
  use_flatpak_vsc=0
  if (( software[7] )) || has_flatpak com.vscodium.codium; then
    use_flatpak_vsc=1
    vsc_dir="$HOME/.var/app/com.vscodium.codium/config/VSCodium/User"
  else
    vsc_dir="$HOME/.config/VSCodium/User"
  fi
  copy_file files/.var/app/com.vscodium.codium/config/VSCodium/User/settings.json "$vsc_dir/settings.json"
  copy_tree files/.var/app/com.vscodium.codium/config/VSCodium/User/snippets "$vsc_dir/snippets"
  if [[ -s "$ROOT/packages/vscode-extensions.txt" ]]; then
    printf 'Installer les extensions de packages/vscode-extensions.txt ? [O/n] '
    IFS= read -r answer || answer=''
    if [[ ! "$answer" =~ ^[Nn] ]]; then
      if (( DRY_RUN )); then
        note "[dry-run] Installation des extensions VSCodium ($(wc -l < "$ROOT/packages/vscode-extensions.txt") extensions)"
      else
        while IFS= read -r ext; do
          [[ -z "$ext" || "$ext" == \#* ]] && continue
          if (( use_flatpak_vsc )); then
            flatpak run com.vscodium.codium --install-extension "$ext" >/dev/null 2>&1 || note "Extension non installée : $ext"
          elif command -v codium >/dev/null 2>&1; then
            codium --install-extension "$ext" >/dev/null 2>&1 || note "Extension non installée : $ext"
          else
            note 'VSCodium introuvable pour installer les extensions.'
            break
          fi
        done < "$ROOT/packages/vscode-extensions.txt"
      fi
    fi
  fi
fi

if (( configs[8] )); then
  if (( software[8] )) || has_flatpak com.discordapp.Discord; then
    discord_dir="$HOME/.var/app/com.discordapp.Discord/config/discord"
  else
    discord_dir="$HOME/.config/discord"
  fi
  copy_file files/.config/discord/settings.json "$discord_dir/settings.json"
fi

if (( configs[9] )); then
  copy_tree files/.config/spotifast/themes "$HOME/.config/spotifast/themes"
  src="$ROOT/files/.config/spotifast/settings.json"
  dst="$HOME/.config/spotifast/settings.json"
  if [[ -f "$src" ]]; then
    if command -v python3 >/dev/null 2>&1; then
      if backup_target "$dst"; then
        if (( DRY_RUN )); then
          note '[dry-run] Copie spotifast/settings.json (web_client_id=null, playback_authorized=false, search_history=[])'
        else
          mkdir -p "$(dirname -- "$dst")"
          python3 - "$src" "$dst" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)
data["web_client_id"] = None
data["playback_authorized"] = False
data["search_history"] = []
with open(sys.argv[2], "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY
        fi
      else
        note "Lien symbolique laissé intact : $dst"
      fi
    elif command -v jq >/dev/null 2>&1; then
      if backup_target "$dst"; then
        if (( DRY_RUN )); then
          note '[dry-run] Copie spotifast/settings.json via jq'
        else
          mkdir -p "$(dirname -- "$dst")"
          jq '.web_client_id=null | .playback_authorized=false | .search_history=[]' "$src" > "$dst"
        fi
      else
        note "Lien symbolique laissé intact : $dst"
      fi
    else
      note 'python3 et jq absents : settings.json ignoré, seuls les thèmes sont copiés.'
    fi
  else
    note "Source absente, ignorée : files/.config/spotifast/settings.json"
  fi
fi

if (( configs[10] )); then
  copy_file files/.local/bin/paroles "$HOME/.local/bin/paroles"
  if has_source files/.local/bin/paroles; then
    if (( DRY_RUN )); then
      note '[dry-run] chmod +x ~/.local/bin/paroles'
    elif [[ ! -L "$HOME/.local/bin/paroles" && -f "$HOME/.local/bin/paroles" ]]; then
      chmod +x "$HOME/.local/bin/paroles"
    fi
  fi
  copy_file files/.local/share/applications/paroles.desktop "$HOME/.local/share/applications/paroles.desktop"
fi

if (( configs[11] )); then
  copy_tree files/Images/Wallpaper "$HOME/Images/Wallpaper"
fi

printf '\nTerminé.\n'
(( backup_done )) && printf 'Sauvegardes : %s\n' "$backup_root"
printf '\nActions manuelles éventuelles :\n'
(( configs[5] )) && printf -- '- KDE/GTK : installer les thèmes Fluent-dark et volantes_cursors si absents.\n'
(( configs[6] )) && printf -- '- Zen : si non appliqué, ouvrir Zen une fois puis relancer ce script (ne garder que Zen coché).\n'
(( software[12] )) && printf -- '- Shell par défaut : fermer puis rouvrir la session pour activer fish.\n'
(( configs[2] )) && printf -- '- Fastfetch GIF : fonctionne dans Kitty (kitten icat).\n'
true
