import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Lecteur en cours (Spotify, navigateur…) : pochette, titre, progression, contrôles
AbstractBackgroundWidget {
    id: root
    configEntryName: "media"
    implicitWidth: 290
    implicitHeight: 300

    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool hasTrack: (player?.trackTitle ?? "") !== ""

    Timer { // la position MPRIS ne se met pas à jour toute seule
        running: root.player?.playbackState == MprisPlaybackState.Playing
        interval: 1000
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    StyledDropShadow { target: card; visible: card.wantsShadow }

    WidgetCard {
        id: card
        anchors.fill: parent
        padding: 0
        shape: root.cardShape
        cardStyle: root.cardStyle
    }

    ClippingRectangle { // découpe la pochette selon la forme de la carte
        anchors.fill: card
        radius: card.radius
        color: "transparent"

        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 300
            visible: root.hasTrack
        }
        Rectangle { // dégradé pour lire le texte par-dessus la pochette
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: ColorUtils.transparentize(Appearance.colors.colLayer0Base, 0.85) }
                GradientStop { position: 0.45; color: ColorUtils.transparentize(Appearance.colors.colLayer0Base, 0.5) }
                GradientStop { position: 1.0; color: ColorUtils.transparentize(Appearance.colors.colLayer0Base, 0.05) }
            }
        }

        // Rien en lecture
        ColumnLayout {
            anchors.centerIn: parent
            visible: !root.hasTrack
            spacing: 8
            MaterialSymbol {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.alignment: Qt.AlignHCenter
                text: "music_off"
                iconSize: 48
                color: Appearance.colors.colSubtext
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                text: "Aucune musique en cours"
                color: Appearance.colors.colSubtext
            }
        }

        ColumnLayout {
            visible: root.hasTrack
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 }
            spacing: 6

            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.fillWidth: true
                text: root.player?.trackTitle ?? ""
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.large
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer0
            }
            StyledText {
                renderType: Text.CurveRendering // net à toutes les tailles
                Layout.fillWidth: true
                text: root.player?.trackArtist ?? ""
                elide: Text.ElideRight
                color: Appearance.colors.colSubtext
            }

            // Progression
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 6
                implicitHeight: 5
                radius: 3
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.75)
                Rectangle {
                    width: parent.width * ((root.player?.length ?? 0) > 0 ? Math.min(1, root.player.position / root.player.length) : 0)
                    height: parent.height
                    radius: 3
                    color: Appearance.colors.colPrimary
                }
            }
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    text: StringUtils.friendlyTimeForSeconds(root.player?.position ?? 0)
                    font.pixelSize: Appearance.font.pixelSize.smaller ?? 11
                    color: Appearance.colors.colSubtext
                }
                Item { Layout.fillWidth: true }
                StyledText {
                    renderType: Text.CurveRendering // net à toutes les tailles
                    text: StringUtils.friendlyTimeForSeconds(root.player?.length ?? 0)
                    font.pixelSize: Appearance.font.pixelSize.smaller ?? 11
                    color: Appearance.colors.colSubtext
                }
            }

            // Contrôles
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 18
                Repeater {
                    model: [
                        { icon: "skip_previous", action: () => root.player.previous() },
                        { icon: root.player?.isPlaying ? "pause" : "play_arrow", action: () => root.player.togglePlaying() },
                        { icon: "skip_next", action: () => root.player.next() }
                    ]
                    Rectangle {
                        required property var modelData
                        required property int index
                        implicitWidth: index === 1 ? 46 : 38
                        implicitHeight: implicitWidth
                        radius: Appearance.rounding.full
                        color: index === 1 ? Appearance.colors.colPrimary
                             : ma.containsMouse ? ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.85) : "transparent"
                        MaterialSymbol {
                            renderType: Text.CurveRendering // net à toutes les tailles
                            anchors.centerIn: parent
                            text: modelData.icon
                            fill: 1
                            iconSize: 26
                            color: index === 1 ? Appearance.m3colors.m3onPrimary : Appearance.colors.colOnLayer0
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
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
