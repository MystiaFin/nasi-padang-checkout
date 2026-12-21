import QtQuick
import QtQuick.Layouts

import "../components"
import "../checkout.js" as Checkout

// step 3: konfirmasi pesanan
Item {
    id: screen

    // items after the customer's changes, see checkout.js
    property var items: []
    property string resultImage: ""

    // true while this step is on screen; the list and the clock only update then
    property bool active: false

    signal backRequested
    signal confirmRequested

    readonly property var chosenItems: active ? Checkout.chosenItems(items) : []
    readonly property string totalText: Checkout.rupiah(Checkout.total(items))

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width, 900)
        height: parent.height
        radius: 32
        color: Theme.lowest
        clip: true

        // accent bar
        Rectangle {
            width: parent.width
            height: 8
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.primary }
                GradientStop { position: 0.5; color: Theme.secondaryContainer }
                GradientStop { position: 1; color: Theme.tertiary }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 24
            anchors.topMargin: 28
            spacing: 16

            RowLayout {
                spacing: 16

                Rectangle {
                    width: 48; height: 48; radius: 24
                    color: Theme.tertiarySoft
                    Icon { anchors.centerIn: parent; text: "task_alt"; color: Theme.tertiary; font.pixelSize: 28 }
                }

                BodyText { text: "Konfirmasi Pesanan"; font.pixelSize: 34; font.weight: Font.Medium }

                Item { Layout.fillWidth: true }

                Pill {
                    color: Theme.tertiarySoft
                    Rectangle { width: 8; height: 8; radius: 4; color: Theme.tertiary }
                    BodyText { text: "Pesanan Siap Diproses"; color: Theme.tertiary; font.pixelSize: 13; font.weight: Font.DemiBold }
                }

                Pill {
                    color: Theme.containerLow
                    Icon { text: "restaurant"; color: Theme.secondary; font.pixelSize: 18 }
                    BodyText { text: "Makan di Tempat (Dine In)"; font.pixelSize: 13; font.weight: Font.DemiBold }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16

                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: 340
                    color: Theme.containerLow

                    Image {
                        id: confirmImage
                        anchors.fill: parent
                        anchors.margins: 12
                        source: screen.resultImage
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        clip: true
                    }

                    Rectangle {
                        anchors.left: confirmImage.left
                        anchors.right: confirmImage.right
                        anchors.bottom: confirmImage.bottom
                        anchors.margins: 12
                        height: 48
                        color: Theme.glassStrong

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Icon { text: "check_circle"; color: Theme.tertiary; font.pixelSize: 18 }
                            BodyText { text: "Citra yang Dipindai"; font.pixelSize: 13; font.weight: Font.DemiBold; Layout.fillWidth: true; elide: Text.ElideRight }
                            BodyText {
                                text: screen.active ? Qt.formatTime(new Date(), "HH:mm") + " WIB" : ""
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Theme.containerLow

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 12

                        RowLayout {
                            ColumnLayout {
                                spacing: 2
                                BodyText { text: "RINGKASAN PIRING"; color: Theme.textVariant; font.pixelSize: 13; font.weight: Font.DemiBold }
                                BodyText {
                                    font.pixelSize: 18
                                    font.weight: Font.DemiBold
                                    text: {
                                        let portions = 0

                                        for (const item of screen.chosenItems)
                                            portions += item.count

                                        return screen.chosenItems.length + " Jenis Lauk (" + portions + " Porsi)"
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            ColumnLayout {
                                spacing: 2
                                BodyText { text: "TOTAL TAGIHAN"; color: Theme.textVariant; font.pixelSize: 13; font.weight: Font.Bold; Layout.alignment: Qt.AlignRight }
                                BodyText { text: screen.totalText; color: Theme.primaryContainer; font.pixelSize: 32; font.weight: Font.ExtraBold }
                            }
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.outlineFaint }

                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: screen.chosenItems

                            delegate: Rectangle {
                                id: summaryRow

                                required property var modelData

                                width: ListView.view.width
                                height: 40
                                color: Theme.lowest

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    BodyText { text: summaryRow.modelData.name; font.pixelSize: 17; font.weight: Font.Medium }

                                    Pill {
                                        implicitHeight: 24
                                        color: Theme.containerHigh
                                        BodyText { text: summaryRow.modelData.count + "x"; color: Theme.textVariant; font.pixelSize: 13; font.weight: Font.DemiBold }
                                    }

                                    Item { Layout.fillWidth: true }

                                    BodyText {
                                        text: Checkout.rupiah(summaryRow.modelData.price * summaryRow.modelData.count)
                                        font.pixelSize: 17
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                PillButton {
                    radius: 0
                    implicitWidth: 190
                    icon: "arrow_back"
                    label: "Kembali"
                    fontSize: 20
                    color: Theme.containerHigh
                    onClicked: screen.backRequested()
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 56
                    color: confirmMouse.containsMouse ? Theme.primary : Theme.primaryContainer

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 24
                        anchors.rightMargin: 24
                        spacing: 12

                        Icon { text: "task_alt"; color: "white" }
                        BodyText { text: "Konfirmasi Pesanan"; color: "white"; font.pixelSize: 19; font.weight: Font.Bold; Layout.fillWidth: true }

                        Pill {
                            color: Theme.onPrimaryPill
                            BodyText { text: screen.totalText; color: "white"; font.pixelSize: 17; font.weight: Font.Bold }
                            Icon { text: "arrow_forward"; color: "white"; font.pixelSize: 20 }
                        }
                    }

                    MouseArea {
                        id: confirmMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: screen.confirmRequested()
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 6

                Icon { text: "info"; font.pixelSize: 16; color: Theme.textVariant }
                BodyText {
                    text: "Perlu mengubah jumlah? Tekan tombol <b>Kembali</b> untuk menyesuaikan jumlah lauk."
                    textFormat: Text.StyledText
                    color: Theme.textVariant
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
            }
        }
    }
}
