import QtQuick
import qs.modules.common
import qs.modules.common.widgets

// Bouton rond du mode édition des widgets (taille constante, quelle que soit la taille du widget)
Rectangle {
    id: btn
    property string icon
    property real counterScale: 1 // taille du widget, pour compenser son agrandissement
    signal clicked()
    width: 30
    height: 30
    scale: 1 / counterScale
    radius: Appearance.rounding.full
    color: btnArea.containsMouse ? Appearance.colors.colPrimaryContainer : Appearance.colors.colPrimary
    MaterialSymbol {
        anchors.centerIn: parent
        text: btn.icon
        iconSize: 18
        color: btnArea.containsMouse ? Appearance.colors.colOnPrimaryContainer : Appearance.m3colors.m3onPrimary
    }
    MouseArea {
        id: btnArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
