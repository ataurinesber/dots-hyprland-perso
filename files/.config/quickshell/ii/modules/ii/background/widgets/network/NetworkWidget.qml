import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

// Débit réseau en direct (téléchargement / envoi) avec un petit historique
AbstractBackgroundWidget {
    id: root
    configEntryName: "network"
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    property real lastRx: -1
    property real lastTx: -1
    property real lastTime: 0
    property real down: 0 // octets/s
    property real up: 0
    property var history: []
    readonly property real historyMax: Math.max(1, ...history)
    readonly property int interval: 2000

    function speed(bps) {
        if (bps >= 1048576) return `${(bps / 1048576).toFixed(1)} Mo/s`;
        if (bps >= 1024) return `${Math.round(bps / 1024)} Ko/s`;
        return `${Math.round(bps)} o/s`;
    }

    FileView {
        id: netFile
        path: "/proc/net/dev"
        onLoaded: {
            let rx = 0, tx = 0;
            const virtualInterface = /^(lo|tailscale.*|tun.*|tap.*|wg.*|proton.*|pvpn.*|docker.*|br-.*|veth.*|virbr.*|vnet.*)$/;
            for (const line of netFile.text().split("\n").slice(2)) {
                const [name, rest] = line.split(":");
                if (!rest || virtualInterface.test(name.trim())) continue;
                const f = rest.trim().split(/\s+/).map(Number);
                rx += f[0]; tx += f[8];
            }
            const now = Date.now();
            if (root.lastRx >= 0 && now - root.lastTime < 500) return;
            if (root.lastRx >= 0) {
                root.down = Math.max(0, (rx - root.lastRx) * 1000 / (now - root.lastTime));
                root.up = Math.max(0, (tx - root.lastTx) * 1000 / (now - root.lastTime));
                root.history = [...root.history, root.down].slice(-30);
            }
            root.lastRx = rx;
            root.lastTx = tx;
            root.lastTime = now;
        }
    }
    Timer {
        interval: root.interval
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            netFile.reload();
        }
        onRunningChanged: if (!running) root.lastRx = -1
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
            spacing: 10

            WidgetHeader {
                icon: Network.ethernet ? "lan" : "wifi"
                title: Network.networkName || (Network.ethernet ? "Ethernet" : "Réseau")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Repeater {
                    model: [
                        { icon: "arrow_downward", value: root.speed(root.down), label: "Réception" },
                        { icon: "arrow_upward", value: root.speed(root.up), label: "Envoi" }
                    ]
                    Rectangle {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        implicitHeight: 64
                        radius: Appearance.rounding.large
                        color: index === 0 ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSecondaryContainer
                        ColumnLayout {
                            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 12 }
                            spacing: 0
                            RowLayout {
                                spacing: 4
                                MaterialSymbol {
                                    renderType: Text.CurveRendering // net à toutes les tailles
                                    text: modelData.icon
                                    iconSize: 16
                                    color: index === 0 ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                                }
                                StyledText {
                                    renderType: Text.CurveRendering // net à toutes les tailles
                                    text: modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    color: index === 0 ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                                }
                            }
                            StyledText {
                                renderType: Text.CurveRendering // net à toutes les tailles
                                text: modelData.value
                                font.pixelSize: Appearance.font.pixelSize.large
                                font.weight: Font.Bold
                                font.family: Appearance.font.family.numbers
                                color: index === 0 ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSecondaryContainer
                            }
                        }
                    }
                }
            }

            // Historique de réception (1 minute)
            Row {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                spacing: 3
                Repeater {
                    model: root.history
                    Rectangle {
                        required property real modelData
                        anchors.bottom: parent.bottom
                        width: (content.width - 3 * 29) / 30
                        height: Math.max(3, 44 * modelData / root.historyMax)
                        radius: 2
                        color: Appearance.colors.colPrimary
                        opacity: 0.85
                    }
                }
            }
        }
    }
}
