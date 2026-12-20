# eos-update ne fait que pacman -Syu par défaut : --yay ajoute yay -Sua (AUR).
function eos-update --wraps eos-update
    command eos-update --yay $argv
end
