"""
Offline augmentation for the Nasi Padang YOLO-seg dataset (train split only).

Input:  nasi_padang_dataset_no_augmentation.zip
Output: nasi_padang_dataset.zip (same layout, val/test untouched)
        offlineaug_instances_per_class.csv (train instances before/after)

Every train image gets BASE_COPIES augmented copies. Images with rare classes get more,
until each class reaches TARGET_INSTANCES train instances or MAX_COPIES per image.
Polygons are moved with the same affine matrix as the image and clipped to the frame.
Only numpy and Pillow are needed.
"""

import copy
import csv
import io
import math
import random
import zipfile
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent

SOURCE_ZIP = ROOT / "nasi_padang_dataset_no_augmentation.zip"
OUTPUT_ZIP = ROOT / "nasi_padang_dataset.zip"
OUTPUT_CSV = ROOT / "offlineaug_instances_per_class.csv"

# every file in the zips lives in this folder
ZIP_FOLDER = "nasi_padang_dataset/"

SEED = 42

# copies per train image: at least BASE_COPIES, more for rare classes, at most MAX_COPIES
BASE_COPIES = 2
TARGET_INSTANCES = 150
MAX_COPIES = 10

# polygons smaller than this (share of the image area) after clipping are dropped
MIN_POLYGON_AREA = 1e-4

# same order as data.yaml
CLASS_NAMES = ["nasi", "rendang", "perkedel", "sayur_nangka", "daun_singkong", "telur_dadar", "telur_kari", "sambal", "ayam_goreng", "ayam_gulai", "tempe_goreng"]

# geometry ranges
MAX_ROTATION_DEGREES = 15
MIN_SCALE, MAX_SCALE = 0.8, 1.2
MAX_SHIFT = 0.1  # share of the image width/height
FLIP_CHANCE = 0.5

# colour ranges (1 = unchanged)
MIN_BRIGHTNESS, MAX_BRIGHTNESS = 0.7, 1.3
MIN_CONTRAST, MAX_CONTRAST = 0.8, 1.2
MIN_SATURATION, MAX_SATURATION = 0.6, 1.4
MAX_HUE_SHIFT = 0.015  # share of the full hue circle

# grey that fills the corners uncovered by rotation, same as ultralytics padding
FILL_COLOR = (114, 114, 114)

JPEG_QUALITY = 92

# a polygon line has the class id plus at least 3 points (6 numbers)
MIN_POLYGON_LINE_PARTS = 7


def read_labels(text):
    # one (class id, points) pair per polygon; points are normalised 0 to 1
    polygons = []

    for line in text.splitlines():
        parts = line.split()

        if len(parts) < MIN_POLYGON_LINE_PARTS:
            continue

        class_id = int(parts[0])
        points = np.array(parts[1:], float).reshape(-1, 2)

        polygons.append((class_id, points))

    return polygons


def format_labels(polygons):
    lines = []

    for class_id, points in polygons:
        numbers = " ".join(f"{value:.6f}" for value in points.ravel())
        lines.append(f"{class_id} {numbers}")

    return "\n".join(lines) + "\n"


def cross_edge(start, end, axis, edge):
    # point where the segment start -> end crosses the line axis = edge
    return start + (end - start) * (edge - start[axis]) / (end[axis] - start[axis])


def clip_to_frame(points):
    # sutherland-hodgman: cut the polygon by each side of the 0..1 square in turn
    sides = (
        (0, True, 0.0),  # keep x >= 0
        (0, False, 1.0),  # keep x <= 1
        (1, True, 0.0),  # keep y >= 0
        (1, False, 1.0),  # keep y <= 1
    )

    for axis, keep_above, edge in sides:
        if len(points) == 0:
            break

        def is_inside(point):
            if keep_above:
                return point[axis] >= edge

            return point[axis] <= edge

        clipped = []

        for index in range(len(points)):
            previous, current = points[index - 1], points[index]

            if is_inside(current):
                if not is_inside(previous):
                    clipped.append(cross_edge(previous, current, axis, edge))

                clipped.append(current)

            elif is_inside(previous):
                clipped.append(cross_edge(previous, current, axis, edge))

        points = np.array(clipped)

    return points


def polygon_area(points):
    # shoelace formula
    x, y = points[:, 0], points[:, 1]

    return 0.5 * abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1)))


def shift_hue(image, shift):
    hsv = np.array(image.convert("HSV"), dtype=np.int16)
    hsv[..., 0] = (hsv[..., 0] + int(shift * 255)) % 256

    return Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGB")


