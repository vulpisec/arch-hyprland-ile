import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
// Widgets posés sur le fond de l'écran principal.
Scope {
    id: s
    readonly property var ecran: Quickshell.screens[0] ?? null
    readonly property bool vu: !Etat.fondCache
    property var jeux: []
    property real jeuxLus: 0
    onVuChanged: suivre()
    Component.onCompleted: suivre()
    property bool compte: false
    Component.onDestruction: if (compte) Moniteur.lecteurs--
    function suivre() {
        if (vu !== compte) { compte = vu; Moniteur.lecteurs += vu ? 1 : -1; }
        if (!vu) return;
        Meteo.rafraichir();
        if (Date.now() - jeuxLus > 600000) { jeuxLus = Date.now(); lj.running = true; }
    }
    Timer { running: s.vu; interval: 600000; repeat: true; onTriggered: s.suivre() }
    Process { id: lj; command: ["python3", Quickshell.env("HOME") + "/.local/share/ile/jeux.py"]
        stdout: StdioCollector { onStreamFinished: s.jeux = text.trim().split("\n").filter(x => x).map(x => x.split("\t")) } }
    SystemClock { id: h; precision: SystemClock.Minutes; enabled: s.vu; onDateChanged: if (s.vu) Meteo.rafraichir() }

    readonly property color or: "#e8b364"
    readonly property color clair: "#e4ebf1"
    component P: Text { font.family: "JetBrains Mono"; font.pixelSize: 12; color: s.clair; topPadding: 2; elide: Text.ElideRight; renderType: Text.NativeRendering }
    component Cadre: Rectangle { color: "#d911171d"; Rectangle { width: 2; height: parent.height; color: Etat.accent } }
    component Fen: PanelWindow { screen: s.ecran; color: "transparent"; exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom; WlrLayershell.namespace: "ile-widgets" }

    Fen {
        visible: Etat.reg.wHeure
        anchors { top: true; left: true } margins { top: 22; left: 76 }
        implicitWidth: 262; implicitHeight: 226
        Cadre { anchors.fill: parent
            readonly property var m: Meteo.data
            id: hm
            function mn(t) { const x = t.slice(11).split(":"); return x[0] * 60 + +x[1]; }
            // Jour ou nuit d'après l'heure du PC : la météo, elle, n'est relue que toutes les 30 minutes
            readonly property int mnt: h.date.getHours() * 60 + h.date.getMinutes()
            readonly property int lever: m ? mn(m.daily.sunrise[0]) : 480
            readonly property int coucher: m ? mn(m.daily.sunset[0]) : 1200
            readonly property bool jour: mnt >= lever && mnt < coucher
            P { x: 14; y: -2; text: Qt.formatTime(h.date, "HH:mm"); font.pixelSize: 46 }
            P { x: 14; y: 62; text: h.date.toLocaleDateString(Qt.locale("fr_FR"), "ddd d MMMM").toUpperCase(); color: s.or; font.pixelSize: 13 }
            Text { visible: hm.m !== null; x: 188; y: 8; width: 60; horizontalAlignment: Text.AlignHCenter; font { family: "Symbols Nerd Font"; pixelSize: 28 } text: hm.m ? Meteo.glyphe(hm.m.current.weather_code, hm.jour) : ""; color: hm.m ? Meteo.couleur(hm.m.current.weather_code, hm.jour) : "white" }
            P { visible: hm.m !== null; x: 188; y: 44; width: 60; horizontalAlignment: Text.AlignHCenter; text: hm.m ? Math.round(hm.m.current.temperature_2m) + "°C" : "" }
            // Le jour, le soleil va du lever au coucher ; la nuit, la lune va du coucher au lever suivant
            Item { id: arc; visible: hm.m !== null; x: 14; y: 86; width: 234; height: 52
                readonly property int prochain: hm.m ? hm.mn(hm.m.daily.sunrise[hm.mnt >= hm.coucher ? 1 : 0]) : 480
                readonly property real av: hm.jour ? (hm.mnt - hm.lever) / (hm.coucher - hm.lever) : ((hm.mnt - hm.coucher + 1440) % 1440) / (1440 - hm.coucher + prochain)
                readonly property int ax: 7 + Math.round(av * 216)
                readonly property int ay: 27 - Math.round(20 * Math.sin(av * Math.PI))
                function hhmm(n) { return String(Math.floor(n / 60)).padStart(2, "0") + ":" + String(n % 60).padStart(2, "0"); }
                Repeater { model: 23; Rectangle { required property int index; readonly property real t: index / 22; width: 2; height: 2; x: 6 + t * 216; y: 26 - 20 * Math.sin(t * Math.PI); visible: Math.abs(x + 1 - arc.ax) > 9; color: t > arc.av ? "#3a4856" : hm.jour ? s.or : "#c3cdfa" } }
                Rectangle { width: 12; height: 12; radius: 6; x: arc.ax - 6; y: arc.ay - 6; color: hm.jour ? s.or : "#dfe7ee" }
                P { y: 34; text: hm.jour ? "LEVER " + arc.hhmm(hm.lever) : "COUCHER " + arc.hhmm(hm.coucher); font.pixelSize: 11 }
                P { y: 34; width: 234; horizontalAlignment: Text.AlignRight; text: hm.jour ? "COUCHER " + arc.hhmm(hm.coucher) : "LEVER " + arc.hhmm(arc.prochain); font.pixelSize: 11 } }
            Rectangle { x: 10; y: 144; width: 242; height: 1; color: "#2a3541" }
            Row { visible: hm.m !== null; x: 10; y: 148
                Repeater { model: hm.m ? 4 : 0
                    Column { required property int index; width: 60
                        P { width: 60; horizontalAlignment: Text.AlignHCenter; color: s.or; font.pixelSize: 11; text: index === 0 ? "AUJ." : new Date(hm.m.daily.time[index] + "T12:00").toLocaleDateString(Qt.locale("fr_FR"), "ddd").toUpperCase() }
                        Text { width: 60; height: 26; horizontalAlignment: Text.AlignHCenter; font { family: "Symbols Nerd Font"; pixelSize: 19 } text: Meteo.glyphe(hm.m.daily.weather_code[index], true); color: Meteo.couleur(hm.m.daily.weather_code[index], true) }
                        P { width: 60; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; text: Math.round(hm.m.daily.temperature_2m_max[index]) + "/" + Math.round(hm.m.daily.temperature_2m_min[index]) } } } }
            P { visible: hm.m === null; x: 14; y: 150; width: 234; wrapMode: Text.Wrap; text: Etat.reg.ville ? "Météo indisponible" : "Clique ici pour choisir ta ville"; color: "#8c9bab"
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Etat.ouvrir("av-barre") } }
        }
    }

    Fen {
        visible: Etat.reg.wSysteme || Etat.reg.wTaches || (Etat.reg.wJeux && s.jeux.length > 0)
        anchors { top: true; right: true } margins { top: 22; right: 22 }
        implicitWidth: 232; implicitHeight: col.implicitHeight
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        Column { id: col; width: 232; spacing: 8
            Cadre { visible: Etat.reg.wJeux && s.jeux.length > 0; width: 232; height: 32 + 21 * s.jeux.length
                P { x: 10; y: 5; text: "JEUX"; color: s.or } P { width: 220; y: 5; horizontalAlignment: Text.AlignRight; text: "TOP"; color: s.or; font.pixelSize: 11 }
                Repeater { model: s.jeux
                    Item { required property var modelData; required property int index; y: 27 + index * 21; width: 232; height: 20
                        Rectangle { x: 10; width: 15; height: 15; y: 2; color: ["#e8b364", "#cfc6e6", "#e08268"][index]; P { anchors.centerIn: parent; text: index + 1; color: "#11171d"; font.pixelSize: 10 } }
                        P { x: 32; width: 144; text: modelData[0].toUpperCase(); font.pixelSize: 11 }
                        P { width: 220; horizontalAlignment: Text.AlignRight; color: s.or; font.pixelSize: 11; text: modelData[1] >= 60 ? Math.round(modelData[1] / 60) + "H" : modelData[1] + "MIN" } } } }
            // Système : une ligne par composant, avec son occupation puis sa température. Le processeur et le graphique partagent la même puce, donc le même capteur.
            Cadre { id: csy; visible: Etat.reg.wSysteme; width: 232; height: 14 + 21 * (Moniteur.vent >= 0 ? 6 : 5)
                component Degres: P { property int v; property int tiede; property int chaud; visible: v > 0; width: 220; horizontalAlignment: Text.AlignRight; text: v + "°"; color: v >= chaud ? "#ff8a8a" : v >= tiede ? s.or : "#8fe0a0" }
                Repeater { model: 4
                    Item { id: lg; required property int index; y: 6 + index * 21; width: 232; height: 20
                        readonly property real v: [Moniteur.cpu, Moniteur.gpu, Moniteur.ram, Moniteur.disque][index]
                        P { x: 10; text: ["CPU", "GPU", "RAM", "SSD"][lg.index] }
                        Rectangle { x: 54; y: 6; width: 78; height: 8; color: "#2b3743"; Rectangle { height: 8; width: Math.round(78 * lg.v / 6) * 6; color: ["#4fc3a1", "#7fa8ff", "#e8b364", "#e08268"][lg.index] } }
                        P { width: 178; horizontalAlignment: Text.AlignRight; text: Math.round(lg.v * 100) + "%" }
                        Degres { v: [Moniteur.temp, Moniteur.temp, Moniteur.tRam, Moniteur.tSsd][lg.index]; tiede: [80, 80, 65, 60][lg.index]; chaud: [95, 95, 80, 75][lg.index] } } }
                P { x: 10; y: 90; text: "WIFI" } Degres { y: 90; v: Moniteur.tWifi; tiede: 70; chaud: 85 }
                P { x: 54; y: 90; color: "#8c9bab"; font.pixelSize: 11; text: "R " + Moniteur.debit(Moniteur.recu) + "  E " + Moniteur.debit(Moniteur.emis) }
                P { visible: Moniteur.vent >= 0; x: 10; y: 111; text: "VENTILATEUR" }
                P { visible: Moniteur.vent >= 0; width: 220; y: 111; horizontalAlignment: Text.AlignRight; color: "#8c9bab"; text: Moniteur.vent > 0 ? Moniteur.vent + " T/M" : "ARRÊTÉ" } }
            Cadre { visible: Etat.reg.wTaches; width: 232; height: 54 + lt.implicitHeight; id: ct
                readonly property var l: Etat.reg.taches
                P { x: 10; y: 5; text: "À FAIRE"; color: s.or } P { width: 220; y: 5; horizontalAlignment: Text.AlignRight; text: ct.l.filter(t => t.fait).length + "/" + ct.l.length; color: s.or }
                Column { id: lt; y: 27
                    Repeater { model: ct.l
                        Item { required property var modelData; required property int index; width: 232; height: 21
                            HoverHandler { id: tv }
                            Rectangle { x: 10; y: 4; width: 11; height: 11; color: modelData.fait ? Etat.accent : "transparent"; border { width: 2; color: Etat.accent } }
                            P { x: 30; width: 172; text: modelData.nom; font { pixelSize: 12; strikeout: modelData.fait } color: modelData.fait ? "#6b7b8b" : s.clair }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Etat.reg.taches = ct.l.map((t, i) => i === index ? { nom: t.nom, fait: !t.fait } : t) }
                            P { visible: tv.hovered; x: 208; text: "×"; color: "#ff8a8a"; MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Etat.reg.taches = ct.l.filter((t, i) => i !== index) } } } } }
                TextInput { x: 10; y: parent.height - 25; width: 212; clip: true; font { family: "JetBrains Mono"; pixelSize: 12 } color: s.clair; maximumLength: 60
                    onAccepted: { if (text.trim() && ct.l.length < 8) Etat.reg.taches = ct.l.concat([{ nom: text.trim(), fait: false }]); text = ""; }
                    Keys.onEscapePressed: { text = ""; focus = false; }
                    P { visible: !parent.activeFocus && parent.text === ""; text: "+ NOUVELLE TÂCHE"; color: "#8c9bab"; font.pixelSize: 12 } } }
        }
    }
}
