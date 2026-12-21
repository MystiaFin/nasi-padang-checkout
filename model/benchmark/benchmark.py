import csv
import os

import cv2
import sys
import tempfile
from datetime import datetime
from pathlib import Path

from ultralytics import YOLO

ROOT = Path(__file__).resolve().parent

# test split of the training zip (../dataset/nasi_padang_dataset.zip)
DATASET = ROOT / "test-data"

# trained models, as downloaded from Colab into ../trained/<name>/; missing ones are skipped
TRAINED = ROOT.parent / "trained"

# (name, weights, nms)
MODELS = [
    ("yolo26n-seg (NMS)", TRAINED / "yolo26n-seg" / "weights" / "best.pt", True),
    ("yolo26n-seg (NMS-free)", TRAINED / "yolo26n-seg" / "weights" / "best.pt", False),
    ("yolo11n-seg", TRAINED / "yolo11n-seg" / "weights" / "best.pt", True),
    ("yolov8n-seg", TRAINED / "yolov8n-seg" / "weights" / "best.pt", True),
]

# checkout prices (Rp), the same table as the app (app/backend.py)
PRICES = {
    "nasi": 12000,
    "sayur_nangka": 12000,
    "telur_kari": 13000,
    "rendang": 31000,
    "perkedel": 13000,
    "sambal": 10000,
    "daun_singkong": 9000,
    "ayam_goreng": 29000,
    "telur_dadar": 13000,
    "ayam_gulai": 29000,
    "tempe_goreng": 5000,
}

# confidence threshold for counting, the ultralytics predict default (same as the app)
CONF = 0.25

IMAGE_SIZE = 640

# timing: the first WARMUP_IMAGES predictions are not measured, then every test image is timed TIMING_ROUNDS times
WARMUP_IMAGES = 3
TIMING_ROUNDS = 3


def predict(model, image, nms):
    return model.predict(image, imgsz=IMAGE_SIZE, conf=CONF, nms=nms, device="cpu", verbose=False)[0]


def count(labels):
    counts = {}

    for label in labels:
        counts[label] = counts.get(label, 0) + 1

    return counts


def read_true_counts(image, names):
    label_file = DATASET / "labels" / "test" / (image.stem + ".txt")
    labels = []

    for line in label_file.read_text().splitlines():
        if not line.strip():
            continue

        class_id = int(line.split()[0])
        labels.append(names[class_id])

    return count(labels)


def price(counts):
    return sum(PRICES[food] * amount for food, amount in counts.items())


def f1(precision, recall):
    if precision + recall == 0:
        return 0.0

    return 2 * precision * recall / (precision + recall)


def format_counts(counts):
    # {"nasi": 1, "rendang": 2} -> "nasi=1 rendang=2"
    return " ".join(f"{food}={amount}" for food, amount in sorted(counts.items()))


def compare_counts(truth, predicted):
    # per dish: how many were counted right, how many are missing, how many are extra
    right = 0
    missed = {}
    extra = {}

    for food in set(truth) | set(predicted):
        true_amount = truth.get(food, 0)
        predicted_amount = predicted.get(food, 0)

        right += min(true_amount, predicted_amount)

        if true_amount > predicted_amount:
            missed[food] = true_amount - predicted_amount

        if predicted_amount > true_amount:
            extra[food] = predicted_amount - true_amount

    return right, missed, extra


def write_yaml(folder, images, names):
    # a data.yaml whose val split is exactly these images
    image_list = folder / "images.txt"
    image_list.write_text("\n".join(str(image) for image in images) + "\n")

    yaml = folder / "data.yaml"
    lines = [f"path: {folder}", f"train: {image_list}", f"val: {image_list}", "names:"]

    for class_id, name in names.items():
        lines.append(f"  {class_id}: {name}")

    yaml.write_text("\n".join(lines) + "\n")

    return yaml


def check_image(model, nms, image, names, drawn):
    # one row of per_image/<model>.csv
    truth = read_true_counts(image, names)

    result = predict(model, image, nms)

    # the detection picture: boxes and labels only, no colored masks (same as the app)
    drawn.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(drawn / image.name), result.plot(masks=False, conf=False))
    predicted = count(result.names[int(class_id)] for class_id in result.boxes.cls.tolist())

    right, missed, extra = compare_counts(truth, predicted)
    count_error = sum(missed.values()) + sum(extra.values())

    return {
        "image": image.name,
        "result": "right" if count_error == 0 else "wrong",
        "dishes_right": right,
        "dishes_missed": sum(missed.values()),
        "dishes_extra": sum(extra.values()),
        "missed": format_counts(missed),
        "extra": format_counts(extra),
        "true_count": sum(truth.values()),
        "predicted_count": sum(predicted.values()),
        "count_error": count_error,
        "true_price": price(truth),
        "predicted_price": price(predicted),
        "true_dishes": format_counts(truth),
        "predicted_dishes": format_counts(predicted),
    }


