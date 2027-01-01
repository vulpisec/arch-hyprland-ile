// Écran de verrouillage animé. Lancé par « ile verrouille », qui passe à hyprlock si celui-ci s'arrête.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
    id: r
    readonly property string maison: Quickshell.env("HOME")
    readonly property string signal_: Quickshell.env("XDG_RUNTIME_DIR") + "/ile-verrou"
    property string saisie: ""
    property string erreur: ""
    property int essais: 0
    property bool attente: false
    property bool ouvert: false
    property color accent: "#4fc3a1"
    property bool majuscules: false
    property int batterie: -1
    Component.onCompleted: { Quickshell.watchFiles = false; try { accent = JSON.parse(reg.text()).accent; } catch (e) {} }
    FileView { id: reg; path: r.maison + "/.local/state/ile/reglages.json"; blockLoading: true; printErrors: false }
    Process { id: infos; command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; cat /sys/class/leds/*capslock/brightness | sort -r | head -1"]
        stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); r.batterie = parseInt(l[0]); r.majuscules = l[1] === "1"; } } }
    Timer { interval: 20000; repeat: true; running: true; triggeredOnStart: true; onTriggered: infos.running = true }
    SystemClock { id: heure; precision: SystemClock.Minutes }

    function valider() { if (attente || saisie === "") return; erreur = ""; attente = true; if (!pam.start()) { attente = false; erreur = "Vérification impossible, réessaie"; } }
    PamContext {
        id: pam
        configDirectory: "/etc/pam.d"; config: "hyprlock"
        onPamMessage: { if (responseRequired) respond(r.saisie); else if (message) r.erreur = message; }
        onCompleted: res => {
            r.attente = false; r.saisie = "";
            if (res === PamResult.Success) { r.ouvert = true; adieu.start(); }
            else { r.essais++; if (!r.erreur) r.erreur = "Mot de passe incorrect (" + r.essais + ")"; }
        }
    }
    // Déverrouille après le fondu, puis se ferme
    Timer { id: adieu; interval: 180; onTriggered: { verrou.locked = false; fin.start(); } }
    Timer { id: fin; interval: 60; onTriggered: { ok.running = true; } }
    Process { id: ok; command: ["touch", r.signal_ + "-ouvert"]; onExited: Qt.quit() }
    Process { id: pret; command: ["touch", r.signal_ + "-pret"] }

    WlSessionLock {
        id: verrou
        locked: true
        onSecureChanged: if (secure) pret.running = true
        WlSessionLockSurface {
            id: s
            color: "#11171d"
            Item {
                anchors.fill: parent
                opacity: r.ouvert ? 0.35 : 1; Behavior on opacity { NumberAnimation { duration: 170 } }
                // L'image fixe s'affiche tout de suite, l'animation la recouvre dès qu'elle est prête
                Image { anchors.fill: parent; source: "file://" + r.maison + "/.cache/ile/verrou.png"; fillMode: Image.PreserveAspectCrop; smooth: false }
                AnimatedImage { id: anim; anchors.fill: parent; source: "file://" + r.maison + "/.cache/ile/verrou.gif"; fillMode: Image.PreserveAspectCrop; cache: false; smooth: sourceSize.width > 480; visible: status === AnimatedImage.Ready }
                Rectangle { anchors.fill: parent; color: "#000000"; opacity: .36 }
            }
            component Pix: Text { font.family: "JetBrains Mono"; color: "#e4ebf1"; anchors.horizontalCenter: parent.horizontalCenter; style: Text.Outline; styleColor: "#60000000" }

            Rectangle { // étiquette, en haut à gauche comme le rail
                x: 22; y: 22; height: 30; width: ligne.implicitWidth + 30; color: "#11171d"
                Row { id: ligne; anchors.centerIn: parent; spacing: 10
                    Text { text: "\uf023"; font.family: "Symbols Nerd Font"; font.pixelSize: 12; color: r.accent; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: Quickshell.env("USER"); font { family: "Roboto"; pixelSize: 13; weight: Font.Medium } color: "#e4ebf1" }
                    Text { visible: r.batterie >= 0; text: r.batterie + " %"; font { family: "Roboto"; pixelSize: 13 } color: "#8c9bab" } } }

            Item {
                id: centre; anchors.centerIn: parent; width: 300; height: 300
                Pix { y: 36; text: Qt.formatTime(heure.date, "HH:mm"); font.pixelSize: 92 }
                Pix { y: 150; text: heure.date.toLocaleDateString(Qt.locale("fr_FR"), "dddd d MMMM"); font.pixelSize: 18 }
                Rectangle {
                    id: champ; y: 200; width: 300; height: 48; radius: 3; color: "#11171d"
                    border { width: 2; color: r.erreur ? "#ff7a90" : r.majuscules ? "#f5c542" : r.accent }
                    Behavior on border.color { ColorAnimation { duration: 150 } }
                    TextInput {
                        id: saisie; anchors { fill: parent; leftMargin: 26; rightMargin: 26 } focus: true; clip: true
                        horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; passwordCharacter: "●"; passwordMaskDelay: 0; inputMethodHints: Qt.ImhSensitiveData; cursorVisible: false; cursorDelegate: Item {}
                        color: r.accent; font { family: "Roboto"; pixelSize: 15; letterSpacing: 4 } readOnly: r.attente
                        onTextChanged: { if (text !== "") r.erreur = ""; r.saisie = text; }
                        onAccepted: r.valider()
                        Keys.onPressed: e => { if (e.key === Qt.Key_Escape) { text = ""; e.accepted = true; } infos.running = true; }
                        Component.onCompleted: forceActiveFocus()
                        Connections { target: r; function onSaisieChanged() { if (saisie.text !== r.saisie) saisie.text = r.saisie; } }
                    }
                    Text { anchors.centerIn: parent; visible: saisie.text === ""; color: r.erreur ? "#ff7a90" : "#8c9bab"; font { family: "Roboto"; pixelSize: 14 }
                        width: parent.width - 30; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: r.attente ? "Vérification…" : r.erreur || (r.majuscules ? "Majuscules activées" : "Mot de passe") }
                }
                Item { // Hermes vole à côté du champ
                    width: 60; height: 48; x: 318; clip: true
                    property int i: 0; y: 190 + (i % 8 < 4 ? 0 : 2)
                    Timer { interval: 130; running: true; repeat: true; onTriggered: parent.i++ }
                    Image { source: "hermes.png"; smooth: false; width: 240; height: 240; x: -60 * (parent.i % 4); y: r.erreur ? -192 + 48 : r.attente ? -96 : 0 }
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.BlankCursor; onPressed: saisie.forceActiveFocus() }
        }
    }
}
