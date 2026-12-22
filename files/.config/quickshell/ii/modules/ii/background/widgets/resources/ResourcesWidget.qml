import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Tuiles CPU / RAM / disque / température / batterie / swap
AbstractBackgroundWidget {
    id: root
    configEntryName: "resources"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    property int cpuTemp: 0
    property int diskPercent: 0

    // Température CPU (capteur du processeur Intel, sinon la première zone) + remplissage du disque /
    Process {
        id: sensorsProc
        command: ["bash", "-c", "t=; for z in /sys/class/thermal/thermal_zone*; do [ \"$(cat $z/type)\" = x86_pkg_temp ] && t=$(cat $z/temp) && break; done; [ -z \"$t\" ] && t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null); echo \"${t:-0} $(df --output=pcent / | tail -1 | tr -dc 0-9)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(" ");
                root.cpuTemp = Math.round(Number(parts[0]) / 1000);
                root.diskPercent = Number(parts[1]);
            }
        }
    }
    Timer {
        interval: 5000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: sensorsProc.running = true
    }

    readonly property var tiles: [
        { icon: "memory", value: `${Math.round(ResourceUsage.cpuUsage * 100)}%`, label: "CPU", filled: true },
        { icon: "memory_alt", value: `${Math.round(ResourceUsage.memoryUsedPercentage * 100)}%`, label: "RAM", filled: true },
        { icon: "hard_drive", value: `${root.diskPercent}%`, label: "Disque", filled: true },
        { icon: "thermostat", value: `${root.cpuTemp}°C`, label: "Temp. CPU", filled: false },
        { icon: Battery.isCharging ? "battery_charging_full" : "battery_full", value: `${Math.round(Battery.percentage * 100)}%`, label: "Batterie", filled: false },
        { icon: "swap_horiz", value: `${Math.round(ResourceUsage.swapUsedPercentage * 100)}%`, label: "Swap", filled: false }
    ]

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
        shape: root.cardShape
        cardStyle: root.cardStyle
        padding: 12
        implicitWidth: grid.implicitWidth + padding * 2
        implicitHeight: grid.implicitHeight + padding * 2

        GridLayout {
            id: grid
            anchors.fill: parent
            columns: 3
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: root.tiles
                Rectangle {
                    required property var modelData
                    implicitWidth: 86
                    implicitHeight: 104
                    radius: Appearance.rounding.large
                    color: modelData.filled ? Appearance.colors.colPrimaryContainer : "transparent"

                    ColumnLayout {
                        anchors { fill: parent; margins: 10 }
                        spacing: 0
                        MaterialSymbol {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            Layout.alignment: Qt.AlignHCenter
                            text: modelData.icon
                            fill: 1
                            iconSize: 26
                            color: modelData.filled ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colPrimary
                        }
                        Item { Layout.fillHeight: true }
                        StyledText {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            text: modelData.value
                            font.pixelSize: Appearance.font.pixelSize.large
                            font.weight: Font.Bold
                            font.family: Appearance.font.family.numbers
                            color: modelData.filled ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnLayer0
                        }
                        StyledText {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            text: modelData.label
                            font.pixelSize: Appearance.font.pixelSize.smaller ?? 11
                            color: modelData.filled ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colSubtext
                        }
                    }
                }
            }
        }
    }
}