def evaluate(model, model_name, nms, images, names, work, out):
    folder = work / slug(model_name)
    folder.mkdir()

    # detection and segmentation metrics
    metrics = model.val(
        data=str(write_yaml(folder, images, names)),
        split="val",
        imgsz=IMAGE_SIZE,
        batch=1,
        device="cpu",
        nms=nms,
        plots=False,
        verbose=False,
        project=str(folder),
        name="val",
    )

    # counting and price at the checkout threshold
    drawn = out / "detections" / slug(model_name)
    rows = [check_image(model, nms, image, names, drawn) for image in images]

    write_csv(out / "per_image" / f"{slug(model_name)}.csv", rows)
    print_right_wrong(model_name, rows)

    total = len(images)

    return {
        "model": model_name,
        "images": total,
        "images_right": sum(row["result"] == "right" for row in rows),
        "images_wrong": sum(row["result"] == "wrong" for row in rows),
        "dishes_true": sum(row["true_count"] for row in rows),
        "dishes_right": sum(row["dishes_right"] for row in rows),
        "dishes_missed": sum(row["dishes_missed"] for row in rows),
        "dishes_extra": sum(row["dishes_extra"] for row in rows),
        "box_precision": round(metrics.box.mp, 4),
        "box_recall": round(metrics.box.mr, 4),
        "box_F1": round(f1(metrics.box.mp, metrics.box.mr), 4),
        "box_mAP50": round(metrics.box.map50, 4),
        "box_mAP50_95": round(metrics.box.map, 4),
        "mask_precision": round(metrics.seg.mp, 4),
        "mask_recall": round(metrics.seg.mr, 4),
        "mask_F1": round(f1(metrics.seg.mp, metrics.seg.mr), 4),
        "mask_mAP50": round(metrics.seg.map50, 4),
        "mask_mAP50_95": round(metrics.seg.map, 4),
        "exact_count_rate": round(sum(row["count_error"] == 0 for row in rows) / total, 4),
        "count_MAE_per_image": round(sum(row["count_error"] for row in rows) / total, 4),
        "exact_price_rate": round(sum(row["true_price"] == row["predicted_price"] for row in rows) / total, 4),
        "price_MAE_rp": round(sum(abs(row["true_price"] - row["predicted_price"]) for row in rows) / total),
    }


def print_right_wrong(model_name, rows):
    # an image is right when every dish is counted exactly (what the checkout total depends on)
    print(f"\n== right / wrong per image: {model_name} ==")

    for row in rows:
        detail = ""

        if row["missed"]:
            detail += f"  missed: {row['missed']}"

        if row["extra"]:
            detail += f"  extra: {row['extra']}"

        print(f"  {row['result'].upper():6} {row['image']:38} {row['dishes_right']}/{row['true_count']} dishes right{detail}")

    right = sum(row["result"] == "right" for row in rows)
    print(f"  -> {right} of {len(rows)} images right, {len(rows) - right} wrong")


def measure_time(model, model_name, nms, images):
    for image in images[:WARMUP_IMAGES]:
        predict(model, image, nms)

    speeds = []

    for _ in range(TIMING_ROUNDS):
        for image in images:
            speeds.append(predict(model, image, nms).speed)

    timing = {"model": model_name, "device": "cpu", "measurements": len(speeds)}

    for part in ("preprocess", "inference", "postprocess"):
        timing[f"{part}_ms"] = round(sum(speed[part] for speed in speeds) / len(speeds), 2)

    total_ms = timing["preprocess_ms"] + timing["inference_ms"] + timing["postprocess_ms"]
    timing["total_ms"] = round(total_ms, 2)
    timing["fps"] = round(1000 / total_ms, 1)

    return timing


def slug(name):
    # "yolo26n-seg (NMS)" -> "yolo26n-seg_NMS", safe for file names
    return name.replace(" ", "_").replace("(", "").replace(")", "")


def write_csv(path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)

    with open(path, "w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)


def print_table(title, rows):
    # metrics as rows, models as columns
    print(f"\n== {title} ==")
    print(f"  {'metric':24}" + "".join(f"{row['model']:>26}" for row in rows))

    for key in rows[0]:
        if key == "model":
            continue

        print(f"  {key:24}" + "".join(f"{row[key]:>26}" for row in rows))


def main():
    models = [(name, weights, nms) for name, weights, nms in MODELS if weights.exists()]

    if not models:
        sys.exit(f"no weights found in {TRAINED}")

    # REVERSE=1 tests the models in the opposite order (Bab IV averages one run in each order for the CPU times)
    if os.environ.get("REVERSE"):
        models.reverse()

    names = YOLO(models[0][1]).names

    images = sorted((DATASET / "images" / "test").glob("*.jpg"))

    if not images:
        sys.exit(f"no test images in {DATASET}")

    out = ROOT / "results" / datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
    out.mkdir(parents=True)

    print(f"models: {[name for name, _, _ in models]}")
    print(f"test images: {len(images)}")

    results = []
    timings = []

    with tempfile.TemporaryDirectory() as work:
        work = Path(work)

        for model_name, weights, nms in models:
            model = YOLO(weights)

            print(f"testing {model_name}")
            results.append(evaluate(model, model_name, nms, images, names, work, out))

            print(f"timing {model_name}")
            timings.append(measure_time(model, model_name, nms, images))

    write_csv(out / "inference_time.csv", timings)

    # one row per model: all test images + CPU time
    summary = [{**row, "total_ms": timing["total_ms"], "fps": timing["fps"]} for row, timing in zip(results, timings)]

    write_csv(out / "summary.csv", summary)

    print_table("summary (all test images, CPU)", summary)

    print(f"\nsaved to {out}")


if __name__ == "__main__":
    main()
