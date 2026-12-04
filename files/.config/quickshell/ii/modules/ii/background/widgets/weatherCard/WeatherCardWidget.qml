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
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    readonly property var d: Weather.data

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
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
