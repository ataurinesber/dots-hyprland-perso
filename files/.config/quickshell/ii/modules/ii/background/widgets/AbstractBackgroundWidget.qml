import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import qs.modules.common.widgets.widgetCanvas

AbstractWidget {
    id: root

    required property string configEntryName
    required property int screenWidth
    required property int screenHeight
    required property int scaledScreenWidth
    required property int scaledScreenHeight
    required property real wallpaperScale
    property bool visibleWhenLocked: false
    property var configEntry: Config.options.background.widgets[configEntryName]
    property string placementStrategy: configEntry.placementStrategy

    // Personnalisation (mode édition) : taille, forme des coins, fond de la carte
    readonly property var shapes: ["arrondi", "doux", "carré", "pilule"]
    readonly property var styles: ["plein", "verre", "contour", "couleur"]
    readonly property var shapeNames: ({ "arrondi": "Arrondi", "doux": "Doux", "carré": "Carré", "pilule": "Pilule" })
    readonly property var styleNames: ({ "plein": "Plein", "verre": "Verre", "contour": "Contour", "couleur": "Couleur" })
    property real liveScale: -1 // pendant le redimensionnement, pour ne pas écrire la config à chaque pixel
    readonly property real userScale: liveScale > 0 ? liveScale : (configEntry.scale ?? 1)
    readonly property string cardShape: configEntry.cardShape ?? "arrondi"
    readonly property string cardStyle: configEntry.cardStyle ?? "plein"
    property bool hasCard: true // false pour l'horloge, l'ancienne météo et le visualiseur (pas de carte)
    function cycle(list, current) { return list[(list.indexOf(current) + 1) % list.length]; }

    property bool ignoreScale: false // ex. météo à l'écran de verrouillage : taille fixe comme l'horloge
    transform: Scale { xScale: root.ignoreScale ? 1 : root.userScale; yScale: root.ignoreScale ? 1 : root.userScale }

    property real targetX: Math.max(0, Math.min(configEntry.x, scaledScreenWidth - width * userScale))
    property real targetY : Math.max(0, Math.min(configEntry.y, scaledScreenHeight - height * userScale))
    x: targetX
    y: targetY

    // Le placement auto (et le menu) changent x/y dans la config : on suit, même après un glisser
    Connections {
        target: root.configEntry
        function onXChanged() { root.reclamp(); }
        function onYChanged() { root.reclamp(); }
    }
    // Recalé dans l'écran dès que la position voulue, la taille réglée ou la taille du contenu change
    function reclamp() {
        if (placementStrategy !== "free" || liveScale > 0) return;
        targetX = Math.max(0, Math.min(configEntry.x, scaledScreenWidth - width * userScale));
        targetY = Math.max(0, Math.min(configEntry.y, scaledScreenHeight - height * userScale));
    }
    onUserScaleChanged: reclamp()
    // Taille à l'écran, pour le placement auto
    function reportSize() { WidgetLayout.report(root.configEntryName, root.width, root.height); }
    onWidthChanged: { reportSize(); reclamp(); }
    onHeightChanged: { reportSize(); reclamp(); }
    Component.onCompleted: reportSize()
    visible: opacity > 0
    opacity: (GlobalStates.screenLocked && !visibleWhenLocked) ? 0 : 1
    Behavior on opacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }
    scale: (draggable && containsPress) ? 1.05 : 1
    Behavior on scale {
        animation: Appearance.animation.elementResize.numberAnimation.createObject(this)
    }

    // Déplacement seulement en mode édition (bouton « Widgets » du panneau Super+N)
    draggable: GlobalStates.widgetEditMode
    onReleased: {
        if (!GlobalStates.widgetEditMode) return;
        configEntry.placementStrategy = "free";
        root.targetX = root.x;
        root.targetY = root.y;
        configEntry.x = root.targetX;
        configEntry.y = root.targetY;
    }

    // Mode édition : contour, retirer (✕), forme, fond, et poignée de taille en bas à droite
    Rectangle {
        z: 1000
        visible: GlobalStates.widgetEditMode
        anchors.fill: parent
        anchors.margins: -8
        radius: Appearance.rounding.verylarge + 8
        color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.88)
        border.width: 2 / root.userScale
        border.color: Appearance.colors.colPrimary

        EditButton {
            counterScale: root.userScale
            icon: "close"
            anchors { right: parent.right; top: parent.top; rightMargin: -10; topMargin: -10 }
            onClicked: root.configEntry.enable = false
        }
        Row {
            visible: root.hasCard
            anchors { left: parent.left; top: parent.top; leftMargin: -10; topMargin: -10 }
            spacing: 6 / root.userScale
            EditButton {
                counterScale: root.userScale
                icon: "rounded_corner"
                onClicked: root.configEntry.cardShape = root.cycle(root.shapes, root.cardShape)
            }
            EditButton {
                counterScale: root.userScale
                icon: "format_paint"
                onClicked: root.configEntry.cardStyle = root.cycle(root.styles, root.cardStyle)
            }
        }

        // Étiquette : forme · fond · taille
        Rectangle {
            anchors { left: parent.left; bottom: parent.bottom; leftMargin: 6; bottomMargin: -12 }
            transformOrigin: Item.BottomLeft
            scale: 1 / root.userScale
            width: infoText.implicitWidth + 16
            height: 24
            radius: Appearance.rounding.full
            color: Appearance.colors.colPrimary
            StyledText {
                id: infoText
                anchors.centerIn: parent
                text: (root.hasCard ? `${root.shapeNames[root.cardShape]} · ${root.styleNames[root.cardStyle]} · ` : "Taille ") + `${Math.round(root.userScale * 100)} %`
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.m3colors.m3onPrimary
            }
        }

        // Poignée de redimensionnement : glisser vers la droite/le bas pour agrandir
        EditButton {
            counterScale: root.userScale
            icon: "open_in_full"
            anchors { right: parent.right; bottom: parent.bottom; rightMargin: -10; bottomMargin: -10 }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.SizeFDiagCursor
                property real startX
                property real startScale
                onPressed: mouse => {
                    startX = mapToItem(null, mouse.x, mouse.y).x;
                    startScale = root.userScale;
                    root.liveScale = startScale;
                }
                onPositionChanged: mouse => {
                    const dx = mapToItem(null, mouse.x, mouse.y).x - startX;
                    root.liveScale = Math.max(0.5, Math.min(2.5, startScale + dx / root.width));
                }
                onReleased: {
                    root.configEntry.scale = Math.round(root.liveScale * 100) / 100;
                    root.liveScale = -1;
                }
            }
        }
    }

    property bool needsColText: false
    property color dominantColor: Appearance.colors.colPrimary
    property bool dominantColorIsDark: dominantColor.hslLightness < 0.5
    property color colText: {
        const onNormalBackground = (GlobalStates.screenLocked && Config.options.lock.blur.enable)
        const adaptiveColor = ColorUtils.colorWithLightness(Appearance.colors.colPrimary, (dominantColorIsDark ? 0.8 : 0.12))
        return onNormalBackground ? Appearance.colors.colOnLayer0 : adaptiveColor;
    }

    property bool wallpaperIsVideo: Config.options.background.wallpaperPath.endsWith(".mp4") || Config.options.background.wallpaperPath.endsWith(".webm") || Config.options.background.wallpaperPath.endsWith(".mkv") || Config.options.background.wallpaperPath.endsWith(".avi") || Config.options.background.wallpaperPath.endsWith(".mov")
    property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    
    onWallpaperPathChanged: refreshPlacementIfNeeded()
    onPlacementStrategyChanged: refreshPlacementIfNeeded()
    Connections {
        target: Config
        function onReadyChanged() { refreshPlacementIfNeeded() }
    }
    function refreshPlacementIfNeeded() {
        if (!Config.ready) return;
        if (root.placementStrategy === "free" && !root.needsColText) return;
        leastBusyRegionProc.wallpaperPath = root.wallpaperPath;
        leastBusyRegionProc.running = false;
        leastBusyRegionProc.running = true;
    }
    Process {
        id: leastBusyRegionProc
        property string wallpaperPath: root.wallpaperPath
        // TODO: make these less arbitrary
        property int contentWidth: 300
        property int contentHeight: 300
        property int horizontalPadding: 200
        property int verticalPadding: 200
        command: [Quickshell.shellPath("scripts/images/least-busy-region-venv.sh") // Comments to force the formatter to break lines
            , "--screen-width", Math.round(root.scaledScreenWidth) //
            , "--screen-height", Math.round(root.scaledScreenHeight) //
            , "--width", contentWidth //
            , "--height", contentHeight //
            , "--horizontal-padding", horizontalPadding //
            , "--vertical-padding", verticalPadding //
            , wallpaperPath //
            , ...(root.placementStrategy === "mostBusy" ? ["--busiest"] : [])
            // "--visual-output",
        ]
        stdout: StdioCollector {
            id: leastBusyRegionOutputCollector
            onStreamFinished: {
                const output = leastBusyRegionOutputCollector.text;
                // console.log("[Background] Least busy region output:", output)
                if (output.length === 0) return;
                const parsedContent = JSON.parse(output);
                root.dominantColor = parsedContent.dominant_color || Appearance.colors.colPrimary;
                if (root.placementStrategy === "free") return;
                root.targetX = parsedContent.center_x * root.wallpaperScale - root.width / 2;
                root.targetY  = parsedContent.center_y * root.wallpaperScale - root.height / 2;
            }
        }
    }
}

