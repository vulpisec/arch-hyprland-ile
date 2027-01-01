import QtQuick
// Réglette sur un dégradé, pour choisir une couleur
Item { id: re
    property real v: 0; property alias pressed: rz.pressed; property alias degrade: rf.gradient; signal regle(real v)
    width: 340; height: 18
    Rectangle { id: rf; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 10; radius: 5 }
    Rectangle { width: 18; height: 18; radius: 3; x: re.v * (re.width - width); color: Etat.accent; border { width: 3; color: Etat.texte } }
    MouseArea { id: rz; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
        function va(m) { re.regle(Math.max(0, Math.min(1, (m.x - 9) / (width - 18)))); }
        onPressed: m => va(m); onPositionChanged: m => { if (pressed) va(m); } }
}
