hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )

-- AZERTY : les touches & é " ' ( - è _ ç à ne donnent pas les chiffres sans Maj,
-- donc « Super+Alt+chiffre » (envoyer la fenêtre vers un bureau) passe par les codes physiques.
for i = 1, 10 do
    hl.bind("SUPER + ALT + code:" .. (9 + i), function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
    end)
end

-- Zen : fond des sites opaque / transparent (envoie Alt+Maj+O à Zen, capté par le script Tampermonkey « Zen : fond opaque par site »)
hl.bind("SUPER + comma", hl.dsp.send_shortcut({ mods = "ALT SHIFT", key = "o", window = "class:^(zen)$" }),
    { description = "Appli: Zen, fond du site opaque / transparent" })

-- Bouton power physique : ouvre le menu d'alimentation (logind est neutralisé dans custom/execs.lua)
hl.bind("XF86PowerOff", hl.dsp.global("quickshell:sessionToggle"), { description = "Session: Toggle session menu" })
hl.bind("XF86PowerOff", hl.dsp.exec_cmd("qs -c $qsConfig ipc call TEST_ALIVE || pkill wlogout || wlogout -p layer-shell"))

-- ── Touches spéciales du clavier Dell (sans fn) ───────────────────────────────────
-- F8 (icône écran) envoie Super+P : changer le mode d'affichage avec un écran externe.
-- end-4 utilisait Super+P pour épingler une fenêtre : déplacé sur Super+Alt+P.
hl.unbind("SUPER + P")
hl.bind("SUPER + ALT + P", hl.dsp.window.pin(), { description = "Window: Pin" })

local displayModes = { "Étendre", "Dupliquer", "Écran externe seul", "Écran du portable seul" }
local displayMode = 0
local function displayMonitors()
    local internal, externals = nil, {}
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        if not m.name:match("^FALLBACK") and not m.name:match("^HEADLESS") then
            if m.name:match("^eDP") or m.name:match("^LVDS") then internal = m.name else table.insert(externals, m.name) end
        end
    end
    return internal, externals
end
local function switchDisplayMode()
    local internal, externals = displayMonitors()
    if not internal or #externals == 0 then
        if internal and displayMode == 3 then -- externe débranché : on rallume le portable
            hl.monitor({ output = internal, disabled = false, mode = "preferred", position = "auto", scale = 1 })
            displayMode = 0
        end
        hl.notification.create({ text = "Aucun écran externe branché", timeout = 2500 })
        return
    end
    displayMode = displayMode % #displayModes + 1
    local ext = externals[1]
    if displayMode == 1 then
        hl.monitor({ output = internal, disabled = false, mode = "preferred", position = "auto", scale = 1 })
        hl.monitor({ output = ext, disabled = false, mode = "preferred", position = "auto-right", scale = 1 })
    elseif displayMode == 2 then
        hl.monitor({ output = internal, disabled = false, mode = "preferred", position = "auto", scale = 1 })
        hl.monitor({ output = ext, disabled = false, mode = "preferred", position = "auto", scale = 1, mirror = internal })
    elseif displayMode == 3 then -- rappuyer sur F8 rallume l'écran du portable
        hl.monitor({ output = ext, disabled = false, mode = "preferred", position = "auto", scale = 1 })
        hl.monitor({ output = internal, disabled = true })
    else
        hl.monitor({ output = internal, disabled = false, mode = "preferred", position = "auto", scale = 1 })
        hl.monitor({ output = ext, disabled = true })
    end
    hl.notification.create({ text = "Affichage : " .. displayModes[displayMode], timeout = 2500 })
end
hl.on("monitor.removed", function()
    if displayMode ~= 3 then return end
    local internal, externals = displayMonitors()
    if internal and #externals == 0 then
        hl.monitor({ output = internal, disabled = false, mode = "preferred", position = "auto", scale = 1 })
        displayMode = 0
    end
end)
hl.bind("SUPER + P", switchDisplayMode, { description = "Écran: changer le mode d'affichage (touche F8)" })

-- F10 (impr écran) envoie Print : outil de capture (choisir une zone), au lieu d'une copie silencieuse.
-- Ctrl+F10 garde la capture plein écran enregistrée dans Images/Screenshots.
hl.unbind("Print")
hl.bind("Print", hl.dsp.global("quickshell:regionScreenshot"), { description = "Utilities: Screen snip (touche F10)" })
