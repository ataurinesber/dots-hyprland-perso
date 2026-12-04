import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Météo détaillée (service météo d'end-4, ville réglée dans ses paramètres)
AbstractBackgroundWidget {
    id: root
    configEntryName: "weatherCard"
    visibleWhenLocked: true

    // Écran de verrouillage : vue compacte sans carte, centrée sous l'horloge (comme elle)
    readonly property bool locked: GlobalStates.screenLocked
    readonly property bool underClock: locked && Config.options.lock.centerClock
    ignoreScale: locked
    needsColText: true // même couleur de texte que l'horloge (calculée d'après le fond d'écran)
    implicitWidth: locked ? lockedView.implicitWidth : card.implicitWidth
    implicitHeight: locked ? lockedView.implicitHeight : card.implicitHeight
    x: underClock ? Math.round((screenWidth - width) / 2) : targetX
    y: underClock ? Math.round((screenHeight + WidgetLayout.clockHeight) / 2 + 28) : targetY

    readonly property var d: Weather.data

    StyledDropShadow { target: card; visible: !root.locked && card.wantsShadow }

    Row {
        id: lockedView
        visible: root.locked
        spacing: 16
        MaterialSymbol {
            renderType: Text.CurveRendering // net à toutes les tailles
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.getWeatherIcon(root.d.wCode) ?? "cloud"
            fill: 1
            iconSize: 56
            color: root.colText
            style: Text.Raised
            styleColor: Appearance.colors.colShadow
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                text: `${root.d.temp || "--°"}  ·  ${root.d.city || ""}`
                font.pixelSize: 30
                font.weight: Font.DemiBold
                font.family: Appearance.font.family.numbers
                color: root.colText
                style: Text.Raised
                styleColor: Appearance.colors.colShadow
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                text: `Ressenti ${root.d.tempFeelsLike || "--"}  ·  ${root.d.humidity || "--"}  ·  ${root.d.wind || "--"}`
                font.pixelSize: Appearance.font.pixelSize.normal
                color: root.colText
                opacity: 0.85
                style: Text.Raised
                styleColor: Appearance.colors.colShadow
            }
        }
    }

    WidgetCard {
        id: card
        visible: !root.locked
        shape: root.cardShape
        cardStyle: root.cardStyle
        implicitWidth: 300
        implicitHeight: content.implicitHeight + padding * 2

        ColumnLayout {
            id: content
            anchors.fill: parent
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 14
                Rectangle {
                    implicitWidth: 64
                    implicitHeight: 64
                    radius: Appearance.rounding.full
                    color: Appearance.colors.colPrimaryContainer
                    MaterialSymbol {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        anchors.centerIn: parent
                        text: Icons.getWeatherIcon(root.d.wCode) ?? "cloud"
                        fill: 1
                        iconSize: 38
                        color: Appearance.colors.colOnPrimaryContainer
                    }
                }
                ColumnLayout {
                    spacing: 0
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        text: root.d.temp || "--°"
                        font.pixelSize: 40
                        font.weight: Font.Bold
                        font.family: Appearance.font.family.numbers
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        text: `${root.d.city || ""}`
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 6
                columnSpacing: 10
                Repeater {
                    model: [
                        { icon: "thermostat", text: `Ressenti ${root.d.tempFeelsLike || "--"}` },
                        { icon: "humidity_percentage", text: `${root.d.humidity || "--"}` },
                        { icon: "air", text: `${root.d.wind || "--"} ${root.d.windDir || ""}` },
                        { icon: "wb_sunny", text: `UV ${root.d.uv ?? "--"}` },
                        { icon: "wb_twilight", text: `${root.d.sunrise || "--"}` },
                        { icon: "bedtime", text: `${root.d.sunset || "--"}` }
                    ]
                    Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: Appearance.rounding.full
                        color: Appearance.colors.colSecondaryContainer
                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            MaterialSymbol {
                                renderType: Text.CurveRendering // net à toutes les tailles
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.icon
                                iconSize: 16
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                            StyledText {
                                renderType: Text.CurveRendering // net à toutes les tailles
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.text
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                        }
                    }
                }
            }
        }
    }
}
