pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Mesures du système : ne lit rien quand personne ne regarde.
Singleton {
    id: m
    property int lecteurs: 0
    property var av: null
    property real cpu: 0; property real gpu: 0; property real ram: 0; property string ramt; property real disque: 0; property string disquet; property int temp: 0
    property int tSsd: 0; property int tWifi: 0; property int tRam: 0; property int vent: -1
    property real recu: 0; property real emis: 0
    onLecteursChanged: if (lecteurs === 0) av = null
    function debit(o) { return o > 1048576 ? (o / 1048576).toFixed(1) + "M" : Math.round(o / 1024) + "K"; }
    Timer { running: m.lecteurs > 0; repeat: true; triggeredOnStart: true; interval: !m.av ? 500 : Etat.economie ? 5000 : 2500; onTriggered: lit.running = true }
    Process { id: lit
        command: ["sh", "-c", "read -r l < /proc/stat; echo \"$l\"; awk '/^MemTotal|^MemAvailable/{print $2}' /proc/meminfo; df -Pk /home | awk 'NR==2{print $3,$2}'; for h in /sys/class/hwmon/hwmon*; do read -r n < $h/name; [ \"$n\" = coretemp ] && read -r t < $h/temp1_input; case $n in nvme) read -r s < $h/temp1_input;; iwlwifi*) read -r w < $h/temp1_input;; dell_smm) read -r v < $h/fan1_input;; esac; done 2>/dev/null; for z in /sys/class/thermal/thermal_zone*; do read -r n < $z/type; [ \"$n\" = TMEM ] && read -r q < $z/temp; done 2>/dev/null; echo ${t:-0} ${s:-0} ${w:-0} ${q:-0} ${v:--1}; cat /sys/class/drm/card*/gt/gt0/rc6_residency_ms 2>/dev/null | head -1; awk '/^ *(wl|en)/{r+=$2;e+=$10}END{print r+0,e+0}' /proc/net/dev"]
        stdout: StdioCollector { onStreamFinished: {
            const l = text.trim().split("\n"); if (l.length < 7) return;
            const c = l[0].split(/\s+/).slice(1, 9).map(Number), n = { t: c.reduce((a, b) => a + b), o: c[3] + c[4], h: Date.now(), g: Number(l[5]), r: l[6].split(" ").map(Number) }, a = m.av;
            if (a) { const s = (n.h - a.h) / 1000;
                m.cpu = 1 - (n.o - a.o) / Math.max(1, n.t - a.t); m.gpu = Math.max(0, Math.min(1, 1 - (n.g - a.g) / (n.h - a.h)));
                m.recu = (n.r[0] - a.r[0]) / s; m.emis = (n.r[1] - a.r[1]) / s; }
            m.av = n;
            const mt = Number(l[1]), ma = Number(l[2]); m.ram = 1 - ma / mt; m.ramt = ((mt - ma) / 1048576).toFixed(1) + " / " + (mt / 1048576).toFixed(0) + " Go";
            const d = l[3].split(" ").map(Number); m.disque = d[0] / d[1]; m.disquet = (d[0] / 1048576).toFixed(0) + " / " + (d[1] / 1048576).toFixed(0) + " Go";
            const k = l[4].split(" ").map(Number), g = x => Math.round(k[x] / 1000); m.temp = g(0); m.tSsd = g(1); m.tWifi = g(2); m.tRam = g(3); m.vent = k[4];
        } } }
}
