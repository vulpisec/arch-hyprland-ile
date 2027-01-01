// Écran de connexion assorti à l'écran de verrouillage. Fond et couleur viennent de /var/lib/ile-connexion.
import QtQuick

Rectangle {
    id: r
    width: 1280; height: 720; color: "#11171d"
    readonly property real u: Math.max(.6, Math.min(width / 1280, height / 720))
    readonly property color accent: /^#[0-9a-fA-F]{6}$/.test(config.accent || "") ? config.accent : "#4fc3a1"
    readonly property string donnees: "file://" + (config.donnees || "/var/lib/ile-connexion")
    readonly property bool majuscules: keyboard.capsLock
    property string seul: userModel.count === 1 && comptes.count ? comptes.itemAt(0).nomc : ""
    Repeater { id: comptes; model: userModel; Item { required property string name; readonly property string nomc: name } }
    property string erreur: ""
    property int essais: 0
    property bool attente: false
    property bool parti: false
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property date date: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: r.date = new Date() }

    function valider() { if (attente || parti) return; if (nom.text === "") { nom.forceActiveFocus(); return; } if (mdp.text === "") { mdp.forceActiveFocus(); return; }
        erreur = ""; attente = true; garde.restart(); sddm.login(nom.text, mdp.text, session); }
    Timer { id: garde; interval: 20000; onTriggered: r.attente = false }
    Connections { target: sddm
        function onLoginSucceeded() { r.attente = false; r.parti = true; }
        function onLoginFailed() { r.attente = false; r.essais++; mdp.text = ""; r.erreur = "Mot de passe incorrect (" + r.essais + ")"; mdp.forceActiveFocus(); }
        function onInformationMessage(message) { r.erreur = message; } }

    Item { anchors.fill: parent; opacity: r.parti ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 250 } }
        Image { anchors.fill: parent; source: r.donnees + "/fond.png"; fillMode: Image.PreserveAspectCrop; smooth: false }
        AnimatedImage { anchors.fill: parent; source: r.donnees + "/fond.gif"; fillMode: Image.PreserveAspectCrop; cache: false; smooth: sourceSize.width > 480; visible: status === AnimatedImage.Ready }
        Rectangle { anchors.fill: parent; color: "#000000"; opacity: .36 } }

    component Pix: Text { font.family: "JetBrains Mono"; color: "#e4ebf1"; anchors.horizontalCenter: parent.horizontalCenter; style: Text.Outline; styleColor: "#60000000" }
    component Rob: Text { font { family: "Roboto"; pixelSize: 13 * r.u } color: "#e4ebf1"; anchors.verticalCenter: parent.verticalCenter }
    component Rond: Rectangle { id: ro; property string g; property string aide; signal clic
        width: 38 * r.u; height: width; radius: 3 * r.u; color: zo.containsMouse || activeFocus ? "#25303b" : "#11171d"; activeFocusOnTab: true; Keys.onReturnPressed: clic(); Keys.onSpacePressed: clic()
        Text { anchors.centerIn: parent; text: ro.g; font { family: "Symbols Nerd Font"; pixelSize: 15 * r.u } color: zo.containsMouse || ro.activeFocus ? r.accent : "#e4ebf1" }
        Text { visible: zo.containsMouse || ro.activeFocus; text: ro.aide; anchors { bottom: parent.top; bottomMargin: 6 * r.u; horizontalCenter: parent.horizontalCenter } font { family: "Roboto"; pixelSize: 12 * r.u } color: "#e4ebf1" }
        MouseArea { id: zo; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ro.clic() } }

    Item { id: scene; anchors.fill: parent; visible: primaryScreen; opacity: r.parti ? 0 : 1; Behavior on opacity { NumberAnimation { duration: 250 } }
        Rectangle { // étiquette en haut à gauche : session, un clic passe à la suivante
            id: past; x: 22 * r.u; y: 22 * r.u; height: 30 * r.u; width: li.implicitWidth + 30 * r.u; color: "#11171d"
            Row { id: li; anchors.centerIn: parent; spacing: 10 * r.u; height: parent.height
                Text { text: "\uf108"; font { family: "Symbols Nerd Font"; pixelSize: 12 * r.u } color: r.accent; anchors.verticalCenter: parent.verticalCenter }
                Rob { text: noms.itemAt(r.session) ? noms.itemAt(r.session).titre : ""; font.weight: Font.Medium } }
            Repeater { id: noms; model: sessionModel; Item { required property string name; readonly property string titre: name } }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (noms.count) r.session = (r.session + 1) % noms.count } }

        Item { anchors.centerIn: parent; width: 300 * r.u; height: 300 * r.u
            Pix { y: 16 * r.u; text: Qt.formatTime(r.date, "HH:mm"); font.pixelSize: 92 * r.u }
            Pix { y: 128 * r.u; text: r.date.toLocaleDateString(Qt.locale("fr_FR"), "dddd d MMMM"); font.pixelSize: 18 * r.u }
            TextInput { id: nom; y: 172 * r.u; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width; horizontalAlignment: TextInput.AlignHCenter
                text: userModel.lastUser || (r.seul ? r.seul : ""); color: activeFocus ? r.accent : "#e4ebf1"; selectionColor: r.accent; font { family: "Roboto"; pixelSize: 16 * r.u; weight: Font.Medium } selectByMouse: true
                KeyNavigation.tab: mdp; onAccepted: mdp.forceActiveFocus()
                Text { anchors.centerIn: parent; visible: nom.text === "" && !nom.activeFocus; text: "Nom d'utilisateur"; color: "#bcc8d3"; font: nom.font } }
            Rectangle { id: champ; y: 204 * r.u; width: parent.width; height: 48 * r.u; radius: 3 * r.u; color: "#11171d"
                border { width: 2 * r.u; color: r.erreur ? "#ff7a90" : r.majuscules ? "#f5c542" : r.accent }
                Behavior on border.color { ColorAnimation { duration: 150 } }
                TextInput { id: mdp; anchors { fill: parent; leftMargin: 26 * r.u; rightMargin: 26 * r.u } clip: true; focus: true
                    horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter; echoMode: TextInput.Password; passwordCharacter: "●"; passwordMaskDelay: 0
                    cursorDelegate: Item {} color: r.accent; font { family: "Roboto"; pixelSize: 15 * r.u; letterSpacing: 4 * r.u } readOnly: r.attente; KeyNavigation.tab: veille; KeyNavigation.backtab: nom
                    onTextChanged: if (text !== "") r.erreur = ""
                    onAccepted: r.valider(); Keys.onEscapePressed: text = "" }
                Text { anchors.centerIn: parent; visible: mdp.text === ""; color: r.erreur ? "#ff7a90" : "#8c9bab"; font { family: "Roboto"; pixelSize: 14 * r.u } width: parent.width - 30 * r.u; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: r.erreur || (r.majuscules ? "Majuscules activées" : "Mot de passe") }
                MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: mdp.forceActiveFocus() } }
            Item { width: 60 * r.u; height: 48 * r.u; x: 318 * r.u; clip: true // Hermes
                property int i: 0; y: (194 + (i % 8 < 4 ? 0 : 2)) * r.u
                Timer { interval: 130; running: true; repeat: true; onTriggered: parent.i++ }
                Image { source: "hermes.png"; smooth: false; width: 240 * r.u; height: 240 * r.u; x: -60 * r.u * (parent.i % 4); y: (r.parti ? -48 : r.erreur ? -144 : r.attente ? -96 : 0) * r.u } } }

        Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 * r.u } spacing: 12 * r.u
            Rond { id: veille; visible: sddm.canSuspend; g: "\uf186"; aide: "Veille"; onClic: sddm.suspend(); KeyNavigation.tab: redem }
            Rond { id: redem; visible: sddm.canReboot; g: "\uf021"; aide: "Redémarrer"; onClic: sddm.reboot(); KeyNavigation.tab: eteint }
            Rond { id: eteint; visible: sddm.canPowerOff; g: "\uf011"; aide: "Éteindre"; onClic: sddm.powerOff(); KeyNavigation.tab: mdp } } }
    Component.onCompleted: nom.text === "" ? nom.forceActiveFocus() : mdp.forceActiveFocus()
}
