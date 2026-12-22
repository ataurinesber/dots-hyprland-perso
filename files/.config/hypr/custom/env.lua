-- AZERTY + raccourcis en français (doit être chargé avant hyprland/keybinds.lua)
require("custom.azerty_fr")
-- Dates et heures en français dans la barre (le système reste en anglais ailleurs)
hl.env("LC_TIME", "fr_FR.UTF-8")
-- Même thème global que KDE (icônes Fluent-dark, etc.) : Plasma lit ~/.config/kdedefaults, on fait pareil
hl.env("XDG_CONFIG_DIRS", os.getenv("HOME") .. "/.config/kdedefaults:/etc/xdg")
-- hypridle (verrouillage/veille auto) en service systemd : il redémarre tout seul s'il plante.
-- Chargé avant hyprland/execs.lua, donc la commande « hypridle » d'end-4 est remplacée sans toucher à son fichier.
local orig_exec_cmd = hl.exec_cmd
hl.exec_cmd = function(cmd, ...)
    if cmd == "hypridle" then
        cmd = "systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE && systemctl --user restart hypridle.service"
    end
    return orig_exec_cmd(cmd, ...)
end
