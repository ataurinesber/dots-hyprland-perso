import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

// En-tête de carte : icône dans une pastille + titre
RowLayout {
    id: root
    property string icon
    property string title
    spacing: 10

    Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: Appearance.rounding.full
        color: Appearance.colors.colSecondaryContainer
        MaterialSymbol {
            renderType: Text.CurveRendering // net à toutes les tailles
            anchors.centerIn: parent
            text: root.icon
            iconSize: 18
            color: Appearance.colors.colOnSecondaryContainer
        }
    }
    StyledText {
        renderType: Text.CurveRendering // net à toutes les tailles
        text: root.title
        font.pixelSize: Appearance.font.pixelSize.normal
        color: Appearance.colors.colSubtext
    }
}
