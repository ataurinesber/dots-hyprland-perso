import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Infos système façon fastfetch
AbstractBackgroundWidget {
    id: root
    configEntryName: "sysinfo"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    property var info: ["", "", "", "", ""]

    Process { // lu une fois au chargement, puis toutes les 10 min (paquets)
        id: infoProc
        command: ["bash", "-c", "source /etc/os-release; echo \"$PRETTY_NAME\"; uname -r; hyprctl version | head -1 | awk '{print $2}'; echo \"$(pacman -Qq | wc -l) pacman · $(flatpak list --app 2>/dev/null | wc -l) flatpak\"; grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/(R)//g;s/(TM)//g;s/ CPU//;s/^ *//'"]
        stdout: StdioCollector {
            onStreamFinished: root.info = text.trim().split("\n")
        }
    }
    Timer {
        interval: 600000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: infoProc.running = true
    }

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
        shape: root.cardShape
        cardStyle: root.cardStyle
        implicitWidth: 320
        implicitHeight: content.implicitHeight + padding * 2

        ColumnLayout {
            id: content
            anchors.fill: parent
            spacing: 8

            WidgetHeader { icon: "terminal"; title: "Système" }

            Repeater {
                model: [
                    { icon: "deployed_code", label: "OS", value: root.info[0] },
                    { icon: "memory", label: "Noyau", value: root.info[1] },
                    { icon: "dashboard", label: "Hyprland", value: root.info[2] },
                    { icon: "package_2", label: "Paquets", value: root.info[3] },
                    { icon: "developer_board", label: "CPU", value: root.info[4] }
                ]
                RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 8
                    MaterialSymbol {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        text: modelData.icon
                        iconSize: 18
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        Layout.preferredWidth: 72
                        text: modelData.label
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        Layout.fillWidth: true
                        text: modelData.value ?? ""
                        elide: Text.ElideRight
                        color: Appearance.colors.colOnLayer0
                    }
                }
            }

            // Pastilles de couleurs du thème
            Row {
                Layout.topMargin: 4
                spacing: 6
                Repeater {
                    model: [Appearance.colors.colPrimary, Appearance.colors.colSecondary, Appearance.m3colors.m3tertiary,
                            Appearance.colors.colPrimaryContainer, Appearance.colors.colSecondaryContainer, Appearance.m3colors.m3error]
                    Rectangle {
                        required property color modelData
                        width: 14
                        height: 14
                        radius: 7
                        color: modelData
                    }
                }
            }
        }
    }
}
