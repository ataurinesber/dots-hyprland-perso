hl.config({
    -- Clavier AZERTY (end-4 met « us » par défaut)
    input = {
        kb_layout = "fr",
        touchpad = {
            natural_scroll = false,        -- défilement classique (end-4 l inverse par défaut)
            clickfinger_behavior = false,  -- clic droit = coin en bas à droite, comme sous KDE
            disable_while_typing = false,  -- trackpad actif pendant la frappe (jeux : ZQSD + visée, ex. Roblox)
        },
    },
    -- Réglages pour Intel Iris Xe (portable, 1080p) : même rendu à l'œil, ~1/3 de calcul de flou en moins.
    decoration = {
        blur = { size = 8, passes = 2 },
    },
})
