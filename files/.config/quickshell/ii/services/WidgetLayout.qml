pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

/**
 * Placement automatique des widgets de bureau dans les zones calmes du fond d'écran
 * (scripts/images/place_widgets.py). Bouton « Placement auto » du mode édition ;
 * relancé à chaque changement de fond si background.widgetsAutoPlace est activé.
 */
Singleton {
    id: root

    property var sizes: ({}) // clé du widget -> [largeur, hauteur] de base (sans la taille réglée)
    readonly property bool running: placeProc.running
    readonly property var fixedKeys: ["visualizer"] // garde sa place (barres en bas de l'écran), mais sa zone est réservée

    property real clockHeight: 0 // hauteur de l'horloge, pour placer la météo dessous à l'écran de verrouillage
    property bool pending: false

    function report(key, w, h) {
        if (!key) return; // widget pas encore initialisé
        if (key === "clock") root.clockHeight = h;
        root.sizes[key] = [Math.ceil(w), Math.ceil(h)];
    }

    function wallpaperFile() {
        const bg = Config.options.background;
        const p = bg.wallpaperPath;
        return /\.(mp4|webm|mkv|avi|mov)$/i.test(p) ? bg.thumbnailPath : p;
    }

    function arrange() {
        if (!Config.ready) return;
        if (placeProc.running) { root.pending = true; return; }
        root.pending = false;
        const ws = Config.options.background.widgets;
        const list = [];
        for (const key in root.sizes) {
            const cfg = ws[key];
            if (!cfg || !cfg.enable) continue;
            list.push({ key: key, w: root.sizes[key][0], h: root.sizes[key][1], scale: cfg.scale ?? 1, fixed: root.fixedKeys.includes(key), x: cfg.x, y: cfg.y });
        }
        if (list.length === 0) return;
        const screen = Quickshell.screens[0];
        placeProc.command = ["bash", "-c", 'source "$(eval echo $ILLOGICAL_IMPULSE_VIRTUAL_ENV)/bin/activate" && python3 "$0" "$@"',
            Quickshell.shellPath("scripts/images/place_widgets.py"),
            FileUtils.trimFileProtocol(root.wallpaperFile()),
            "--screen-width", String(screen.width), "--screen-height", String(screen.height),
            "--widgets", JSON.stringify(list),
            ...(Config.options.background.widgetsAutoScale ? ["--auto-scale"] : [])];
        placeProc.resultText = "";
        placeProc.streamFinished = false;
        placeProc.processExited = false;
        placeProc.running = true;
    }

    Process {
        id: placeProc
        property string resultText: ""
        property bool streamFinished: false
        property bool processExited: false
        function finish() {
            if (!streamFinished || !processExited) return;
            if (root.pending) {
                root.pending = false;
                resultText = "";
                Qt.callLater(root.arrange);
                return;
            }
            if (resultText.trim().length === 0) return;
            const positions = JSON.parse(resultText);
            resultText = "";
            const ws = Config.options.background.widgets;
            for (const key in positions) {
                // La taille d'abord : la position est calée sur la taille finale du widget
                if (Config.options.background.widgetsAutoScale) ws[key].scale = positions[key][2];
                ws[key].placementStrategy = "free";
                ws[key].x = positions[key][0];
                ws[key].y = positions[key][1];
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                placeProc.resultText = text;
                placeProc.streamFinished = true;
                placeProc.finish();
            }
        }
        onExited: {
            placeProc.processExited = true;
            placeProc.finish();
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length > 0) console.warn("[WidgetLayout] " + text.trim())
        }
    }

    // Nouveau fond d'écran -> on replace (petit délai : le temps que la miniature d'une vidéo soit prête)
    Timer {
        id: wallpaperDelay
        interval: 1500
        onTriggered: root.arrange()
    }
    Connections {
        target: Config.ready ? Config.options.background : null
        function onWallpaperPathChanged() {
            if (Config.options.background.widgetsAutoPlace) wallpaperDelay.restart();
        }
    }
}
