"""Build Meshy texture tiers without changing fitted geometry, rigs, UVs or materials.

First inventory/index the original Meshy downloads with --plan. Review the resulting
source matches before --build. Existing edited 1024 px textures are retained.
"""
import argparse
import hashlib
import io
import json
import mmap
import pathlib
import re
import struct
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2]))  # the project, for the package bake
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from bake.shared import paths as store_paths  # noqa: E402
import texture_imports as texture_rule  # noqa: E402

ROOT = pathlib.Path(store_paths.ROOT)
UID_CHARS = "abcdefghijklmnopqrstuvwxy012345678"
UID_LINE = re.compile(r'(?m)^uid="uid://([a-y0-8]+)"$')


def read(path):
    with path.open("rb") as file:
        with mmap.mmap(file.fileno(), 0, access=mmap.ACCESS_READ) as data:
            length = struct.unpack_from("<I", data, 12)[0]
            doc = json.loads(data[20:20 + length])
            start = 28 + length
            images = []
            for image in doc.get("images", []):
                if "bufferView" not in image:
                    raise ValueError(f"External image in {path}")
                view = doc["bufferViews"][image["bufferView"]]
                offset = start + view.get("byteOffset", 0)
                images.append(bytes(data[offset:offset + view["byteLength"]]))
            return doc, images


def signature(data):
    with Image.open(io.BytesIO(data)) as image:
        return image.size, np.asarray(image.convert("RGB").resize((24, 24), Image.Resampling.BOX),
                                      dtype=np.float32).ravel()


def plan(models, stores, output):
    candidates, seen = [], set()
    for store in stores:
        files = sorted(store.rglob("*.glb"))
        for number, file in enumerate(files):
            try:
                _, images = read(file)
                for index, data in enumerate(images):
                    digest = hashlib.sha256(data).hexdigest()
                    if digest in seen:
                        continue
                    seen.add(digest)
                    size, thumb = signature(data)
                    if max(size) >= 1024:
                        candidates.append({"file": str(file), "image": index, "size": size, "thumb": thumb})
            except (ValueError, KeyError, OSError, struct.error) as error:
                print("SOURCE SKIP", file, error, flush=True)
            if number % 100 == 0:
                print("SOURCE INDEX", store.name, number, "/", len(files), flush=True)
    matrix = np.stack([item["thumb"] for item in candidates])
    matches, results = {}, []
    for number, relative in enumerate(models):
        _, images = read(ROOT / relative)
        rows = []
        for index, data in enumerate(images):
            size, thumb = signature(data)
            row = {"image": index, "current_size": size}
            if max(size) >= 1024:
                row["mode"] = "keep"
            else:
                digest = hashlib.sha256(data).hexdigest()
                if digest not in matches:
                    errors = np.mean((matrix - thumb) ** 2, axis=1)
                    best = int(np.argmin(errors))
                    candidate = candidates[best]
                    matches[digest] = {"source": candidate["file"], "source_image": candidate["image"],
                                       "source_size": candidate["size"], "rmse": float(np.sqrt(errors[best]))}
                row.update(matches[digest])
                row["mode"] = "recover" if row["rmse"] <= 3.0 else "unmatched"
            rows.append(row)
        results.append({"path": relative, "textures": rows})
        if number % 100 == 0:
            print("MODEL MATCH", number, "/", len(models), flush=True)
    output.write_text(json.dumps(results, indent=2) + "\n")
    from collections import Counter
    print("PLAN", len(results), Counter(row["mode"] for model in results for row in model["textures"]), flush=True)


def resize(data, maximum):
    with Image.open(io.BytesIO(data)) as image:
        if max(image.size) <= maximum:
            return data, "image/png" if image.format == "PNG" else "image/jpeg"
        image.thumbnail((maximum, maximum), Image.Resampling.LANCZOS)
        output = io.BytesIO()
        if image.mode == "RGBA" or image.format == "PNG":
            image.save(output, format="PNG")
            return output.getvalue(), "image/png"
        image.convert("RGB").save(output, format="JPEG", quality=90)
        return output.getvalue(), "image/jpeg"


