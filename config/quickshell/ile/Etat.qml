pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Polkit
import Quickshell.Wayland

// Tout l'état partagé : une seule instance pour tous les écrans.
Singleton {
    id: e
    property bool ouvert: false
    property string page: "musique"
    property alias nePasDeranger: reg.nePasDeranger
    readonly property alias reg: reg
    property var popups: []
    property var osd: null
    property var lancement: null
    property var bandes: [0, 0, 0, 0, 0, 0]
    readonly property string ecran: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    property string ecranOuvert: ""

    readonly property color fond: "#11171d"
    readonly property color carte: "#1a222b"
    readonly property color survol: "#25303b"
    readonly property color trait: "#2a3541"
    readonly property color texte: "#e4ebf1"
    readonly property color doux: "#8c9bab"
    readonly property color accent: reg.accent
    // Contour des fenêtres et applis : même couleur que la barre
    onAccentChanged: teinter.restart()
    Timer { id: teinter; interval: 200; running: true; onTriggered: Quickshell.execDetached(["sh", "-c", "[ \"$(cat ~/.local/state/ile/couleur 2>/dev/null)\" = \"$1\" ] || { ~/.local/bin/ile couleur \"$1\" && echo \"$1\" > ~/.local/state/ile/couleur; }", "sh", "" + e.accent]) }
    readonly property color orange: "#f5a623"

    readonly property var batterie: UPower.displayDevice
    readonly property var sortie: Pipewire.defaultAudioSink
    readonly property var lecteur: {
        const l = Mpris.players.values;
        return l.find(p => p.isPlaying) ?? l.find(p => p.trackTitle) ?? null;
    }
    readonly property bool joue: lecteur !== null && lecteur.isPlaying

    // Réglages gardés d'un démarrage à l'autre
    FileView {
        path: Quickshell.env("HOME") + "/.local/state/ile/reglages.json"
        blockLoading: true; printErrors: false; atomicWrites: true
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: reg
            property string accent: "#4fc3a1"
            property bool nePasDeranger: false
            property bool widgets: true
            property bool animeBatterie: false
            property string ville: ""
            property real lat: 0
            property real lon: 0
            property var taches: []
            property var masquees: ["avahi-discover", "bssh", "bvnc", "lstopo", "nm-connection-editor", "org.pulseaudio.pavucontrol", "qt5ct", "qt6ct", "qv4l2", "qvidcap"]
            property var epingles: ["firefox", "kitty", "nemo", "code-oss"]
            property bool survol: false
            property bool wHeure: true
            property bool wJeux: true
            property bool wSysteme: true
            property bool wTaches: true
            property bool wHermes: true
            property bool wClaude: true
            property string assistantHote: ""
            property int dureeNotif: 6
            property int minVerrou: 0
            property int minEcran: 0
            property int minVeille: 0
            property bool eveille: false
            property bool nuit: false
            property bool nuitAuto: false
            property int nuitT: 4000
            property var hypr: ({})
            property var ecrans: ({})
        }
    }

    // Réglages d'Hyprland : écrits dans un fichier relu au démarrage, puis appliqués tout de suite
    readonly property var defauts: ({ gin: 5, gout: 10, bord: 2, rond: 4, flou: true, ombre: true, anim: true, opac: 1, sens: 0, defil: 1, natT: false, natS: false, tap: true, frappe: true, vnum: false, suivre: true, clavier: "fr", rep: 25, delai: 600 })
    function h(k) { return reg.hypr[k] ?? defauts[k]; }
    function regler(k, v) { const o = Object.assign({}, reg.hypr); if (v === defauts[k]) delete o[k]; else o[k] = v; reg.hypr = o; ecrire.restart(); }
    function luaReglages() {
        const v = k => JSON.stringify(h(k));
        let l = "-- Écrit par la barre (onglets avancés). Ne pas modifier à la main.\n";
        if (Object.keys(reg.hypr).length) l += `hl.config({
  general = { gaps_in = ${v("gin")}, gaps_out = ${v("gout")}, border_size = ${v("bord")} },
  decoration = { rounding = ${v("rond")}, inactive_opacity = ${v("opac")}, blur = { enabled = ${v("flou")} }, shadow = { enabled = ${v("ombre")} } },
  animations = { enabled = ${v("anim")} },
  input = { kb_layout = ${v("clavier")}, sensitivity = ${v("sens")}, natural_scroll = ${v("natS")}, numlock_by_default = ${v("vnum")}, follow_mouse = ${h("suivre") ? 1 : 0}, repeat_rate = ${v("rep")}, repeat_delay = ${v("delai")},
    touchpad = { natural_scroll = ${v("natT")}, tap_to_click = ${v("tap")}, disable_while_typing = ${v("frappe")}, scroll_factor = ${v("defil")} } },
})\n`;
        for (const n in reg.ecrans) { const m = reg.ecrans[n];
            l += m.off ? `hl.monitor({ output = ${JSON.stringify(n)}, disabled = true })\n`
                : `hl.monitor({ output = ${JSON.stringify(n)}, mode = ${JSON.stringify(m.mode)}, position = ${JSON.stringify(m.pos)}, scale = ${m.scale}, transform = ${m.rot || 0}${m.copie ? `, mirror = ${JSON.stringify(m.copie)}` : ""}, disabled = false })\n`; }
        return l;
    }
    property string erreurHypr: ""
    Timer { id: ecrire; interval: 120; onTriggered: { fHypr.setText(e.luaReglages()); } }
    FileView { id: fHypr; path: Quickshell.env("HOME") + "/.config/hypr/ile-reglages.lua"; printErrors: false; preload: false; atomicWrites: true
        onSaved: appliquer.exec(["hyprctl", "eval", "dofile(" + JSON.stringify(path) + ")"]) }
    Process { id: appliquer; stdout: StdioCollector { onStreamFinished: e.erreurHypr = text.trim() === "ok" ? "" : text.trim() } }
    // Écrans : retour automatique si le changement n'est pas confirmé
    property var ecransAvant: null
    property int confirme: 0
    function reglerEcran(nom, m) { if (!ecransAvant) ecransAvant = JSON.parse(JSON.stringify(reg.ecrans)); const o = Object.assign({}, reg.ecrans); o[nom] = m; reg.ecrans = o; confirme = 15; ecrire.restart(); }
    function garderEcrans() { ecransAvant = null; confirme = 0; }
    function annulerEcrans() { if (!ecransAvant) return; reg.ecrans = ecransAvant; ecransAvant = null; confirme = 0; fHypr.setText(luaReglages()); rechargement.restart(); }
    Timer { id: rechargement; interval: 300; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }
    Timer { running: e.confirme > 0; interval: 1000; repeat: true; onTriggered: if (--e.confirme === 0) e.annulerEcrans() }

    // Sécurité : si le seul écran restant est éteint par un réglage (câble débranché), tout est rallumé
    readonly property bool aveugle: Quickshell.screens.filter(x => x.name !== "FALLBACK").length === 0 && Object.values(reg.ecrans).some(x => x.off)
    Timer { running: e.aveugle; interval: 1500; onTriggered: { const o = {}; for (const n in reg.ecrans) if (!reg.ecrans[n].off) o[n] = reg.ecrans[n]; reg.ecrans = o; e.ecransAvant = null; e.confirme = 0; fHypr.setText(e.luaReglages()); rechargement.restart(); } }

    // Lumière de nuit
    readonly property bool nuitActive: reg.nuit || (reg.nuitAuto && (heureNuit.hours >= 21 || heureNuit.hours < 7))
    SystemClock { id: heureNuit; precision: SystemClock.Hours; enabled: reg.nuitAuto }
    property int nuitT: reg.nuitT
    onNuitTChanged: if (hs.running) { hs.running = false; relance.restart(); }
    Timer { id: relance; interval: 250; onTriggered: hs.running = Qt.binding(() => e.nuitActive) }
    Process { id: hs; running: e.nuitActive; command: [Quickshell.env("HOME") + "/.local/bin/ile", "nuit", String(reg.nuitT)] }

    // Mise en veille automatique (0 = jamais). Une vidéo en lecture bloque le compte.
    component Repos: IdleMonitor { property int min: 0; enabled: min > 0 && !reg.eveille; timeout: Math.max(1, min) * 60; respectInhibitors: true }
    Repos { min: reg.minVerrou; onIsIdleChanged: if (isIdle) e.executer(Quickshell.env("HOME") + "/.local/bin/ile verrouille") }
    Repos { min: reg.minEcran; onIsIdleChanged: e.ecransAllumes(!isIdle) }
    Repos { min: reg.minVeille; onIsIdleChanged: if (isIdle) e.dormir() }
    function ecransAllumes(oui) { Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.dpms({ action = \"" + (oui ? "on" : "off") + "\" })"]); }
    function dormir() { executer(Quickshell.env("HOME") + "/.local/bin/ile veille"); }

    // Alertes de batterie
    readonly property int pc: batterie.isLaptopBattery ? Math.round(batterie.percentage * 100) : 100
    property int alerte: 100
    onPcChanged: { if (!UPower.onBattery) { alerte = 100; return; }
        for (const s of [10, 25]) if (pc <= s && alerte > s) { alerte = s; Quickshell.execDetached(["notify-send", "-u", s === 10 ? "critical" : "normal", "-a", "Batterie", "Batterie à " + pc + " %", "Branche le chargeur."]); break; } }

    // Mots de passe demandés par le système (polkit), saisis dans la barre
    readonly property alias polkit: agent
    PolkitAgent { id: agent; onAuthenticationRequestStarted: e.ouvert = false }

    // Reste ici : la page se ferme pendant la demande de mot de passe
    Process { id: pp; onExited: code => { if (code === 0) e.ouvrir("av-energie"); } }
    function changerProfil(v) { pp.exec(["pkexec", "sh", "-c", 'echo "$1" > /sys/firmware/acpi/platform_profile', "sh", v]); }

    function masquer(id) { reg.masquees = reg.masquees.includes(id) ? reg.masquees.filter(x => x !== id) : reg.masquees.concat([id]); }
    function epingler(id) { reg.epingles = reg.epingles.includes(id) ? reg.epingles.filter(x => x !== id) : reg.epingles.concat([id]); }

    // Enregistrement de l'écran
    property int dureeEnr: 0
    property string fichierEnr: ""
    readonly property bool enregistre: enr.running && dureeEnr > 0
    function enregistrer(zone) {
        if (enr.running) { enr.signal(2); return; }
        ouvert = false; dureeEnr = 0;
        fichierEnr = Quickshell.env("HOME") + "/Videos/ecran-" + Qt.formatDateTime(new Date(), "yyyy-MM-dd-HHmmss") + ".mp4";
        enr.command = [Quickshell.env("HOME") + "/.local/bin/ile", "enregistre", zone ? "zone" : ecran, fichierEnr];
        enr.running = true;
    }
    Process { id: enr
        stderr: SplitParser { onRead: l => { if (e.dureeEnr === 0 && /ENREGISTRE/.test(l)) e.dureeEnr = 1; } }
        onExited: code => { const ok = e.dureeEnr > 0; e.dureeEnr = 0; if (ok) Quickshell.execDetached(["notify-send", "-a", "Capture", "Vidéo enregistrée", e.fichierEnr.replace(Quickshell.env("HOME"), "~")]); } }
    Timer { running: e.enregistre; interval: 1000; repeat: true; onTriggered: e.dureeEnr++ }

    // Minuteur
    property int minuteur: 0
    Timer { running: e.minuteur > 0; interval: 1000; repeat: true
        onTriggered: if (--e.minuteur === 0) Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Minuteur", "C'est l'heure !", "Le minuteur est terminé."]) }
    function duree(s) { return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }

    PwObjectTracker { objects: e.sortie ? [e.sortie] : [] }

    function ouvrir(p) { page = p; ecranOuvert = ecran; ouvert = true; }
    function basculer(p) { if (ouvert && page === p) ouvert = false; else ouvrir(p); }
    function fini(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'"; }
    // Lancé par Hyprland : l'appli n'hérite pas de l'environnement de Quickshell.
    function executer(cmd) { Quickshell.execDetached(Hyprland.usingLua ? ["hyprctl", "dispatch", "hl.dsp.exec_cmd(" + JSON.stringify(cmd) + ")"] : ["hyprctl", "dispatch", "exec", cmd]); }
    readonly property string quitter: Hyprland.usingLua ? "hyprctl dispatch 'hl.dsp.exit()'" : "hyprctl dispatch exit"
    function lancer(app) {
        const cmd = app.command.map(fini).join(" ");
        executer(app.runInTerminal ? "kitty -e " + cmd : cmd);
        lancement = { nom: app.name, icone: app.icon };
        finLancement.restart();
    }
    function icone(nom) {
        if (!nom) return "";
        if (nom.startsWith("/")) return "file://" + nom;
        if (nom.includes("://")) return nom;
        return Quickshell.iconPath(nom, true) || iconesNeuves[nom] || Quickshell.iconPath("application-x-executable");
    }
    // La liste des icônes est lue une seule fois au lancement : pour une appli installée ensuite, on cherche son logo sur le disque.
    property var iconesNeuves: ({})
    Connections { target: DesktopEntries.applications; function onValuesChanged() { rechercheIcones.restart(); } }
    Timer { id: rechercheIcones; interval: 2500; running: true
        onTriggered: { const l = [...new Set(DesktopEntries.applications.values.map(a => a.icon).filter(n => n && !n.includes("/") && !Quickshell.iconPath(n, true)))];
            if (l.length) { chercheIcones.command = [Quickshell.env("HOME") + "/.local/share/ile/icones.sh"].concat(l); chercheIcones.running = true; } } }
    Process { id: chercheIcones
        stdout: StdioCollector { onStreamFinished: { const m = {}; for (const l of text.trim().split("\n")) { const [n, f] = l.split("\t"); if (f) m[n] = "file://" + f; } e.iconesNeuves = m; } } }
    function montrerOsd(glyphe, valeur) { if (ouvert) return; osd = { glyphe: glyphe, valeur: valeur }; finOsd.restart(); }
    function retirer(n) { popups = popups.filter(x => x !== n); }

    Timer { id: finOsd; interval: 1400; onTriggered: e.osd = null }
    Timer { id: finLancement; interval: 2600; onTriggered: e.lancement = null }
    Timer { id: pret; interval: 2000; running: true }

    Connections {
        target: e.sortie ? e.sortie.audio : null
        function onVolumeChanged() { e.voirVolume(); }
        function onMutedChanged() { e.voirVolume(); }
    }
    onSortieChanged: pret.restart()
    function voirVolume() {
        if (pret.running) return;
        const a = sortie.audio;
        montrerOsd(a.muted ? "\uf026" : "\uf028", a.muted ? 0 : a.volume);
    }

    NotificationServer {
        bodySupported: true; bodyMarkupSupported: true; imageSupported: true
        actionsSupported: true; persistenceSupported: true; keepOnReload: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => e.retirer(n));
            if (n.lastGeneration) return;
            if (!e.nePasDeranger || n.urgency === NotificationUrgency.Critical)
                e.popups = [n].concat(e.popups).slice(0, 3);
        }
        id: serveur
    }
    readonly property var notifs: serveur.trackedNotifications

    // Visualiseur : cava ne tourne que pendant la lecture.
    Process {
        running: e.joue
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: l => { const v = l.split(";"); if (v.length >= 6) e.bandes = v.slice(0, 6).map(x => Number(x) / 100); }
        }
        onExited: e.bandes = [0, 0, 0, 0, 0, 0]
    }

    // Fond animé en pause quand une fenêtre en mosaïque ou en plein écran le recouvre.
    readonly property bool fondCache: Hyprland.monitors.values.length > 0
        && Hyprland.monitors.values.every(m => m.activeWorkspace && m.activeWorkspace.toplevels.values.length > 0)
    readonly property bool economie: UPower.onBattery && !reg.animeBatterie
    readonly property bool fondFige: fondCache || economie
    onFondFigeChanged: delaiFond.restart()
    // Écran branché ou débranché pendant la pause : on réveille le lecteur, le temps qu'il dessine sur le nouvel écran
    Connections { target: Quickshell; function onScreensChanged() { if (e.fondFige) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ile", "fond-pause", "non"]); repriseFond.restart(); } } }
    Timer { id: repriseFond; interval: 3000; onTriggered: delaiFond.restart() }
    Timer { id: delaiFond; interval: 600; running: true
        onTriggered: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/ile", "fond-pause", e.fondFige ? "oui" : "non"]) }

    IpcHandler {
        target: "ile"; function accent(c: string): void { Etat.reg.accent = c; }
        function basculer(page: string): void { e.basculer(page); }
        function ouvrir(page: string): void { e.ouvrir(page); }
        function fermerNotifs(appli: string): string { const l = e.notifs.values.filter(n => n.appName === appli); l.forEach(n => n.dismiss()); return l.length + " fermée(s)"; }
        function vpn(): void { Vpn.basculer(); }
        function lancer(id: string): void { const a = DesktopEntries.byId(id); if (a) e.lancer(a); }
        function annulerMotDePasse(): void { if (agent.flow) agent.flow.cancelAuthenticationRequest(); }
        function hyprland(cle: string, json: string): string { if (!(cle in e.defauts)) return "inconnu"; e.regler(cle, JSON.parse(json)); return "ok"; }
        function option(cle: string, json: string): string { if (!(cle in reg)) return "inconnu"; reg[cle] = JSON.parse(json); return "ok"; }
        function ecran(nom: string, json: string): void { e.reglerEcran(nom, JSON.parse(json)); }
        function garder(): void { e.garderEcrans(); }
        function epingler(id: string): void { e.epingler(id); }
        function etat(): string { return JSON.stringify({ page: e.ouvert ? e.page : "", confirme: e.confirme, erreur: e.erreurHypr, nuit: e.nuitActive, polkit: agent.flow !== null, enregistre: agent.isRegistered }); }
        function filmer(): void { e.enregistrer(false); }
        function minuteur(s: int): void { e.minuteur = s; }
        function fermer(): void { e.ouvert = false; }
        function lumiere(v: real): void { e.montrerOsd("\uf185", v); }
    }
}
