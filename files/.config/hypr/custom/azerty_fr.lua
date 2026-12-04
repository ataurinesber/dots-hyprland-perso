-- Adaptation AZERTY + descriptions en français pour les raccourcis end-4.
-- Chargé depuis custom/env.lua, donc AVANT hyprland/keybinds.lua : on enveloppe hl.bind
-- pour que les raccourcis d'origine soient remappés/traduits sans recopier leur code.

-- Touches qui tombent mal en AZERTY (conflit avec les bureaux ou besoin de Maj/AltGr).
-- Clé = combinaison d'origine (sans espaces, minuscules), valeur = combinaison AZERTY.
local remap = {
    ["super+minus"]              = "SUPER + parenright", -- « - » est sur la touche 6 (bureau 6) -> « ) »
    ["super+apostrophe"]         = "SUPER + asterisk",   -- « ' » est sur la touche 4 (bureau 4) -> « * »
    ["super+semicolon"]          = "SUPER + ugrave",     -- ratio de séparation -> « ù » (à côté de « * »)
    ["super+period"]             = "SUPER + semicolon",  -- émojis -> touche « ; . »
    ["super+slash"]              = "SUPER + exclam",     -- aide-mémoire -> « ! » (même place que « / » en QWERTY)
    ["shift+super+alt+slash"]    = "SHIFT + SUPER + ALT + exclam",
    ["ctrl+super+alt+slash"]     = "CTRL + SUPER + ALT + exclam",
    ["ctrl+super+backslash"]     = "CTRL + SUPER + asterisk",
}

local categories = {
    App = "Appli", Media = "Média", Screen = "Écran", Session = "Session",
    Shell = "Interface", Utilities = "Outils", Window = "Fenêtre", Workspace = "Bureau",
}

local texts = {
    -- Appli
    ["Browser"] = "Navigateur", ["Code editor"] = "Éditeur de code",
    ["File manager"] = "Gestionnaire de fichiers", ["Office software"] = "Bureautique",
    ["Settings app"] = "Paramètres", ["Task manager"] = "Gestionnaire des tâches",
    ["Terminal"] = "Terminal", ["Text editor"] = "Éditeur de texte", ["Volume mixer"] = "Mixeur de volume",
    -- Média
    ["Next track"] = "Piste suivante", ["Previous track"] = "Piste précédente",
    ["Play/pause media"] = "Lecture / pause", ["Toggle mic"] = "Couper / activer le micro",
    ["Toggle mute"] = "Couper / activer le son",
    -- Écran
    ["Zoom in"] = "Zoomer", ["Zoom out"] = "Dézoomer",
    -- Session
    ["Lock"] = "Verrouiller", ["Shut down"] = "Éteindre", ["Sleep"] = "Mettre en veille",
    -- Interface
    ["Change wallpaper"] = "Changer de fond d'écran", ["Random wallpaper"] = "Fond d'écran aléatoire",
    ["Cycle panel family"] = "Changer de style de panneaux", ["Restart widgets"] = "Redémarrer les widgets",
    ["Toggle bar"] = "Afficher / masquer la barre", ["Toggle cheatsheet"] = "Aide-mémoire des raccourcis",
    ["Toggle left sidebar"] = "Panneau gauche", ["Toggle right sidebar"] = "Panneau droit",
    ["Toggle light/dark mode"] = "Mode clair / sombre", ["Toggle media controls"] = "Contrôles média",
    ["Toggle on-screen keyboard"] = "Clavier virtuel", ["Toggle overview"] = "Vue d'ensemble",
    ["Toggle search"] = "Recherche", ["Toggle session menu"] = "Menu d'alimentation",
    ["Toggle widget overlay"] = "Widgets en surimpression",
    -- Outils
    ["Character recognition >> clipboard"] = "Reconnaissance de texte (OCR) >> presse-papiers",
    ["Clipboard history >> clipboard"] = "Historique du presse-papiers",
    ["Emoji >> clipboard"] = "Émojis >> presse-papiers",
    ["Generate AI summary for selected text"] = "Résumé IA du texte sélectionné",
    ["Google Lens"] = "Google Lens",
    ["Pick color #RRGGBB >> clipboard"] = "Pipette à couleur #RRGGBB >> presse-papiers",
    ["Record region (no sound)"] = "Enregistrer une zone (sans son)",
    ["Record screen (with sound)"] = "Enregistrer l'écran (avec son)",
    ["Screenshot >> clipboard"] = "Capture d'écran >> presse-papiers",
    ["Screenshot >> clipboard & file"] = "Capture d'écran >> presse-papiers et fichier",
    ["Screen snip"] = "Capturer une zone", ["Translate screen content"] = "Traduire le contenu de l'écran",
    -- Fenêtre
    ["Close"] = "Fermer", ["Float/Tile"] = "Flottante / mosaïque",
    ["Forcefully zap a window"] = "Tuer une fenêtre de force", ["Fullscreen"] = "Plein écran",
    ["Fullscreen spoof"] = "Faux plein écran", ["Maximize"] = "Agrandir", ["Move"] = "Déplacer",
    ["Pin"] = "Épingler sur tous les bureaux", ["Resize"] = "Redimensionner",
    ["Send to scratchpad"] = "Envoyer vers l'espace caché",
    ["Focus Left"] = "Aller à gauche", ["Focus Right"] = "Aller à droite",
    ["Focus Up"] = "Aller en haut", ["Focus Down"] = "Aller en bas",
    ["Move Left"] = "Déplacer à gauche", ["Move Right"] = "Déplacer à droite",
    ["Move Up"] = "Déplacer en haut", ["Move Down"] = "Déplacer en bas",
    ["Send to workspace left"] = "Envoyer vers le bureau de gauche",
    ["Send to workspace right"] = "Envoyer vers le bureau de droite",
    -- Bureau
    ["Focus left"] = "Bureau de gauche", ["Focus right"] = "Bureau de droite",
    ["Toggle scratchpad"] = "Afficher l'espace caché",
    -- Sans catégorie
    ["Edit user keybinds"] = "Modifier mes raccourcis",
}

local function translate(desc)
    if texts[desc] then return texts[desc] end
    local cat, rest = desc:match("^([^:]+): (.*)$")
    if not cat then return desc end
    local n = rest:match("^Send to workspace (%d+)$")
    if n then rest = "Envoyer vers le bureau " .. n
    else
        n = rest:match("^Focus (%d+)$")
        if n then rest = "Aller au bureau " .. n else rest = texts[rest] or rest end
    end
    return (categories[cat] or cat) .. ": " .. rest
end

local orig_bind = hl.bind
hl.bind = function(keys, action, opts)
    if type(keys) == "string" then
        keys = remap[(keys:gsub("%s", "")):lower()] or keys
    end
    if type(opts) == "table" and type(opts.description) == "string" then
        opts.description = translate(opts.description)
    end
    return orig_bind(keys, action, opts)
end
