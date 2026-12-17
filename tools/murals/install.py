#!/usr/bin/env python3
"""Installs the FEAT.17 wall art (the murals of 2026-10-17) into the game: each picture of the picture library a
JPEG under assets/murals/ in its shape's proportions (wall, plaque and dome 768 px square; tall 2:3, frieze 3:1, centre 3:2, cut
to that from the middle of the picture), each wall picture a flat panel scene beside it (a QuadMesh with the picture, its
front at +Z) entered in data/props/imported_pieces.json as `mural_<name>`, so the `mural` kind (data/props/rules.json)
draws it as any pack piece is drawn, through the room's palette; the dome pictures are textures only (the ceilings of
data/props/murals.json); the Meshy relief and statue models are copied under assets/murals/models/, their textures scaled to 1024 px.

    tools/murals/install.py [NAME ...]   (from the repository's root; re-running rewrites the same files; NAMEs only those)

The pictures live outside git (IMAGES_STORE, storage/images beside the main checkout); a framed one is taken from
CROPS, the copy with its white frame cut off (storage/feat17-murals-2026-10-17/textures/).
"""
import json, os, struct, sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from bake.shared.paths import ROOT  # noqa: E402
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.shared import paths as store_paths  # noqa: E402

IMAGES = store_paths.store("images")
STORAGE = store_paths.storage()
CROPS = os.path.join(STORAGE, "feat17-murals-2026-10-17", "textures")
MESHY = store_paths.store("meshy")
OUT = os.path.join(ROOT, "assets", "murals")
PIECES = os.path.join(ROOT, "data", "props", "imported_pieces.json")
SIZE = 768
KIT = "feat17-murals"

