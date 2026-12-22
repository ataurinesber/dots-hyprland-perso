import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Depuis combien de temps le PC est allumé, avec la plage de la journée
AbstractBackgroundWidget {
    id: root
    configEntryName: "uptime"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    property real uptimeSec: 0
    property string hostname: ""
    property date now: new Date()

    readonly property date bootTime: new Date(now.getTime() - uptimeSec * 1000)
    readonly property date midnight: new Date(now.getFullYear(), now.getMonth(), now.getDate())
    readonly property real todayStartMs: Math.max(bootTime.getTime(), midnight.getTime())
    readonly property real dayMs: 86400000
    readonly property real startFrac: (todayStartMs - midnight.getTime()) / dayMs
    readonly property real nowFrac: (now.getTime() - midnight.getTime()) / dayMs

    function duration(sec) {
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        return h > 0 ? `${h} h ${m} min` : `${m} min`;
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        onLoaded: {
            root.uptimeSec = Number(uptimeFile.text().split(" ")[0] ?? 0);
            root.now = new Date();
        }
    }
    FileView {
        id: hostFile
        path: "/etc/hostname"
        onLoaded: root.hostname = hostFile.text().trim()
    }
    Timer {
        interval: 30000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            uptimeFile.reload();
        }
    }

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
            spacing: 12

            WidgetHeader { icon: "timer"; title: "Allumé depuis" }

            // Durée en grand : « 8 h 21 min »
            Row {
                spacing: 4
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    text: Math.floor(root.uptimeSec / 3600)
                    font.pixelSize: 44
                    font.weight: Font.Bold
                    font.family: Appearance.font.family.numbers
                    color: Appearance.colors.colOnLayer0
                }
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    anchors.baseline: parent.children[0].baseline
                    text: "h  "
                    font.pixelSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colSubtext
                }
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    text: Math.floor((root.uptimeSec % 3600) / 60)
                    font.pixelSize: 44
                    font.weight: Font.Bold
                    font.family: Appearance.font.family.numbers
                    color: Appearance.colors.colOnLayer0
                }
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    anchors.baseline: parent.children[0].baseline
                    text: "min"
                    font.pixelSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colSubtext
                }
            }

            // Plage de la journée où le PC est allumé (0 h → 24 h)
            Item {
                Layout.fillWidth: true
                implicitHeight: 26
                Rectangle {
                    id: track
                    width: parent.width
                    height: 8
                    radius: 4
                    color: Appearance.colors.colSecondaryContainer
                    Rectangle {
                        x: track.width * root.startFrac
                        width: Math.max(8, track.width * (root.nowFrac - root.startFrac))
                        height: parent.height
                        radius: 4
                        color: Appearance.colors.colPrimary
                    }
                }
                Repeater {
                    model: [0, 6, 12, 18, 24]
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        required property int modelData
                        y: 13
                        x: Math.min(track.width - width, Math.max(0, track.width * modelData / 24 - width / 2))
                        text: modelData
                        font.pixelSize: Appearance.font.pixelSize.smaller ?? 11
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            // Détails
            Repeater {
                model: [
                    { icon: "login", label: "Démarré", value: (root.bootTime.getTime() < root.midnight.getTime() ? Qt.locale().toString(root.bootTime, "ddd d") + ", " : "") + Qt.formatTime(root.bootTime, "hh:mm") },
                    { icon: "today", label: "Aujourd'hui", value: root.duration((root.now.getTime() - root.todayStartMs) / 1000) },
                    { icon: "computer", label: "Machine", value: root.hostname }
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
                        Layout.fillWidth: true
                        text: modelData.label
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        text: modelData.value
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                    }
                }
            }
        }
    }
}
