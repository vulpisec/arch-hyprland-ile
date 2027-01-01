import QtQuick
Rectangle {
    id: b
    property string glyphe
    property bool actif: false
    property bool pastille: false
    property color teinte: Etat.doux
    property alias taille: i.font.pixelSize
    property alias survole: z.containsMouse
    signal clic()
    implicitWidth: 30; implicitHeight: 30; radius: 3
    color: actif ? Etat.texte : z.containsMouse ? Etat.survol : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: z.pressed ? .9 : 1
    Behavior on scale { NumberAnimation { duration: 90 } }
    Ico { id: i; anchors.centerIn: parent; text: b.glyphe; color: b.actif ? Etat.fond : z.containsMouse ? Etat.texte : b.teinte }
    Rectangle { visible: b.pastille; width: 7; height: 7; radius: 4; color: Etat.orange; anchors { right: parent.right; top: parent.top; margins: 3 } }
    MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clic() }
}
