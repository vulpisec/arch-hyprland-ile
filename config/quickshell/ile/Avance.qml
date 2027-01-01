import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

// Réglages avancés : remplacent la colonne d'onglets quand on clique sur « Avancé ».
Item {
    id: r
    readonly property var onglets: [
        { id: "av-wifi", g: "\uf1eb", t: "Wi-Fi", c: wifi }, { id: "av-bluetooth", g: "\uf294", t: "Bluetooth", c: bt },
        { id: "av-son", g: "\uf028", t: "Son", c: son }, { id: "av-ecran", g: "\uf108", t: "Écrans", c: ecran },
        { id: "av-clavier", g: "\uf11c", t: "Clavier et souris", c: clavier }, { id: "av-fenetres", g: "\uf2d2", t: "Fenêtres", c: fenetres },
        { id: "av-barre", g: "\uf0c9", t: "Barre", c: barre }, { id: "av-energie", g: "\uf0e7", t: "Énergie", c: energie },
        { id: "av-raccourcis", g: "\uf059", t: "Raccourcis", c: raccourcis }, { id: "av-systeme", g: "\uf085", t: "Système", c: systeme }]

    component Titre: Txt { color: Etat.doux; font.pixelSize: 11; topPadding: 4 }
    component Bascule: Item { id: ba; property string t; property bool v; signal change(bool v); width: 620; height: 30
        Txt { anchors.verticalCenter: parent.verticalCenter; text: ba.t }
        Rectangle { anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 38; height: 22; radius: 3; color: ba.v ? Etat.accent : "#2b3743"
            Behavior on color { ColorAnimation { duration: 120 } }
            Rectangle { width: 16; height: 16; radius: 3; y: 3; x: ba.v ? 19 : 3; color: ba.v ? Etat.fond : Etat.doux; Behavior on x { NumberAnimation { duration: 120 } } } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ba.change(!ba.v) } }
    component Reglage: Item { id: re; property string t; property real v; property real min: 0; property real max: 1; property real pas: 1; property string unite: ""; property string zero: ""; property int dec: 0; signal change(real v); width: 620; height: 30
        property real local: v; onVChanged: local = v
        Txt { anchors.verticalCenter: parent.verticalCenter; width: 230; text: re.t }
        Curseur { x: 240; width: 290; anchors.verticalCenter: parent.verticalCenter; molette: false; teinte: Etat.accent; valeur: (re.local - re.min) / (re.max - re.min)
            onRegle: x => { re.local = Number((Math.round((re.min + x * (re.max - re.min)) / re.pas) * re.pas).toFixed(3)); att.restart(); } }
        Timer { id: att; interval: 180; onTriggered: re.change(re.local) }
        Txt { width: 80; anchors { right: parent.right; verticalCenter: parent.verticalCenter } horizontalAlignment: Text.AlignRight; color: Etat.doux; font.pixelSize: 12; text: re.local === 0 && re.zero ? re.zero : re.local.toFixed(re.dec) + re.unite } }
    component Choix: Item { id: ch; property string t; property var options: []; property var v; signal change(var v); width: 620; height: 34
        Txt { anchors.verticalCenter: parent.verticalCenter; text: ch.t }
        Row { anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
            Repeater { model: ch.options; Pastille { required property var modelData; texte: modelData[1]; actif: ch.v === modelData[0]; onClic: ch.change(modelData[0]) } } } }
    component Champ: Rectangle { id: cp; property alias texte: ti.text; property string indice; property bool secret: false; signal valide(string t); height: 32; radius: 3; color: "#0d1217"; border { width: 1; color: ti.activeFocus ? Etat.accent : "#2b3743" }
        function prendre() { ti.forceActiveFocus(); }
        TextInput { id: ti; x: 12; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; clip: true; color: Etat.texte; font { family: "Roboto"; pixelSize: 13 } echoMode: cp.secret ? TextInput.Password : TextInput.Normal
            onAccepted: cp.valide(text); Keys.onEscapePressed: Etat.ouvert = false
            Txt { visible: ti.text === ""; text: cp.indice; color: "#6b7b8b" } } }

    // ---------------------------------------------------------------- Wi-Fi
    Component { id: wifi
        Column { id: wf; spacing: 3
            readonly property var dev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
            property string choisi: ""
            property string etat: ""
            property string infos: ""
            readonly property bool occupe: choisi !== ""
            readonly property var reseaux: dev ? dev.networks.values.filter(n => n.name).sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
            Component.onCompleted: if (dev) dev.scannerEnabled = true
            Component.onDestruction: if (dev) dev.scannerEnabled = false
            Process { running: true; command: ["sh", "-c", "ip -4 -br addr show scope global | awk '$1 ~ /^(wl|en)/{print $3}' | head -1; ip route | awk '/^default/{print $3; exit}'"]
                stdout: StdioCollector { onStreamFinished: { const l = text.trim().split("\n"); wf.infos = l[0] ? "Adresse " + l[0].split("/")[0] + (l[1] ? " · box " + l[1] : "") : ""; } } }
            Bascule { t: "Wi-Fi"; v: Networking.wifiEnabled; onChange: v => Networking.wifiEnabled = v }
            Titre { visible: text !== ""; text: wf.etat || wf.infos }
            Repeater { model: ScriptModel { values: Networking.wifiEnabled ? wf.reseaux : []; objectProp: "name" }
                Column { id: re; required property var modelData; width: 620
                    readonly property bool ouvertN: wf.choisi === modelData.name
                    readonly property bool libre: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe
                    readonly property bool pro: [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192].includes(modelData.security)
                    Connections { target: re.modelData
                        function onConnectionFailed(raison) { wf.etat = raison === ConnectionFailReason.NoSecrets || raison === ConnectionFailReason.WifiAuthTimeout ? "Mot de passe refusé pour " + re.modelData.name : "Connexion à " + re.modelData.name + " impossible"; if (!re.libre) wf.choisi = re.modelData.name; }
                        function onConnectedChanged() { if (re.modelData.connected) { wf.etat = "Connecté à " + re.modelData.name; wf.choisi = ""; } } }
                    Ligne { glyphe: "\uf1eb"; titre: re.modelData.name; actif: re.modelData.connected
                        detail: (re.modelData.stateChanging ? "Connexion…" : re.modelData.connected ? "Connecté" : re.modelData.known ? "Enregistré" : re.libre ? "Ouvert" : "") + "   " + Math.round(re.modelData.signalStrength * 100) + "%"
                        onClic: { wf.etat = ""; wf.choisi = re.ouvertN ? "" : re.modelData.name; } }
                    Rectangle { visible: re.ouvertN; width: 620; height: 48; radius: 3; color: Etat.carte
                        Row { x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                            Txt { visible: re.pro && !re.modelData.known; height: 32; verticalAlignment: Text.AlignVCenter; text: "Réseau d'entreprise : non pris en charge ici"; color: Etat.doux }
                            Champ { id: cle; visible: !re.libre && !re.pro && !re.modelData.connected && !re.modelData.known; width: 300; secret: !voir.actif; indice: "Mot de passe du réseau"; onVisibleChanged: if (visible) prendre(); onValide: t => { if (t.length >= 8) { re.modelData.connectWithPsk(t); wf.etat = "Connexion à " + re.modelData.name + "…"; texte = ""; } else wf.etat = "Le mot de passe fait au moins 8 caractères"; } }
                            Bouton { id: voir; visible: cle.visible; glyphe: actif ? "\uf070" : "\uf06e"; onClic: actif = !actif }
                            Pastille { visible: !re.modelData.connected && !(re.pro && !re.modelData.known); actif: true; texte: "Se connecter"; onClic: { if (cle.visible) cle.valide(cle.texte); else { re.modelData.connect(); wf.etat = "Connexion à " + re.modelData.name + "…"; } } }
                            Pastille { visible: re.modelData.connected; texte: "Se déconnecter"; onClic: { re.modelData.disconnect(); wf.choisi = ""; } }
                            Pastille { id: ou; property bool sur: false; visible: re.modelData.known; texte: sur ? "Confirmer l'oubli ?" : "Oublier"; onClic: { if (!sur) { sur = true; return; } re.modelData.forget(); wf.choisi = ""; wf.etat = "Réseau oublié"; } } } } } }
            Titre { visible: Networking.wifiEnabled && wf.reseaux.length === 0; text: "Recherche des réseaux…" } } }

    // ---------------------------------------------------------------- Bluetooth
    Component { id: bt
        Column { id: bl; spacing: 3
            readonly property var a: Bluetooth.defaultAdapter
            property string etat: ""
            property string code: ""
            property string cible: ""
            property string choisi: ""
            readonly property bool occupe: cible !== "" || choisi !== ""
            readonly property var appareils: Bluetooth.devices.values.filter(d => d.paired || (d.name && !/^([0-9A-F]{2}[-:]){5}/i.test(d.name))).sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired) || x.name.localeCompare(y.name))
            Component.onDestruction: { if (a && a.discovering) a.discovering = false; }
            function appairer(d) { cible = d.address; etat = "Appairage avec " + d.name + "…"; code = ""; if (a.discovering) a.discovering = false; app.running = true; }
            function fin(t) { etat = t; code = ""; cible = ""; app.write("quit\n"); }
            Process { id: app; command: ["bluetoothctl", "--agent", "KeyboardDisplay"]; stdinEnabled: true
                onStarted: demarre.restart()
                stdout: SplitParser { splitMarker: ""; onRead: brut => { const l = brut.replace(/\x1b\[[0-9;?]*[A-Za-z]/g, ""); let m;
                    if ((m = l.match(/Confirm passkey (\d+)/))) { bl.code = m[1]; bl.etat = "Ce code est-il affiché sur l'appareil ?"; }
                    else if ((m = l.match(/(?:Passkey|PIN code): (\d+)/))) { bl.code = ""; bl.etat = "Tape " + m[1] + " puis Entrée sur l'appareil"; }
                    else if (/Accept pairing/.test(l)) app.write("yes\n");
                    if (/Pairing successful/.test(l)) { app.write("trust " + bl.cible + "\nconnect " + bl.cible + "\n"); bl.etat = "Appairé, connexion…"; finir.restart(); }
                    else if ((m = l.match(/Failed to pair: org\.bluez\.Error\.(\w+)/))) bl.fin(m[1] === "AlreadyExists" ? "Déjà appairé" : "Appairage refusé : mets l'appareil en mode appairage");
                    else if (/Device \S+ not available/.test(l)) bl.fin("Appareil introuvable : relance la recherche"); } }
                onExited: { if (bl.cible) { bl.cible = ""; bl.code = ""; } } }
            Timer { id: demarre; interval: 700; onTriggered: { app.write("pair " + bl.cible + "\n"); trop.restart(); } }
            Timer { id: finir; interval: 5000; onTriggered: bl.fin("Appareil ajouté") }
            Timer { id: trop; interval: 45000; onTriggered: if (bl.cible) bl.fin("Pas de réponse de l'appareil") }
            Bascule { t: "Bluetooth"; v: bl.a !== null && bl.a.enabled; onChange: v => { if (bl.a) bl.a.enabled = v; } }
            Bascule { visible: bl.a !== null && bl.a.enabled; t: "Visible par les autres appareils"; v: bl.a !== null && bl.a.discoverable; onChange: v => bl.a.discoverable = v }
            Row { visible: bl.a !== null && bl.a.enabled; spacing: 10
                Pastille { glyphe: "\uf002"; actif: bl.a !== null && bl.a.discovering; texte: actif ? "Recherche en cours…" : "Chercher un appareil"; onClic: bl.a.discovering = !bl.a.discovering }
                Txt { height: 28; verticalAlignment: Text.AlignVCenter; text: bl.etat; color: Etat.doux; font.pixelSize: 12 }
                Txt { visible: bl.code !== ""; height: 28; verticalAlignment: Text.AlignVCenter; text: bl.code; font.weight: Font.Bold; font.pixelSize: 17; color: Etat.accent }
                Pastille { visible: bl.code !== ""; texte: "Oui"; actif: true; onClic: { app.write("yes\n"); bl.code = ""; bl.etat = "Appairage…"; } }
                Pastille { visible: bl.code !== ""; texte: "Non"; onClic: { app.write("no\n"); bl.fin("Annulé"); } } }
            Repeater { model: ScriptModel { values: bl.a && bl.a.enabled ? bl.appareils : []; objectProp: "address" }
                Column { id: ap; required property var modelData; width: 620
                    Ligne { glyphe: "\uf294"; titre: ap.modelData.name; actif: ap.modelData.connected
                        detail: ap.modelData.state === BluetoothDeviceState.Connecting ? "Connexion…" : ap.modelData.connected ? "Connecté" + (ap.modelData.batteryAvailable ? " · " + Math.round(ap.modelData.battery * 100) + "%" : "") : ap.modelData.paired ? "Enregistré" : "Nouveau"
                        onClic: bl.choisi = bl.choisi === ap.modelData.address ? "" : ap.modelData.address }
                    Row { visible: bl.choisi === ap.modelData.address; x: 40; height: 38; spacing: 8
                        Pastille { visible: !ap.modelData.paired; actif: true; texte: "Appairer"; enabled: bl.cible === ""; onClic: bl.appairer(ap.modelData) }
                        Pastille { visible: ap.modelData.paired; actif: true; texte: ap.modelData.connected ? "Déconnecter" : "Connecter"; onClic: ap.modelData.connected ? ap.modelData.disconnect() : ap.modelData.connect() }
                        Pastille { property bool sur: false; visible: ap.modelData.paired; texte: sur ? "Confirmer l'oubli ?" : "Oublier"; onClic: { if (!sur) { sur = true; return; } bl.choisi = ""; ap.modelData.forget(); } } } } } } }

    // ---------------------------------------------------------------- Son
    Component { id: son
        Column { id: so; spacing: 4
            readonly property var sorties: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
            readonly property var entrees: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
            readonly property var flux: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
            PwObjectTracker { objects: so.sorties.concat(so.entrees, so.flux) }
            component Piste: Item { id: pi; property var n; property bool choisi; property bool choisissable: true; property string nom: n.description || n.name; signal choisir(); width: 620; height: 34
                Rectangle { anchors.fill: parent; radius: 3; color: pi.choisi ? Etat.carte : "transparent" }
                MouseArea { width: 300; height: 34; enabled: pi.choisissable; cursorShape: Qt.PointingHandCursor; onClicked: pi.choisir() }
                Ico { visible: pi.choisissable; x: 10; anchors.verticalCenter: parent.verticalCenter; text: pi.choisi ? "\uf192" : "\uf10c"; font.pixelSize: 13; color: pi.choisi ? Etat.accent : Etat.doux }
                Txt { x: 34; width: 262; anchors.verticalCenter: parent.verticalCenter; text: pi.nom }
                Bouton { x: 304; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; glyphe: pi.n.audio && pi.n.audio.muted ? "\uf026" : "\uf028"; teinte: pi.n.audio && pi.n.audio.muted ? "#ff6b6b" : Etat.doux; onClic: pi.n.audio.muted = !pi.n.audio.muted }
                Curseur { x: 342; width: 220; molette: false; anchors.verticalCenter: parent.verticalCenter; valeur: pi.n.audio ? pi.n.audio.volume : 0; onRegle: v => pi.n.audio.volume = v }
                Txt { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } color: Etat.doux; font.pixelSize: 11; text: pi.n.audio ? Math.round(pi.n.audio.volume * 100) + "%" : "" } }
            Titre { text: "Sortie" }
            Repeater { model: so.sorties; Piste { required property var modelData; n: modelData; choisi: Pipewire.defaultAudioSink === modelData; onChoisir: Pipewire.preferredDefaultAudioSink = modelData } }
            Titre { text: "Micro" }
            Repeater { model: so.entrees; Piste { required property var modelData; n: modelData; choisi: Pipewire.defaultAudioSource === modelData; onChoisir: Pipewire.preferredDefaultAudioSource = modelData } }
            Titre { visible: so.entrees.length === 0; text: "Aucun micro détecté" }
            Titre { visible: so.flux.length > 0; text: "Applis en lecture" }
            Repeater { model: so.flux; Piste { required property var modelData; n: modelData; choisissable: false; nom: modelData.properties["application.name"] || modelData.description || modelData.name } } } }

    // ---------------------------------------------------------------- Écrans
    Component { id: ecran
        Column { id: ec; spacing: 6; property var liste: []
            readonly property bool occupe: Etat.confirme > 0
            Process { id: lire; running: true; command: ["hyprctl", "monitors", "all", "-j"]; stdout: StdioCollector { onStreamFinished: { try { ec.liste = JSON.parse(text); } catch (x) {} } } }
            Connections { target: Etat; function onConfirmeChanged() { relire.restart(); } }
            Timer { id: relire; interval: 700; onTriggered: lire.running = true }
            readonly property var base: liste.find(m => m.name.startsWith("eDP")) ?? liste[0] ?? { x: 0, y: 0, scale: 1, width: 1, height: 1, transform: 0, name: "" }
            function cle(m) { return m.name.startsWith("eDP") ? m.name : m.make ? "desc:" + m.description : m.name; }
            function actuel(m) { return { mode: m.width + "x" + m.height + "@" + m.refreshRate.toFixed(2), pos: m.x + "x" + m.y, scale: Math.round(m.scale * 100) / 100, rot: m.transform, off: m.disabled, copie: m.mirrorOf !== "none" ? "eDP-1" : "" }; }
            function changer(m, o) { Etat.reglerEcran(cle(m), Object.assign(actuel(m), o)); }
            function place(m, ou) { const b = base, L = x => (x.transform % 2 ? x.height : x.width) / x.scale, H = x => (x.transform % 2 ? x.width : x.height) / x.scale;
                changer(m, ou === "copie" ? { copie: b.name } : { copie: "", pos: Math.round(ou === "g" ? b.x - L(m) : ou === "d" ? b.x + L(b) : b.x) + "x" + Math.round(ou === "h" ? b.y - H(m) : ou === "b" ? b.y + H(b) : b.y) }); }
            Rectangle { visible: Etat.confirme > 0; width: 620; height: 44; radius: 3; color: "#1d4a42"
                Txt { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Garder cet affichage ? Retour dans " + Etat.confirme + " s" }
                Row { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } spacing: 6
                    Pastille { texte: "Annuler"; onClic: Etat.annulerEcrans() } Pastille { texte: "Garder"; actif: true; onClic: Etat.garderEcrans() } } }
            Repeater { model: ec.liste
                Column { id: mo; required property var modelData; width: 620; spacing: 0
                    readonly property var m: modelData
                    readonly property bool interne: m.name.startsWith("eDP")
                    Titre { text: (mo.interne ? "Écran du portable" : mo.m.description || mo.m.name) + " · " + mo.m.width + "×" + mo.m.height + " à " + Math.round(mo.m.refreshRate) + " Hz" }
                    Choix { visible: ec.liste.length > 1; t: "Utiliser cet écran"; options: [[false, "Oui"], [true, "Non"]]; v: mo.m.disabled; onChange: v => { if (!v || ec.liste.filter(x => !x.disabled).length > 1) ec.changer(mo.m, { off: v }); } }
                    Choix { visible: !mo.m.disabled; t: "Taille de l'affichage"; v: Math.round(mo.m.scale * 100) / 100; options: [[1, "100%"], [1.2, "120%"], [1.25, "125%"], [1.5, "150%"], [2, "200%"]]; onChange: v => ec.changer(mo.m, { scale: v }) }
                    Item { visible: !mo.m.disabled; width: 620; height: fm.height + 6
                        Txt { y: 8; text: "Résolution" }
                        Flow { id: fm; anchors.right: parent.right; width: 470; spacing: 6; layoutDirection: Qt.RightToLeft
                            Repeater { model: [...new Set(mo.m.availableModes)].slice(0, 8); Pastille { required property string modelData; readonly property var q: modelData.replace("Hz", "").split("@"); texte: q[0].replace("x", "×") + " · " + Math.round(q[1]) + " Hz"; actif: q[0] === mo.m.width + "x" + mo.m.height && Math.abs(q[1] - mo.m.refreshRate) < .5; onClic: ec.changer(mo.m, { mode: q[0] + "@" + q[1] }) } } } }
                    Choix { visible: !mo.m.disabled; t: "Rotation"; v: mo.m.transform; options: [[0, "Normale"], [1, "90°"], [2, "180°"], [3, "270°"]]; onChange: v => ec.changer(mo.m, { rot: v }) }
                    Choix { visible: !mo.interne && !mo.m.disabled && ec.liste.length > 1; t: "Position par rapport au portable"; v: mo.m.mirrorOf !== "none" ? "copie" : mo.m.x < ec.base.x ? "g" : mo.m.x > ec.base.x ? "d" : mo.m.y < ec.base.y ? "h" : "b"; options: [["g", "Gauche"], ["d", "Droite"], ["h", "Dessus"], ["b", "Dessous"], ["copie", "Copie"]]; onChange: v => ec.place(mo.m, v) } } }
            Titre { text: "Lumière de nuit" }
            Bascule { t: "Activer maintenant"; v: Etat.reg.nuit; onChange: v => Etat.reg.nuit = v }
            Bascule { t: "Activer de 21 h à 7 h"; v: Etat.reg.nuitAuto; onChange: v => Etat.reg.nuitAuto = v }
            Reglage { t: "Chaleur"; min: 2500; max: 6000; pas: 100; unite: " K"; v: Etat.reg.nuitT; onChange: v => Etat.reg.nuitT = v } } }

    // ---------------------------------------------------------------- Clavier et souris
    Component { id: clavier
        Column { spacing: 2
            Titre { text: "Clavier" }
            Choix { t: "Disposition"; v: Etat.h("clavier"); options: [["fr", "France"], ["be", "Belgique"], ["ch", "Suisse"], ["ca", "Canada"], ["us", "États-Unis"]]; onChange: v => Etat.regler("clavier", v) }
            Bascule { t: "Pavé numérique activé au démarrage"; v: Etat.h("vnum"); onChange: v => Etat.regler("vnum", v) }
            Reglage { t: "Vitesse de répétition"; min: 10; max: 60; pas: 5; unite: " /s"; v: Etat.h("rep"); onChange: v => Etat.regler("rep", v) }
            Reglage { t: "Délai avant répétition"; min: 200; max: 1000; pas: 50; unite: " ms"; v: Etat.h("delai"); onChange: v => Etat.regler("delai", v) }
            Titre { text: "Souris et pavé tactile" }
            Reglage { t: "Vitesse du pointeur"; min: -1; max: 1; pas: .1; dec: 1; v: Etat.h("sens"); onChange: v => Etat.regler("sens", v) }
            Bascule { t: "Activer la fenêtre sous la souris"; v: Etat.h("suivre"); onChange: v => Etat.regler("suivre", v) }
            Bascule { t: "Défilement inversé de la souris"; v: Etat.h("natS"); onChange: v => Etat.regler("natS", v) }
            Bascule { t: "Défilement inversé du pavé tactile"; v: Etat.h("natT"); onChange: v => Etat.regler("natT", v) }
            Reglage { t: "Vitesse de défilement du pavé"; min: .2; max: 2; pas: .1; dec: 1; v: Etat.h("defil"); onChange: v => Etat.regler("defil", v) }
            Bascule { t: "Toucher pour cliquer"; v: Etat.h("tap"); onChange: v => Etat.regler("tap", v) }
            Bascule { t: "Bloquer le pavé pendant la frappe"; v: Etat.h("frappe"); onChange: v => Etat.regler("frappe", v) } } }

    // ---------------------------------------------------------------- Fenêtres
    Component { id: fenetres
        Column { spacing: 2
            Reglage { t: "Espace entre les fenêtres"; max: 30; unite: " px"; v: Etat.h("gin"); onChange: v => Etat.regler("gin", v) }
            Reglage { t: "Espace au bord de l'écran"; max: 40; unite: " px"; v: Etat.h("gout"); onChange: v => Etat.regler("gout", v) }
            Reglage { t: "Épaisseur du contour"; max: 8; unite: " px"; v: Etat.h("bord"); onChange: v => Etat.regler("bord", v) }
            Reglage { t: "Coins arrondis"; max: 24; unite: " px"; v: Etat.h("rond"); onChange: v => Etat.regler("rond", v) }
            Reglage { t: "Opacité des fenêtres inactives"; min: .5; pas: .05; dec: 2; v: Etat.h("opac"); onChange: v => Etat.regler("opac", v) }
            Bascule { t: "Animations"; v: Etat.h("anim"); onChange: v => Etat.regler("anim", v) }
            Bascule { t: "Flou derrière les fenêtres transparentes"; v: Etat.h("flou"); onChange: v => Etat.regler("flou", v) }
            Bascule { t: "Ombres"; v: Etat.h("ombre"); onChange: v => Etat.regler("ombre", v) }
            Pastille { texte: "Remettre les fenêtres comme au départ"; onClic: { for (const k of ["gin", "gout", "bord", "rond", "opac", "anim", "flou", "ombre"]) Etat.regler(k, Etat.defauts[k]); } } } }

    // ---------------------------------------------------------------- Barre
    Component { id: barre
        Column { id: bb; spacing: 4
            Bascule { t: "Ouvrir la barre au survol, sans cliquer"; v: Etat.reg.survol; onChange: v => Etat.reg.survol = v }
            Reglage { t: "Durée des notifications"; min: 2; max: 20; unite: " s"; v: Etat.reg.dureeNotif; onChange: v => Etat.reg.dureeNotif = v }
            Bascule { t: "Fond et personnages animés sur batterie"; v: Etat.reg.animeBatterie; onChange: v => Etat.reg.animeBatterie = v }
            Titre { text: "Applis épinglées dans le rail (clic droit dans l'onglet Applis pour en ajouter)" }
            Flow { width: 620; spacing: 6
                Repeater { model: Etat.reg.epingles.filter(x => DesktopEntries.byId(x))
                    Rectangle { id: ep; required property string modelData; required property int index; width: er.implicitWidth + 16; height: 34; radius: 3; color: Etat.carte
                        function bouge(d) { const l = Etat.reg.epingles.slice(), i = l.indexOf(modelData), j = i + d; if (j < 0 || j >= l.length) return; l[i] = l[j]; l[j] = modelData; Etat.reg.epingles = l; }
                        Row { id: er; x: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                            Image { width: 20; height: 20; sourceSize: Qt.size(40, 40); anchors.verticalCenter: parent.verticalCenter; source: Etat.icone(DesktopEntries.byId(ep.modelData).icon) }
                            Bouton { width: 20; height: 24; taille: 10; glyphe: "\uf053"; onClic: ep.bouge(-1) }
                            Bouton { width: 20; height: 24; taille: 10; glyphe: "\uf054"; onClic: ep.bouge(1) }
                            Bouton { width: 20; height: 24; taille: 10; glyphe: "\uf00d"; onClic: Etat.epingler(ep.modelData) } } } } }
            Titre { text: "Widgets du bureau" }
            Bascule { t: "Heure et météo"; v: Etat.reg.wHeure; onChange: v => Etat.reg.wHeure = v }
            Bascule { t: "Temps de jeu"; v: Etat.reg.wJeux; onChange: v => Etat.reg.wJeux = v }
            Bascule { t: "Processeur, graphique et mémoire"; v: Etat.reg.wSysteme; onChange: v => Etat.reg.wSysteme = v }
            Bascule { t: "Liste de tâches"; v: Etat.reg.wTaches; onChange: v => Etat.reg.wTaches = v }
            Bascule { t: "Hermes (activité de l'assistant)"; v: Etat.reg.wHermes; onChange: v => Etat.reg.wHermes = v }
            Bascule { t: "Personnage de Claude"; v: Etat.reg.wClaude; onChange: v => Etat.reg.wClaude = v }
            Item { width: 620; height: 36
                Txt { anchors.verticalCenter: parent.verticalCenter; text: Meteo.erreur || "Ville pour la météo"; color: Meteo.erreur ? "#ff8a8a" : Etat.texte }
                Champ { anchors { right: vv.left; rightMargin: 6; verticalCenter: parent.verticalCenter } id: vi; width: 220; indice: "Ta ville"; texte: Etat.reg.ville; onValide: t => Meteo.chercher(t) }
                Pastille { id: vv; anchors { right: parent.right; verticalCenter: parent.verticalCenter } texte: "Valider"; actif: true; onClic: Meteo.chercher(vi.texte) } } } }

    // ---------------------------------------------------------------- Énergie
    Component { id: energie
        Column { id: en; spacing: 2; property string profil: ""
            Process { id: lp; running: true; command: ["cat", "/sys/firmware/acpi/platform_profile"]; stdout: StdioCollector { onStreamFinished: en.profil = text.trim() } }
            Choix { visible: en.profil !== ""; t: "Mode (mot de passe demandé)"; v: en.profil; options: [["quiet", "Silence"], ["cool", "Frais"], ["balanced", "Équilibré"], ["performance", "Performance"]]
                onChange: v => Etat.changerProfil(v) }
            Bascule { t: "Rester éveillé (suspend tout ce qui suit)"; v: Etat.reg.eveille; onChange: v => Etat.reg.eveille = v }
            Reglage { t: "Verrouiller après"; max: 60; unite: " min"; zero: "Jamais"; v: Etat.reg.minVerrou; onChange: v => Etat.reg.minVerrou = v }
            Reglage { t: "Éteindre l'écran après"; max: 60; unite: " min"; zero: "Jamais"; v: Etat.reg.minEcran; onChange: v => Etat.reg.minEcran = v }
            Reglage { t: "Mettre en veille après"; max: 120; pas: 5; unite: " min"; zero: "Jamais"; v: Etat.reg.minVeille; onChange: v => Etat.reg.minVeille = v }
            Bascule { t: "Fond et personnages animés sur batterie"; v: Etat.reg.animeBatterie; onChange: v => Etat.reg.animeBatterie = v }
            Titre { text: "Une alerte s'affiche à 25 % puis à 10 % de batterie. Une vidéo en lecture bloque la mise en veille." } } }

    // ---------------------------------------------------------------- Raccourcis
    Component { id: raccourcis
        Grid { columns: 2; columnSpacing: 20; rowSpacing: 6
            Repeater { model: [["Super + Q", "Terminal"], ["Super + E", "Fichiers"], ["Super + Espace", "Lanceur"], ["Super + C", "Fermer la fenêtre"], ["Super + F", "Plein écran"], ["Super + flèches", "Déplacer la fenêtre"], ["Super + 1 à 0", "Changer de bureau"], ["Super + Maj + 1 à 0", "Envoyer vers un bureau"], ["Super + O", "Copier une zone de l'écran"], ["Super + L", "Verrouiller"], ["Super + I", "Ouvrir la barre"], ["Super + A", "Applis"], ["Super + N", "Notifications"], ["Super + V", "Presse-papiers"], ["Super + D", "Musique"], ["Super + M", "Quitter la session"]]
                Row { required property var modelData; width: 300; spacing: 10
                    Rectangle { width: 132; height: 26; radius: 3; color: Etat.carte; Txt { anchors.centerIn: parent; text: modelData[0]; font.pixelSize: 11 } }
                    Txt { height: 26; verticalAlignment: Text.AlignVCenter; text: modelData[1]; color: Etat.doux } } } } }

    // ---------------------------------------------------------------- Système
    Component { id: systeme
        Column { id: sy; spacing: 8; property string infos: ""; property int maj: -1;
            Process { running: true; command: ["sh", "-c", "echo \"Arch Linux · noyau $(uname -r)\"; pacman -Q hyprland quickshell | tr '\\n' ' ' | sed 's/ $//; s/ quickshell/ · quickshell/'; echo; uptime -p | sed 's/^up /Allumé depuis /; s/hours\\?/h/; s/minutes\\?/min/; s/days\\?/j/'"]; stdout: StdioCollector { onStreamFinished: sy.infos = text.trim() } }
            Process { id: cm; command: ["sh", "-c", "l=$(checkupdates); c=$?; case $c in 0) echo \"$l\" | wc -l;; 2) echo 0;; *) echo -2;; esac"]; stdout: StdioCollector { onStreamFinished: sy.maj = Number(text) } }
            Txt { width: 620; text: sy.infos; color: Etat.doux; lineHeight: 1.35; font.pixelSize: 12 }
            Row { spacing: 8
                Pastille { glyphe: "\uf021"; enabled: !cm.running; texte: cm.running ? "Recherche…" : sy.maj === -2 ? "Recherche impossible, réessayer" : sy.maj < 0 ? "Chercher les mises à jour" : sy.maj === 0 ? "Système à jour" : sy.maj + " mises à jour"; onClic: cm.running = true }
                Pastille { visible: sy.maj > 0; actif: true; texte: "Installer dans un terminal"; onClic: { Etat.ouvert = false; Etat.executer("kitty --title 'Mise à jour' sh -c 'sudo pacman -Syu; echo; echo Terminé, appuie sur Entrée; read r'"); } } }
            Row { spacing: 8
                Pastille { glyphe: "\uf021"; texte: "Relancer la barre"; onClic: Etat.executer("sh -c 'quickshell -c ile kill; sleep 0.5; ~/.local/bin/ile on sans-fond'") } } } }
}