ART = {
    "noldor-frieze": ("elven/murals/noldor-frieze", "wall", "an elven fresco of robed Noldor among silver-leaved trees (E2)"),
    "sea-fresco": ("elven/murals/sea-fresco-b", "wall", "an elven fresco of swan-ships on a dusk sea (E1)"),
    "lorien-forest": ("elven/murals/lorien-forest", "wall", "an elven mural of silver-barked, gold-leaved trees (E3a)"),
    "mirkwood-forest": ("elven/murals/mirkwood-forest", "wall", "an elven mural of beech and oak woodland (E3b)"),
    "leaf-arch-frieze": ("elven/murals/leaf-arch-frieze", "wall", "an elven carved frieze of leaf arches and a vine band (R7)"),
    "osse-temple": ("elven/murals/osse-temple-1773", "wall", "Osse's Temple's frescoes of gentle ripples and storm swells (1773, P1)"),
    "mirdain-court": ("elven/murals/mirdain-court-13355", "wall", "the Court of the Mirdain's engraved panels (13355, P3)"),
    "arnor-battle": ("men/murals/arnor-battle", "wall", "a fresco of Dunedain of Arnor against orcs and hillmen (M1)"),
    "arnor-kings": ("men/murals/arnor-kings", "wall", "a fresco of star-browed kings of Arnor (M2)"),
    "dunland-cave-painting": ("men/murals/dunland-cave-painting", "wall", "a Dunland cave painting in coal and red argillite (M3)"),
    "early-men-frieze": ("men/murals/early-men-frieze-5120", "wall", "a frieze of early Men hunting and making fire (5120, R5)"),
    "fornost-citadel-frieze": ("men/murals/fornost-citadel-frieze", "wall", "a frieze of the Citadel of Fornost (79993, R6)"),
    "weathertop-entombment": ("men/murals/weathertop-entombment-5122", "wall", "grave paintings of a lord's entombment (5122, P9)"),
    "burial-mound-battle": ("men/murals/burial-mound-battle-17279", "wall", "the burial mound's battle fresco (17279, P10)"),
    "celepharn-hall": ("men/murals/celepharn-hall-80001", "wall", "carved scenes of the Dunedain lords (80001, L1)"),
    "forge-relief": ("dwarven/murals/forge-relief-b", "wall", "a dwarven relief of smiths at the anvil (D1)"),
    "durin-mosaic": ("dwarven/murals/durin-mosaic", "wall", "a dwarven mosaic with crown, hammer and seven stars (D2)"),
    "dwarven-host": ("dwarven/murals/dwarven-host", "wall", "a dwarven fresco of a host marching from a gate (D3)"),
    "rune-band": ("dwarven/murals/rune-band", "wall", "a dwarven band of rune-like strokes (R3)"),
    "king-relief": ("dwarven/murals/king-relief", "wall", "a dwarven relief of a king with his foot on an orc (37979, R1)"),
    "aule-weeping": ("dwarven/murals/aule-weeping-37460", "wall", "Aule weeping before the Seven Fathers (37460, P4)"),
    "hall-of-flame-wyrm": ("dwarven/murals/hall-of-flame-wyrm-96670", "wall", "a smoke-stained painting of a wyrm felled by dwarves (96670, P11)"),
    "graven-throne-arch": ("dwarven/murals/graven-throne-arch-96694", "wall", "jade engraved with dwarves mining and forging (96694, L3)"),
    "sage-plaque": ("dwarven/murals/sage-plaque-15298", "plaque", "the sage's golden plaque of rune-like marks (15298, S1)"),
    "red-eye-daub": ("orcish/murals/red-eye-daub-b", "wall", "an orcish Red Eye daubed in blood red and soot (O1)"),
    "soot-scrawls": ("orcish/murals/soot-scrawls", "wall", "orcish soot and chalk scrawls (O2)"),
    "defaced-dwarven-relief": ("orcish/murals/defaced-dwarven-relief", "wall", "a dwarven relief with its faces hacked off (O3)"),
    "troll-soot-rock": ("troll/murals/soot-rock", "wall", "soot-blackened red-brown rock with charcoal marks (T1, BBT)"),
    "troll-gouged-figures": ("troll/murals/gouged-figures", "wall", "huge crude figures gouged into rock (T2)"),
    "troll-crude-murals": ("troll/murals/crude-murals", "wall", "crude dark red troll murals (T3)"),
    "muranog-hangings": ("evil/murals/muranog-hangings-37989", "wall", "sable and purple hangings (37989, L2)"),
    "sky-dome": ("elven/murals/sky-dome-13371", "dome", "the Stately Concourse's sky dome (13371, P2)"),
    "vault-of-glory-dome": ("dwarven/murals/vault-of-glory-37451", "dome", "the Vault of Glory's dome mosaic (37451, P5)"),
    "nagrorh-dome": ("evil/murals/nagrorh-dome-2085", "dome", "Nagrorh's dome of gold and silver stones (2085, P12)"),
    "durin-stars-dome": ("dwarven/murals/durin-stars-dome-37765", "dome", "Durin's seven silver stars on black (37765, P13)"),
    "aule-fathers-ceiling": ("dwarven/murals/aule-fathers-relief-37460", "dome", "Aule shaping the Seven Fathers (37460 ceiling, R2)"),
    "bm-ceiling-painted-sky": ("dwarven/murals/bm-ceiling-painted-sky", "dome", "Trader's Way's painted sky, Blue Mountains (FEAT.420)"),
    "bm-ceiling-tracery": ("dwarven/murals/bm-ceiling-tracery", "dome", "Kizdin Crafts' carved interlace ceiling, Blue Mountains (FEAT.420)"),
    "bm-aule-seven-fathers": ("dwarven/murals/bm-aule-seven-fathers", "wall", "Aule guarding the sleeping Seven Fathers, Shrine of Aule, Blue Mountains (FEAT.285 M1)"),
    "bm-relief-weaving-spinning": ("dwarven/murals/bm-relief-weaving-spinning", "wall", "a granite relief of dwarves spinning and weaving, Blue Mountains (FEAT.285 M2)"),
    "bm-relief-tanning-cobbling": ("dwarven/murals/bm-relief-tanning-cobbling", "wall", "a granite relief of tanners and a cobbler, Blue Mountains (FEAT.285 M3)"),
    "bm-relief-smithing-mining": ("dwarven/murals/bm-relief-smithing-mining", "wall", "a granite relief of miners and smiths, Blue Mountains (FEAT.285 M4)"),
    "bm-traders-way-meadow": ("dwarven/murals/bm-traders-way-meadow", "wall", "Trader's Way's painted outdoor scene, Blue Mountains (FEAT.285 M5)"),
    "bm-uzbadul-gem-lord": ("dwarven/murals/bm-uzbadul-gem-lord", "wall", "a stone-inlay dwarf lord with ruby eyes, Felak Uzbadul (FEAT.285 M6)"),
    "east-temple-alloy-band": ("evil/murals/east-temple-alloy-band", "wall", "a band of a bluish alloy where wall meets ceiling, the east priest's temple (5620)"),
    "east-temple-bell-window": ("evil/murals/east-temple-bell-window", "wall", "a window of the bell-tower, looking out on the gloomy hills (5625)"),
    "east-temple-blue-veins": ("evil/murals/east-temple-blue-veins", "wall", "the crypt's polished west wall, its mineral veins glowing a weak blue (5608)"),
    "east-temple-burial-relief": ("evil/murals/east-temple-relief-burial", "wall", "reliefs of burial rites and darker rituals, the east priest's temple (5616)"),
    "east-temple-sun-dome": ("evil/murals/east-temple-dome-sun", "dome", "the Domed Chamber's low dome of a sun with rays and two ribbons (103161)"),
    "east-temple-louver-dome": ("evil/murals/east-temple-dome-louver", "dome", "the main hall's smoke-dark dome with its louver (119746)"),
    "east-temple-entrance-dome": ("evil/murals/east-temple-dome-entrance", "dome", "the Entrance Hall's great dome (5704)"),
    "dw-tall-durin-portrait": ("dwarven/murals/dw-tall-durin-portrait", "tall", "an oil portrait of Durin the Deathless crowned with seven stars (102661)"),
    "dw-frieze-defaced-fresco": ("dwarven/murals/dw-frieze-defaced-fresco", "frieze", "a faded dwarven fresco band of smiths, miners, a king and a feast, gouged by orcs"),
    "dw-centre-golden-pictures": ("dwarven/murals/dw-centre-golden-pictures", "centre", "a gold-leaf painting of a dwarven king's life on dark stone"),
}
SHAPES = {
    "wall": {"size": (2.6, 2.6), "centre": 1.75, "pixels": (SIZE, SIZE)},
    "plaque": {"size": (0.6, 0.6), "centre": 1.8, "pixels": (SIZE, SIZE)},
    "dome": {"pixels": (SIZE, SIZE)},
    "tall": {"size": (1.8, 2.7), "centre": 1.75, "pixels": (640, 960)},
    "frieze": {"size": (4.5, 1.5), "centre": 2.3, "pixels": (1152, 384)},
    "centre": {"size": (3.6, 2.4), "centre": 1.75, "pixels": (1152, 768)},
}
MODELS = {
    "aule_fathers_relief": ("feat17-aule-fathers-relief", "a relief panel of Aule shaping the Seven Fathers (37527, R2; Meshy latest, 30 credits)"),
    "mellyrn_relief": ("feat17-mellyrn-relief", "a relief panel of gold-leaved mellyrn (13371, R4; Meshy latest, 30 credits)"),
    "dwarf_king_statue": ("feat17-king-relief-t2", "a dwarf king with axe raised, a foot on a fallen orc (Meshy T2, 15 credits; asked as a relief)"),
    "dwarf_king_statue_b": ("feat17-king-relief", "a crowned dwarf king with an axe on a base (Meshy latest, 30 credits; asked as a relief)"),
}


