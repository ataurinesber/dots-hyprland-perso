#!/usr/bin/env bash
# Random wallpaper by theme. Usage: random_theme_wall.sh <theme>
# Anime/drawn themes use Danbooru (human-curated, bans AI-generated art).
# Photo themes use Wallhaven toplist (most-favorited, which filters out low-effort AI uploads).

get_pictures_dir() {
    if command -v xdg-user-dir &> /dev/null; then
        xdg-user-dir PICTURES
        return
    fi
    local config_file="${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs"
    if [ -f "$config_file" ]; then
        local pictures_path
        pictures_path=$(source "$config_file" >/dev/null 2>&1; echo "$XDG_PICTURES_DIR")
        echo "${pictures_path/#\$HOME/$HOME}"
        return
    fi
    echo "$HOME/Pictures"
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PICTURES_DIR=$(get_pictures_dir)
mkdir -p "$PICTURES_DIR/Wallpapers"
configPath="$HOME/.config/illogical-impulse/config.json"
# Danbooru's Cloudflare rejects fake browser user agents, so use an honest one
userAgent="ii-wallpaper/1.0"

fail() { echo "$1" >&2; notify-send -a "Wallpaper" "Fond d'écran aléatoire" "$1"; exit 1; }
danbooru() { # $1 = up to 2 Danbooru tags (anonymous limit; order:random would count as a 3rd)
    local tags="$1 ratio:16:9 rating:g width:>=1920 filetype:jpg,png" count
    count=$(curl -s -A "$userAgent" -G "https://danbooru.donmai.us/counts/posts.json" \
        --data-urlencode "tags=$tags" | jq -r '.counts.posts // 0')
    [ "$count" -gt 0 ] 2>/dev/null || return
    (( count > 1000 )) && count=1000 # anonymous page limit
    curl -s -A "$userAgent" -G "https://danbooru.donmai.us/posts.json" \
        --data-urlencode "tags=$tags" -d limit=1 -d "page=$((1 + RANDOM % count))" \
        | jq -r '.[0].file_url // empty'
}
wallhaven() { # $1 = query, $2 = categories (100 general, 010 anime), $3 = sorting params
    local sorting="${3:-sorting=toplist&topRange=1y}" page r
    for page in $((1 + RANDOM % 3)) 1; do # retry page 1 when the query has fewer results
        r=$(curl -s -A "$userAgent" -G "https://wallhaven.cc/api/v1/search" --data-urlencode "q=$1" \
            -d "categories=$2&purity=100&$sorting&atleast=1920x1080&ratios=16x9&page=$page" \
            | jq -r '.data | if length > 0 then .[now % length | floor].path else empty end')
        [ -n "$r" ] && { echo "$r"; return; }
    done
}
danbooru_tag() { # free text -> best matching Danbooru tag (exact name/alias first, then most-used partial match)
    local t="${1,,}" pattern r
    t="${t// /_}"
    for pattern in "$t" "*$t*"; do
        r=$(curl -s -A "$userAgent" -G "https://danbooru.donmai.us/tags.json" \
            --data-urlencode "search[name_or_alias_matches]=$pattern" -d "search[order]=count" -d limit=1 \
            | jq -r '.[0].name // empty')
        [ -n "$r" ] && { echo "$r"; return; }
    done
}

case "$1" in
    bleach)        link=$(danbooru "bleach") ;;
    naruto)        link=$(danbooru "naruto_(series)") ;;
    onepiece)      link=$(danbooru "one_piece") ;;
    jjk)           link=$(danbooru "jujutsu_kaisen") ;;
    demonslayer)   link=$(danbooru "kimetsu_no_yaiba") ;;
    dragonball)    link=$(danbooru "dragon_ball") ;;
    chainsawman)   link=$(danbooru "chainsaw_man") ;;
    animescenery)  link=$(danbooru "scenery no_humans") ;;
    drawnmountain) link=$(danbooru "mountain scenery") ;;
    mountain)      link=$(wallhaven "mountains" 100) ;;
    minimal)       link=$(wallhaven "minimalism" 110) ;;
    custom) # $2 = free text typed by the user
        [ -n "$2" ] || fail "Aucun thème saisi"
        tag=$(danbooru_tag "$2")
        [ -n "$tag" ] && link=$(danbooru "$tag")
        [ -z "$link" ] && link=$(wallhaven "$2" 110 "sorting=favorites") ;;
    *) fail "Thème inconnu : $1" ;;
esac

[ -n "$link" ] || fail "Aucune image trouvée pour « ${2:-$1} » (essaie en anglais)"

ext="${link##*.}"
downloadPath="$PICTURES_DIR/Wallpapers/random_wallpaper.$ext"
if [ "$downloadPath" == "$(jq -r '.background.wallpaperPath' "$configPath")" ]; then
    downloadPath="$PICTURES_DIR/Wallpapers/random_wallpaper-1.$ext"
fi
curl -sf -A "$userAgent" "$link" -o "$downloadPath" || fail "Échec du téléchargement"
"$SCRIPT_DIR/../switchwall.sh" --image "$downloadPath"
