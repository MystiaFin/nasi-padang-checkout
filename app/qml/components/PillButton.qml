import QtQuick
import QtQuick.Layouts

Rectangle {
    id: button

    // material symbols name, empty for no icon
    property string icon: ""
    property string label: ""
    property color textColor: Theme.text
    property int fontSize: 18

    signal clicked

    implicitWidth: buttonRow.implicitWidth + 48
    implicitHeight: 56
    radius: height / 2
    scale: mouse.pressed ? 0.96 : 1

    Behavior on scale { NumberAnimation { duration: 80 } }

    RowLayout {
        id: buttonRow
        anchors.centerIn: parent
        spacing: 8

        Icon { text: button.icon; color: button.textColor; visible: button.icon !== ""; font.pixelSize: 22 }
        BodyText { text: button.label; color: button.textColor; font.pixelSize: button.fontSize; font.weight: Font.Bold }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (button.enabled) button.clicked()
    }
}
