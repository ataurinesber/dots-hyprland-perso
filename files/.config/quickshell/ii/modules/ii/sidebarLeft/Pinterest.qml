import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import "pinterest/pinterest.js" as Pin

// Onglet Pinterest : affiche les dernières épingles enregistrées (profil ou tableau public) via le flux RSS.
// shortcut: le RSS ne donne que les 25 dernières épingles et seulement les tableaux publics ; pour plus, il faudrait l'API Pinterest (compte développeur).
Item {
    id: root
    property string username: ""
    property string board: ""
    property var pins: []
    property string status: ""
    property bool loading: false
    readonly property string settingsPath: Directories.shellConfig + "/pinterest.json"

    function refresh() {
        const url = Pin.feedUrl(root.username, root.board)
        if (!url) { root.pins = []; root.status = "Entre ton nom d'utilisateur Pinterest ci-dessus."; return }
        root.loading = true
        root.status = "Chargement…"
        fetchProc.command = ["curl", "-sSL", "--max-time", "15", "-A", "Mozilla/5.0", url]
        fetchProc.running = true
    }

    // Télécharge l'image en taille originale dans ~/Images/Pinterest (notification à la fin)
    function download(pin) {
        const urls = Pin.fullSizeUrls(pin.image)
        Quickshell.execDetached(["bash", "-c",
            'd="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Images")/Pinterest"; mkdir -p "$d"; f="$d/$3"; '
            + 'if curl -fsSL -A Mozilla/5.0 --max-time 30 -o "$f" "$1" || curl -fsSL -A Mozilla/5.0 --max-time 30 -o "$f" "$2"; '
            + 'then notify-send -a Pinterest -i "$f" "Image enregistrée" "$f"; '
            + 'else rm -f "$f"; notify-send -a Pinterest "Échec du téléchargement" "$1"; fi',
            "_", urls[0], urls[1], Pin.fileName(pin)])
    }

    function save() {
        settingsFile.setText(JSON.stringify({ username: Pin.cleanUser(root.username), board: root.board.trim() }, null, 2))
    }

    FileView {
        id: settingsFile
        path: root.settingsPath
        onLoaded: {
            try {
                const s = JSON.parse(text())
                root.username = s.username ?? ""
                root.board = s.board ?? ""
            } catch (e) {}
            userField.text = root.username
            boardField.text = root.board
            root.refresh()
        }
        onLoadFailed: root.refresh()
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                root.pins = Pin.parseRss(text)
                root.status = root.pins.length > 0 ? ""
                    : "Aucune épingle trouvée. Vérifie le nom d'utilisateur, et que le tableau est public."
            }
        }
        onExited: (code) => {
            if (code !== 0) { root.loading = false; root.status = "Pas de connexion à Pinterest (code " + code + ")." }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            MaterialTextField {
                id: userField
                Layout.fillWidth: true
                placeholderText: "Utilisateur"
                onAccepted: { root.username = text; root.save(); root.refresh() }
            }
            MaterialTextField {
                id: boardField
                Layout.fillWidth: true
                placeholderText: "Tableau (vide = tout)"
                onAccepted: { root.username = userField.text; root.board = text; root.save(); root.refresh() }
            }
            RippleButton {
                implicitWidth: 40; implicitHeight: 40
                buttonRadius: Appearance.rounding.full
                onClicked: { root.username = userField.text; root.board = boardField.text; root.save(); root.refresh() }
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: "refresh"
                    iconSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnLayer1
                }
                StyledToolTip { text: "Actualiser" }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.status !== ""
            text: root.status
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            color: Appearance.colors.colSubtext
        }

        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.pins
            cellWidth: width / 2
            cellHeight: cellWidth * 1.35
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                required property var modelData
                width: grid.cellWidth
                height: grid.cellHeight

                Item {
                    id: card
                    anchors.fill: parent
                    anchors.margins: 4
                    layer.enabled: true
                    layer.effect: OpacityMask {
                        maskSource: Rectangle { width: card.width; height: card.height; radius: Appearance.rounding.normal }
                    }

                    Rectangle { anchors.fill: parent; color: Appearance.colors.colLayer2 }
                    Image {
                        anchors.fill: parent
                        source: modelData.image
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: 474
                    }
                    MouseArea {
                        id: pinMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) root.download(modelData) // clic droit = télécharger
                            else Qt.openUrlExternally(modelData.link)
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "black"
                        opacity: pinMouse.containsMouse ? 0.15 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }
                    // Bouton télécharger (visible au survol)
                    Rectangle {
                        anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
                        width: 32; height: 32; radius: 16
                        color: dlMouse.containsMouse ? Appearance.colors.colPrimary : Appearance.colors.colPrimaryContainer
                        opacity: (pinMouse.containsMouse || dlMouse.containsMouse) ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "download"
                            iconSize: Appearance.font.pixelSize.larger
                            color: dlMouse.containsMouse ? Appearance.colors.colOnPrimary : Appearance.colors.colOnPrimaryContainer
                        }
                        MouseArea {
                            id: dlMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.download(modelData)
                        }
                    }
                }
                StyledToolTip { text: modelData.title; extraVisibleCondition: pinMouse.containsMouse && modelData.title !== "" }
            }
        }
    }
}
