pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
// Météo Open-Meteo : aucune requête tant qu'aucune ville n'est choisie.
Singleton {
    id: m
    property var data: null
    property string erreur: ""
    property real quand: 0
    readonly property var reg: Etat.reg
    readonly property string ville: reg.ville
    onVilleChanged: Qt.callLater(rafraichir)   // les réglages arrivent après le premier appel, la ville avant ses coordonnées
    function chercher(v) { v = v.trim(); erreur = "";
        if (!v) { reg.ville = ""; reg.lat = 0; reg.lon = 0; data = null; return; }
        geo.exec(["curl", "-sfG", "-m", "15", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + v, "-d", "count=1&language=fr"]); }
    function rafraichir() { if (reg.ville && Date.now() - quand > 1800000) lire(); }
    function lire() { quand = Date.now();
        tele.exec(["curl", "-sf", "-m", "15", "https://api.open-meteo.com/v1/forecast?latitude=" + reg.lat + "&longitude=" + reg.lon + "&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset&timezone=auto&forecast_days=4"]); }
    Process { id: geo; stdout: StdioCollector { onStreamFinished: { try { const r = JSON.parse(text).results[0]; m.reg.ville = r.name; m.reg.lat = Math.round(r.latitude * 100) / 100; m.reg.lon = Math.round(r.longitude * 100) / 100; m.lire(); } catch (x) { m.erreur = "Ville introuvable"; } } } }
    Process { id: tele; onExited: c => { if (c) m.quand = Date.now() - 1500000; }
        stdout: StdioCollector { onStreamFinished: { try { m.data = JSON.parse(text); } catch (x) {} } } }
    function glyphe(c, jour) { return c === 0 ? (jour ? "\ue30d" : "\ue32b") : c <= 2 ? (jour ? "\ue302" : "\ue37e") : c === 3 ? "\ue312" : c <= 48 ? "\ue313" : c <= 67 || (c >= 80 && c <= 82) ? "\ue318" : c <= 86 ? "\ue31a" : "\ue31d"; }
    function couleur(c, jour) { return c <= 1 ? (jour ? "#ffcf5a" : "#fff3c4") : c <= 48 ? "#d9d3ea" : c <= 82 ? "#7fa8ff" : "#ffffff"; }
}
