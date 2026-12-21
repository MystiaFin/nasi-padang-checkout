import tempfile
import threading
from pathlib import Path

from PySide6.QtCore import QObject, QUrl, Property, Signal, Slot

# model label -> (display name, price per unit in Rp, unit)
# menu prices before the 10% tax
PRICES = {
    "nasi": ("Nasi Putih", 12000, "porsi"),
    "sayur_nangka": ("Sayur Nangka", 12000, "porsi"),
    "telur_kari": ("Telur Kari", 13000, "butir"),  # Telur Gulai on the menu
    "rendang": ("Rendang", 31000, "potong"),
    "perkedel": ("Perkedel", 13000, "buah"),
    "sambal": ("Sambal", 10000, "porsi"),  # Sambal Hijau, the only sambal on the menu
    "daun_singkong": ("Daun Singkong", 9000, "porsi"),  # Sayur Singkong rebus
    "ayam_goreng": ("Ayam Goreng", 29000, "potong"),
    "telur_dadar": ("Telur Dadar", 13000, "potong"),
    "ayam_gulai": ("Ayam Gulai", 29000, "potong"),
    "tempe_goreng": ("Tempe Goreng", 5000, "potong"),  # not on the menu, estimate
}


class Backend(QObject):
    readyChanged = Signal()
    busyChanged = Signal()
    loadErrorChanged = Signal()

    scanFinished = Signal(str, list, int)
    scanFailed = Signal(str)

    # results come back from worker threads through these
    _loaded = Signal(object)
    _load_failed = Signal(str)
    _detected = Signal(object)

    def __init__(self):
        super().__init__()

        # None until the model has loaded
        self.detector = None
        self._busy = False

        # empty unless loading the model failed
        self._load_error = ""

        self.capture_path = str(Path(tempfile.gettempdir()) / "nasi-padang-capture.jpg")

        self._loaded.connect(self.on_loaded)
        self._load_failed.connect(self.on_load_failed)
        self._detected.connect(self.on_detected)

        # torch + model take a few seconds, keep the window responsive
        threading.Thread(target=self.load, daemon=True).start()

    @Property(bool, notify=readyChanged)
    def ready(self):
        return self.detector is not None

    @Property(bool, notify=busyChanged)
    def busy(self):
        return self._busy

    @Property(str, notify=loadErrorChanged)
    def loadError(self):
        return self._load_error

    @Property(str, constant=True)
    def capturePath(self):
        return self.capture_path

    def set_busy(self, busy):
        self._busy = busy
        self.busyChanged.emit()

    def load(self):
        try:
            # imported here because torch takes seconds to import
            from detection.detector import Detector

            detector = Detector()
        except Exception as error:
            self._load_failed.emit(str(error))
            return

        self._loaded.emit(detector)

    def on_loaded(self, detector):
        self.detector = detector
        self.readyChanged.emit()

    def on_load_failed(self, message):
        print(f"failed to load the model: {message}", flush=True)

        self._load_error = message
        self.loadErrorChanged.emit()

    @Slot(str)
    def scan(self, image):
        if self.detector is None or self._busy:
            return

        path = QUrl(image).toLocalFile() if image.startswith("file:") else image

        self.set_busy(True)
        threading.Thread(target=self.detect, args=(path,), daemon=True).start()

    def detect(self, path):
        try:
            reply = self.detector.detect(path)
        except Exception as error:
            reply = {"error": str(error)}

        self._detected.emit(reply)

    def on_detected(self, reply):
        self.set_busy(False)

        if "error" in reply:
            self.scanFailed.emit(reply["error"])
            return

        items = []

        for label, count in reply["counts"].items():
            name, price, unit = PRICES[label]
            items.append({"name": name, "price": price, "unit": unit, "count": count})

        image = QUrl.fromLocalFile(reply["image"]).toString()

        self.scanFinished.emit(image, items, reply["instances"])
