import QtQuick
import Quickshell
// Avancement d'un long travail (claude-suivi) : barre, heure de la mesure, et bouton pour fermer
Rectangle { id: r
    readonly property var d: Claude.suivi
    SystemClock { id: h; precision: SystemClock.Minutes; enabled: r.visible }
    readonly property int age: d ? Math.floor((h.date.getTime() / 1000 - d.heure) / 60) : 0
    visible: Claude.suiviVu; width: 620; height: 74; radius: 3; color: Etat.carte
    Txt { x: 14; y: 9; width: 440; font.weight: Font.DemiBold; text: r.d ? r.d.titre : "" }
    Txt { y: 9; anchors { right: parent.right; rightMargin: 44 } font.weight: Font.DemiBold; color: Etat.accent; text: Math.floor(Claude.part * 100) + " %" }
    Bouton { anchors { right: parent.right; rightMargin: 8 } y: 5; width: 26; height: 26; glyphe: "\uf00d"; taille: 11; onClic: Claude.fermerSuivi() }
    Rectangle { x: 14; y: 35; width: 592; height: 6; radius: 3; color: "#2b3743"
        Rectangle { height: 6; radius: 3; color: r.d && r.d.fini ? "#7bd88f" : Etat.accent; width: 592 * Claude.part } }
    Txt { x: 14; y: 49; width: 592; font.pixelSize: 11; color: !r.d || r.d.fini || r.age < 75 ? Etat.doux : Etat.orange
        text: !r.d ? "" : r.d.fait + " sur " + r.d.total + " · " + r.d.fin + " · mesuré à " + Qt.formatTime(new Date(r.d.heure * 1000), "HH:mm") + (r.d.fini || r.age < 75 ? "" : ", mesure ancienne") }
}
