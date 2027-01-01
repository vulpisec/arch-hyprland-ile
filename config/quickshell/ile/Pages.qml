import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Item {
    id: p
    property bool actif: false
    readonly property bool saisie: (Etat.page === "applis" && vue.item && vue.item.texte !== "") || (vue.item !== null && vue.item.occupe === true)
    readonly property bool avance: Etat.page.startsWith("av-")
    Avance { id: av }
    readonly property var onglets: [
        { id: "musique", g: "\uf001", t: "Musique", c: musique }, { id: "notifications", g: "\uf0f3", t: "Notifications", c: notifications },
        { id: "sorties", g: "\uf025", t: "Sorties audio", c: sorties }, { id: "reglages", g: "\uf1de", t: "Réglages", c: reglages },
        { id: "volume", g: "\uf028", t: "Volume", c: volume }, { id: "applis", g: "\uf00a", t: "Applis", c: applis },
        { id: "copies", g: "\uf0ea", t: "Copies", c: copies }, { id: "dossiers", g: "\uf07b", t: "Dossiers", c: dossiers },
        { id: "capture", g: "\uf192", t: "Capture", c: capture }, { id: "horloge", g: "\uf017", t: "Agenda", c: horloge },
        { id: "systeme", g: "\uf2db", t: "Système", c: systeme }, { id: "couleurs", g: "\uf1fc", t: "Couleurs", c: couleurs }, { id: "fond", g: "\uf03e", t: "Fond", c: fond },
        { id: "claude", g: "\uf075", t: "Claude", c: claude }]
    readonly property var courant: (avance ? av.onglets : onglets).find(o => o.id === Etat.page) ?? { id: "session", t: "Session", c: session }

    // Onglets en colonne, avec leur nom
    component Onglet: Item { id: on; property string g; property string t; property bool ici: false; property bool point: false; signal clic(); width: 159; height: 30
        Rectangle { anchors.fill: parent; color: on.ici || oz.containsMouse ? Etat.survol : "transparent" }
        Rectangle { visible: on.ici; width: 3; height: parent.height; color: Etat.accent }
        Ico { x: 16; width: 18; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter; text: on.g; font.pixelSize: 13; color: on.ici ? Etat.accent : Etat.doux }
        Txt { x: 44; anchors.verticalCenter: parent.verticalCenter; text: on.t; font.pixelSize: 12; color: on.ici ? Etat.texte : Etat.doux }
        Rectangle { visible: on.point; x: 142; width: 6; height: 6; anchors.verticalCenter: parent.verticalCenter; color: Etat.orange }
        MouseArea { id: oz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: on.clic() } }
    Column { y: 14
        Onglet { visible: p.avance; g: "\uf060"; t: "Réglages"; onClic: Etat.page = "reglages" }
        Repeater { model: p.avance ? av.onglets : p.onglets
            Onglet { required property var modelData; g: modelData.g; t: modelData.t; ici: Etat.page === modelData.id; onClic: Etat.page = modelData.id
                point: modelData.id === "notifications" && Etat.notifs.values.length > 0 || modelData.id === "claude" && Claude.signes.length > 0 } } }
    Onglet { anchors { bottom: parent.bottom; bottomMargin: 14 } g: "\uf011"; t: "Session"; ici: Etat.page === "session"; onClic: Etat.page = "session" }
    Rectangle { x: 159; width: 1; height: parent.height; color: Etat.trait }
    Txt { x: 180; y: 18; text: p.courant.t; font { pixelSize: 20; weight: Font.DemiBold } }

    // Une seule page chargée, et seulement quand le panneau est ouvert.
    Rectangle { visible: fl.interactive; x: 812; width: 3; color: Etat.trait; height: Math.max(20, fl.height * fl.visibleArea.heightRatio); y: fl.y + (fl.height - height) * fl.contentY / Math.max(1, fl.contentHeight - fl.height) }
    Flickable { id: fl; x: 180; y: 60; width: 624; height: p.height - 72; contentHeight: vue.item ? vue.item.implicitHeight : 0; clip: true
        interactive: contentHeight > height + 8; boundsBehavior: Flickable.StopAtBounds; onContentHeightChanged: contentY = 0
    Loader { id: vue; active: p.actif; width: 620; sourceComponent: p.courant.c
        onLoaded: apparition.restart()
        NumberAnimation { id: apparition; target: vue; property: "opacity"; from: 0; to: 1; duration: 180 } } }

    component Vide: Column { property alias g: vi.text; property alias t: vt.text; width: 620; spacing: 8; topPadding: 22; bottomPadding: 22
        Ico { id: vi; width: 620; font.pixelSize: 24; color: "#526273" }
        Txt { id: vt; width: 620; horizontalAlignment: Text.AlignHCenter; color: Etat.doux } }

    Component { id: musique
        Item { implicitHeight: 124
            readonly property var l: Etat.lecteur
            Vide { visible: !parent.l; g: "\uf001"; t: "Rien en lecture" }
            Item { visible: parent.l !== null; anchors.fill: parent
                readonly property var l: parent.l
                id: mu
                Timer { running: Etat.joue; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: { if (mu.l) pos.valeur = mu.l.length > 0 ? mu.l.position / mu.l.length : 0; tps.sec = mu.l ? mu.l.position : 0; } }
                Pochette { width: 124; height: 124; rayon: 3 }
                Column { x: 144; width: 476; spacing: 3
                    Txt { text: mu.l ? mu.l.identity.toUpperCase() : ""; color: Etat.doux; font.pixelSize: 10 }
                    Txt { width: parent.width; text: mu.l ? mu.l.trackTitle || "Sans titre" : ""; font.pixelSize: 19; font.weight: Font.Bold }
                    Txt { width: parent.width; text: mu.l ? mu.l.trackArtist : ""; color: Etat.doux } }
                Row { x: 144; y: 62; spacing: 8
                    Bouton { width: 34; height: 34; radius: 17; anchors.verticalCenter: parent.verticalCenter; color: survole ? "#33414e" : "#25303b"; teinte: Etat.texte; glyphe: "\uf048"; taille: 12; onClic: mu.l.previous() }
                    Bouton { width: 42; height: 42; radius: 21; actif: true; glyphe: Etat.joue ? "\uf04c" : "\uf04b"; taille: 15; onClic: mu.l.togglePlaying() }
                    Bouton { width: 34; height: 34; radius: 17; anchors.verticalCenter: parent.verticalCenter; color: survole ? "#33414e" : "#25303b"; teinte: Etat.texte; glyphe: "\uf051"; taille: 12; onClic: mu.l.next() } }
                Ico { x: 316; y: 75; text: "\uf028"; color: Etat.doux; font.pixelSize: 13 }
                Curseur { x: 342; y: 74; width: 278; valeur: Etat.sortie && Etat.sortie.audio ? Etat.sortie.audio.volume : 0; onRegle: v => Etat.sortie.audio.volume = v }
                Curseur { id: pos; x: 144; y: 108; width: 396; teinte: Etat.accent; onRegle: v => { if (mu.l.canSeek) { mu.l.position = v * mu.l.length; valeur = v; } } }
                Txt { id: tps; property real sec: 0; function m(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
                    x: 548; y: 110; width: 72; horizontalAlignment: Text.AlignRight; color: Etat.doux; font.pixelSize: 11; text: mu.l ? m(sec) + " / " + m(mu.l.length) : "" } } } }

    Component { id: notifications
        Column { spacing: 8
            Row { spacing: 8
                Bouton { width: 150; glyphe: ""; color: Etat.nePasDeranger ? Etat.accent : Etat.carte; onClic: Etat.nePasDeranger = !Etat.nePasDeranger
                    Txt { anchors.centerIn: parent; text: "Ne pas déranger"; font.pixelSize: 12; color: Etat.nePasDeranger ? Etat.fond : Etat.texte } }
                Bouton { width: 110; glyphe: ""; color: survole ? Etat.survol : Etat.carte; visible: Etat.notifs.values.length > 0; onClic: Etat.notifs.values.slice().forEach(n => n.dismiss())
                    Txt { anchors.centerIn: parent; text: "Tout effacer"; font.pixelSize: 12 } } }
            Suivi {}
            Vide { visible: Etat.notifs.values.length === 0 && !Claude.suiviVu; g: "\uf0f3"; t: "Aucune notification" }
            ListView { width: 620; height: Math.min(300, contentHeight); clip: true; spacing: 6; visible: count > 0
                model: ScriptModel { values: Etat.notifs.values.slice().reverse() }
                delegate: Notif { width: 620; height: implicitHeight } } } }

    Component { id: sorties
        Column { spacing: 2
            Repeater { model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
                Ligne { required property var modelData; glyphe: /bluez/.test(modelData.name) ? "\uf025" : /hdmi/i.test(modelData.name) ? "\uf108" : "\uf028"
                    titre: modelData.description || modelData.name; actif: Etat.sortie === modelData; detail: actif ? "Active" : ""; onClic: Pipewire.preferredDefaultAudioSink = modelData } }
            Rectangle { width: 620; height: 1; color: Etat.trait }
            Repeater { model: Bluetooth.devices.values.filter(d => d.paired)
                Ligne { required property var modelData; glyphe: "\uf294"; titre: modelData.name; actif: modelData.connected
                    detail: modelData.connected ? "Connecté" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "") : "Connecter"
                    onClic: modelData.connected ? modelData.disconnect() : modelData.connect() } }
            Ligne { glyphe: "\uf294"; titre: "Ajouter un appareil Bluetooth"; onClic: Etat.page = "av-bluetooth" } } }

    Component { id: reglages
        Column { id: rg; spacing: 12
            readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
            readonly property var reseau: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
            Row { spacing: 8
                Tuile { g: "\uf1eb"; t: "Wi-Fi"; on: Networking.wifiEnabled; d: !on ? "Désactivé" : rg.reseau ? rg.reseau.name : "Non connecté"; onClic: Networking.wifiEnabled = !Networking.wifiEnabled; onDroit: Etat.page = "av-wifi" }
                Tuile { readonly property var a: Bluetooth.defaultAdapter; g: "\uf294"; t: "Bluetooth"; on: a !== null && a.enabled; d: { if (!on) return "Désactivé"; const c = Bluetooth.devices.values.find(x => x.connected); return c ? c.name : "Activé"; } onClic: if (a) a.enabled = !a.enabled; onDroit: Etat.page = "av-bluetooth" }
                Tuile { g: Etat.nePasDeranger ? "\uf1f6" : "\uf0f3"; t: "Ne pas déranger"; on: Etat.nePasDeranger; d: on ? "Activé" : "Désactivé"; onClic: Etat.nePasDeranger = !Etat.nePasDeranger } }
            Row { spacing: 14
                Ico { text: "\uf185"; width: 20; color: Etat.doux; anchors.verticalCenter: parent.verticalCenter }
                Curseur { id: lum; width: 540; valeur: { const m = Number(lmax.text()); return m > 0 ? Number(lval.text()) / m : 0; } onRegle: v => { valeur = v; reg.v = v; if (!reg.running) reg.start(); } }
                Txt { text: Math.round(lum.valeur * 100) + "%"; color: Etat.doux; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                FileView { id: lval; path: "/sys/class/backlight/intel_backlight/brightness"; blockLoading: true }
                FileView { id: lmax; path: "/sys/class/backlight/intel_backlight/max_brightness"; blockLoading: true }
                Timer { id: reg; property real v; interval: 60; onTriggered: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ile", "lumiere", String(Math.round(v * 100))]) } }
            Row { spacing: 8
                Tuile { g: "\uf2d2"; t: "Widgets du bureau"; on: Etat.reg.widgets; d: on ? "Affichés" : "Masqués"; onClic: Etat.reg.widgets = !Etat.reg.widgets }
                Tuile { g: "\uf06c"; t: "Animé sur batterie"; on: Etat.reg.animeBatterie; d: on ? "Fond et personnages" : "Non, économique"; onClic: Etat.reg.animeBatterie = !Etat.reg.animeBatterie }
                Tuile { g: "\uf186"; t: "Lumière de nuit"; on: Etat.nuitActive; d: on ? "Activée" : "Désactivée"; onClic: { if (Etat.nuitActive) { Etat.reg.nuit = false; Etat.reg.nuitAuto = false; } else Etat.reg.nuit = true; } } }
            Pastille { anchors.horizontalCenter: parent.horizontalCenter; texte: "Avancé"; glyphe: "\uf013"; onClic: Etat.page = "av-wifi" } } }

    Component { id: volume
        Column { id: vo; spacing: 10
            readonly property var flux: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
            PwObjectTracker { objects: vo.flux.concat(Pipewire.defaultAudioSource ? [Pipewire.defaultAudioSource] : []) }
            component Piste: Row { id: pi; property var noeud; property string nom; property string g; spacing: 12; height: 32; visible: noeud !== null && noeud.audio !== null
                Bouton { anchors.verticalCenter: parent.verticalCenter; glyphe: pi.g; teinte: pi.noeud && pi.noeud.audio && pi.noeud.audio.muted ? "#ff6b6b" : Etat.doux; onClic: pi.noeud.audio.muted = !pi.noeud.audio.muted }
                Txt { width: 170; text: pi.nom; anchors.verticalCenter: parent.verticalCenter }
                Curseur { width: 340; anchors.verticalCenter: parent.verticalCenter; valeur: pi.noeud && pi.noeud.audio ? pi.noeud.audio.volume : 0; onRegle: v => pi.noeud.audio.volume = v }
                Txt { anchors.verticalCenter: parent.verticalCenter; color: Etat.doux; font.pixelSize: 11; text: pi.noeud && pi.noeud.audio ? Math.round(pi.noeud.audio.volume * 100) + "%" : "" } }
            Piste { noeud: Etat.sortie; nom: "Volume général"; g: "\uf028" }
            Piste { noeud: Pipewire.defaultAudioSource; nom: "Micro"; g: noeud && noeud.audio && noeud.audio.muted ? "\uf131" : "\uf130" }
            Rectangle { width: 620; height: 1; color: Etat.trait; visible: vo.flux.length > 0 }
            Repeater { model: vo.flux
                Piste { required property var modelData; noeud: modelData; g: "\uf001"; nom: modelData.properties["application.name"] || modelData.description || modelData.name } } } }

    Component { id: applis
        Column { id: ap; spacing: 10
            property alias texte: champ.text
            property bool tout: false   // œil : montre aussi les applis masquées
            readonly property var res: { const q = champ.text.toLowerCase();
                return DesktopEntries.applications.values.filter(a => !a.noDisplay && (ap.tout || !Etat.reg.masquees.includes(a.id)) && (q === "" || (a.name + " " + a.genericName + " " + a.keywords.join(" ")).toLowerCase().includes(q)))
                    .sort((a, b) => (b.name.toLowerCase().startsWith(q) - a.name.toLowerCase().startsWith(q)) || a.name.localeCompare(b.name)); }
            function va(a) { if (a) { Etat.ouvert = false; Etat.lancer(a); } }
            Rectangle { width: 620; height: 36; radius: 3; color: Etat.carte
                Ico { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\uf002"; color: Etat.doux; font.pixelSize: 13 }
                TextInput { id: champ; x: 40; width: 530; anchors.verticalCenter: parent.verticalCenter; color: Etat.texte; font { family: "Roboto"; pixelSize: 14 } selectionColor: Etat.accent; clip: true
                    Component.onCompleted: forceActiveFocus(); onAccepted: ap.va(ap.res[0]); Keys.onEscapePressed: Etat.ouvert = false
                    Txt { visible: champ.text === ""; text: ap.tout ? "Clic du milieu sur une appli : la masquer ou la remettre" : "Rechercher parmi " + ap.res.length + " applis"; color: "#6b7b8b"; font.pixelSize: 14 } }
                Bouton { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } glyphe: ap.tout ? "\uf06e" : "\uf070"; teinte: ap.tout ? Etat.accent : Etat.doux; onClic: ap.tout = !ap.tout } }
            GridView { id: ga; width: 620; height: 270; clip: true; cellWidth: 103; cellHeight: 90; model: ScriptModel { values: ap.res }
                Rectangle { parent: ga; visible: ga.contentHeight > ga.height; x: 616; width: 4; radius: 2; color: Etat.accent; opacity: .8; height: Math.max(30, ga.height * ga.visibleArea.heightRatio); y: ga.visibleArea.yPosition * ga.height }
                delegate: Item { id: ca; required property var modelData; width: 103; height: 90; opacity: Etat.reg.masquees.includes(modelData.id) ? .4 : 1
                    Rectangle { anchors { fill: parent; margins: 3 } radius: 3; color: cz.containsMouse ? Etat.survol : "transparent" }
                    Image { anchors.horizontalCenter: parent.horizontalCenter; y: 12; width: 38; height: 38; sourceSize: Qt.size(76, 76); asynchronous: true; source: Etat.icone(ca.modelData.icon) }
                    Txt { x: 8; y: 60; width: 87; horizontalAlignment: Text.AlignHCenter; text: ca.modelData.name; font.pixelSize: 11 }
                    MouseArea { id: cz; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton; cursorShape: Qt.PointingHandCursor; onClicked: m => m.button === Qt.MiddleButton ? Etat.masquer(ca.modelData.id) : m.button === Qt.RightButton ? Etat.epingler(ca.modelData.id) : ap.va(ca.modelData) }
                    Ico { visible: Etat.reg.epingles.includes(ca.modelData.id); x: 82; y: 8; text: "\uf08d"; font.pixelSize: 9; color: Etat.accent } } } } }

    Component { id: copies
        Column { id: co; spacing: 2; property var liste: []
            Process { running: true; command: ["cliphist", "list"]; stdout: StdioCollector { onStreamFinished: co.liste = text.split("\n").filter(x => x).slice(0, 9) } }
            Vide { visible: co.liste.length === 0; g: "\uf0ea"; t: "Presse-papiers vide" }
            Repeater { model: co.liste
                Ligne { required property string modelData; readonly property string txt: modelData.slice(modelData.indexOf("\t") + 1); readonly property bool img: txt.startsWith("[[ binary")
                    glyphe: img ? "\uf03e" : "\uf0f6"; titre: img ? "Image" : txt.replace(/\s+/g, " ").trim(); detail: img ? txt.replace(/[\[\]]|binary data/g, "").trim() : ""
                    onClic: { Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", modelData]); Etat.ouvert = false; } } } } }

    Component { id: dossiers
        Grid { columns: 3; spacing: 8
            readonly property string h: Quickshell.env("HOME")
            id: ds
            Repeater { model: [["\uf015", "Dossier personnel", ""], ["\uf108", "Bureau", "/Desktop"], ["\uf019", "Téléchargements", "/Downloads"], ["\uf0f6", "Documents", "/Documents"], ["\uf03e", "Images", "/Pictures"], ["\uf001", "Musique", "/Music"], ["\uf03d", "Vidéos", "/Videos"], ["\uf11b", "Jeux", "/Desktop/Jeux"]]
                Tuile { required property var modelData; g: modelData[0]; t: modelData[1]; d: "~" + modelData[2]; onClic: { Etat.executer("nemo " + Etat.fini(ds.h + modelData[2])); Etat.ouvert = false; } } } } }

    Component { id: couleurs
        Column { id: cl; spacing: 14
            readonly property color ac: Etat.accent
            property real teinte: 0; property real vif: 0
            function lire() { if (ac.hslHue >= 0) teinte = ac.hslHue; vif = ac.hslSaturation; }
            // Jamais trop sombre : l'accent doit rester lisible sur le noir
            function choisir(c) { const l = Math.max(c.hslLightness, .5); Etat.reg.accent = "" + Qt.hsla(Math.max(0, c.hslHue), c.hslSaturation, l, 1); }
            Component.onCompleted: lire()
            Connections { target: Etat; function onAccentChanged() { if (!gt.pressed && !gv.pressed) cl.lire(); } }
            Grid { columns: 9; columnSpacing: 14; rowSpacing: 12
                Repeater { model: ["#4fc3a1", "#6aa5f0", "#5ad1c8", "#7bd88f", "#f5c542", "#ff9f5a", "#ff7a90", "#f28bd0", "#e8e8e6",
                                   "#8f5bff", "#3d8bff", "#19c8e8", "#22d37a", "#b6e33a", "#ff7a1a", "#ff4d5e", "#ff4fb8", "#9aa4b8",
                                   "#d3bff9", "#b9d0ff", "#a8e8e2", "#b9ecc3", "#f7e08e", "#ffc9a1", "#ffb3bf", "#f8c1e6", "#d9b98c"]
                    Rectangle { required property string modelData; width: 40; height: 40; radius: 3; color: modelData; border { width: Etat.reg.accent === modelData ? 3 : 0; color: Etat.texte }
                        scale: cz.containsMouse ? 1.1 : 1; Behavior on scale { NumberAnimation { duration: 100 } }
                        MouseArea { id: cz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Etat.reg.accent = parent.modelData } } } }
            // Couleur au choix : teinte, vivacité, ou code
            Row { spacing: 18
                Column { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                    Reglette { id: gt; v: cl.teinte; onRegle: v => { cl.teinte = v; if (cl.vif < .15) cl.vif = .8; Etat.reg.accent = "" + Qt.hsla(Math.min(v, .999), cl.vif, .7, 1); }
                        degrade: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#ff6666" } GradientStop { position: .167; color: "#ffff66" } GradientStop { position: .333; color: "#66ff66" } GradientStop { position: .5; color: "#66ffff" }
                            GradientStop { position: .667; color: "#6666ff" } GradientStop { position: .833; color: "#ff66ff" } GradientStop { position: 1; color: "#ff6666" } } }
                    Reglette { id: gv; v: cl.vif; onRegle: v => { cl.vif = v; Etat.reg.accent = "" + Qt.hsla(Math.min(cl.teinte, .999), v, .7, 1); }
                        degrade: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#b3b3b3" } GradientStop { position: 1; color: Qt.hsla(Math.min(cl.teinte, .999), 1, .7, 1) } } } }
                Rectangle { width: 114; height: 36; radius: 3; color: Etat.carte; border { width: code.activeFocus ? 1 : 0; color: Etat.accent } anchors.verticalCenter: parent.verticalCenter
                    TextInput { id: code; anchors.fill: parent; horizontalAlignment: TextInput.AlignHCenter; verticalAlignment: TextInput.AlignVCenter; color: Etat.texte; selectionColor: Etat.accent; selectByMouse: true; maximumLength: 7
                        font { family: "Roboto"; pixelSize: 14 } validator: RegularExpressionValidator { regularExpression: /#?[0-9a-fA-F]{6}/ }
                        text: Etat.reg.accent; onActiveFocusChanged: if (activeFocus) selectAll()
                        onAccepted: { cl.choisir(Qt.color("#" + text.replace("#", ""))); focus = false; text = Qt.binding(() => Etat.reg.accent); } } } }
            Txt { text: "Barre, contours des fenêtres, applis et écran de verrouillage. Tu peux aussi écrire un code, puis Entrée."; color: "#6b7b8b"; font.pixelSize: 11 } } }

    Component { id: capture
        Grid { columns: 3; spacing: 8
            function faire(c) { Etat.ouvert = false; Etat.executer("sh -c " + Etat.fini("sleep 0.6; " + c)); }
            id: cp
            Tuile { g: "\uf125"; t: "Zone à copier"; d: "Dans le presse-papiers"; onClic: cp.faire('grim -g "$(slurp -d)" - | wl-copy') }
            Tuile { g: "\uf0c7"; t: "Zone à enregistrer"; d: "~/Pictures"; onClic: cp.faire('grim -g "$(slurp -d)" "$HOME/Pictures/capture-$(date +%F-%H%M%S).png" && notify-send -a Capture "Capture enregistrée" "Dans le dossier Pictures"') }
            Tuile { g: "\uf108"; t: "Écran entier"; d: "~/Pictures"; onClic: cp.faire('grim "$HOME/Pictures/capture-$(date +%F-%H%M%S).png" && notify-send -a Capture "Capture enregistrée" "Dans le dossier Pictures"') }
            Tuile { g: "\uf03d"; t: Etat.enregistre ? "Arrêter la vidéo" : "Filmer l'écran"; on: Etat.enregistre; d: on ? Etat.duree(Etat.dureeEnr) : "~/Videos"; onClic: Etat.enregistrer(false) }
            Tuile { visible: !Etat.enregistre; g: "\uf125"; t: "Filmer une zone"; d: "~/Videos"; onClic: Etat.enregistrer(true) } } }

    Component { id: horloge
        Row { id: ho; spacing: 30; property int decal: 0
            readonly property date mois: new Date(hh.date.getFullYear(), hh.date.getMonth() + decal, 1)
            readonly property var fr: Qt.locale("fr_FR")
            SystemClock { id: hh; precision: SystemClock.Minutes }
            Column { width: 250; topPadding: 14
                Txt { text: Qt.formatTime(hh.date, "HH:mm"); font.pixelSize: 62; font.weight: Font.Bold }
                Txt { text: hh.date.toLocaleDateString(ho.fr, "dddd d MMMM yyyy"); color: Etat.accent; font.pixelSize: 15 }
                Item { width: 1; height: 12 }
                Txt { text: Etat.minuteur > 0 ? "Minuteur : " + Etat.duree(Etat.minuteur) : "Minuteur"; color: Etat.minuteur > 0 ? Etat.orange : Etat.doux; font.pixelSize: 11 }
                Row { spacing: 6; topPadding: 5
                    Repeater { model: [5, 15, 25, 60]
                        Bouton { required property int modelData; visible: Etat.minuteur === 0; width: 48; height: 26; color: survole ? Etat.survol : Etat.carte; onClic: Etat.minuteur = modelData * 60
                            Txt { anchors.centerIn: parent; text: parent.modelData + " min"; font.pixelSize: 11 } } }
                    Bouton { visible: Etat.minuteur > 0; width: 80; height: 26; color: survole ? Etat.survol : Etat.carte; onClic: Etat.minuteur = 0; Txt { anchors.centerIn: parent; text: "Arrêter"; font.pixelSize: 11 } } } }
            Column { spacing: 6
                Row { Bouton { glyphe: "\uf053"; taille: 11; onClic: ho.decal-- }
                    Txt { width: 280; height: 30; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: ho.mois.toLocaleDateString(ho.fr, "MMMM yyyy"); font.weight: Font.DemiBold }
                    Bouton { glyphe: "\uf054"; taille: 11; onClic: ho.decal++ } }
                Grid { columns: 7
                    Repeater { model: ["L", "M", "M", "J", "V", "S", "D"]; Txt { required property string modelData; width: 48; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Etat.doux; font.pixelSize: 11 } }
                    Repeater { model: 42
                        Rectangle { required property int index; readonly property date j: new Date(ho.mois.getFullYear(), ho.mois.getMonth(), 1 - (ho.mois.getDay() + 6) % 7 + index)
                            readonly property bool auj: j.toDateString() === hh.date.toDateString(); width: 48; height: 27; radius: 3; color: auj ? Etat.accent : "transparent"
                            Txt { anchors.centerIn: parent; text: parent.j.getDate(); font.pixelSize: 12; color: parent.auj ? Etat.fond : parent.j.getMonth() === ho.mois.getMonth() ? Etat.texte : "#526273" } } } } } } }

    // Aperçu de Claude : lu dans l'historique local, il marche aussi quand l'accès à distance est coupé
    Component { id: claude
        Column { id: cl; spacing: 10
            Component.onCompleted: Claude.lecteurs++
            Component.onDestruction: Claude.lecteurs--
            Rectangle { width: 620; height: 58; radius: 3; color: Claude.distance ? "#1f3327" : Etat.carte
                Rectangle { x: 16; width: 10; height: 10; radius: 5; anchors.verticalCenter: parent.verticalCenter; color: Claude.attente ? Etat.orange : Claude.distance ? "#7bd88f" : "#6b6e75" }
                Column { x: 40; width: 330; anchors.verticalCenter: parent.verticalCenter
                    Txt { width: parent.width; font.weight: Font.DemiBold; text: Claude.attente ? "Un instant…" : Claude.distance ? "Claude a la main sur ce PC" : "Accès coupé" }
                    Txt { width: parent.width; font.pixelSize: 11; color: Claude.souci && !Claude.distance ? "#ff8a8a" : Etat.doux; text: Claude.distance ? "Jusqu'à ce que tu le coupes ou fermes ta session" : Claude.souci ? "Échec : " + Claude.souci : "Claude ne peut rien faire ici sans ton clic" } }
                Row { spacing: 6; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Pastille { texte: "Projet"; glyphe: "\uf08e"; color: Etat.survol; onClic: Claude.voir(Claude.projet) }
                    Pastille { enabled: !Claude.attente; actif: !Claude.distance; texte: Claude.distance ? "Couper l'accès" : "Donner l'accès"; onClic: Claude.distance ? Claude.couper() : Claude.donner() } } }
            Repeater { model: Claude.signes
                Rectangle { required property var modelData; width: 620; height: sg.implicitHeight + 20; radius: 3; color: "#3a2a22"
                    Txt { id: sg; x: 14; y: 10; width: 390; wrapMode: Text.Wrap; maximumLineCount: 4; text: modelData.texte }
                    Row { spacing: 6; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        Pastille { texte: "Répondre"; actif: true; onClic: Claude.repondre(modelData.id) }
                        Pastille { texte: "Masquer"; onClic: Claude.masquer(modelData.id) } } } }
            Suivi {}
            Vide { visible: Claude.fils.length === 0; g: "\uf075"; t: "Aucun fil récent sur ce PC" }
            Repeater { model: Claude.fils
                Rectangle { id: fi; required property var modelData; width: 620; height: fc.implicitHeight + 22; radius: 3; color: Etat.carte
                    Column { id: fc; x: 14; y: 11; width: 592; spacing: 4
                        Item { width: 592; height: 28
                            Txt { width: 440; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; text: fi.modelData.titre }
                            Pastille { anchors.right: parent.right; texte: "Ouvrir le fil"; onClic: Claude.voir(fi.modelData.url) } }
                        Txt { width: 592; font.pixelSize: 11; color: fi.modelData.etat === "busy" ? Etat.accent : Etat.doux
                            text: (fi.modelData.etat === "busy" ? "Au travail : " + fi.modelData.action : "Dernière activité " + fi.modelData.heure) }
                        Repeater { model: fi.modelData.etapes
                            Txt { required property string modelData; width: 592; font.pixelSize: 12; text: modelData; color: modelData[0] === "✓" ? Etat.doux : modelData[0] === "✱" ? Etat.accent : Etat.texte } }
                        Txt { width: 592; topPadding: 4; wrapMode: Text.Wrap; maximumLineCount: 4; font.pixelSize: 12; color: Etat.doux; text: fi.modelData.message } } } } } }

    Component { id: systeme
        Column { id: sy; spacing: 13
            function deg(t) { return t > 0 ? " · " + t + " °C" : ""; }
            Component.onCompleted: Moniteur.lecteurs++
            Component.onDestruction: Moniteur.lecteurs--
            component Jauge: Row { id: ja; property string t; property string d; property real v; property color c; spacing: 14
                Txt { width: 90; text: ja.t; font.weight: Font.DemiBold }
                Rectangle { width: 362; height: 6; radius: 3; color: "#2b3743"; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { height: 6; radius: 3; color: ja.c; width: 362 * Math.max(0, Math.min(1, ja.v)); Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } } } }
                Txt { width: 140; horizontalAlignment: Text.AlignRight; text: ja.d; color: Etat.doux; font.pixelSize: 12 } }
            Jauge { t: "Processeur"; v: Moniteur.cpu; d: Math.round(Moniteur.cpu * 100) + "%" + sy.deg(Moniteur.temp); c: Etat.accent }
            Jauge { t: "Graphique"; v: Moniteur.gpu; d: Math.round(Moniteur.gpu * 100) + "%" + sy.deg(Moniteur.temp); c: "#5ad1c8" }
            Jauge { t: "Mémoire"; v: Moniteur.ram; d: Moniteur.ramt + sy.deg(Moniteur.tRam); c: "#7fa8ff" }
            Jauge { t: "Disque"; v: Moniteur.disque; d: Moniteur.disquet + sy.deg(Moniteur.tSsd); c: Etat.orange }
            Jauge { visible: Etat.batterie.isLaptopBattery; t: "Batterie"; v: Etat.batterie.percentage; c: "#7bd88f"
                function du(s) { return s >= 60 ? " · " + Math.floor(s / 3600) + " h " + String(Math.floor(s % 3600 / 60)).padStart(2, "0") : ""; }
                d: Math.round(Etat.batterie.percentage * 100) + "%" + (UPower.onBattery ? du(Etat.batterie.timeToEmpty) : du(Etat.batterie.timeToFull)) } } }

    Component { id: fond
        Column { id: fo; spacing: 10; property var liste: []
            Process { running: true; command: [Quickshell.env("HOME") + "/.local/bin/ile", "vignettes"]
                stdout: StdioCollector { onStreamFinished: fo.liste = text.split("\n").filter(x => x).map(x => x.split("\t")) } }
            GridView { width: 620; height: 276; clip: true; cellWidth: 155; cellHeight: 92; model: fo.liste
                delegate: Item { id: vg; required property var modelData; width: 155; height: 92
                    Rectangle { anchors { fill: parent; margins: 3 } radius: 3; color: Etat.carte; border { width: vz.containsMouse ? 2 : 0; color: Etat.accent } clip: true
                        Image { anchors { fill: parent; margins: 3 } asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 300; source: "file://" + vg.modelData[2].split("/").map(encodeURIComponent).join("/") }
                        Rectangle { visible: vg.modelData[0] === "v"; width: 44; height: 16; radius: 3; color: "#cc11171d"; x: 8; y: 8; Txt { anchors.centerIn: parent; text: "Animé"; font.pixelSize: 10; color: Etat.accent } } }
                    MouseArea { id: vz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ile", "fond", vg.modelData[1]]) } } }
            Txt { text: "Vidéos à ajouter dans ~/Pictures/Fonds-animes (mp4, webm, mkv, gif)"; color: "#6b7b8b"; font.pixelSize: 11 } } }

    Component { id: session
        Row { id: se; spacing: 8; property string arme: ""
            function va(nom, c, confirmer) { if (confirmer && arme !== nom) { arme = nom; return; } Etat.ouvert = false; Etat.executer(c); }
            Repeater { model: [["\uf023", "Verrouiller", Quickshell.env("HOME") + "/.local/bin/ile verrouille", false], ["\uf186", "Veille", Quickshell.env("HOME") + "/.local/bin/ile veille", false], ["\uf08b", "Quitter", Etat.quitter, true], ["\uf021", "Redémarrer", "systemctl reboot", true], ["\uf011", "Éteindre", "systemctl poweroff", true]]
                Rectangle { id: sb; required property var modelData; readonly property bool a: se.arme === modelData[1]; width: 117; height: 88; radius: 3; color: a ? "#5a2530" : sz.containsMouse ? Etat.survol : Etat.carte
                    Ico { anchors.horizontalCenter: parent.horizontalCenter; y: 20; font.pixelSize: 22; text: sb.modelData[0] }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; y: 56; text: sb.a ? "Confirmer ?" : sb.modelData[1]; font.pixelSize: 12 }
                    MouseArea { id: sz; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: se.va(sb.modelData[1], sb.modelData[2], sb.modelData[3]) } } } } }
}
