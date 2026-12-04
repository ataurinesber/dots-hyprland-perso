function planet --description 'Choisit la planète du fetch (persistant)'
    set -l dir ~/.config/fetch/planets
    set -l cfg ~/.config/fetch/config
    set -l all (path basename $dir/*)
    set -l cur (string replace -rf '^# planete: ' '' <$cfg)
    if test (count $argv) -eq 0
        for p in $all
            test "$p" = "$cur"; and echo "* $p"; or echo "  $p"
        end
        echo "Usage : planet <nom> | planet hasard"
        return
    end
    set -l name $argv[1]
    test "$name" = hasard; and set name (random choice $all)
    if not contains -- $name $all
        echo "Planète inconnue : $name (choix : $all)" >&2
        return 1
    end
    # retire l'ancien choix puis ajoute le nouveau (le reste de la config est intact)
    set -l kept (string match -rv '^(# planete: |# anneaux: |planet_(body|bands|ring2?)=)' <$cfg)
    printf '%s\n' $kept "# planete: $name" (cat $dir/$name) >$cfg
    echo "Planète : $name (active à la prochaine ouverture du terminal, ou tape fetch)"
end
