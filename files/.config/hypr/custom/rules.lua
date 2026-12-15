hl.window_rule({ match = { class = "^(octopi.*)$" }, opacity = "0.88 0.88" })

-- Spotify légèrement transparent
hl.window_rule({ match = { class = "^([Ss]potify)$" }, opacity = "0.9 0.82" })
-- Fenêtre des paroles (commande « paroles ») : flottante, transparente, en bas à droite
hl.window_rule({ match = { class = "^(paroles)$" }, float = true })
hl.window_rule({ match = { class = "^(paroles)$" }, size = {"(monitor_w*0.42)", "(monitor_h*0.32)"} })
hl.window_rule({ match = { class = "^(paroles)$" }, move = {"(monitor_w*0.56)", "(monitor_h*0.62)"} })

-- RSCode s'ouvre flottant sur tout l'écran (0,0 1920x1080) et passe sous la barre : on le force en mosaïque
hl.window_rule({ match = { class = "^(com\\.rokartur\\.rscode)$" }, tile = true })
