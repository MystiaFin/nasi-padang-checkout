import sys
from pathlib import Path

# cv2 has to load before Qt: when the camera code loads its own gstreamer first,
# importing cv2 later on the model thread crashes with "undefined symbol: gst_cpuid_supports_x86_sse2"
import cv2  # noqa: F401

from PySide6.QtCore import QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

from backend import Backend


app = QGuiApplication(sys.argv)

engine = QQmlApplicationEngine()

backend = Backend()

engine.rootContext().setContextProperty("backend", backend)

qml_file = Path(__file__).parent / "qml" / "Main.qml"
engine.load(QUrl.fromLocalFile(str(qml_file)))

if not engine.rootObjects():
    sys.exit(-1)

sys.exit(app.exec())
