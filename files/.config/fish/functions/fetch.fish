function fetch --wraps fetch --description 'fetch, sans anneaux si la planète choisie n en a pas'
    # le binaire d'origine dessine toujours un anneau ; la copie patchée saute cette boucle
    if string match -q '# anneaux: non' <~/.config/fetch/config
        ~/.local/bin/fetch-sans-anneaux $argv
    else
        command fetch $argv
    end
end
