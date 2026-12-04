import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Tâches à faire (même liste que la barre latérale gauche d'end-4). Clic sur le rond = tâche faite.
AbstractBackgroundWidget {
    id: root
    configEntryName: "tasks"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    // Tâches non faites, avec leur position dans la liste complète (pour markDone)
    readonly property var pending: Todo.list.map((t, i) => ({ content: t.content, index: i })).filter((t, i) => !Todo.list[i].done)

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
        shape: root.cardShape
        cardStyle: root.cardStyle
        implicitWidth: 290
        implicitHeight: content.implicitHeight + padding * 2

        ColumnLayout {
            id: content
            anchors.fill: parent
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                WidgetHeader { icon: "checklist"; title: "À faire" }
                Item { Layout.fillWidth: true }
                Rectangle {
                    implicitWidth: countText.implicitWidth + 16
                    implicitHeight: 24
                    radius: Appearance.rounding.full
                    color: Appearance.colors.colPrimary
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        id: countText
                        anchors.centerIn: parent
                        text: root.pending.length
                        font.weight: Font.Bold
                        color: Appearance.m3colors.m3onPrimary
                    }
                }
            }

            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                visible: root.pending.length === 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: "Rien à faire 🎉\nAjoute des tâches depuis la barre latérale gauche."
                color: Appearance.colors.colSubtext
            }

            Repeater {
                model: root.pending.slice(0, 6)
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 10
                    Rectangle {
                        implicitWidth: 22
                        implicitHeight: 22
                        radius: Appearance.rounding.full
                        color: checkArea.containsMouse ? Appearance.colors.colPrimary : "transparent"
                        border.width: 2
                        border.color: Appearance.colors.colPrimary
                        MaterialSymbol {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            anchors.centerIn: parent
                            visible: checkArea.containsMouse
                            text: "check"
                            iconSize: 16
                            color: Appearance.m3colors.m3onPrimary
                        }
                        MouseArea {
                            id: checkArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !GlobalStates.widgetEditMode
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Todo.markDone(modelData.index)
                        }
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        Layout.fillWidth: true
                        text: modelData.content
                        elide: Text.ElideRight
                        color: Appearance.colors.colOnLayer0
                    }
                }
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                visible: root.pending.length > 6
                text: `+ ${root.pending.length - 6} autres`
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }
        }
    }
}
