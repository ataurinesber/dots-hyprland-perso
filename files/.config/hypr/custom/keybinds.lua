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
