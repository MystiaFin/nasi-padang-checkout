import QtQuick
import QtQuick.Layouts

// 1 pindai piring, 2 verifikasi lauk, 3 konfirmasi pesanan
Rectangle {
    id: stepBar

    // 1 to 3
    property int step: 1

    readonly property var stepNames: ["Pindai Piring", "Verifikasi Lauk", "Konfirmasi Pesanan"]

    color: Theme.containerLow

    RowLayout {
        anchors.centerIn: parent
        width: Math.min(parent.width - 64, 780)
        spacing: 16

        Repeater {
            model: stepBar.stepNames

            delegate: RowLayout {
                id: stepNode

                required property string modelData
                required property int index

                readonly property int number: index + 1
                readonly property bool isLast: number === stepBar.stepNames.length
                readonly property bool done: number < stepBar.step
                readonly property bool active: number === stepBar.step

                spacing: 16
                Layout.fillWidth: !isLast

                RowLayout {
                    spacing: 8

                    Rectangle {
                        width: 28; height: 28; radius: 14
                        color: stepNode.active ? Theme.primary : stepNode.done ? Theme.tertiaryFixed : Theme.containerHighest
                        border.width: stepNode.active ? 2 : 0
                        border.color: Theme.primaryRing

                        Icon {
                            anchors.centerIn: parent
                            visible: stepNode.done
                            text: "check"
                            font.pixelSize: 16
                            color: Theme.tertiaryFixedText
                        }

                        BodyText {
                            anchors.centerIn: parent
                            visible: !stepNode.done
                            text: stepNode.number
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: stepNode.active ? "white" : Theme.textVariant
                        }
                    }

                    BodyText {
                        text: stepNode.modelData
                        font.pixelSize: 15
                        font.weight: stepNode.active ? Font.Bold : stepNode.done ? Font.DemiBold : Font.Medium
                        color: stepNode.active ? Theme.primary : stepNode.done ? Theme.text : Theme.textVariant
                    }
                }

                // line to the next step
                Rectangle {
                    visible: !stepNode.isLast
                    Layout.fillWidth: true
                    height: 2
                    radius: 1
                    color: stepNode.done ? Theme.primaryLine : Theme.outlineSoft
                }
            }
        }
    }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.outlineFainter }
}
