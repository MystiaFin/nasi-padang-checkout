import QtQuick
import QtQuick.Layouts

// covers the whole window after "konfirmasi pesanan"
Rectangle {
    id: dialog

    // total price text, like "Rp 43.000"
    property string totalText: ""

    signal finished

    color: Theme.scrim

    // blocks clicks on the screen behind
    MouseArea { anchors.fill: parent }

    Rectangle {
        anchors.centerIn: parent
        width: 448
        height: doneColumn.implicitHeight + 80
        radius: 32
        color: Theme.lowest

        ColumnLayout {
            id: doneColumn
            anchors.centerIn: parent
            width: parent.width - 80
            spacing: 20

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 80; height: 80; radius: 40
                color: Theme.tertiaryFixed
                Icon { anchors.centerIn: parent; text: "check"; color: Theme.tertiaryFixedText; font.pixelSize: 44 }
            }

            BodyText { text: "Pesanan Dikonfirmasi"; font.pixelSize: 28; font.weight: Font.Bold; Layout.alignment: Qt.AlignHCenter }

            BodyText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                text: "Total yang dibayar pelanggan: <b><font color='" + Theme.primary + "'>" + dialog.totalText + "</font></b>."
                color: Theme.textVariant
                font.pixelSize: 18
            }

            PillButton {
                Layout.alignment: Qt.AlignHCenter
                label: "Selesai"
                textColor: "white"
                color: Theme.primary
                onClicked: dialog.finished()
            }
        }
    }
}
