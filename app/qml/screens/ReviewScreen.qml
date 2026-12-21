import QtQuick
import QtQuick.Layouts

import "../components"
import "../checkout.js" as Checkout

// step 2: verifikasi lauk
RowLayout {
    id: screen

    // detected items, see checkout.js
    property var items: []

    // annotated photo from the model, and "N instans terdeteksi"
    property string resultImage: ""
    property string resultMeta: ""

    signal countChangeRequested(int index, int delta)
    signal rescanRequested
    signal continueRequested

    readonly property int total: Checkout.total(items)

    spacing: 28

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        spacing: 20

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 32
            color: Theme.inverseSurface
            clip: true

            Image {
                anchors.fill: parent
                source: screen.resultImage
                fillMode: Image.PreserveAspectFit
                cache: false
            }

            Pill {
                x: 16; y: 16
                implicitHeight: 32
                color: Theme.glass

                Rectangle { width: 10; height: 10; radius: 5; color: Theme.tertiary }
                BodyText { text: screen.resultMeta; font.pixelSize: 13; font.weight: Font.DemiBold }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            radius: 32
            color: Theme.lowest

            RowLayout {
                anchors.fill: parent
                anchors.margins: 20

                Rectangle {
                    width: 40; height: 40; radius: 20
                    color: Theme.container
                    Icon { anchors.centerIn: parent; text: "info"; color: Theme.primary; font.pixelSize: 22 }
                }

                BodyText { text: "Kurang pas?"; font.pixelSize: 18; font.weight: Font.DemiBold; Layout.leftMargin: 8 }

                Item { Layout.fillWidth: true }

                PillButton {
                    icon: "cached"
                    label: "Scan Ulang"
                    color: Theme.containerHigh
                    onClicked: screen.rescanRequested()
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        spacing: 20

        ColumnLayout {
            spacing: 2
            BodyText { text: "Periksa Hasil Pindai"; font.pixelSize: 28; font.weight: Font.Bold }
            BodyText { text: "Sesuaikan jumlah lauk sebelum lanjut ke konfirmasi pesanan."; color: Theme.textVariant; font.pixelSize: 16 }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: screen.items

            BodyText {
                anchors.centerIn: parent
                visible: screen.items.length === 0
                text: "Tidak ada lauk terdeteksi. Coba scan ulang."
                color: Theme.textVariant
                font.pixelSize: 16
            }

            delegate: Rectangle {
                id: itemRow

                required property var modelData
                required property int index

                // 64 px keeps five classes on screen without scrolling
                width: ListView.view.width
                height: 64
                radius: 16
                color: Theme.lowest
                opacity: modelData.count === 0 ? 0.5 : 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 26
                    anchors.rightMargin: 20
                    spacing: 16

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        BodyText { text: itemRow.modelData.name; font.pixelSize: 18; font.weight: Font.DemiBold }
                        BodyText { text: Checkout.rupiah(itemRow.modelData.price) + " / " + itemRow.modelData.unit; color: Theme.textVariant; font.pixelSize: 16 }
                    }

                    // minus, count, plus
                    Rectangle {
                        implicitWidth: stepper.implicitWidth + 8
                        implicitHeight: 48
                        radius: 24
                        color: Theme.containerLow

                        RowLayout {
                            id: stepper
                            anchors.centerIn: parent
                            spacing: 0

                            Repeater {
                                // delta 0 is the count in the middle
                                model: [{ icon: "remove", delta: -1 }, { icon: "", delta: 0 }, { icon: "add", delta: 1 }]

                                delegate: Item {
                                    id: stepperCell

                                    required property var modelData

                                    readonly property bool isCount: modelData.delta === 0

                                    implicitWidth: isCount ? 32 : 40
                                    implicitHeight: 40

                                    Rectangle {
                                        anchors.fill: parent
                                        visible: !stepperCell.isCount
                                        radius: 20
                                        color: Theme.lowest
                                        scale: stepMouse.pressed ? 0.9 : 1

                                        Icon { anchors.centerIn: parent; text: stepperCell.modelData.icon; font.pixelSize: 18 }

                                        MouseArea {
                                            id: stepMouse
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: screen.countChangeRequested(itemRow.index, stepperCell.modelData.delta)
                                        }
                                    }

                                    BodyText {
                                        anchors.centerIn: parent
                                        visible: stepperCell.isCount
                                        text: itemRow.modelData.count
                                        font.pixelSize: 18
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                    }

                    BodyText {
                        Layout.preferredWidth: 110
                        horizontalAlignment: Text.AlignRight
                        text: Checkout.rupiah(itemRow.modelData.price * itemRow.modelData.count)
                        font.pixelSize: 18
                        font.weight: Font.Bold
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 116
            radius: 32
            color: Theme.lowest

            RowLayout {
                anchors.fill: parent
                anchors.margins: 20
                anchors.leftMargin: 28

                ColumnLayout {
                    spacing: 0
                    BodyText { text: "Total Tagihan:"; color: Theme.textVariant; font.pixelSize: 18; font.weight: Font.Medium }
                    BodyText { text: Checkout.rupiah(screen.total); color: Theme.primary; font.pixelSize: 32; font.weight: Font.ExtraBold }
                }

                Item { Layout.fillWidth: true }

                PillButton {
                    implicitHeight: 64
                    label: "Lanjut ke Checkout  →"
                    textColor: "white"
                    color: Theme.primary
                    enabled: screen.total > 0
                    opacity: enabled ? 1 : 0.4
                    onClicked: screen.continueRequested()
                }
            }
        }
    }
}
