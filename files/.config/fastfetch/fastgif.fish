#!/usr/bin/env fish

clear

# 1. Affiche le bloc Fastfetch aligné
command fastfetch

# 2. Masque le curseur
tput civis

# 3. Récupère les frames
set frames ~/.config/fastfetch/gif_frames_square/frame_*.png

# 4. Boucle fluide avec arrêt instantané sur n'importe quelle touche
if test (count $frames) -gt 0
    set interrupted 0
    for loop in (seq 1 2)
        for frame in $frames
            # Affichage de la frame
            kitten icat --silent --transfer-mode=memory --place 34x17@2x1 $frame

            # Lecture non bloquante via bash (timeout de 0.05 seconde)
            bash -c 'read -t 0.05 -n 1' 2>/dev/null
            if test $status -eq 0
                set interrupted 1
                break
            end
        end

        if test $interrupted -eq 1
            break
        end
    end

    # Fixe l'image finale
    kitten icat --silent --transfer-mode=memory --place 34x17@2x1 $frames[1]
end

# 5. Positionne le curseur sous le bloc Fastfetch
tput cup 20 0
tput cnorm