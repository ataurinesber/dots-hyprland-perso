import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Barres audio (cava) aux couleurs du thème. cava ne tourne que pendant la lecture.
AbstractBackgroundWidget {
    id: root
    configEntryName: "visualizer"
    hasCard: false
    implicitWidth: 900
    implicitHeight: 200

    property list<real> points: []

    Process {
        running: MprisController.isPlaying && root.visible
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/raw_output_config.txt`]
        onRunningChanged: if (!running) root.points = []
        stdout: SplitParser {
            onRead: data => {
                root.points = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
            }
        }
    }

    Row {
        id: bars
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        readonly property int count: Math.max(1, root.points.length)
        readonly property real barWidth: (root.width - spacing * (count - 1)) / count

        Repeater {
            model: root.points.length
            Rectangle {
                required property int index
                readonly property real level: Math.min(1, (root.points[index] ?? 0) / 1000)
                anchors.bottom: parent.bottom
                width: bars.barWidth
                height: Math.max(4, root.height * level)
                radius: Math.min(width / 2, 6)
                color: ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.25 * (1 - level))
                border.width: 1
                border.color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.3)
                Behavior on height { NumberAnimation { duration: 60 } }
            }
        }
    }
}
