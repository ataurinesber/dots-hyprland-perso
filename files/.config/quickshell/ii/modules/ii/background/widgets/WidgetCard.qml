import QtQuick
import qs.modules.common
import qs.modules.common.functions

// Fond commun des widgets de bureau, aux couleurs du thème.
// shape : "arrondi" | "doux" | "carré" | "pilule"   —   cardStyle : "plein" | "verre" | "contour" | "couleur"
Rectangle {
    id: root
    default property alias content: inner.data
    property real padding: 18
    property string shape: "arrondi"
    property string cardStyle: "plein"

    radius: shape === "carré" ? 6
          : shape === "doux" ? 16
          : shape === "pilule" ? Math.min(width, height) / 2
          : 30
    // Fond teinté de la couleur principale du thème (plus accentué que le thème, lisible sur tous les fonds)
    readonly property color accentBase: ColorUtils.mix(Appearance.colors.colPrimaryContainer, Appearance.colors.colLayer0Base, 0.35)
    color: cardStyle === "verre" ? ColorUtils.transparentize(accentBase, 0.45)
         : cardStyle === "contour" ? "transparent"
         : cardStyle === "couleur" ? ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.04)
         : ColorUtils.transparentize(accentBase, 0.06)
    border.width: cardStyle === "contour" ? 2 : 1.5
    border.color: cardStyle === "contour" ? Appearance.colors.colPrimary
                : ColorUtils.transparentize(Appearance.colors.colPrimary, cardStyle === "verre" ? 0.35 : 0.5)
    // Ombre seulement pour les fonds opaques
    readonly property bool wantsShadow: cardStyle === "plein" || cardStyle === "couleur"

    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 200 } }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding + (root.shape === "pilule" ? Math.min(root.width, root.height) * 0.08 : 0)
    }
}
