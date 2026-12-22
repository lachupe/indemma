"""Which layers of data/house_kit/materials.json the house material pack was painted from, and what differs.

`assets/house_materials/pack_house_materials.py` writes `house_layers.json` beside the pictures; `tools/store.sh push` copies its
`made_of` into data/store.json; `faults()` holds the table to it without the store, the network or the pictures.
"""
import hashlib
import json
import os
import re

PACK = "house_materials"
TABLE = os.path.join("data", "house_kit", "materials.json")
STAMP = "house_layers.json"


def made_of(table):
    pack = table["pack"]
    layers = [layer["id"] + " " + hashlib.sha256(json.dumps(layer.get("make", {}), sort_keys=True).encode()).hexdigest()[:12]
              for layer in table["layers"]]
    return {"columns": pack["columns"], "size": pack["size"], "layers": layers}


def pictures(table):
    return [table["pack"]["albedo"], table["pack"]["normals"]]


def read(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def digest(path):
    with open(path, "rb") as handle:
        return hashlib.sha256(handle.read()).hexdigest()


def stamp(folder, table):
    doc = {"made_of": made_of(table), "files": {name: digest(os.path.join(folder, name)) for name in pictures(table)}}
    with open(os.path.join(folder, STAMP), "w", encoding="utf-8") as handle:
        handle.write(json.dumps(doc, indent="\t") + "\n")


def differences(want, have):
    if not have:
        return ["the pack does not say which layers it holds"]
    out = ["%s: the table says %s, the pack %s" % (key, want[key], have.get(key)) for key in ("columns", "size") if want[key] != have.get(key)]
    mine, theirs = want["layers"], have.get("layers", [])
    if len(mine) != len(theirs):
        out.append("the table has %d layers, the pack %d" % (len(mine), len(theirs)))
    for at, (a, b) in enumerate(zip(mine, theirs, strict=False)):
        if a.split()[0] != b.split()[0]:
            out.append("layer %d: the table says %s, the pack %s" % (at, a.split()[0], b.split()[0]))
        elif a != b:
            out.append("layer %d, %s: made with other settings than the table's" % (at, a.split()[0]))
    return out


def faults(root, record):
    """The table of this checkout against the pack data/store.json records."""
    path = os.path.join(root, TABLE)
    entry = (record.get("packs") or {}).get(PACK)
    if entry is None or not os.path.isfile(path):
        return []
    return differences(made_of(read(path)), entry.get("made_of"))


def held(root, folder):
    """(`made_of` of the pack in this checkout, why it may not be sent)."""
    table, path = read(os.path.join(root, TABLE)), os.path.join(root, folder, STAMP)
    if not os.path.isfile(path):
        return None, ["%s is missing: run pack_house_materials.py" % STAMP]
    doc = read(path)
    out = differences(made_of(table), doc.get("made_of"))
    columns, rows = table["pack"]["columns"], -(-len(table["layers"]) // table["pack"]["columns"])
    for name in pictures(table):
        file = os.path.join(root, folder, name)
        if not os.path.isfile(file) or digest(file) != doc["files"].get(name):
            out.append("%s is not the picture the pack was stamped with" % name)
        settings = file + ".import"
        found = {}
        if os.path.isfile(settings):
            with open(settings, encoding="utf-8") as handle:
                found = dict(re.findall(r"^slices/(\w+)=(\d+)$", handle.read(), re.M))
        if (found.get("horizontal"), found.get("vertical")) != (str(columns), str(rows)):
            out.append("%s.import does not cut it into %d by %d" % (name, columns, rows))
    return doc["made_of"], out
