import QtQuick
import qs
import qs.services

// Active le mode édition des widgets de bureau (déplacer / retirer / ajouter)
QuickToggleModel {
    name: Translation.tr("Widgets")
    toggled: GlobalStates.widgetEditMode
    icon: "widgets"
    mainAction: () => {
        GlobalStates.widgetEditMode = !GlobalStates.widgetEditMode;
        if (GlobalStates.widgetEditMode)
            GlobalStates.sidebarRightOpen = false;
    }
    tooltipText: Translation.tr("Edit desktop widgets")
}
