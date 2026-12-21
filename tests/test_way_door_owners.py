import gzip
import json
import os
import unittest

from bake.ways import way_records

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WAYS = os.path.join(ROOT, "data", "world", "ways.json.gz")
MODELS = os.path.join(ROOT, "data", "model_doors.json")
# reads: world


def problems(row, models):
    leaf = row.get("leaf") or {}
    drawer = str(row.get("drawer") or "")
    if "closed" not in (row.get("states") or []) or leaf.get("kind", "none") in ("none", ""):
        return []
    if not drawer.startswith("model:"):
        return [] if drawer == "way_object" else ["no drawer"]
    faces = row["faces"]
    space = drawer.removeprefix("model:gem:").removeprefix("model:")
    if len({face["frame"] for face in faces.values()}) > 1:
        inner = [f for f, face in faces.items() if face["frame"] == space]
        return [] if len(inner) == 1 else ["%d faces inside the model" % len(inner)]
    stood = [f for f, face in faces.items() if str(face.get("wall") or "").startswith("model:")]
    found = []
    if len(stood) > 1 and leaf.get("hinge") not in stood:
        found.append("two model faces and no hinge")
    outer = leaf["hinge"] if leaf.get("hinge") in stood else next(iter(stood), None)
    for f, face in faces.items():
        if f != outer and not (face.get("wall") and "depth" in (face.get("window") or {})):
            found.append("face %s cannot seat a leaf" % f)
    if (row.get("by") or {}).get("drawer") == way_records.MODEL_LEAF_BY and stood:
        carried = [faces[f].get("model") or {} for f in stood]
        if not any(((models.get(name(m)) or {}).get("faces") or {}).get(m.get("face"), {}).get("leaves") for m in carried):
            found.append("the model carries no leaf")
    return found


def name(model):
    file = str(model.get("file", ""))
    return os.path.splitext(file.removeprefix("res://assets/"))[0] if file.startswith("res://assets/") else file


def made(**changes):
    row = {"drawer": "model:world", "states": ["open", "closed"], "leaf": {"kind": "plank", "hinge": "a"},
           "faces": {"a": {"frame": "world", "wall": "model:world", "window": {"depth": 0.6}},
                     "b": {"frame": "world", "wall": "kit", "window": {"depth": 0.6}}}}
    row.update(changes)
    return row


class DoorOwners(unittest.TestCase):
    def test_made_rows(self):
        self.assertEqual(problems(made(), {}), [])
        self.assertEqual(problems(made(drawer=""), {}), ["no drawer"])
        twice = made(leaf={"kind": "plank"})
        twice["faces"]["b"]["wall"] = "model:world"
        self.assertIn("two model faces and no hinge", problems(twice, {}))
        bare = made()
        del bare["faces"]["b"]["window"]["depth"]
        self.assertEqual(problems(bare, {}), ["face b cannot seat a leaf"])
        self.assertEqual(problems(made(by={"drawer": way_records.MODEL_LEAF_BY}), {}), ["the model carries no leaf"])
        apart = made(drawer="model:space:keep")
        apart["faces"]["b"]["frame"] = "space:other"
        self.assertEqual(problems(apart, {}), ["0 faces inside the model"])

    @unittest.skipUnless(os.path.exists(WAYS), "no baked world")
    def test_baked_rows(self):
        with gzip.open(WAYS, "rt", encoding="utf-8") as handle:
            rows = (json.load(handle).get("sides") or {}).get("rows") or {}
        with open(MODELS, encoding="utf-8") as handle:
            models = json.load(handle)["models"]
        wrong = {key: found for key, row in rows.items() if (found := problems(row, models))}
        self.assertEqual(wrong, {})


if __name__ == "__main__":
    unittest.main()
