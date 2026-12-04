import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Date du jour en grand + semaine en cours
AbstractBackgroundWidget {
    id: root
    configEntryName: "calendar"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date now: clock.date
    readonly property int year: now.getFullYear()
    readonly property int dayOfYear: Math.round((new Date(year, now.getMonth(), now.getDate()) - new Date(year, 0, 1)) / 86400000) + 1
    readonly property int daysInYear: (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0 ? 366 : 365
    // Lundi de la semaine en cours
    readonly property date monday: new Date(year, now.getMonth(), now.getDate() - (now.getDay() + 6) % 7)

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
            spacing: 4

            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.alignment: Qt.AlignHCenter
                text: root.now.getDate()
                font.pixelSize: 88
                font.weight: Font.Bold
                font.family: Appearance.font.family.numbers
                color: Appearance.colors.colPrimary
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.alignment: Qt.AlignHCenter
                text: Qt.locale().toString(root.now, "dddd d MMMM yyyy")
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 10
                text: `Jour ${root.dayOfYear} / ${root.daysInYear}`
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 2
                Repeater {
                    model: 7
                    ColumnLayout {
                        required property int index
                        readonly property date day: new Date(root.monday.getFullYear(), root.monday.getMonth(), root.monday.getDate() + index)
                        readonly property bool isToday: day.getDate() === root.now.getDate() && day.getMonth() === root.now.getMonth()
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.locale().dayName(day.getDay(), Locale.NarrowFormat).toUpperCase()
                            font.pixelSize: Appearance.font.pixelSize.smaller ?? 11
                            color: Appearance.colors.colSubtext
                        }
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 32
                            implicitHeight: 36
                            radius: Appearance.rounding.normal
                            color: isToday ? Appearance.colors.colPrimary : "transparent"
                            StyledText {
                                renderType: Text.CurveRendering // net à toutes les tailles
                                anchors.centerIn: parent
                                text: day.getDate()
                                font.weight: isToday ? Font.Bold : Font.Normal
                                color: isToday ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                            }
                        }
                    }
                }
            }
        }
    }
}
