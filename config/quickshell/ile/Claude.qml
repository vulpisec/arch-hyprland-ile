pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel

// Ce que fait Claude sur ce PC, et ses demandes en attente. Affiche et ouvre des pages : ne répond et n'autorise jamais rien.
Singleton {
    id: c
    readonly property string maison: Quickshell.env("HOME")
    readonly property string dossier: maison + "/.local/state/ile/signes"
    property int lecteurs: 0        // l'aperçu n'est lu que lorsqu'il est affiché
    property bool distance: false
    property string projet: "https://claude.ai/code"
    property var fils: []
    property var signes: []
    function voir(url) { if (!url.startsWith("https://claude.ai/")) return; Etat.ouvert = false; Quickshell.execDetached(["xdg-open", url]); }
    function repondre(id) { voir(projet === "https://claude.ai/code" ? projet : projet + "?thread=" + id); }
    function masquer(id) { Quickshell.execDetached([maison + "/.local/bin/claude-signe", id, "fini"]); }
    // L'accès à distance ne démarre que par un clic ici : service sans démarrage automatique, arrêté avec la session
    property bool attente: false
    property string souci: ""
    function donner() { if (attente || distance) return; souci = ""; attente = true; Quickshell.execDetached(["sh", "-c", "systemctl --user reset-failed claude-acces 2>/dev/null; systemctl --user restart claude-acces"]); relit.restart(); }
    function couper() { attente = true; Quickshell.execDetached(["sh", "-c", "systemctl --user stop claude-acces; pkill -INT -f '^([^ ]*/)?claude remote-control'"]); relit.restart(); }

    Timer { id: relit; interval: 5000; onTriggered: { c.attente = false; lit.running = true; } }
    Timer { running: c.lecteurs > 0; interval: 4000; repeat: true; triggeredOnStart: true; onTriggered: lit.running = true }
    Process { id: lit; running: true; command: ["python3", c.maison + "/.local/share/ile/apercu-claude.py"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); if (!c.attente) { c.distance = d.distance; c.souci = d.souci; } c.projet = d.projet; if (JSON.stringify(d.fils) !== JSON.stringify(c.fils)) c.fils = d.fils; } catch (x) {} } } }

    // Avancement d'un long travail, écrit par « claude-suivi »
    property var suivi: null
    readonly property bool suiviVu: suivi !== null && !suivi.ferme
    readonly property real part: suivi ? Math.max(0, Math.min(1, suivi.fait / suivi.total)) : 0
    function fermerSuivi() { const d = Object.assign({}, suivi, { ferme: true }); suivi = d; fs.setText(JSON.stringify(d)); }
    FileView { id: fs; path: c.maison + "/.local/state/ile/suivi.json"; printErrors: false; watchChanges: true; onFileChanged: reload(); onSaved: reload()
        onLoaded: { try { const d = JSON.parse(text()); c.suivi = d.total > 0 ? d : null; } catch (x) {} } }

    // Un petit fichier par demande, écrit par « claude-signe »
    FolderListModel { id: dos; folder: "file://" + c.dossier; nameFilters: ["cmsg_*.txt"]; showDirs: false }
    Instantiator { model: dos
        QtObject { id: q; required property string fileName; readonly property string cle: fileName.replace(".txt", "")
            property FileView f: FileView { path: c.dossier + "/" + q.fileName; printErrors: false; watchChanges: true; onFileChanged: reload()
                onLoaded: { const t = text().trim().slice(0, 300); if (!t) return; const neuf = !c.signes.some(x => x.id === q.cle && x.texte === t);
                    c.signes = c.signes.filter(x => x.id !== q.cle).concat([{ id: q.cle, texte: t }]);
                    if (neuf) Quickshell.execDetached(["notify-send", "-a", "Claude", "Claude a besoin de toi", t.replace(/&/g, "&amp;").replace(/</g, "&lt;")]); } } }
        onObjectRemoved: (i, o) => c.signes = c.signes.filter(x => x.id !== o.cle) }
}
