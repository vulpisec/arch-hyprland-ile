import QtQuick
import Quickshell
import Quickshell.Services.Notifications
// Une notification : utilisée en popup et dans l'onglet.
Item {
    id: r
    required property var modelData
    readonly property var n: modelData
    property bool popup: false
    // Notification de progression (notify-send -h int:value:42) : barre, et reste affichée jusqu'à 100 %
    readonly property real avance: n && n.hints && n.hints["value"] !== undefined ? Math.max(0, Math.min(100, Number(n.hints["value"]))) : -1
    implicitHeight: Math.max(58, col.implicitHeight + 20)
    readonly property bool survole: h.hovered
    HoverHandler { id: h }
    Timer { running: r.popup && !h.hovered && !(r.avance >= 0 && r.avance < 100) && r.n && r.n.urgency !== NotificationUrgency.Critical
        interval: r.n && r.n.expireTimeout > 0 ? Math.max(2500, r.n.expireTimeout * (r.n.expireTimeout < 100 ? 1000 : 1)) : Etat.reg.dureeNotif * 1000
        onTriggered: Etat.retirer(r.n) }
    Rectangle { visible: !r.popup; anchors.fill: parent; radius: 3; color: Etat.carte }
    TapHandler { onTapped: {
        const a = r.n.actions.find(x => x.identifier === "default");
        if (a) a.invoke(); else if (r.popup) Etat.retirer(r.n);
        if (a) r.n.dismiss();
    } }
    Rectangle { id: rond; width: 38; height: 38; radius: 19; color: "#25303b"; x: 12; anchors.verticalCenter: parent.verticalCenter; clip: true
        Image { id: im; anchors.centerIn: parent; width: 24; height: 24; sourceSize: Qt.size(48, 48); asynchronous: true
            fillMode: Image.PreserveAspectFit
            source: r.n ? (r.n.image || Etat.icone(r.n.appIcon || (DesktopEntries.heuristicLookup(r.n.desktopEntry || r.n.appName) ?? {icon: ""}).icon)) : "" }
        Ico { anchors.centerIn: parent; visible: im.status !== Image.Ready; text: "\uf0f3"; color: Etat.accent } }
    Column { id: col; spacing: 2; anchors { left: rond.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        Txt { width: parent.width - 26; text: r.n ? r.n.appName || "Système" : ""; color: Etat.doux; font.pixelSize: 10 }
        Txt { width: parent.width; text: r.n ? r.n.summary : ""; font.weight: Font.DemiBold }
        Txt { width: parent.width; visible: text !== ""; text: r.n ? r.n.body : ""; textFormat: Text.StyledText; color: "#bcc8d3"; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 3; linkColor: Etat.accent }
        Item { visible: r.avance >= 0; width: parent.width; height: 14
            Rectangle { y: 6; width: parent.width - 44; height: 6; radius: 3; color: "#2b3743"
                Rectangle { height: 6; radius: 3; color: Etat.accent; width: parent.width * Math.max(0, r.avance) / 100; Behavior on width { NumberAnimation { duration: 400 } } } }
            Txt { anchors.right: parent.right; y: 1; text: Math.round(r.avance) + " %"; color: Etat.doux; font.pixelSize: 11 } }
        Row { spacing: 6; topPadding: 4; visible: rep.count > 0
            Repeater { id: rep; model: r.n ? r.n.actions.filter(a => a.identifier !== "default" && a.text) : []
                Rectangle { required property var modelData; width: at.implicitWidth + 20; height: 24; radius: 3; color: za.containsMouse ? "#3a4856" : "#2a3541"
                    Txt { id: at; anchors.centerIn: parent; text: parent.modelData.text; font.pixelSize: 11 }
                    MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; onClicked: { const n = r.n; parent.modelData.invoke(); if (n && !n.resident) n.dismiss(); } } } } } }
    Bouton { visible: h.hovered; glyphe: "\uf00d"; taille: 11; width: 22; height: 22; anchors { right: parent.right; top: parent.top; margins: 6 } onClic: r.n.dismiss() }
}
