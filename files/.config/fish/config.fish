if status is-interactive
    # ── Apparence ─────────────────────────────────────────────
    set -g fish_greeting
    # même palette que starship (catppuccin mocha)
    fish_config theme choose catppuccin-mocha

    fastfetch
    echo fake smile

    # ── Navigation ────────────────────────────────────────────
    abbr -a .. 'cd ..'
    abbr -a ... 'cd ../..'
    abbr -a .... 'cd ../../..'
    abbr -a ls 'eza --icons --group-directories-first'
    abbr -a ll 'eza -l --icons --group-directories-first --git -h'
    abbr -a la 'eza -la --icons --group-directories-first --git -h'
    abbr -a lt 'eza --tree --level=2 --icons --group-directories-first'

    # ── Paquets (yay) ─────────────────────────────────────────
    abbr -a maj 'yay -Syu'
    abbr -a ins 'yay -S'
    abbr -a rem 'yay -Rns'
    abbr -a cherche 'yay -Ss'
    abbr -a orphelins 'yay -Yc'

    # ── Git ───────────────────────────────────────────────────
    abbr -a gs 'git status -sb'
    abbr -a ga 'git add'
    abbr -a gaa 'git add -A'
    abbr -a gc --set-cursor 'git commit -m "%"'
    abbr -a gp 'git push'
    abbr -a gl 'git pull'
    abbr -a gd 'git diff'
    abbr -a gco 'git switch'
    abbr -a glog 'git log --oneline --graph --decorate -20'

    # !! → dernière commande (ex. : sudo !!)
    function _derniere_cmd
        echo $history[1]
    end
    abbr -a !! --position anywhere --function _derniere_cmd

    # ── fzf : Ctrl+R historique, Ctrl+T fichiers, Alt+C dossiers ──
    set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --exclude .git'
    set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
    set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --exclude .git'
    set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --level=1 --icons --color=always {}'"
    set -gx FZF_DEFAULT_OPTS "--height 40% --layout reverse --border rounded \
--color=bg+:#313244,spinner:#f5e0dc,hl:#f38ba8,fg:#cdd6f4,header:#f38ba8 \
--color=info:#cba6f7,pointer:#f5e0dc,marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=border:#6c7086"
    fzf --fish | source

    # ── Infos du dossier à chaque cd ──────────────────────────
    function _folder_info --on-variable PWD
        echo ""
        # onefetch seulement à la racine du dépôt, pas dans chaque sous-dossier
        if test "$(git rev-parse --show-toplevel 2>/dev/null)" = "$PWD"
            onefetch
            return
        end
        echo "📂 Dossier : "(basename $PWD)
        set count_elt (count *)
        if test $count_elt -gt 25
            echo "📄 Éléments : $count_elt (trop nombreux pour être affichés)"
        else
            echo ""
            eza --icons --group-directories-first --header --git
        end
        echo ""
    end

    alias code="flatpak run com.visualstudio.code"
    alias negro='open "https://youtu.be/RvMKgD6xh7s?si=8lkYlXczbFvBIJxh"'
end
starship init fish | source


# Added by Antigravity CLI installer
set -gx PATH "/home/ataurinesber/.local/bin" $PATH
