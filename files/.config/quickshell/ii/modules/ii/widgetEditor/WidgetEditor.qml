import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.services

// Menu du mode édition des widgets de bureau (bouton « Widgets » du panneau Super+N)
Scope {
    id: root

    readonly property var widgetList: [
        { key: "clock", name: "Horloge", icon: "schedule" },
        { key: "weather", name: "Météo", icon: "partly_cloudy_day" },
        { key: "uptime", name: "Allumé depuis", icon: "timer" },
        { key: "media", name: "Musique", icon: "music_note" },
        { key: "calendar", name: "Calendrier", icon: "calendar_month" },
        { key: "resources", name: "Ressources", icon: "monitoring" },
        { key: "visualizer", name: "Visualiseur audio", icon: "graphic_eq" },
        { key: "tasks", name: "Tâches", icon: "checklist" },
        { key: "pomodoro", name: "Pomodoro", icon: "target" },
        { key: "weatherCard", name: "Météo détaillée", icon: "thermostat" },
        { key: "network", name: "Réseau", icon: "network_check" },
        { key: "sysinfo", name: "Infos système", icon: "terminal" }
    ]

    LazyLoader {
        active: GlobalStates.widgetEditMode

        PanelWindow {
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell:widgetEditor"
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            anchors.bottom: true
            margins.bottom: 24
            implicitWidth: panel.implicitWidth
            implicitHeight: panel.implicitHeight

            Rectangle {
                id: panel
                implicitWidth: col.implicitWidth + 40
                implicitHeight: col.implicitHeight + 32
                radius: Appearance.rounding.verylarge
                color: Appearance.colors.colLayer0Base
                border.width: 2
                border.color: Appearance.colors.colPrimary

                ColumnLayout {
                    id: col
                    anchors.centerIn: parent
                    spacing: 10

                    RowLayout {
                        spacing: 10
                        MaterialSymbol {
                            text: "widgets"
                            iconSize: 26
                            color: Appearance.colors.colPrimary
                        }
                        StyledText {
                            text: "Widgets du bureau"
                            font.pixelSize: Appearance.font.pixelSize.large
                            font.weight: Font.Bold
                            color: Appearance.colors.colOnLayer0
                        }
                    }
                    StyledText {
                        text: "Glisse pour déplacer · ↘ pour la taille · ◰ forme · 🖌 fond · ✕ retirer · interrupteurs pour ajouter"
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 4
                        columnSpacing: 28

                        Repeater {
                            model: root.widgetList
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 10
                                MaterialSymbol {
                                    text: modelData.icon
                                    iconSize: 20
                                    color: Appearance.colors.colPrimary
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: Appearance.colors.colOnLayer0
                                }
                                StyledSwitch {
                                    checked: Config.options.background.widgets[modelData.key].enable
                                    onToggled: Config.options.background.widgets[modelData.key].enable = checked
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 12

                        // Placement auto : range tous les widgets dans les zones calmes du fond d'écran
                        Rectangle {
                            implicitWidth: autoRow.implicitWidth + 28
                            implicitHeight: 38
                            radius: Appearance.rounding.full
                            color: autoArea.containsMouse ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
                            Row {
                                id: autoRow
                                anchors.centerIn: parent
                                spacing: 8
                                MaterialSymbol {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: WidgetLayout.running ? "hourglass_top" : "auto_awesome_mosaic"
                                    iconSize: 20
                                    color: Appearance.colors.colOnSecondaryContainer
                                }
                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: WidgetLayout.running ? "Placement…" : "Placement auto"
                                    font.weight: Font.DemiBold
                                    color: Appearance.colors.colOnSecondaryContainer
                                }
                            }
                            MouseArea {
                                id: autoArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WidgetLayout.arrange()
                            }
                        }
                        StyledText {
                            text: "À chaque nouveau fond"
                            color: Appearance.colors.colOnLayer0
                        }
                        StyledSwitch {
                            checked: Config.options.background.widgetsAutoPlace
                            onToggled: Config.options.background.widgetsAutoPlace = checked
                        }
                        StyledText {
                            text: "Taille auto"
                            color: Appearance.colors.colOnLayer0
                        }
                        StyledSwitch {
                            checked: Config.options.background.widgetsAutoScale
                            onToggled: Config.options.background.widgetsAutoScale = checked
                        }
                        Item { Layout.fillWidth: true }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignRight
                        Layout.topMargin: 4
                        implicitWidth: doneText.implicitWidth + 36
                        implicitHeight: 38
                        radius: Appearance.rounding.full
                        color: doneArea.containsMouse ? Appearance.colors.colPrimaryContainer : Appearance.colors.colPrimary
                        StyledText {
                            id: doneText
                            anchors.centerIn: parent
                            text: "Terminé"
                            font.weight: Font.DemiBold
                            color: doneArea.containsMouse ? Appearance.colors.colOnPrimaryContainer : Appearance.m3colors.m3onPrimary
                        }
                        MouseArea {
                            id: doneArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: GlobalStates.widgetEditMode = false
                        }
                    }
                }
            }
        }
    }
}
