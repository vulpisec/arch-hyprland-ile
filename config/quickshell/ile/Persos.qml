import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower
import Qt.labs.folderlistmodel
// Les deux personnages du bureau : l'un montre ce que fait l'assistant, l'autre ce que fait Claude sur ce PC.
// Tout est calculé à partir du temps écoulé (vitesse, ressort) : fluide sur secteur, 10 images par seconde sur batterie (sauf réglage « Animé sur batterie »), arrêté si le bureau est caché.
Scope {
    id: s
    readonly property bool vu: !Etat.fondCache
    property bool ferme: false
    Connections { target: Qt.application; function onAboutToQuit() { s.ferme = true; } }
    readonly property string maison: Quickshell.env("HOME")

    // ---- Assistant : son état arrive par le réseau
    property string hEtat: "inconnu"
    property string hOutil: ""
    function assistant(etat, outil) { if (etat === "fini" && hEtat === "fini") { silence.restart(); return; } hOutil = outil; hEtat = etat; silence.restart(); if (etat === "fini") hFini.restart(); else hFini.stop(); }
    Timer { id: silence; interval: 75000; onTriggered: s.hEtat = "perdu" }
    Timer { id: hFini; interval: 20000; onTriggered: s.hEtat = "repos" }
    function court(t) { t = t.toUpperCase(); return t.length > 38 ? t.slice(0, 37).trim() + "…" : t; }
    onVuChanged: if (!vu) silence.stop(); else if (hEtat !== "inconnu") silence.restart()
    Process { running: s.vu && Etat.reg.wHermes && Etat.reg.assistantHote !== ""; command: [s.maison + "/.local/share/ile/ecoute-assistant.sh", Etat.reg.assistantHote]
        stdout: SplitParser { onRead: l => {
            if (l === "travaille") s.assistant("travaille", "");
            else if (l === "repos") { if (s.hEtat === "travaille") s.assistant("fini", ""); else if (s.hEtat !== "fini") s.assistant("repos", ""); else silence.restart(); } } } }
    IpcHandler { target: "persos"
        function assistant(etat: string, outil: string): void { s.assistant(etat, outil); }
        function claude(etat: string): void { s.somnole = etat === "dort"; s.cEtat = etat === "dort" ? "repos" : etat; }   // aperçu
        function etat(): string { return "Assistant " + s.hEtat + " " + s.hOutil + " / Claude " + s.cEtat + " " + s.nb; } }

    // ---- Claude : chaque session en cours a un petit fichier d'état
    property var sessions: ({})
    readonly property var actives: Object.values(sessions).filter(x => x)
    readonly property int nb: actives.filter(x => x === "busy").length
    readonly property string base: Claude.signes.length > 0 || Etat.polkit.isActive ? "attend" : actives.length === 0 ? "absent" : nb > 0 ? "travaille" : actives.some(x => x !== "idle") ? "attend" : "repos"
    property string cEtat: "absent"
    property bool somnole: false
    onBaseChanged: { const avant = cEtat; somnole = false; cEtat = base === "repos" && avant === "travaille" ? "fini" : base; if (cEtat === "fini") cFini.restart(); else cFini.stop(); if (cEtat === "repos") dodo.restart(); }
    Timer { id: cFini; interval: 20000; onTriggered: { s.cEtat = s.base; dodo.restart(); } }
    Timer { id: dodo; interval: 240000; onTriggered: s.somnole = true }
    FolderListModel { id: dos; folder: "file://" + s.maison + "/.claude/sessions"; nameFilters: ["*.json"]; showDirs: false }
    Instantiator { model: Etat.reg.wClaude ? dos : null
        QtObject { id: se; required property string fileName; readonly property string pid: fileName.replace(".json", "")
            function dire(v) { if (s.sessions[pid] === v) return; const o = Object.assign({}, s.sessions); if (v) o[pid] = v; else delete o[pid]; s.sessions = o; }
            property FileView f: FileView { path: s.maison + "/.claude/sessions/" + se.fileName; printErrors: false
                onLoaded: { try { se.st = JSON.parse(text()).status || "idle"; } catch (x) { return; } vie.reload(); }
                onLoadFailed: se.dire("") }
            property string st: "idle"
            // Le fichier peut survivre à un plantage : on vérifie que le programme tourne encore
            property FileView vie: FileView { path: "/proc/" + se.pid + "/comm"; printErrors: false; onLoaded: se.dire(se.st); onLoadFailed: se.dire("") }
            property Timer t: Timer { running: s.vu; interval: 2000; repeat: true; triggeredOnStart: true; onTriggered: se.f.reload() }
        }
        onObjectRemoved: (i, o) => { if (!s.ferme) o.dire(""); } }

    component Bloc: Rectangle { antialiasing: false }
    component P: Text { font.family: "JetBrains Mono"; font.pixelSize: 11; color: "#e4ebf1"; renderType: Text.NativeRendering; textFormat: Text.PlainText; elide: Text.ElideRight }
    component Etiquette: Rectangle { id: et; property string nom; property string dit; property color teinte; height: 21; width: Math.min(190, le.implicitWidth + 14); color: "#d911171d"; radius: 0
        Row { id: le; x: 7; y: 0; spacing: 6; P { text: et.nom; color: et.teinte } P { text: et.dit; width: Math.min(implicitWidth, 176 - x) } } }
    component Bulle: Rectangle { id: bu; property string t; visible: t !== ""; width: tb.implicitWidth + 14; height: 23; radius: 0; color: "#e4ebf1"; P { id: tb; x: 7; y: 1; text: bu.t; color: "#11171d" }
        Rectangle { x: 10; y: 23; width: 6; height: 3; color: bu.color } }

    // Une fenêtre par personnage, limitée à sa zone : bien moins de surface à redessiner à chaque mouvement
    component Scene: PanelWindow {
        screen: Quickshell.screens[0] ?? null
        color: "transparent"; exclusionMode: ExclusionMode.Ignore; property Item touche: null; mask: Region { item: touche }
        WlrLayershell.layer: WlrLayer.Bottom; WlrLayershell.namespace: "ile-persos"
        margins { bottom: 14; left: 54 }
        implicitWidth: f.zone; implicitHeight: 200
    }
    Item {
        id: f
        readonly property int ecran: Quickshell.screens[0]?.width ?? 1280

        // ---- Horloge : rapide seulement quand quelque chose bouge vraiment
        property real t: 0; property real vu: 0; property int i: 0
        readonly property bool vif: Etat.reg.wClaude && (marche || transition || s.cEtat === "travaille" || s.cEtat === "fini" || s.cEtat === "attend")
            || Etat.reg.wHermes && (s.hEtat === "travaille" || s.hEtat === "fini")
        readonly property bool rapide: Etat.reg.wClaude && (marche || transition && s.cEtat !== "travaille" && s.cEtat !== "attend" || s.cEtat === "fini")
        readonly property bool dodo: s.cEtat === "absent" || s.somnole
        Timer { running: s.vu && Quickshell.screens.length > 0 && (Etat.reg.wHermes || Etat.reg.wClaude); repeat: true; interval: Etat.economie ? (f.vif ? 100 : 400) : f.rapide ? 50 : f.vif ? 80 : f.dodo ? 160 : 100
            onRunningChanged: f.vu = 0
            onTriggered: { const n = Date.now(), dt = f.vu ? Math.min(.25, (n - f.vu) / 1000) : .04; f.vu = n; f.t += dt; f.i = Math.floor(f.t * 10) % 7200; f.anime(dt); } }
        function vers(v, but, vitesse, dt) { const r = v + (but - v) * (1 - Math.exp(-vitesse * dt)); return Math.abs(but - r) < .004 ? but : r; }

        // ---- Claude : un petit corps articulé, u = un « pixel » du dessin
        readonly property int u: 3
        readonly property int zone: Math.max(150, Math.round(ecran / 2 - 190))   // chacun son côté, de part et d'autre des applis épinglées
        property real cx: 30; property real vx: 0; property real but: 30; property real pause: 5; property real pas: 0
        readonly property bool marche: Math.abs(but - cx) > .5 || Math.abs(vx) > 1
        readonly property bool peutMarcher: Etat.reg.wClaude && (s.cEtat === "travaille" || s.cEtat === "attend" || (s.cEtat === "repos" && !s.somnole))
        // posture, chaque valeur glisse vers son but : assis 0..3, ordi 0..1, bras (en pixels), regard, paupières 0..1, saut
        property real assis: 3; property real ordi: 0; property real bg: 0; property real bd: 0; property real regard: 0; property real oeil: 0; property real saut: 0; property real souffle: 0; property real joie: 0
        property bool transition: false; property real cligne: 3; property real coup: 0; property real coupOeil: 0
        function anime(dt) {
            if (!Etat.reg.wClaude) return;
            const e = s.cEtat, T = t;
            // déplacement : accélère, puis freine assez tôt pour s'arrêter pile au but
            if (!peutMarcher && marche) but = Math.max(12, Math.min(zone - 88, cx + vx * Math.abs(vx) / 180));
            if (marche && ordi > .06) vx = 0;   // range d'abord son ordinateur
            else if (marche) {
                const d = but - cx, vmax = Math.min(46, Math.sqrt(2 * 80 * Math.abs(d))), vv = Math.sign(d) * vmax;
                vx += Math.max(-90 * dt, Math.min(90 * dt, vv - vx)); if (Math.abs(vv) < Math.abs(vx) && Math.sign(vv) === Math.sign(vx)) vx = vv;
                if (Math.abs(d) < 1 || Math.abs(vx * dt) >= Math.abs(d)) { cx = but; vx = 0; pause = e === "travaille" ? 12 + Math.random() * 13 : e === "attend" ? 4 : 5 + Math.random() * 15; } else { cx += vx * dt; pas += Math.abs(vx) * dt / 9; }
            } else if (peutMarcher && (pause -= dt) <= 0) { let n; do n = 12 + Math.random() * (zone - 100); while (Math.abs(n - cx) < 45); but = n; }
            const m = Math.min(1, Math.abs(vx) / 25), bosse = !marche && e === "travaille", couche = e === "absent" || s.somnole;
            // regard : vers la marche, sinon un coup d'œil de temps en temps
            if ((coupOeil -= dt) <= 0) { coup = coup || couche || bosse ? 0 : Math.random() < .5 ? -1 : 1; coupOeil = coup ? .9 : 3 + Math.random() * 5; }
            if ((cligne -= dt) <= -.14) cligne = 2.5 + Math.random() * 4;
            const A = [assis, ordi, bg, bd, regard, joie];
            assis = vers(assis, couche ? 3 : 0, 5, dt); ordi = vers(ordi, bosse ? 1 : 0, bosse ? 7 : 11, dt); joie = vers(joie, e === "fini" ? 1 : 0, 9, dt);
            regard = vers(regard, marche ? 2 * Math.sign(vx) : coup, 9, dt);
            oeil = couche ? vers(oeil, 1, 6, dt) : cligne < 0 ? 1 : vers(oeil, 0, 18, dt);
            const frappe = 1.1 * Math.sin(T * 13) * (Math.sin(T * 1.7) > -.75 ? 1 : 0);
            bg = vers(bg, bosse ? -2 + frappe : e === "fini" ? 3 + .6 * Math.sin(T * 9) : marche ? 1.1 * Math.sin(pas * 3.14) : 0, 16, dt);
            bd = vers(bd, bosse ? -2 - frappe : e === "fini" ? 3 - .6 * Math.sin(T * 9) : marche ? -1.1 * Math.sin(pas * 3.14) : e === "attend" ? 4 + 1.4 * Math.sin(T * 5.5) : 0, 16, dt);
            saut = vers(saut, e === "fini" ? Math.max(0, Math.sin(T * 6.5)) * 3 : marche ? Math.abs(Math.sin(pas * 3.14)) * .8 * m : 0, 24, dt);
            souffle = couche ? .5 + .5 * Math.sin(T * 1.5) : bosse || marche ? 0 : .33 + .33 * Math.sin(T * 2.2);
            transition = [assis, ordi, bg, bd, regard, joie].some((v, k) => Math.abs(v - A[k]) > .02);
        }
    }
    Scene { id: scc; visible: Quickshell.screens.length > 0 && Etat.reg.wClaude; anchors { left: true; bottom: true } touche: corps
        // Clic sur Claude : le fil qui attend une réponse, sinon l'aperçu dans la barre
        Item { id: corps; x: Math.round(f.cx); y: 118; width: 90; height: 82
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Claude.signes.length === 1 ? Claude.repondre(Claude.signes[0].id) : Etat.ouvrir("claude") } }
        Item { x: Math.round(f.cx); width: 190; height: 200
            Bulle { x: Math.max(4 - parent.x, Math.min(60, scc.width - 8 - width - parent.x)); y: 84; t: s.cEtat === "fini" ? "FINI !" : s.cEtat !== "attend" ? "" : Etat.polkit.isActive ? "MOT DE PASSE, EN HAUT" : Claude.signes.length > 1 ? Claude.signes.length + " QUESTIONS POUR TOI" : Claude.signes.length ? s.court(Claude.signes[0].texte) : "J'AI UNE QUESTION" }
            Repeater { model: s.cEtat === "absent" || (s.cEtat === "repos" && s.somnole) ? 2 : 0
                P { required property int index; readonly property real k: (f.t / 3.2 + index / 2) % 1; x: 80 + Math.round(5 * Math.sin(k * 5) + 8 * k); y: 122 - Math.round(26 * k); text: "Z"; color: "#8c9bab"; opacity: Math.round(10 * Math.min(1, 4 * k, 2.5 * (1 - k))) / 10 } }
            Item { id: co; x: 12; y: 118; width: 66; height: 60; opacity: s.cEtat === "absent" ? .6 : 1; Behavior on opacity { NumberAnimation { duration: 400 } }
                readonly property int haut: Math.round(f.u * (4 + f.assis + .8 * f.souffle - f.saut))      // sommet du corps
                readonly property int bas: Math.round(f.u * (14 + f.assis - f.saut + .25 * f.souffle))       // bas du corps
                Repeater { model: [6, 8, 13, 15]   // jambes : elles se lèvent l'une après l'autre en marchant, se replient assis
                    Bloc { required property int modelData; required property int index
                        readonly property real leve: f.marche ? Math.max(0, Math.sin(f.pas * 3.14 + (index % 2 ? 3.14 : 0) + (index > 1 ? .5 : 0))) * 2 * Math.min(1, Math.abs(f.vx) / 25) : 0
                        x: Math.round(f.u * (modelData + (f.marche ? .5 * Math.cos(f.pas * 3.14 + (index % 2 ? 3.14 : 0)) : 0) - (index % 3 ? 0 : index ? 0 : f.assis / 3))); width: Math.round(f.u * (1 + f.assis / 3)); y: co.bas - 1
                        height: Math.max(3, 57 - Math.round(f.u * (leve + (s.cEtat === "fini" ? f.saut : 0))) - y); color: "#b45a3e" } }
                Bloc { x: 15; y: co.haut; width: 36; height: co.bas - co.haut; color: "#d97757" }
                Bloc { x: 15; y: co.bas - 3; width: 36; height: 3; color: "#b45a3e" }
                Bloc { x: 9; y: co.haut + Math.round(f.u * (4 - f.bg)); width: 6; height: 6; color: "#d97757" }
                Bloc { x: 51; y: co.haut + Math.round(f.u * (4 - f.bd)); width: 6; height: 6; color: "#d97757" }
                Repeater { model: [8, 13]   // yeux : ouverts, mi-clos, fermés ; en accent circonflexe quand c'est fini
                    Item { id: oe; required property int modelData; x: Math.round(f.u * (modelData + f.regard)); y: co.haut + Math.round(f.u * (2 + 1.6 * f.ordi)); readonly property bool rit: f.joie > .5
                        Bloc { visible: !oe.rit; x: f.oeil > .6 ? -2 : 0; width: f.oeil > .6 ? 6 : 3; y: Math.round(6 * f.oeil); height: Math.max(3, Math.round((9 - 3 * f.ordi) * (1 - f.oeil))); color: "#2a1712" }
                        Bloc { visible: oe.rit; x: -3; y: 6; width: 3; height: 3; color: "#2a1712" } Bloc { visible: oe.rit; x: 0; y: 3; width: 3; height: 3; color: "#2a1712" } Bloc { visible: oe.rit; x: 3; y: 6; width: 3; height: 3; color: "#2a1712" } } }
                Item { visible: f.ordi > .03; x: 12; y: 54 - height; width: 42; height: Math.round(21 * f.ordi); clip: true   // l'ordinateur s'ouvre
                    Bloc { x: 6; width: 30; height: 21; color: "#5b5f70" } Bloc { x: 6; width: 30; height: 3; color: "#8d93a8" } Bloc { x: 18; y: 9; width: 6; height: 3; color: "#ffffff" } }
                Bloc { visible: f.ordi > .03; x: 33 - width / 2; y: 54; width: Math.round(14 * Math.min(1, f.ordi * 1.5)) * 3; height: 3; color: "#8d93a8" } }
            Etiquette { x: Math.max(4 - parent.x, 45 - width / 2); y: 178; nom: "CLAUDE"; teinte: "#e89478"; dit: ({ absent: "ACCÈS COUPÉ", repos: s.somnole ? "DORT" : "DISPONIBLE", travaille: s.nb > 1 ? "TRAVAILLE x" + s.nb : "TRAVAILLE", fini: "A FINI", attend: "T'ATTEND" })[s.cEtat] } }

    }

    Scene { visible: Quickshell.screens.length > 0 && Etat.reg.wHermes; anchors { right: true; bottom: true }
        // ---- Hermes
        Item { visible: Etat.reg.wHermes; width: f.zone; height: 200; id: na
            readonly property bool actif: s.hEtat === "travaille"
            readonly property real a: f.i / (actif ? 11 : 26)
            readonly property real mil: (width - 100) / 2
            readonly property real amp: actif ? Math.min(170, mil - 10) : Math.min(60, mil - 10)
            readonly property int nx: Math.round((mil + amp * Math.sin(a * .6)) / 2) * 2
            readonly property int ny: Math.round((actif ? 70 + 34 * Math.sin(a * 2) : s.hEtat === "fini" ? 74 + 8 * Math.sin(f.i / 3) : 96 + 5 * Math.sin(a)) / 2) * 2
            Repeater { model: na.actif ? 5 : 0
                Rectangle { required property int index; readonly property real r: na.a - (index + 1) * .16; width: index < 2 ? 4 : 2; height: width; color: index % 2 ? "#dfe5ea" : "#f2b04a"; opacity: .9 - index * .16
                    x: na.mil + 38 + na.amp * Math.sin(r * .6); y: 104 + 34 * Math.sin(r * 2) + index * 3 } }
            Bulle { x: Math.max(-40, Math.min(na.width - 8 - width, na.nx + 84)); y: na.ny - 8; t: s.hEtat === "fini" ? "COURRIER LIVRÉ !" : s.hEtat === "perdu" ? "PLUS DE RÉPONSE" : "" }
            Image { x: na.nx; y: na.ny; width: 80; height: 64; smooth: false; source: Quickshell.shellPath("hermes.png"); opacity: s.hEtat === "repos" ? .8 : s.hEtat === "inconnu" ? .6 : 1
                mirror: Math.cos(na.a * .6) < 0   // il regarde où il va
                sourceClipRect: Qt.rect(40 * ((na.actif || s.hEtat === "fini" ? f.i : f.i >> 2) % 4), 32 * ({ inconnu: 4, repos: 0, travaille: 0, fini: 1, perdu: 3 })[s.hEtat], 40, 32) }
            Etiquette { x: Math.max(4, Math.min(na.width - width - 8, na.nx + 40 - width / 2)); y: 178; nom: "HERMES"; teinte: "#8fe3c9"; dit: ({ inconnu: "PAS RELIÉ", repos: "AU REPOS", travaille: s.hOutil ? s.hOutil.toUpperCase() : "TRAVAILLE", fini: "A FINI", perdu: "HORS LIGNE" })[s.hEtat] } }
    }
}
