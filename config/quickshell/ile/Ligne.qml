import QtQuick
Rectangle {
    id: l
    property string glyphe
    property string titre
    property string detail
    property bool actif: false
    signal clic()
    width: parent ? parent.width : 0; height: 34; radius: 3
    color: z.containsMouse ? Etat.survol : actif ? Etat.carte : "transparent"
    Ico { id: g; x: 10; width: 20; anchors.verticalCenter: parent.verticalCenter; text: l.glyphe; color: l.actif ? Etat.accent : Etat.doux }
    Txt { anchors { left: g.right; leftMargin: 10; right: d.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: l.titre }
    Txt { id: d; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: l.detail; color: Etat.doux; font.pixelSize: 11 }
    MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: l.clic() }
}
