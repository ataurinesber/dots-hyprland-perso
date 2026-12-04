-- Empêche logind d'éteindre directement au bouton power, tant que Hyprland tourne
-- (tail --pid : le verrou disparaît avec Hyprland, même après une déconnexion)
hl.on("hyprland.start", function()
    hl.exec_cmd("systemd-inhibit --what=handle-power-key --who=Hyprland --why=\"Menu d'alimentation\" --mode=block tail --pid=$(pidof Hyprland) -f /dev/null")
end)
