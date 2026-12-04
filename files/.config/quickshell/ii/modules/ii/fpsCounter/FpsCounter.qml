import qs
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Compteur FPS flottant (bouton « FPS counter » du panneau Super+N).
// Moyenne sur 1 s des images réellement affichées par le compositeur pour cette fenêtre.
Scope {
    LazyLoader {
        active: GlobalStates.fpsCounterOpen

        PanelWindow {
            id: win
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:fpsCounter"
            WlrLayershell.layer: WlrLayer.Overlay
            color: "transparent"
            mask: Region {} // les clics passent à travers
            anchors { top: true; left: true }
            margins { top: 12; left: 12 }
            implicitWidth: pill.implicitWidth
            implicitHeight: pill.implicitHeight

            property int frames: 0
            property int fps: 0
            property real lastTime: Date.now()

            FrameAnimation {
                running: true
                onTriggered: win.frames++
            }
            Timer {
                interval: 1000; running: true; repeat: true
                onTriggered: {
                    const now = Date.now();
                    win.fps = Math.round(win.frames * 1000 / (now - win.lastTime));
                    win.frames = 0;
                    win.lastTime = now;
                }
            }

            Rectangle {
                id: pill
                implicitWidth: row.implicitWidth + 24
                implicitHeight: row.implicitHeight + 10
                radius: Appearance.rounding.full
                color: Appearance.colors.colLayer0
                border.width: 2
                border.color: Appearance.colors.colPrimary

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        text: "speed"
                        fill: 1
                        iconSize: Appearance.font.pixelSize.large
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        text: win.fps
                        font.family: Appearance.font.family.numbers
                        font.pixelSize: Appearance.font.pixelSize.large
                        font.weight: Font.Bold
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledText {
                        text: "FPS"
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }
    }
}
