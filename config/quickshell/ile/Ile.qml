import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool cible: Etat.ecran === modelData.name
    readonly property bool panneau: Etat.ouvert && Etat.ecranOuvert === modelData.name
    readonly property bool secret: cible && Etat.polkit.isActive && Etat.polkit.flow !== null
    readonly property string mode: secret ? "secret" : panneau ? "panneau"
        : cible && Etat.popups.length ? "notif"
        : cible && Etat.osd ? "osd"
        : cible && Etat.lancement ? "lancement" : "repos"

    anchors { left: true; top: true; bottom: true }
    readonly property int largeur: 54
    implicitWidth: largeur + 834
    exclusiveZone: largeur
    color: "transparent"
    WlrLayershell.namespace: "ile"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: secret ? WlrKeyboardFocus.Exclusive : panneau ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region { item: rail; Region { item: ile } }   // les clics passent à côté du rail et du tiroir

    HyprlandFocusGrab { active: w.panneau; windows: [w]; onCleared: Etat.ouvert = false }

    // --- Le rail : bureaux en haut, applis au milieu, état du PC en bas
    Rectangle {
        id: rail
        width: w.largeur; height: parent.height; color: Etat.fond
        HoverHandler { id: surRail; onHoveredChanged: w.souris() }
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Etat.trait }
        // Avancement d'un long travail : le bord du rail se remplit de bas en haut
        Rectangle { visible: Claude.suiviVu; anchors { right: parent.right; bottom: parent.bottom } width: 2; height: parent.height * Claude.part; color: Claude.suivi && Claude.suivi.fini ? "#7bd88f" : Etat.accent }

        component Case: Item { id: ca; property string g; property string page; property color teinte: Etat.doux; property bool point: false; property alias dessus: cz.containsMouse; signal clic()
            width: 54; height: 34; onClic: if (page) Etat.basculer(page)
            readonly property bool ici: w.panneau && page !== "" && Etat.page === page
            Rectangle { anchors.fill: parent; color: cz.containsMouse || ca.ici ? Etat.survol : "transparent" }
            Ico { anchors.centerIn: parent; text: ca.g; font.pixelSize: 15; color: ca.ici ? Etat.accent : ca.teinte }
            Rectangle { visible: ca.point; x: 33; y: 7; width: 6; height: 6; color: Etat.orange }
            MouseArea { id: cz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ca.clic() } }
        component Mono: Text { font { family: "JetBrains Mono"; pixelSize: 11 } color: Etat.doux; width: 54; horizontalAlignment: Text.AlignHCenter }

        Column { id: haut; y: 6; spacing: 2
            Case { g: "\uf00a"; page: "applis"; teinte: Etat.texte }
            Repeater { model: Hyprland.workspaces.values.filter(s => s.id > 0 && s.monitor && s.monitor.name === w.modelData.name)
                Item { required property var modelData; width: 54; height: 24
                    Rectangle { anchors.centerIn: parent; width: 22; height: 20; color: parent.modelData.active ? Etat.accent : bz.containsMouse ? Etat.survol : "transparent" }
                    Mono { anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.id; font.weight: Font.Bold; color: parent.modelData.active ? Etat.fond : Etat.doux }
                    MouseArea { id: bz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.activate() } } }
            Rectangle { x: 15; width: 24; height: 1; color: Etat.trait } }

        Flickable { anchors { top: haut.bottom; topMargin: 8; bottom: bas.top; bottomMargin: 8 } width: 54; clip: true; contentHeight: applis.height; interactive: contentHeight > height; boundsBehavior: Flickable.StopAtBounds
            Applis { id: applis } }

        Column { id: bas; anchors { bottom: parent.bottom; bottomMargin: 10 } spacing: 0
            // Le petit Claude, quand il attend une réponse
            Item { visible: Claude.signes.length > 0; width: 54; height: 26
                Rectangle { anchors.centerIn: parent; width: 18; height: 14; color: "#d97757"; Rectangle { x: 4; y: 4; width: 3; height: 5; color: "#2a1712" } Rectangle { x: 11; y: 4; width: 3; height: 5; color: "#2a1712" } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Etat.basculer("claude") } }
            Item { visible: Etat.enregistre; width: 54; height: 28
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 8; height: 8; radius: 4; color: "#ff4d4d" }
                Mono { y: 11; text: Etat.dureeEnr > 0 ? Etat.duree(Etat.dureeEnr) : ""; color: "#ff8a8a"; font.pixelSize: 10 } }
            // Bouton du VPN : gris coupé, couleur d'accent activé, rouge si l'autre bout ne répond pas
            Case { visible: Vpn.existe; g: "\uf132"; opacity: Vpn.occupe ? .45 : 1; teinte: !Vpn.actif ? Etat.doux : Vpn.repond ? Etat.accent : "#ff6b6b"; onClic: Vpn.basculer() }
            Case { visible: Etat.lecteur !== null; g: Etat.joue ? "" : "\uf001"; page: "musique"
                Row { visible: Etat.joue; spacing: 2; anchors.centerIn: parent
                    Repeater { model: 6; Rectangle { required property int index; width: 2; height: 3 + 15 * (Etat.bandes[index] || 0); color: Etat.accent; anchors.verticalCenter: parent.verticalCenter } } } }
            Case { g: "\uf0f3"; page: "notifications"; point: Etat.notifs.values.length > 0 }
            Case { id: cson; g: "\uf028"; page: "volume"
                WheelHandler { onWheel: m => { const a = Etat.sortie ? Etat.sortie.audio : null; if (a) a.volume = Math.max(0, Math.min(1, a.volume + (m.angleDelta.y > 0 ? .05 : -.05))); } } }
            Case { g: "\uf1de"; page: "reglages" }
            Item { visible: Etat.batterie.isLaptopBattery; width: 54; height: 24
                Mono { anchors.verticalCenter: parent.verticalCenter; text: Math.round(Etat.batterie.percentage * 100) + "%"; color: Etat.batterie.percentage < .15 ? "#ff6b6b" : UPower.onBattery ? Etat.doux : Etat.accent } }
            Rectangle { x: 15; width: 24; height: 1; color: Etat.trait }
            Item { width: 54; height: 52
                Mono { y: 7; visible: Etat.minuteur === 0; text: Qt.formatTime(horloge.date, "HH"); font { pixelSize: 19; weight: Font.Bold } color: Etat.texte }
                Mono { y: 27; visible: Etat.minuteur === 0; text: Qt.formatTime(horloge.date, "mm"); font.pixelSize: 19; color: Etat.accent }
                Mono { y: 18; visible: Etat.minuteur > 0; text: Etat.duree(Etat.minuteur); color: Etat.orange }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Etat.basculer("horloge") } } }
    }
    HoverHandler { enabled: Etat.reg.survol; parent: haut; onHoveredChanged: if (hovered) auSurvol.restart(); else auSurvol.stop() }
    Timer { id: auSurvol; interval: 250; onTriggered: Etat.ouvrir(Etat.page) }

    // --- Le tiroir : une feuille pleine hauteur pour les pages, une petite carte pour le reste
    Rectangle {
        id: ile
        readonly property bool carte: w.mode !== "panneau" && w.mode !== "repos"
        property bool feuille: true
        x: w.largeur + (feuille ? 0 : 10); y: feuille ? 0 : 10
        Connections { target: w; function onModeChanged() { if (w.mode !== "repos") ile.feuille = w.mode === "panneau"; } }
        color: Etat.fond
        clip: true; visible: width > 0
        width: w.mode === "secret" ? 430 : w.mode === "panneau" ? 824 : w.mode === "notif" ? 390 : w.mode === "osd" ? 250 : w.mode === "lancement" ? 280 : 0
        height: feuille ? w.height : w.mode === "secret" ? 156 : w.mode === "notif" ? popups.implicitHeight : w.mode === "osd" ? 36 : w.mode === "lancement" ? 58 : height
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        focus: true
        Keys.onEscapePressed: Etat.ouvert = false

        component Vue: Item {
            property string nom
            visible: opacity > 0
            opacity: w.mode === nom ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: w.mode === nom ? 220 : 90 } }
        }

        // --- Popups de notification
        Vue { nom: "notif"; anchors.fill: parent
            Column { id: popups; width: 390
                Repeater { model: ScriptModel { values: Etat.popups }
                    Notif { width: 390; popup: true } } } }

        // --- Volume et luminosité
        Vue { nom: "osd"; anchors.fill: parent
            Ico { x: 16; anchors.verticalCenter: parent.verticalCenter; text: Etat.osd ? Etat.osd.glyphe : "" }
            Curseur { x: 46; width: 150; anchors.verticalCenter: parent.verticalCenter; valeur: Etat.osd ? Etat.osd.valeur : 0; enabled: false }
            Txt { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: Etat.osd ? Math.round(Etat.osd.valeur * 100) : ""; font.pixelSize: 12 } }

        // --- Lancement d'une appli
        Vue { nom: "lancement"; anchors.fill: parent
            Image { x: 14; width: 32; height: 32; sourceSize: Qt.size(64, 64); anchors.verticalCenter: parent.verticalCenter; source: Etat.lancement ? Etat.icone(Etat.lancement.icone) : "" }
            Txt { x: 58; y: 10; width: 205; text: Etat.lancement ? Etat.lancement.nom : ""; font.weight: Font.DemiBold }
            Txt { x: 58; y: 26; text: "Lancement…"; color: Etat.accent; font.pixelSize: 11 }
            Rectangle { x: 58; y: 44; width: 200; height: 3; radius: 2; color: "#2b3743"
                Rectangle { height: 3; radius: 2; color: Etat.accent; width: w.mode === "lancement" ? 200 : 0
                    Behavior on width { enabled: w.mode === "lancement"; NumberAnimation { duration: 2400; easing.type: Easing.OutCubic } } } } }

        // --- Mot de passe demandé par le système
        Vue { nom: "secret"; anchors.fill: parent; id: vs
            readonly property var f: Etat.polkit.flow
            Connections { target: vs.f; function onIsResponseRequiredChanged() { if (vs.f && vs.f.isResponseRequired) { mdp.text = ""; mdp.forceActiveFocus(); } } }
            onVisibleChanged: { mdp.text = ""; if (visible) mdp.forceActiveFocus(); }
            Ico { x: 18; y: 18; text: "\uf023"; color: Etat.accent; font.pixelSize: 18 }
            Txt { x: 48; y: 12; width: 364; height: 34; wrapMode: Text.Wrap; maximumLineCount: 2; verticalAlignment: Text.AlignVCenter; text: !vs.f ? "" : vs.f.message.includes("platform_profile") ? "Mot de passe pour changer le mode d'énergie" : vs.f.message; font.weight: Font.DemiBold; font.pixelSize: 12 }
            Rectangle { x: 18; y: 56; width: 394; height: 36; radius: 3; color: Etat.carte
                TextInput { id: mdp; x: 14; width: 366; anchors.verticalCenter: parent.verticalCenter; clip: true; color: Etat.texte; font.pixelSize: 14
                    echoMode: vs.f && vs.f.responseVisible ? TextInput.Normal : TextInput.Password
                    onAccepted: if (vs.f && vs.f.isResponseRequired) { vs.f.submit(text); text = ""; }
                    Keys.onEscapePressed: if (vs.f) vs.f.cancelAuthenticationRequest()
                    Txt { visible: mdp.text === ""; text: "Mot de passe"; color: "#6b7b8b"; font.pixelSize: 14 } } }
            Txt { x: 20; y: 114; width: 190; color: "#ff8a8a"; font.pixelSize: 11; text: !vs.f ? "" : vs.f.failed ? "Mot de passe refusé, réessaie" : vs.f.supplementaryMessage }
            Row { anchors { right: parent.right; rightMargin: 18 } y: 106; spacing: 8
                Pastille { texte: "Annuler"; onClic: if (vs.f) vs.f.cancelAuthenticationRequest() }
                Pastille { texte: "Valider"; actif: true; onClic: mdp.accepted() } } }

        // --- Feuille des pages
        Vue { nom: "panneau"; width: 824; height: parent.height
            Pages { id: pages; anchors.fill: parent; actif: w.panneau } }

        Rectangle { z: 2; width: ile.feuille ? 1 : 2; height: parent.height; anchors.right: ile.feuille ? parent.right : undefined; color: ile.feuille ? Etat.trait : Etat.accent }
        HoverHandler { id: dessus; onHoveredChanged: w.souris() }
    }
    function souris() { if (dessus.hovered || surRail.hovered) sortir.stop(); else if (w.panneau) sortir.restart(); }
    Timer { id: sortir; interval: 900; onTriggered: if (!pages.saisie && Etat.confirme === 0) Etat.ouvert = false }
    SystemClock { id: horloge; precision: SystemClock.Minutes }
}
