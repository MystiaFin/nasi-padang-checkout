import QtQuick
import QtQuick.Layouts

Rectangle {
    color: Theme.lowest

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 32
        anchors.rightMargin: 32
        spacing: 20

        Image {
            source: "../logo.png"
            Layout.preferredHeight: 44
            fillMode: Image.PreserveAspectFit
            mipmap: true
        }

        Rectangle { width: 1; height: 24; color: Theme.outlineVariant; opacity: 0.5 }

        Pill {
            color: Theme.containerLow

            Icon { text: "sensors"; color: Theme.tertiary; font.pixelSize: 18 }
            BodyText { text: "Meja Pemindaian #02"; color: Theme.textVariant; font.pixelSize: 15; font.weight: Font.DemiBold }
        }

        Item { Layout.fillWidth: true }

        Pill {
            color: Theme.containerHighest

            Icon { text: "help"; color: Theme.primary; font.pixelSize: 20 }
            BodyText { text: "Bantuan"; font.pixelSize: 15; font.weight: Font.DemiBold }
        }
    }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.shadowLine }
}
