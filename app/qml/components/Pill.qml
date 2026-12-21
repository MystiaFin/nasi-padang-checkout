import QtQuick
import QtQuick.Layouts

// rounded label; children are laid out in a row
Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + 28
    implicitHeight: 36
    radius: height / 2

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 8
    }
}
