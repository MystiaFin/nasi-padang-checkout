import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

import "../components"

// step 1: pindai piring
ColumnLayout {
    id: screen

    property bool cameraAvailable: false

    // connected cameras (mediaDevices.videoInputs) and the picked one, -1 for the default
    property var cameras: []
    property int cameraIndex: -1

    // file url of the uploaded photo, empty when the camera is used
    property string uploadedImage: ""

    // the main window connects the camera to this
    readonly property alias videoOutput: videoOutput

    signal scanRequested
    signal uploadRequested
    signal useCameraRequested
    signal cameraChangeRequested(int index)

    spacing: 28

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 32
        color: Theme.inverseSurface
        clip: true

        VideoOutput {
            id: videoOutput
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
            visible: screen.cameraAvailable && screen.uploadedImage === ""
        }

        Image {
            anchors.fill: parent
            source: screen.uploadedImage
            fillMode: Image.PreserveAspectCrop
            visible: screen.uploadedImage !== ""
        }

        ColumnLayout {
            anchors.centerIn: parent
            visible: !screen.cameraAvailable && screen.uploadedImage === ""
            spacing: 10

            Icon { text: "photo_camera"; font.pixelSize: 56; color: Theme.cameraOffIcon; Layout.alignment: Qt.AlignHCenter }
            BodyText { text: "Kamera tidak tersedia"; color: Theme.cameraOffTitle; font.pixelSize: 18; font.weight: Font.DemiBold; Layout.alignment: Qt.AlignHCenter }
            BodyText { text: "Gunakan tombol Unggah Foto di bawah"; color: Theme.cameraOffHint; font.pixelSize: 16; Layout.alignment: Qt.AlignHCenter }
        }

        Pill {
            x: 20; y: 20
            color: Theme.glass

            Rectangle {
                width: 10; height: 10; radius: 5
                color: screen.cameraAvailable || screen.uploadedImage !== "" ? Theme.tertiary : Theme.error
            }

            BodyText {
                font.pixelSize: 15
                font.weight: Font.DemiBold
                text: {
                    if (backend.loadError !== "") return "Model Gagal Dimuat"
                    if (!backend.ready) return "Memuat Model…"
                    if (screen.uploadedImage !== "") return "Foto Diunggah • Siap Pindai"
                    if (screen.cameraAvailable) return "Kamera Aktif • Siap Pindai"
                    return "Kamera Tidak Aktif"
                }
            }
        }

        // shown while the model looks at the photo
        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
            visible: backend.busy

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 16

                BusyIndicator { running: backend.busy; Layout.alignment: Qt.AlignHCenter }
                BodyText { text: "Mendeteksi lauk…"; color: "white"; font.pixelSize: 22; font.weight: Font.DemiBold }
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 20

        // scan makanan sekarang
        Rectangle {
            implicitWidth: Math.max(340, scanRow.implicitWidth + 96)
            implicitHeight: 64
            radius: 32
            color: scanMouse.containsMouse ? Theme.primary : Theme.primaryContainer
            opacity: backend.ready ? 1 : 0.5
            scale: scanMouse.pressed ? 0.98 : 1

            RowLayout {
                id: scanRow
                anchors.centerIn: parent
                spacing: 20

                Rectangle {
                    width: 40; height: 40; radius: 20
                    color: Theme.onPrimaryCircle
                    Icon { anchors.centerIn: parent; text: "document_scanner"; color: "white"; font.pixelSize: 26 }
                }

                ColumnLayout {
                    spacing: 0
                    BodyText { text: "Scan Makanan Sekarang"; color: "white"; font.pixelSize: 18; font.weight: Font.Bold }
                    BodyText { text: "Sentuh untuk mendeteksi lauk otomatis"; color: Theme.primaryContainerText; font.pixelSize: 13; font.weight: Font.Medium }
                }

                Icon { text: "arrow_forward"; color: Theme.onPrimaryIcon; Layout.leftMargin: 8 }
            }

            MouseArea {
                id: scanMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (backend.ready && !backend.busy) screen.scanRequested()
            }
        }

        PillButton {
            icon: "upload"
            label: "Unggah Foto"
            color: Theme.containerHigh
            onClicked: screen.uploadRequested()
        }

        PillButton {
            visible: screen.uploadedImage !== "" && screen.cameraAvailable
            icon: "videocam"
            label: "Pakai Kamera"
            color: Theme.containerHigh
            onClicked: screen.useCameraRequested()
        }

        PillButton {
            id: cameraButton
            visible: screen.uploadedImage === "" && screen.cameras.length > 1
            icon: "cameraswitch"
            label: "Ganti Kamera"
            color: Theme.containerHigh
            onClicked: cameraMenu.popup(cameraButton, 0, -cameraMenu.implicitHeight - 8)
        }
    }

    Menu {
        id: cameraMenu
        width: 380
        padding: 8

        background: Rectangle {
            radius: 20
            color: Theme.lowest
            border.color: Theme.outlineVariant
        }

        Instantiator {
            model: screen.cameras

            MenuItem {
                id: cameraItem

                required property var modelData
                required property int index

                implicitHeight: 52
                checkable: true
                checked: screen.cameraIndex === -1 ? modelData.isDefault : index === screen.cameraIndex
                onTriggered: screen.cameraChangeRequested(index)

                indicator: Item {}

                contentItem: RowLayout {
                    spacing: 12

                    Icon { text: "check"; color: Theme.primary; opacity: cameraItem.checked ? 1 : 0; font.pixelSize: 20 }
                    BodyText { text: cameraItem.modelData.description; font.pixelSize: 16; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                }

                background: Rectangle {
                    radius: 14
                    color: cameraItem.highlighted ? Theme.containerHigh : "transparent"
                }
            }

            onObjectAdded: (index, item) => cameraMenu.insertItem(index, item)
            onObjectRemoved: (index, item) => cameraMenu.removeItem(item)
        }
    }
}
