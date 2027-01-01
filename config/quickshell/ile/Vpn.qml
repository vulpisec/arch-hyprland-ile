pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VPN WireGuard géré par NetworkManager. L'état suit le réseau en direct, même si le VPN est coupé ailleurs.
Singleton {
    id: v
    readonly property string nom: "VPN"
    readonly property string itf: "wg0"
    property bool existe: false
    property bool actif: false
    property bool repond: true      // faux : activé, mais la box ne répond pas
    readonly property bool occupe: bascule.running
    readonly property string detail: occupe ? "Un instant…" : !actif ? "Coupé" : repond ? "Activé" : "Pas de réponse"
    function basculer() { if (occupe) return; bascule.command = ["timeout", "20", "nmcli", "connection", actif ? "down" : "up", nom]; bascule.running = true; }
    function dire(t, d) { Quickshell.execDetached(["notify-send", "-a", "VPN", "-i", "network-vpn", t, d]); }
    onActifChanged: { repond = true; if (actif) verifie.restart(); else verifie.stop(); }

    Process { id: bascule
        onExited: code => { lit.running = true; if (code !== 0) v.dire("VPN", "Le changement n'a pas marché."); } }
    Process { id: lit; running: true
        command: ["sh", "-c", "[ -e /sys/class/net/" + v.itf + " ] && echo actif; nmcli -g NAME connection show | grep -qx '" + v.nom + "' && echo existe"]
        stdout: StdioCollector { onStreamFinished: { v.actif = text.includes("actif"); v.existe = text.includes("existe"); } } }
    Process { running: true; command: ["ip", "-o", "monitor", "link"]; stdout: SplitParser { onRead: l => { if (l.includes(v.itf)) attend.restart(); } } }
    Timer { id: attend; interval: 300; onTriggered: lit.running = true }
    // Trois secondes après l'activation, on vérifie que l'autre bout répond vraiment
    Timer { id: verifie; interval: 3000; onTriggered: essai.running = true }
    Process { id: essai; command: ["ping", "-c", "3", "-W", "2", "-I", v.itf, "1.1.1.1"]
        onExited: code => { if (!v.actif) return; v.repond = code === 0; if (code !== 0) v.dire("Le VPN ne répond pas", "Internet peut être bloqué : clique sur le bouclier pour le couper."); } }
}
