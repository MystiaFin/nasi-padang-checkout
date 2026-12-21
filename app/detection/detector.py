import tempfile
from pathlib import Path

import cv2
from ultralytics import YOLO

ROOT = Path(__file__).resolve().parent.parent

# main model, the same weights model/benchmark and Bab IV use
WEIGHTS = ROOT.parent / "model" / "trained" / "yolo26n-seg" / "weights" / "best.pt"

# confidence threshold, the ultralytics predict default (same as model/benchmark)
CONF = 0.25

IMAGE_SIZE = 640


class Detector:
    def __init__(self):
        self.model = YOLO(WEIGHTS)

        # annotated photos, one per scan
        self.output_dir = Path(tempfile.mkdtemp(prefix="nasi-padang-"))
        self.scans = 0

    def detect(self, image_path):
        result = self.model.predict(image_path, imgsz=IMAGE_SIZE, conf=CONF, nms=True, verbose=False)[0]

        counts = {}

        print(f"\n[scan] {image_path}")

        for class_id, confidence in zip(result.boxes.cls.tolist(), result.boxes.conf.tolist()):
            label = result.names[int(class_id)]
            counts[label] = counts.get(label, 0) + 1

            print(f"  {label:15} conf {confidence:.2f}")

        speed = result.speed

        print(f"  jumlah: {counts}")
        print(f"  waktu: pra {speed['preprocess']:.1f} ms, inferensi {speed['inference']:.1f} ms, pasca {speed['postprocess']:.1f} ms", flush=True)

        # new file name per scan so QML doesn't show a cached image
        self.scans += 1
        annotated = self.output_dir / f"scan-{self.scans}.jpg"
        # boxes and labels only: the colored masks confused readers (uji program)
        cv2.imwrite(str(annotated), result.plot(masks=False))

        return {
            "image": str(annotated),
            "counts": counts,
            "instances": len(result.boxes),
        }
