import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Minuteur pomodoro (le même que celui de la barre latérale d'end-4)
AbstractBackgroundWidget {
    id: root
    configEntryName: "pomodoro"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    readonly property int secondsLeft: TimerService.pomodoroSecondsLeft
    readonly property int total: Math.max(1, TimerService.pomodoroLapDuration)
    function mmss(s) { return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`; }

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
        shape: root.cardShape
        cardStyle: root.cardStyle
        implicitWidth: 230
        implicitHeight: content.implicitHeight + padding * 2

        ColumnLayout {
            id: content
            anchors.fill: parent
            spacing: 12

            WidgetHeader {
                icon: TimerService.pomodoroBreak ? "coffee" : "target"
                title: TimerService.pomodoroLongBreak ? "Longue pause" : TimerService.pomodoroBreak ? "Pause" : "Concentration"
            }

            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 150
                implicitHeight: 150
                CircularProgress {
                    anchors.centerIn: parent
                    implicitSize: 150
                    lineWidth: 10
                    value: root.secondsLeft / root.total
                    colPrimary: Appearance.colors.colPrimary
                    colSecondary: Appearance.colors.colSecondaryContainer
                }
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 0
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        Layout.alignment: Qt.AlignHCenter
                        text: root.mmss(root.secondsLeft)
                        font.pixelSize: 34
                        font.weight: Font.Bold
                        font.family: Appearance.font.family.numbers
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledText {
                        renderType: Text.CurveRendering // net à toutes les tailles
                        Layout.alignment: Qt.AlignHCenter
                        text: `Cycle ${TimerService.pomodoroCycle + 1}`
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 14
                Repeater {
                    model: [
                        { icon: TimerService.pomodoroRunning ? "pause" : "play_arrow", main: true, action: () => TimerService.togglePomodoro() },
                        { icon: "restart_alt", main: false, action: () => TimerService.resetPomodoro() }
                    ]
                    Rectangle {
                        required property var modelData
                        implicitWidth: modelData.main ? 48 : 40
                        implicitHeight: implicitWidth
                        radius: Appearance.rounding.full
                        color: modelData.main ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
                        MaterialSymbol {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            anchors.centerIn: parent
                            text: modelData.icon
                            fill: 1
                            iconSize: 24
                            color: modelData.main ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnSecondaryContainer
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: !GlobalStates.widgetEditMode
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.action()
                        }
                    }
                }
            }
        }
    }
}
