import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets

// Applis épinglées et ouvertes, en colonne dans le rail.
Column {
    id: w
    spacing: 2
    function ident(appId) { const d = DesktopEntries.heuristicLookup(appId); return d ? d.id : appId; }
    readonly property var liste: {
        DesktopEntries.applications.values.length;   // lue après le lancement : la liste doit se refaire quand elle arrive
        const o = [];
        for (const id of Etat.reg.epingles) if (DesktopEntries.byId(id)) o.push({ id: id, app: DesktopEntries.byId(id), fen: [] });
        for (const t of ToplevelManager.toplevels.values) {
            const id = ident(t.appId); let x = o.find(y => y.id === id);
            if (!x) { x = { id: id, app: DesktopEntries.byId(id), fen: [] }; o.push(x); }
            x.fen.push(t);
        }
        return o;
    }
    Repeater { model: ScriptModel { values: w.liste; objectProp: "id" }
        Item {
            id: i
            required property var modelData
            readonly property bool active: modelData.fen.some(t => t.activated)
            width: 54; height: 38
            Rectangle { anchors.fill: parent; color: z.pressed ? Etat.trait : z.containsMouse || i.active ? Etat.survol : "transparent" }
            // Un trait au bord du rail : long pour l'appli active, court si elle est ouverte
            Rectangle { visible: i.modelData.fen.length > 0; width: 3; height: i.active ? 38 : 8; anchors.verticalCenter: parent.verticalCenter; color: i.active ? Etat.accent : Etat.doux
                Behavior on height { NumberAnimation { duration: 140 } } }
            IconImage { anchors.centerIn: parent; implicitSize: 24; asynchronous: true; source: Etat.icone(i.modelData.app ? i.modelData.app.icon : i.modelData.id) }
            MouseArea { id: z; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                onClicked: m => {
                    const f = i.modelData.fen;
                    if (m.button === Qt.RightButton) { if (i.modelData.app) Etat.epingler(i.modelData.app.id); return; }
                    if (m.button === Qt.MiddleButton || !f.length) { if (i.modelData.app) Etat.lancer(i.modelData.app); }
                    else f[(f.findIndex(t => t.activated) + 1) % f.length].activate();
                } }
        } }
}
