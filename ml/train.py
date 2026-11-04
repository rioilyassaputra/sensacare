"""Sensacare Koplik's-spots classifier: MobileNetV2 transfer learning -> int8 TFLite (<5MB).

Dataset layout (ImageFolder):
    data/koplik/*.jpg   data/normal/*.jpg
Usage:
    python train.py --data data --epochs 15            # real data
    python train.py --synthetic 300 --epochs 3         # pipeline smoke test (NOT clinical)
Output: ../app/assets/models/koplik_int8.tflite + labels.txt + metrics.json

Model contract (the Flutter app relies on this):
    input  uint8 [1,224,224,3] raw RGB (normalisation is inside the model)
    output float32 [1,2] softmax, index order = labels.txt (koplik, normal)
"""
import argparse, json, pathlib, random, time
import numpy as np
import tensorflow as tf
from PIL import Image, ImageDraw, ImageFilter

IMG = 224
CLASSES = ["koplik", "normal"]  # alphabetical = keras directory order
OUT = pathlib.Path(__file__).resolve().parent.parent / "app" / "assets" / "models"


def synth(root: pathlib.Path, n: int):
    # ponytail: synthetic mucosa (pink-red texture, +/- white sand-grain dots) only proves the pipeline;
    # replace with real expert-labelled images before any accuracy claim.
    rng = random.Random(42)
    for cls in CLASSES:
        (root / cls).mkdir(parents=True, exist_ok=True)
        for i in range(n):
            base = (rng.randint(170, 230), rng.randint(60, 110), rng.randint(80, 120))
            im = Image.new("RGB", (IMG, IMG), base)
            d = ImageDraw.Draw(im)
            for _ in range(40):  # mucosa texture / vessels
                x, y = rng.randrange(IMG), rng.randrange(IMG)
                c = tuple(max(0, v - rng.randint(10, 50)) for v in base)
                d.line([(x, y), (x + rng.randint(-40, 40), y + rng.randint(-40, 40))], fill=c, width=rng.randint(1, 3))
            if cls == "koplik":
                cx, cy = rng.randint(60, 164), rng.randint(60, 164)
                for _ in range(rng.randint(6, 25)):
                    x, y, r = cx + rng.randint(-45, 45), cy + rng.randint(-45, 45), rng.randint(1, 3)
                    w = rng.randint(215, 255)
                    d.ellipse([x - r, y - r, x + r, y + r], fill=(w, w, min(255, w + 10)))
            im = im.filter(ImageFilter.GaussianBlur(rng.uniform(0, 1.2)))
            im.save(root / cls / f"{i:04d}.jpg", quality=90)


def build():
    base = tf.keras.applications.MobileNetV2(input_shape=(IMG, IMG, 3), include_top=False, weights="imagenet")
    base.trainable = False
    inp = tf.keras.Input((IMG, IMG, 3))
    x = tf.keras.layers.RandomFlip("horizontal")(inp)
    x = tf.keras.layers.RandomRotation(0.08)(x)
    x = tf.keras.layers.RandomBrightness(0.2, value_range=(0, 255))(x)
    x = tf.keras.layers.Rescaling(1 / 127.5, offset=-1)(x)  # MobileNetV2 expects [-1,1]
    x = base(x, training=False)
    x = tf.keras.layers.GlobalAveragePooling2D()(x)
    x = tf.keras.layers.Dropout(0.3)(x)
    out = tf.keras.layers.Dense(len(CLASSES), activation="softmax")(x)
    return tf.keras.Model(inp, out), base


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default="data")
    ap.add_argument("--synthetic", type=int, default=0)
    ap.add_argument("--epochs", type=int, default=15)
    ap.add_argument("--finetune", type=int, default=0, help="extra epochs with top 30 base layers unfrozen")
    a = ap.parse_args()

    data = pathlib.Path(a.data)
    if a.synthetic:
        data = pathlib.Path(__file__).parent / "data_synthetic"
        synth(data, a.synthetic)
    kw = dict(image_size=(IMG, IMG), batch_size=32, seed=1, validation_split=0.2, label_mode="int")
    tr = tf.keras.utils.image_dataset_from_directory(data, subset="training", **kw)
    va = tf.keras.utils.image_dataset_from_directory(data, subset="validation", **kw)
    assert tr.class_names == CLASSES, tr.class_names

    model, base = build()
    model.compile(tf.keras.optimizers.Adam(1e-3), loss="sparse_categorical_crossentropy", metrics=["accuracy"])
    model.fit(tr, validation_data=va, epochs=a.epochs)
    if a.finetune:
        base.trainable = True
        for l in base.layers[:-30]:
            l.trainable = False
        model.compile(tf.keras.optimizers.Adam(1e-5), loss="sparse_categorical_crossentropy", metrics=["accuracy"])
        model.fit(tr, validation_data=va, epochs=a.finetune)

    # Post-training full-integer quantization (weights+activations int8, uint8 input).
    rep = va.unbatch().take(200).batch(1)
    conv = tf.lite.TFLiteConverter.from_keras_model(model)
    conv.optimizations = [tf.lite.Optimize.DEFAULT]
    conv.representative_dataset = lambda: ([tf.cast(x, tf.float32)] for x, _ in rep)
    conv.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]
    conv.inference_input_type = tf.uint8
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / "koplik_int8.tflite"
    path.write_bytes(conv.convert())
    (OUT / "labels.txt").write_text("\n".join(CLASSES))

    # Evaluate the *quantized* model (what ships), incl. latency.
    it = tf.lite.Interpreter(model_path=str(path))
    it.allocate_tensors()
    i, o = it.get_input_details()[0], it.get_output_details()[0]
    y, p, ms = [], [], []
    for xb, yb in va.unbatch():
        it.set_tensor(i["index"], np.expand_dims(xb.numpy().astype(np.uint8), 0))
        t = time.perf_counter(); it.invoke(); ms.append((time.perf_counter() - t) * 1000)
        p.append(int(np.argmax(it.get_tensor(o["index"])[0]))); y.append(int(yb))
    y, p = np.array(y), np.array(p)
    tp = int(((p == 0) & (y == 0)).sum()); fn = int(((p == 1) & (y == 0)).sum())
    tn = int(((p == 1) & (y == 1)).sum()); fp = int(((p == 0) & (y == 1)).sum())
    m = dict(dataset="synthetic" if a.synthetic else str(data), n_val=len(y), accuracy=float((y == p).mean()),
             sensitivity=tp / max(1, tp + fn), specificity=tn / max(1, tn + fp),
             size_mb=path.stat().st_size / 1e6, desktop_latency_ms=float(np.median(ms)),
             input=str(i["dtype"].__name__), output=str(o["dtype"].__name__))
    (pathlib.Path(__file__).parent / "metrics.json").write_text(json.dumps(m, indent=2))
    print(json.dumps(m, indent=2))
    assert m["size_mb"] < 5, "model exceeds 5MB target"


if __name__ == "__main__":
    main()
