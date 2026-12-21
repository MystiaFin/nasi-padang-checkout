import QtQuick
import QtQuick.Layouts

Rectangle {
    color: Theme.lowest

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 32
        anchors.rightMargin: 32
        spacing: 20

        BodyText { text: "Sentuh layar untuk berinteraksi"; color: Theme.textVariant; font.pixelSize: 13; font.weight: Font.DemiBold }
        Item { Layout.fillWidth: true }
        BodyText { text: "Rumah Makan Padang Rasa Asli"; color: Theme.textVariant; font.pixelSize: 13; font.weight: Font.DemiBold }
    }
}
