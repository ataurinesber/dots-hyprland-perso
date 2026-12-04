-- AZERTY + raccourcis en français (doit être chargé avant hyprland/keybinds.lua)
require("custom.azerty_fr")
-- Dates et heures en français dans la barre (le système reste en anglais ailleurs)
hl.env("LC_TIME", "fr_FR.UTF-8")
-- Même thème global que KDE (icônes Fluent-dark, etc.) : Plasma lit ~/.config/kdedefaults, on fait pareil
hl.env("XDG_CONFIG_DIRS", os.getenv("HOME") .. "/.config/kdedefaults:/etc/xdg")
