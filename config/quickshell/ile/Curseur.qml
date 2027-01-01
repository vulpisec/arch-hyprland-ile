import QtQuick
Item {
    id: c
    property real valeur: 0
    property color teinte: Etat.texte
    property bool molette: true
    signal regle(real v)
    implicitHeight: 18
    Rectangle { id: rail; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: z.containsMouse || z.pressed ? 8 : 5; radius: 4; color: "#2b3743"
        Behavior on height { NumberAnimation { duration: 120 } }
        Rectangle { height: parent.height; radius: 4; color: c.teinte; width: Math.max(0, Math.min(1, c.valeur)) * parent.width } }
    MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        function va(m) { c.regle(Math.max(0, Math.min(1, m.x / width))); }
        onPressed: m => va(m); onPositionChanged: m => { if (pressed) va(m); }
        onWheel: w => !c.molette ? w.accepted = false : c.regle(Math.max(0, Math.min(1, c.valeur + (w.angleDelta.y > 0 ? .05 : -.05)))) }
}