def source_of(ident):
    crop = os.path.join(CROPS, ident.replace("/", "__") + ".png")
    return crop if os.path.exists(crop) else os.path.join(IMAGES, ident + ".png")


def fitted(image, pixels):
    want = pixels[0] / pixels[1]
    w, h = image.size
    if w / h > want:
        cut = round(h * want)
        image = image.crop(((w - cut) // 2, 0, (w - cut) // 2 + cut, h))
    elif w / h < want:
        cut = round(w / want)
        image = image.crop((0, (h - cut) // 2, w, (h - cut) // 2 + cut))
    return image.resize(pixels, Image.LANCZOS)


def scene(name, width, height, centre):
    return f"""[gd_scene load_steps=4 format=3]

[ext_resource type="Texture2D" path="res://assets/murals/{name}.jpg" id="1_art"]

[sub_resource type="StandardMaterial3D" id="StandardMaterial3D_art"]
resource_name = "mural_{name}"
albedo_texture = ExtResource("1_art")
roughness = 1.0
texture_filter = 3

[sub_resource type="QuadMesh" id="QuadMesh_art"]
material = SubResource("StandardMaterial3D_art")
size = Vector2({width}, {height})
center_offset = Vector3(0, {centre}, 0.04)

[node name="Mural" type="Node3D"]

[node name="Panel" type="MeshInstance3D" parent="."]
mesh = SubResource("QuadMesh_art")
"""


def bounds(path):
    data = open(path, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + length])
    lo, hi = [1e9] * 3, [-1e9] * 3
    for mesh in gltf["meshes"]:
        for primitive in mesh["primitives"]:
            accessor = gltf["accessors"][primitive["attributes"]["POSITION"]]
            lo = [min(a, b) for a, b in zip(lo, accessor["min"])]
            hi = [max(a, b) for a, b in zip(hi, accessor["max"])]
    return lo, hi


def shrink_glb(source, target, size=1024):
    """Copies a GLB with each embedded picture scaled down to `size` px (JPEG, quality 88), the binary buffer laid out
    again: Meshy's 4 MB models carry one 3.8 MB texture (the finishing step in Blender is not on every machine)."""
    import io
    data = open(source, "rb").read()
    length = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + length])
    binary_at = 20 + length + 8
    binary = data[binary_at:binary_at + struct.unpack("<I", data[20 + length:24 + length])[0]]
    images = {image["bufferView"]: index for index, image in enumerate(gltf.get("images", [])) if "bufferView" in image}
    out = bytearray()
    for index, view in enumerate(gltf["bufferViews"]):
        chunk = binary[view.get("byteOffset", 0):view.get("byteOffset", 0) + view["byteLength"]]
        if index in images:
            picture = Image.open(io.BytesIO(chunk)).convert("RGB")
            picture.thumbnail((size, size), Image.LANCZOS)
            buffer = io.BytesIO()
            picture.save(buffer, "JPEG", quality=88)
            chunk = buffer.getvalue()
            gltf["images"][images[index]]["mimeType"] = "image/jpeg"
        while len(out) % 4:
            out.append(0)
        view["byteOffset"] = len(out)
        view["byteLength"] = len(chunk)
        out.extend(chunk)
    while len(out) % 4:
        out.append(0)
    gltf["buffers"][0]["byteLength"] = len(out)
    text = json.dumps(gltf, separators=(",", ":")).encode()
    text += b" " * ((4 - len(text) % 4) % 4)
    whole = 12 + 8 + len(text) + 8 + len(out)
    with open(target, "wb") as file:
        file.write(struct.pack("<III", 0x46546C67, 2, whole))
        file.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
        file.write(struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def main(names):
    unknown = sorted(set(names) - set(ART))
    if unknown:
        sys.exit("install.py: no ART row for %s" % ", ".join(unknown))
    os.makedirs(os.path.join(OUT, "models"), exist_ok=True)
    pieces_doc = json.load(open(PIECES))
    pieces = pieces_doc["pieces"]
    for name, (ident, shape, what) in ART.items():
        if names and name not in names:
            continue
        image = fitted(Image.open(source_of(ident)).convert("RGB"), SHAPES[shape]["pixels"])
        image.save(os.path.join(OUT, name + ".jpg"), quality=88)
        if shape == "dome":
            continue
        width, height = SHAPES[shape]["size"]
        centre = SHAPES[shape]["centre"]
        with open(os.path.join(OUT, name + ".tscn"), "w") as file:
            file.write(scene(name, width, height, centre))
        pieces["mural_" + name] = {"path": "res://assets/murals/%s.tscn" % name, "width": width, "depth": 0.08,
                                   "height": round(centre + height / 2, 3), "kit": KIT, "what": what,
                                   "picture": ident}
    for name, (job, what) in MODELS.items():
        if names:
            break
        source = os.path.join(MESHY, job, "model.glb")
        target = os.path.join(OUT, "models", name + ".glb")
        shrink_glb(source, target)
        lo, hi = bounds(target)
        pieces[name] = {"path": "res://assets/murals/models/%s.glb" % name, "width": round(hi[0] - lo[0], 4),
                        "depth": round(hi[2] - lo[2], 4), "height": round(hi[1] - lo[1], 4), "centre": True,
                        "kit": KIT, "what": what, "job": job}
    with open(PIECES, "w") as file:
        json.dump(pieces_doc, file, indent="\t", ensure_ascii=False)
        file.write("\n")
    print("murals: %d pictures, %d panels, %d models" % (len(ART), sum(1 for a in ART.values() if a[1] != "dome"), len(MODELS)))


if __name__ == "__main__":
    main(sys.argv[1:])
