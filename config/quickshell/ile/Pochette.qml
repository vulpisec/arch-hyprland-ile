import QtQuick
import Quickshell.Widgets
ClippingRectangle {
    property int rayon: 3
    radius: rayon; color: "#1d3a38"
    Ico { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: parent.width / 2.4; color: Etat.accent; visible: im.status !== Image.Ready }
    Image { id: im; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(256, 256); source: Etat.lecteur ? Etat.lecteur.trackArtUrl : "" }
}
