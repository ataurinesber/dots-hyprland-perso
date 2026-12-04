import QtQuick
import qs
import qs.services

// Affiche/masque le compteur FPS flottant (modules/ii/fpsCounter)
QuickToggleModel {
    name: Translation.tr("FPS counter")
    toggled: GlobalStates.fpsCounterOpen
    icon: "speed"
    mainAction: () => GlobalStates.fpsCounterOpen = !GlobalStates.fpsCounterOpen
    tooltipText: Translation.tr("FPS counter")
}
