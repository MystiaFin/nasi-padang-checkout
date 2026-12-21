import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import QtMultimedia

import "components"
import "screens"
import "checkout.js" as Checkout

ApplicationWindow {
    id: window

    width: 1280
    height: 800
    visible: true
    title: "Padang Rasa · Self-Checkout"
    color: Theme.background
    font.family: Theme.bodyFont

    // 1 pindai piring, 2 verifikasi lauk, 3 konfirmasi pesanan
    property int step: 1

    // detected items after the customer's changes, see checkout.js
    property var items: []

    // annotated photo from the model, and "N instans terdeteksi"
    property string resultImage: ""
    property string resultMeta: ""

    // file url of the uploaded photo, empty when the camera is used
    property string uploadedImage: ""

    property bool orderDone: false

    readonly property bool cameraAvailable: mediaDevices.videoInputs.length > 0

    // index into mediaDevices.videoInputs picked on the scan screen, -1 for the system default
    property int cameraIndex: -1

    // the uploaded photo wins over the camera; with neither, ask for a photo
    function scan() {
        if (uploadedImage !== "") {
            backend.scan(uploadedImage)
            return
        }

        if (cameraAvailable) {
            imageCapture.captureToFile(backend.capturePath)
            return
        }

        fileDialog.open()
    }

    function reset() {
        orderDone = false
        uploadedImage = ""
        items = []
        step = 1
    }

    MediaDevices { id: mediaDevices }

    CaptureSession {
        camera: Camera {
            active: window.cameraAvailable && window.step === 1
            // a camera unplugged after it was picked falls back to the default
            cameraDevice: window.cameraIndex >= 0 && window.cameraIndex < mediaDevices.videoInputs.length
                ? mediaDevices.videoInputs[window.cameraIndex]
                : mediaDevices.defaultVideoInput
        }

        imageCapture: ImageCapture {
            id: imageCapture
            onImageSaved: (requestId, path) => backend.scan(path)
        }

        videoOutput: scanScreen.videoOutput
    }

    FileDialog {
        id: fileDialog
        title: "Pilih foto piring"
        nameFilters: ["Gambar (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: window.uploadedImage = selectedFile.toString()
    }

    Connections {
        target: backend

        function onScanFinished(image, detected, instances) {
            window.items = detected
            window.resultImage = image
            window.resultMeta = instances + " instans terdeteksi"
            window.step = 2
        }

        function onScanFailed(message) {
            errorText.text = "Gagal memindai: " + message
            errorPopup.open()
        }

        function onLoadErrorChanged() {
            errorText.text = "Gagal memuat model: " + backend.loadError
            errorPopup.open()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Header {
            Layout.fillWidth: true
            Layout.preferredHeight: 80
        }

        StepBar {
            Layout.fillWidth: true
            Layout.preferredHeight: 48
            step: window.step
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 32
            Layout.topMargin: 24
            Layout.bottomMargin: 24
            currentIndex: window.step - 1

            ScanScreen {
                id: scanScreen
                cameraAvailable: window.cameraAvailable
                cameras: mediaDevices.videoInputs
                cameraIndex: window.cameraIndex
                uploadedImage: window.uploadedImage
                onScanRequested: window.scan()
                onUploadRequested: fileDialog.open()
                onUseCameraRequested: window.uploadedImage = ""
                onCameraChangeRequested: index => window.cameraIndex = index
            }

            ReviewScreen {
                items: window.items
                resultImage: window.resultImage
                resultMeta: window.resultMeta
                onCountChangeRequested: (index, delta) => window.items = Checkout.withCountChanged(window.items, index, delta)
                onRescanRequested: window.step = 1
                onContinueRequested: window.step = 3
            }

            ConfirmScreen {
                items: window.items
                resultImage: window.resultImage
                active: window.step === 3
                onBackRequested: window.step = 2
                onConfirmRequested: window.orderDone = true
            }
        }

        Footer {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
        }
    }

    OrderDoneDialog {
        anchors.fill: parent
        visible: window.orderDone
        totalText: Checkout.rupiah(Checkout.total(window.items))
        onFinished: window.reset()
    }

    Popup {
        id: errorPopup
        anchors.centerIn: parent
        padding: 24

        background: Rectangle { radius: 16; color: Theme.lowest }

        BodyText { id: errorText; color: Theme.error; font.pixelSize: 16 }
    }
}
