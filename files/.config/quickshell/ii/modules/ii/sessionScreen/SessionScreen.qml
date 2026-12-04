import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Menu d'alimentation : même fond flouté et couleurs que l'écran de verrouillage,
// mais une carte centrale avec de grandes tuiles.
Scope {
    id: root
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    Loader {
        id: sessionLoader
        active: GlobalStates.sessionOpen
        onActiveChanged: {
            if (sessionLoader.active)
                SessionWarnings.refresh();
        }

        Connections {
            target: GlobalStates
            function onScreenLockedChanged() {
                if (GlobalStates.screenLocked) {
                    GlobalStates.sessionOpen = false;
                }
            }
        }

        sourceComponent: PanelWindow {
            id: sessionRoot
            visible: sessionLoader.active

            function hide() {
                GlobalStates.sessionOpen = false;
            }

            readonly property var actions: [
                { icon: "lock", text: Translation.tr("Lock"), run: () => Session.lock() },
                { icon: "dark_mode", text: Translation.tr("Sleep"), run: () => Session.suspend() },
                { icon: "logout", text: Translation.tr("Logout"), run: () => Session.logout() },
                { icon: "restart_alt", text: Translation.tr("Reboot"), run: () => Session.reboot() },
                { icon: "power_settings_new", text: Translation.tr("Shutdown"), run: () => Session.poweroff() },
            ]
            property int current: 0
            function trigger(i) {
                actions[i].run();
                hide();
            }

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:session"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"

            anchors {
                top: true
                left: true
                right: true
            }

            implicitWidth: root.focusedScreen?.width ?? 0
            implicitHeight: root.focusedScreen?.height ?? 0

            // Apparition : fondu + léger zoom, comme le lock
            property real appear: 0
            Behavior on appear {
                NumberAnimation {
                    duration: Appearance.animation.elementMove.duration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                }
            }
            Component.onCompleted: appear = 1

            // Fond : même flou + voile que Background.qml quand l'écran est verrouillé
            Item {
                anchors.fill: parent
                clip: true
                opacity: sessionRoot.appear

                Image {
                    id: wallpaper
                    readonly property string path: Config.options.background.wallpaperPath
                    readonly property bool isVideo: /\.(mp4|webm|mkv|avi|mov)$/i.test(path)
                    anchors.fill: parent
                    visible: false
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: sessionRoot.width
                    sourceSize.height: sessionRoot.height
                    source: isVideo ? Config.options.background.thumbnailPath : path
                }
                GaussianBlur {
                    anchors.fill: wallpaper
                    source: wallpaper
                    radius: Config.options.lock.blur.enable ? Config.options.lock.blur.radius : 0
                    samples: radius * 2 + 1
                    scale: 1 + (Config.options.lock.blur.extraZoom - 1) * sessionRoot.appear
                }
                Rectangle {
                    anchors.fill: parent
                    color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.7)
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: sessionRoot.hide()
            }

            // Clavier : ← → pour choisir, Entrée pour valider, Échap pour fermer
            Item {
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape)
                        sessionRoot.hide();
                    else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up)
                        sessionRoot.current = (sessionRoot.current + sessionRoot.actions.length - 1) % sessionRoot.actions.length;
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                        sessionRoot.current = (sessionRoot.current + 1) % sessionRoot.actions.length;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                        sessionRoot.trigger(sessionRoot.current);
                    else
                        return;
                    event.accepted = true;
                }
            }

            // Carte centrale : salutation + grandes tuiles d'action
            StyledRectangularShadow {
                target: card
            }
            Rectangle {
                id: card
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 40 * (1 - sessionRoot.appear)
                scale: 0.92 + 0.08 * sessionRoot.appear
                opacity: sessionRoot.appear
                color: Appearance.m3colors.m3surfaceContainer
                radius: Appearance.rounding.verylarge
                implicitWidth: cardLayout.implicitWidth + 56
                implicitHeight: cardLayout.implicitHeight + 56

                MouseArea { anchors.fill: parent } // un clic dans la carte ne ferme pas le menu

                ColumnLayout {
                    id: cardLayout
                    anchors.centerIn: parent
                    spacing: 22

                    // En-tête
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14
                        MaterialSymbol {
                            text: "account_circle"
                            fill: 1
                            iconSize: 52
                            color: Appearance.colors.colPrimary
                        }
                        ColumnLayout {
                            spacing: 0
                            StyledText {
                                text: "À bientôt, " + SystemInfo.username
                                font {
                                    family: Appearance.font.family.title
                                    pixelSize: Appearance.font.pixelSize.title
                                    variableAxes: Appearance.font.variableAxes.title
                                }
                            }
                            StyledText {
                                text: DateTime.time + "  ·  " + DateTime.longDate
                                color: Appearance.colors.colSubtext
                            }
                        }
                        Item { Layout.fillWidth: true }
                        IconAndTextPair {
                            visible: Battery.available
                            icon: Battery.isCharging ? "bolt" : "battery_android_full"
                            text: Math.round(Battery.percentage * 100) + "%"
                            color: (Battery.isLow && !Battery.isCharging) ? Appearance.colors.colError : Appearance.colors.colOnSurfaceVariant
                        }
                    }

                    // Tuiles
                    RowLayout {
                        spacing: 12
                        Repeater {
                            model: sessionRoot.actions
                            delegate: RippleButton {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool selected: sessionRoot.current === index
                                implicitWidth: 112
                                implicitHeight: 124
                                toggled: selected
                                buttonRadius: selected ? 40 : Appearance.rounding.large
                                colBackground: Appearance.colors.colLayer2
                                colBackgroundHover: Appearance.colors.colLayer2Hover
                                property color colText: selected ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                                Behavior on buttonRadius {
                                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                                }
                                onHoveredChanged: if (hovered) sessionRoot.current = index
                                onClicked: sessionRoot.trigger(index)

                                contentItem: ColumnLayout {
                                    spacing: 8
                                    MaterialSymbol {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: tile.modelData.icon
                                        fill: tile.selected ? 1 : 0
                                        iconSize: 38
                                        color: tile.colText
                                    }
                                    StyledText {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: tile.modelData.text
                                        color: tile.colText
                                    }
                                }
                            }
                        }
                    }

                    // Avertissements (téléchargement / gestionnaire de paquets en cours)
                    Repeater {
                        model: [
                            { shown: SessionWarnings.downloadRunning, text: Translation.tr("There might be a download in progress. Check your Downloads folder.") },
                            { shown: SessionWarnings.packageManagerRunning, text: Translation.tr("Your package manager is running") },
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.alignment: Qt.AlignHCenter
                            visible: modelData.shown
                            color: Appearance.m3colors.m3errorContainer
                            radius: height / 2
                            implicitHeight: warnText.implicitHeight + 20
                            implicitWidth: warnText.implicitWidth + 30
                            StyledText {
                                id: warnText
                                anchors.centerIn: parent
                                color: Appearance.m3colors.m3onErrorContainer
                                text: parent.modelData.text
                            }
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "← →  choisir   ·   Entrée  valider   ·   Échap  fermer"
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            // Herta assise sur le bord de la carte
            AnimatedImage {
                source: "file://" + Directories.shellConfig + "/herta-kurukuru.gif"
                width: 120
                height: 120
                fillMode: Image.PreserveAspectFit
                smooth: true
                playing: visible
                opacity: sessionRoot.appear
                anchors {
                    right: card.right
                    rightMargin: 40
                    bottom: card.top
                    bottomMargin: -8
                }
            }
        }
    }

    component IconAndTextPair: Row {
        id: pair
        required property string icon
        required property string text
        property color color: Appearance.colors.colOnSurfaceVariant

        spacing: 4
        Layout.fillHeight: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10

        MaterialSymbol {
            anchors.verticalCenter: parent.verticalCenter
            fill: 1
            text: pair.icon
            iconSize: Appearance.font.pixelSize.huge
            color: pair.color
        }
        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: pair.text
            color: pair.color
        }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }

        function close(): void {
            GlobalStates.sessionOpen = false;
        }

        function open(): void {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionToggle"
        description: "Toggles session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = !GlobalStates.sessionOpen;
        }
    }

    GlobalShortcut {
        name: "sessionOpen"
        description: "Opens session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = true;
        }
    }

    GlobalShortcut {
        name: "sessionClose"
        description: "Closes session screen on press"

        onPressed: {
            GlobalStates.sessionOpen = false;
        }
    }
}