def augment(image, polygons, rng):
    width, height = image.size

    # the rng calls stay in this order so the same seed gives the same dataset
    angle = math.radians(rng.uniform(-MAX_ROTATION_DEGREES, MAX_ROTATION_DEGREES))
    scale = rng.uniform(MIN_SCALE, MAX_SCALE)
    shift_x = rng.uniform(-MAX_SHIFT, MAX_SHIFT) * width
    shift_y = rng.uniform(-MAX_SHIFT, MAX_SHIFT) * height
    flip = rng.random() < FLIP_CHANCE

    # forward map in pixels: new = matrix @ (old - center) + center + shift, then the optional flip
    center = np.array([width / 2, height / 2])
    cos_scaled = math.cos(angle) * scale
    sin_scaled = math.sin(angle) * scale

    matrix = np.array([[cos_scaled, -sin_scaled], [sin_scaled, cos_scaled]])
    offset = center + np.array([shift_x, shift_y]) - matrix @ center

    if flip:
        matrix = np.array([[-1, 0], [0, 1]]) @ matrix
        offset = np.array([width - offset[0], offset[1]])

    # PIL wants the inverse map (new pixel -> old pixel)
    inverse = np.linalg.inv(matrix)
    inverse_offset = -inverse @ offset
    pil_coefficients = (inverse[0, 0], inverse[0, 1], inverse_offset[0], inverse[1, 0], inverse[1, 1], inverse_offset[1])

    result = image.transform((width, height), Image.AFFINE, pil_coefficients, resample=Image.BILINEAR, fillcolor=FILL_COLOR)

    result = ImageEnhance.Brightness(result).enhance(rng.uniform(MIN_BRIGHTNESS, MAX_BRIGHTNESS))
    result = ImageEnhance.Contrast(result).enhance(rng.uniform(MIN_CONTRAST, MAX_CONTRAST))
    result = ImageEnhance.Color(result).enhance(rng.uniform(MIN_SATURATION, MAX_SATURATION))
    result = shift_hue(result, rng.uniform(-MAX_HUE_SHIFT, MAX_HUE_SHIFT))

    moved_polygons = []

    for class_id, points in polygons:
        pixels = points * [width, height]
        moved = (pixels @ matrix.T + offset) / [width, height]
        moved = clip_to_frame(moved)

        if len(moved) < 3 or polygon_area(moved) < MIN_POLYGON_AREA:
            continue

        moved_polygons.append((class_id, moved))

    return result, moved_polygons


def count_instances(images, labels, copies):
    # train instances per class once every image has its copies
    counts = Counter()

    for image in images:
        for class_id, _ in labels[image]:
            counts[class_id] += 1 + copies[image]

    return counts


def plan_copies(images, labels, before):
    # rarest class first; within a class, images with the most instances of it get copies first
    copies = {image: BASE_COPIES for image in images}

    for class_id in sorted(range(len(CLASS_NAMES)), key=lambda k: before[k]):
        images_with_class = [image for image in images if any(c == class_id for c, _ in labels[image])]
        images_with_class.sort(key=lambda image: -sum(c == class_id for c, _ in labels[image]))

        while count_instances(images, labels, copies)[class_id] < TARGET_INSTANCES:
            if all(copies[image] >= MAX_COPIES for image in images_with_class):
                break

            for image in images_with_class:
                if copies[image] >= MAX_COPIES:
                    continue

                if count_instances(images, labels, copies)[class_id] >= TARGET_INSTANCES:
                    continue

                copies[image] += 1

    return copies


def label_path(image_path):
    # nasi_padang_dataset/images/train/a.jpg -> nasi_padang_dataset/labels/train/a.txt
    return image_path.replace("/images/", "/labels/").rsplit(".", 1)[0] + ".txt"


def main():
    rng = random.Random(SEED)

    source = zipfile.ZipFile(SOURCE_ZIP)

    train_images = sorted(
        name for name in source.namelist() if name.startswith(ZIP_FOLDER + "images/train/") and name.endswith(".jpg")
    )

    labels = {}

    for image in train_images:
        labels[image] = read_labels(source.read(label_path(image)).decode())

    before = Counter(class_id for image in train_images for class_id, _ in labels[image])
    copies = plan_copies(train_images, labels, before)

    after = Counter(before)

    with zipfile.ZipFile(OUTPUT_ZIP, "w", zipfile.ZIP_DEFLATED) as output:
        # original files first, val/test untouched; copy() because writestr changes the ZipInfo
        for item in source.infolist():
            output.writestr(copy.copy(item), source.read(item.filename))

        for image in train_images:
            original = Image.open(io.BytesIO(source.read(image))).convert("RGB")
            stem = image.rsplit("/", 1)[1].rsplit(".", 1)[0]

            for copy_number in range(copies[image]):
                augmented, polygons = augment(original, labels[image], rng)

                buffer = io.BytesIO()
                augmented.save(buffer, "JPEG", quality=JPEG_QUALITY)

                name = f"{stem}__aug{copy_number:02d}"
                output.writestr(f"{ZIP_FOLDER}images/train/{name}.jpg", buffer.getvalue())
                output.writestr(f"{ZIP_FOLDER}labels/train/{name}.txt", format_labels(polygons))

                after.update(class_id for class_id, _ in polygons)

    rows = [(CLASS_NAMES[k], before[k], after[k]) for k in range(len(CLASS_NAMES))]
    rows.append(("total", sum(before.values()), sum(after.values())))

    with open(OUTPUT_CSV, "w", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(("class", "train_before", "train_after"))
        writer.writerows(rows)

    print(f"train images: {len(train_images)} -> {len(train_images) + sum(copies.values())}")

    for name, count_before, count_after in rows:
        print(f"{name:15s} {count_before:5d} -> {count_after:5d}")

    print("output:", OUTPUT_ZIP)


if __name__ == "__main__":
    main()