def image_uid(picture):
    res = texture_rule.res_path(picture)
    value = int.from_bytes(hashlib.sha256(res.encode("utf-8")).digest()[:8], "big") & 0x7FFFFFFFFFFFFFFF
    chars = []
    while True:
        chars.append(UID_CHARS[value % len(UID_CHARS)])
        value //= len(UID_CHARS)
        if not value:
            break
    return "uid://" + "".join(reversed(chars))


def write_import(picture, is_normal):
    settings = picture.with_name(picture.name + ".import")
    if not settings.exists():
        uid = image_uid(picture)
        template = texture_rule.IMPORT.replace('type="CompressedTexture2D"\n', 'type="CompressedTexture2D"\nuid="%s"\n' % uid)
        settings.write_text(texture_rule.rewrite(template, is_normal, texture_rule.res_path(picture), texture_rule.wants_hq(picture)),
                            encoding="utf-8")
        return
    text = settings.read_text(encoding="utf-8")
    if UID_LINE.search(text):
        return
    line = 'uid="%s"\n' % image_uid(picture)
    if re.search(r'(?m)^uid=".*"\n', text):
        text = re.sub(r'(?m)^uid=".*"\n', line, text, count=1)
    else:
        anchor = re.search(r'(?m)^(?:type|importer)=.*\n', text)
        if anchor:
            text = text[:anchor.end()] + line + text[anchor.end():]
        else:
            text = '[remap]\n\n' + line + '\n' + text
    settings.write_text(text, encoding="utf-8")


def write_model(source, output, textures):
    """Repack buffer views, replacing image bytes only; accessor/skin/animation data is unchanged."""
    data = source.read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + length])
    original = data[28 + length:]
    changed = {}
    for image, (pixels, mime) in zip(doc.get("images", []), textures):
        changed[image["bufferView"]] = pixels
        image["mimeType"] = mime
    binary = bytearray()
    for index, view in enumerate(doc.get("bufferViews", [])):
        offset = view.get("byteOffset", 0)
        value = changed.get(index, original[offset:offset + view["byteLength"]])
        binary.extend(b"\0" * (-len(binary) % 4))
        view["byteOffset"] = len(binary)
        view["byteLength"] = len(value)
        binary.extend(value)
    doc["buffers"][0]["byteLength"] = len(binary)
    binary.extend(b"\0" * (-len(binary) % 4))
    encoded = json.dumps(doc, separators=(",", ":")).encode()
    encoded += b" " * (-len(encoded) % 4)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(encoded) + len(binary)) +
                       struct.pack("<II", len(encoded), 0x4E4F534A) + encoded +
                       struct.pack("<II", len(binary), 0x004E4942) + binary)
    normals = texture_rule.image_names(doc)[1]
    for index, (image, (pixels, mime)) in enumerate(zip(doc.get("images", []), textures)):
        name = image.get("name", str(index))
        ext = "png" if mime == "image/png" else "jpg"
        picture = output.with_name(f"{output.stem}_{name}.{ext}")
        picture.write_bytes(pixels)
        write_import(picture, index in normals)


