import QtQuick
Rectangle { id: tu; property string g; property string t; property string d; property bool on: false; signal clic(); signal droit()
        width: 201; height: 54; radius: 3; color: on ? "#1d4a42" : tz.containsMouse ? Etat.survol : Etat.carte
        Behavior on color { ColorAnimation { duration: 140 } }
        Ico { id: tg; x: 16; width: 20; anchors.verticalCenter: parent.verticalCenter; text: tu.g; color: tu.on ? Etat.accent : Etat.doux }
        Column { anchors { left: tg.right; leftMargin: 12; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            Txt { width: parent.width; text: tu.t; font.weight: Font.DemiBold; font.pixelSize: 12 }
            Txt { width: parent.width; text: tu.d; color: Etat.doux; font.pixelSize: 11 } }
        MouseArea { id: tz; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor; onClicked: m => m.button === Qt.RightButton ? tu.droit() : tu.clic() } }

