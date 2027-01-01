import QtQuick
// Petit bouton arrondi avec du texte.
Rectangle {
    id: b
    property string texte
    property string glyphe
    property bool actif: false
    signal clic()
    implicitWidth: l.implicitWidth + 26; implicitHeight: 28; radius: 3; opacity: enabled ? 1 : .4
    color: actif ? Etat.accent : z.containsMouse ? Etat.survol : Etat.carte
    Behavior on color { ColorAnimation { duration: 120 } }
    Row { id: l; anchors.centerIn: parent; spacing: 7
        Ico { visible: b.glyphe !== ""; text: b.glyphe; font.pixelSize: 12; color: b.actif ? Etat.fond : Etat.doux; anchors.verticalCenter: parent.verticalCenter }
        Txt { text: b.texte; font.pixelSize: 12; color: b.actif ? Etat.fond : Etat.texte } }
    MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clic() }
}