def build(rows, backup):
    import shutil
    manifest = {}
    counts = {"keep": 0, "recover": 0, "unmatched": 0}
    for number, model in enumerate(rows):
        source = ROOT / model["path"]
        saved = backup / model["path"]
        if not saved.exists():
            saved.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source, saved)
        _, images = read(saved)
        high = []
        for row, image in zip(model["textures"], images):
            if row["mode"] == "recover":
                _, original = read(pathlib.Path(row["source"]))
                image = original[row["source_image"]]
                # Reject a thumbnail match if full-resolution pixels or transparency disagree.
                with Image.open(io.BytesIO(images[row["image"]])) as current, Image.open(io.BytesIO(image)) as candidate:
                    old = np.asarray(current.convert("RGBA"), dtype=np.float32)
                    new = np.asarray(candidate.convert("RGBA").resize(current.size, Image.Resampling.LANCZOS), dtype=np.float32)
                    error = float(np.sqrt(np.mean((old - new) ** 2)))
                    if error > 6.0:
                        image = images[row["image"]]
                        row["mode"] = "unmatched"
                        row["rejected_full_rmse"] = error
            counts[row["mode"]] += 1
            high.append(resize(image, 1024))
        low_path = (model["path"].replace("/players/", "/players/low/") if "/players/" in model["path"]
                    else "assets/texture_variants/meshy/low/" + model["path"].removeprefix("assets/"))
        write_model(saved, source, high)
        write_model(saved, ROOT / low_path, [resize(pixels, 256) for pixels, _ in high])
        manifest["res://" + model["path"]] = "res://" + low_path
        if number % 100 == 0:
            print("BUILT", number, "/", len(rows), flush=True)
    print("TEXTURES", counts, flush=True)
    (ROOT / "data/meshy_texture_variants.json").write_text(json.dumps(manifest, indent="\t") + "\n")



def validate(backup):
    """Check every built variant against the saved finished model, including binary mesh data."""
    from collections import Counter
    manifest = json.loads((ROOT / "data/meshy_texture_variants.json").read_text())
    sizes = Counter()
    def unpack(path):
        raw = path.read_bytes()
        assert struct.unpack_from("<III", raw) == (0x46546C67, 2, len(raw)), path
        length = struct.unpack_from("<I", raw, 12)[0]
        doc = json.loads(raw[20:20 + length])
        binary = raw[28 + length:]
        return doc, [binary[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
                     for v in doc["bufferViews"]]
    for canonical, low in manifest.items():
        relative = canonical.removeprefix("res://")
        original, views = unpack(backup / relative)
        image_views = {i["bufferView"] for i in original.get("images", [])}
        for tier, target, maximum in [("high", canonical, 1024), ("low", low, 256)]:
            path = ROOT / target.removeprefix("res://")
            current, changed = unpack(path)
            for key in original.keys() - {"buffers", "bufferViews", "images"}:
                assert original[key] == current[key], (path, key)
            assert len(views) == len(changed), path
            for index, (before, after) in enumerate(zip(views, changed)):
                if index not in image_views:
                    assert before == after, (path, "geometry/animation buffer", index)
            for index, image in enumerate(current.get("images", [])):
                pixels = changed[image["bufferView"]]
                with Image.open(io.BytesIO(pixels)) as decoded:
                    assert max(decoded.size) <= maximum, (path, decoded.size)
                    sizes[(tier, decoded.size)] += 1
                ext = "png" if image["mimeType"] == "image/png" else "jpg"
                sidecar = path.with_name(f"{path.stem}_{image.get('name', str(index))}.{ext}")
                assert sidecar.read_bytes() == pixels, sidecar
    print("VALIDATED", len(manifest) * 2, "variants; non-image buffers and metadata unchanged")
    print("SIZES", sizes)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--models", type=pathlib.Path)
    parser.add_argument("--source-root", type=pathlib.Path, action="append")
    parser.add_argument("--plan", type=pathlib.Path)
    parser.add_argument("--validate", action="store_true")
    parser.add_argument("--build", action="store_true")
    parser.add_argument("--backup", type=pathlib.Path)
    args = parser.parse_args()
    if args.validate:
        if args.backup is None:
            parser.error("--validate requires --backup")
        validate(args.backup)
    elif args.build:
        if args.backup is None or args.plan is None:
            parser.error("--build requires --backup and --plan")
        build(json.loads(args.plan.read_text()), args.backup)
    else:
        if args.models is None or not args.source_root or args.plan is None:
            parser.error("planning requires --models and --source-root")
        models = json.loads(args.models.read_text())
        plan([name.removeprefix("res://") for name in models], args.source_root, args.plan)


if __name__ == "__main__":
    main()
