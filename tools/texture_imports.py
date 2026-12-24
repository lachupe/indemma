#!/usr/bin/env python3
"""The one rule for the pictures drawn in 3D (FEAT.148, PERF M1, PERF.47): a picture a .glb or .gltf names (extracted
beside it or linked by uri), and a picture the 3D layers' code names by its res:// path (DRAWN_IN_3D), imports
VRAM-compressed with mipmaps; a model's normal map as a normal map; a code-named data map (height in alpha, raw
normals) as BC7. Lossless only under assets/ui/, for the pictures nothing 3D names, and KEPT_LOSSLESS, each with its
reason.

Godot extracts a .glb's pictures beside it (<stem>_Image_N.jpg|png) and writes their .import with compress/mode=0
(lossless) and no mipmaps; the switch to VRAM compression only happens when the editor sees the texture drawn in 3D,
which a headless import never does. Lossless textures sit in the card as RGBA8: about 4x the memory.

    tools/texture_imports.py check [--root=assets]                       # every model picture that breaks the rule; exit 1
    tools/texture_imports.py fix   [--root=assets] [--only=assets/props/meshy-rustic]   # rewrites only those settings

Only compress/mode, mipmaps/generate (a banner's colour picture and a foliage card: compress/high_quality, BC7, PERF.47) and (normal maps) compress/normal_map change, and the remap (path.s3tc, metadata,
dest_files) is written whole, as Godot's own import writes it: every other line, the uid included, is kept. A .import
without its remap does not load although .godot/imported holds the texture; the store's packs carry .import files, so
such a copy pushed once comes back with every pull (Fornost's parts drew as nothing, 2026-11-25..28). Not touched:
pictures under assets/ui/, a picture not beside a .glb (one beside it that its .glb no longer names follows the
rule as a colour picture, PERF.47), an .import with detect_3d/compress_to=0 (someone chose that), and
the picture bytes themselves (in a worktree they are hard links: only .import files are written).
"""
import argparse
import fnmatch
import hashlib
import json
import os
import pathlib
import re
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PICTURES = (".jpg", ".png", ".webp")
SKIP_DIRS = ("ui",)  # directly under the root: 2D pictures stay lossless

# A new .import (character_tiers writes one before Godot has seen the picture).
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n'
WANT = (("compress/mode", "2"), ("mipmaps/generate", "true"))
NORMAL = ("compress/normal_map", "1")
# BC7 (Godot's `high_quality`: BPTC instead of S3TC, the same size, no 4-colour blocks) for the pictures where a block
# artefact shows (PERF.47, the coordinator's call 2026-12-01: foliage cards and banners only; reversible: empty these).
HIGH_QUALITY = ("compress/high_quality", "true")
HQ_NAME = re.compile(r"banner", re.I)  # a model colour picture whose model name has it: Banner_Red_Eye_Image_0.jpg
HQ_FILES = ("nature/megakit-bushes/*.png", "nature/quaternius-megakit/glTF/*.png")  # foliage cards, under the root
HQ_SKIP = re.compile(r"(?i)bark")
DRAWN_IN_3D = ("src/runtime/rooms", "src/runtime/render", "src/runtime/world", "src/runtime/ground",
               "src/runtime/bodies", "src/runtime/features", "src/shared")
CODE_SOURCES = (".gd", ".tres", ".tscn", ".gdshader")
KEPT_LOSSLESS = {
    "*/Textures/colormap.png": "a kit's palette atlas of flat colour cells: mipmaps and 4x4 blocks bleed neighbouring cells; 1 MB each",
    "props/quaternius-pirate-kit/Ship_*_Atlas_Pirate.png": "a 32x32 palette atlas: nothing to save, blocks would mix its cells",
    "noise/fbm_tile.png": "the floors' noise tile with its gradient (PERF.181, tools/fbm_tile.py): blocks would break the slope; 1.4 MB",
    "noise/wave_tile.png": "the water's wave tile with its slope (PERF.194, tools/fbm_tile.py): blocks would break the slope; 1 MB",
}
LOSSY = (("compress/mode", "1"), ("compress/lossy_quality", "0.9"), ("mipmaps/generate", "true"))
PAINTED = ("murals/*.jpg", "murals/*.png")
DATA_MAP = re.compile(r"(?i)albedo_height|normal")
CODE_PICTURE = re.compile(r'res://(assets/[^"%<>*]+\.(?:png|jpg|webp))"')


def write_import(settings, text):
    """A new file renamed over the old one: an .import that is hard-linked into other checkouts keeps its old bytes there."""
    temporary = settings.with_name(settings.name + ".tmp")
    temporary.write_text(text)
    os.replace(temporary, settings)


def glb_document(path):
    if path.suffix == ".gltf":
        return json.loads(path.read_text())
    raw = path.read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + length])


def image_names(doc):
    """(names of all images by index, set of indices a material uses as normalTexture). An unnamed image is
    `Image_<index>`, which is what Godot's extraction calls it."""
    names = []
    for index, image in enumerate(doc.get("images", [])):
        name = image.get("name") or (pathlib.PurePosixPath(image["uri"]).stem if image.get("uri") else "")
        names.append(name or "Image_%d" % index)
    textures = doc.get("textures", [])
    normals = set()
    for material in doc.get("materials", []):
        index = material.get("normalTexture", {}).get("index")
        if index is not None and index < len(textures) and "source" in textures[index]:
            normals.add(textures[index]["source"])
    return names, normals


def linked_pictures(model, doc, normals):
    found = {}
    for index, image in enumerate(doc.get("images", [])):
        uri = image.get("uri", "")
        if not uri or uri.startswith("data:"):
            continue
        picture = (model.parent / uri).resolve()
        if picture.suffix.lower() in PICTURES and picture.exists():
            found[picture] = found.get(picture, False) or index in normals
    return found


def code_pictures(root):
    """{picture: is_data_map} for every picture the 3D layers' code names by its res:// path (a material or shader
    it loads: floors, the mountain's and the ground's maps, weather sprites). A templated path is not followed. A data
    map (height in alpha, normals a shader reads raw) imports BC7 as the ground's and the cave stones' already do, never
    as an engine normal map (that keeps two channels)."""
    project = root.parent
    found = {}
    for layer in DRAWN_IN_3D:
        for source in sorted((project / layer).rglob("*")):
            if source.suffix not in CODE_SOURCES:
                continue
            for rel in CODE_PICTURE.findall(source.read_text(errors="replace")):
                picture = project / rel
                if picture.exists() and picture.is_relative_to(root) and picture.relative_to(root).parts[0] not in SKIP_DIRS:
                    found[picture] = bool(DATA_MAP.search(picture.stem))
    return found


def model_pictures(model):
    """(pictures: {path: is_normal_map}, strays: pictures the glob finds that the .glb's JSON does not name)."""
    doc = glb_document(model)
    names, normals = image_names(doc)
    named = {}
    for index, name in enumerate(names):
        # Godot's extraction names a picture by the image's name, without a file extension in it, and `<index>` for an
        # unnamed one (checked on the murals); `Image_<index>` is the same index under the name we gave it above.
        for alias in {name, pathlib.PurePosixPath(name).stem, str(index)}:
            named[alias] = named.get(alias, False) or index in normals
    found, strays = {}, []
    extracted = model.parent.glob(model.stem + "_*") if model.suffix == ".glb" else ()
    for picture in sorted(extracted):
        if picture.suffix.lower() not in PICTURES:
            continue
        name = picture.stem[len(model.stem) + 1:]
        if name in named:
            found[picture] = found.get(picture, False) or named[name]
        else:
            strays.append(picture)
    for picture, is_normal in linked_pictures(model, doc, normals).items():
        found[picture] = found.get(picture, False) or is_normal
    return found, strays


def setting(text, key):
    match = re.search(r"(?m)^%s=(.*)$" % re.escape(key), text)
    return match.group(1) if match else None


def wanted(is_normal, hq=False):
    return WANT + ((NORMAL,) if is_normal else ()) + ((HIGH_QUALITY,) if hq and not is_normal else ())


def wants_hq(picture):
    """True for a picture the BC7 rule names: a banner model's colour picture (the caller drops normal maps), or a
    foliage card of HQ_FILES."""
    picture = pathlib.Path(picture)
    res = res_path(picture)
    if any(fnmatch.fnmatchcase(res, "res://assets/" + pattern) for pattern in HQ_FILES):
        return not HQ_SKIP.search(picture.name)
    return bool(HQ_NAME.search(picture.stem.rsplit("_Image_", 1)[0])) and "_Image_" in picture.stem


STALE = re.compile(r"(?m)^(path(\.[a-z0-9_]+)?=.*\n|dest_files=.*\n|generator_parameters=\{\n[^}]*\}\n|metadata=\{\n[^}]*\}\n)")


def stale_remap(text):
    """True when the .import still names a plain (non-VRAM) imported file although the rule wants VRAM: Godot only writes
    `path.s3tc` for a VRAM texture, so this is the remap of the old lossless import (the .godot copy has only
    .s3tc.ctex and every load fails 'Unable to open file ... .ctex')."""
    return setting(text, "compress/mode") == "2" and re.search(r"(?m)^path=", text) is not None


def res_path(picture):
    """The picture's res:// path: relative to the folder holding project.godot (else the parent of its `assets`)."""
    picture = pathlib.Path(picture).resolve()
    base = next((f for f in picture.parents if (f / "project.godot").exists()), None)
    base = base or next((f.parent for f in picture.parents if f.name == "assets"), picture.parent)
    return "res://" + picture.relative_to(base).as_posix()


def imported(res, hq=False):
    """The file Godot's texture importer writes for a VRAM picture: <file>-<md5 of the res path>.s3tc.ctex. The project
    imports only the desktop formats (s3tc_bptc; no etc2_astc in project.godot). A high_quality one is `.bptc.ctex`."""
    return "res://.godot/imported/%s-%s.%s.ctex" % (res.rsplit("/", 1)[-1], hashlib.md5(res.encode()).hexdigest(),
                                                    "bptc" if hq else "s3tc")


def remap_complete(text, res, hq=False):
    key = "path.bptc" if hq else "path.s3tc"
    other = "path.s3tc" if hq else "path.bptc"
    return (setting(text, key) == '"%s"' % imported(res, hq) and setting(text, other) is None
            and setting(text, "source_file") == '"%s"' % res and setting(text, "dest_files") == '["%s"]' % imported(res, hq))


def rewrite(text, is_normal, res, hq=False):
    """The .import by the rule for the picture at `res`: settings, then the remap Godot writes for them."""
    hq = hq and not is_normal
    if (stale_remap(text) or any(setting(text, k) != v for k, v in wanted(is_normal, hq))
            or (not hq and setting(text, HIGH_QUALITY[0]) == HIGH_QUALITY[1]) or not remap_complete(text, res, hq)):
        text = STALE.sub("", text)  # the old import outputs; the right remap follows (uid kept)
    else:
        return text
    if not hq and setting(text, HIGH_QUALITY[0]) == HIGH_QUALITY[1]:
        text = re.sub(r"(?m)^%s=.*$" % re.escape(HIGH_QUALITY[0]), "%s=false" % HIGH_QUALITY[0], text)
    for key, value in wanted(is_normal, hq):
        if setting(text, key) is None:
            text = text.rstrip("\n") + "\n%s=%s\n" % (key, value)
        else:
            text = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), text)
    dest = imported(res, hq)
    remap = 'path.%s="%s"\nmetadata={\n"imported_formats": ["s3tc_bptc"],\n"vram_texture": true\n}\n' % (
        "bptc" if hq else "s3tc", dest)
    anchor = re.search(r'(?m)^uid=.*\n', text) or re.search(r'(?m)^type=.*\n', text) or re.search(r'(?m)^importer=.*\n', text)
    text = text[:anchor.end()] + remap + text[anchor.end():]
    deps = 'source_file="%s"\ndest_files=["%s"]\n' % (res, dest)
    text = re.sub(r'(?m)^source_file=.*\n', "", text)
    if re.search(r"(?m)^\[deps\]\n", text):
        text = re.sub(r"(?m)^\[deps\]\n\n?", lambda m: "[deps]\n\n" + deps, text, count=1)
    else:
        text = text.replace("\n[params]", "\n[deps]\n\n" + deps + "\n[params]", 1)
    return text


def breaks(settings, is_normal, hq=False, chosen_counts=True):
    """The settings of an .import that break the rule, or [] (also when someone chose compress_to=0 on a model's
    picture; a picture 3D code names follows the rule whatever compress_to says)."""
    text = settings.read_text()
    if chosen_counts and setting(text, "detect_3d/compress_to") == "0":
        return []
    hq = hq and not is_normal
    broken = [key for key, value in wanted(is_normal, hq) if setting(text, key) != value]
    if not hq and setting(text, HIGH_QUALITY[0]) == HIGH_QUALITY[1]:
        broken.append(HIGH_QUALITY[0])
    if stale_remap(text):
        broken.append("stale remap")
    elif not remap_complete(text, res_path(settings.with_suffix("")), hq):
        broken.append("no remap")
    return broken


def lossy(text):
    for key, value in LOSSY:
        text = text if setting(text, key) is not None else text.rstrip("\n") + "\n%s=\n" % key
        text = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), text)
    return text


def painted(root, base):
    """The wall paintings (PAINTED) not imported LOSSY: each a painted picture drawn on a flat panel, kept lossless at four times
    its .jpg by Godot's default. One the 3D code names (a floor) follows the rule of code_pictures() instead. At 0.9 no pixel in a hundred is off by more than 7 of 255 (FIX.1231)."""
    found, coded = [], code_pictures(root)
    for picture in sorted(picture for pattern in PAINTED for picture in root.glob(pattern)):
        settings = picture.with_name(picture.name + ".import")
        if picture not in coded and picture.is_relative_to(base) and settings.exists():
            broken = [key for key, value in LOSSY if setting(settings.read_text(), key) != value]
            if broken:
                found.append((picture, broken, False))
    return found


def models(root, only=None):
    base = pathlib.Path(only) if only else root
    for model in sorted([*base.rglob("*.glb"), *base.rglob("*.gltf")]):
        parts = model.relative_to(root).parts if model.is_relative_to(root) else model.parts
        if parts and parts[0] in SKIP_DIRS:
            continue
        yield model


def kept_lossless(picture, root):
    rel = picture.relative_to(root).as_posix() if picture.is_relative_to(root) else picture.as_posix()
    return any(fnmatch.fnmatchcase(rel, pattern) for pattern in KEPT_LOSSLESS)


def scan(root, only=None):
    """(findings: [(picture, [broken keys], is_normal)], strays, models without an .import for a picture)."""
    findings, strays, missing, seen = [], [], [], set()
    for model in models(root, only):
        try:
            pictures, extra = model_pictures(model)
        except (OSError, ValueError, KeyError, struct.error):
            continue
        strays += extra
        # A picture beside the model that its .glb no longer names (an orphan of an earlier export) follows the same
        # rule as colour: 144 such Rustic_*_Image_1 files stayed lossless (PERF.47). Never a normal map.
        # Only Godot's own extraction names (`Image_<n>`): `Crate_Other_Image_2` beside Crate.glb is another model's.
        orphans = [pic for pic in extra if re.fullmatch(r"Image_\d+", pic.stem[len(model.stem) + 1:])]
        pictures = {**{picture: False for picture in orphans}, **pictures}
        for picture, is_normal in pictures.items():
            if picture in seen or kept_lossless(picture, root):
                continue
            seen.add(picture)
            settings = picture.with_name(picture.name + ".import")
            if not settings.exists():
                missing.append(picture)
                continue
            broken = breaks(settings, is_normal, wants_hq(picture))
            if broken:
                findings.append((picture, broken, is_normal))
    # Foliage cards stand beside .gltf files, not .glb ones: named by HQ_FILES, never a normal map.
    base = pathlib.Path(only).resolve() if only else root
    for pattern in HQ_FILES:
        for picture in sorted(root.glob(pattern)):
            if picture in seen or not picture.is_relative_to(base) or HQ_SKIP.search(picture.name):
                continue
            seen.add(picture)
            settings = picture.with_name(picture.name + ".import")
            if not settings.exists():
                missing.append(picture)
                continue
            broken = breaks(settings, False, True)
            if broken:
                findings.append((picture, broken, False))
    for picture, is_data in code_pictures(root).items():
        if picture in seen or not picture.is_relative_to(base) or kept_lossless(picture, root):
            continue
        seen.add(picture)
        settings = picture.with_name(picture.name + ".import")
        if not settings.exists():
            missing.append(picture)
            continue
        if setting(settings.read_text(), "importer") != '"texture"':
            continue
        broken = breaks(settings, False, is_data or wants_hq(picture), chosen_counts=False)
        if broken:
            findings.append((picture, broken, False))
    return findings + painted(root, base), strays, missing


def compress_pictures(model):
    """Each picture `model` names imports by the rule: its .import written, or the settings changed in the one Godot
    already wrote (the rest kept, so its uid stays). character_tiers.py (FEAT.102) calls this for its tier copies."""
    pictures, _ = model_pictures(model)
    for picture, is_normal in pictures.items():
        settings = picture.with_name(picture.name + ".import")
        if not settings.exists():
            write_import(settings, rewrite(IMPORT, is_normal, res_path(picture), wants_hq(picture)))
        elif breaks(settings, is_normal, wants_hq(picture)):
            write_import(settings, rewrite(settings.read_text(), is_normal, res_path(picture), wants_hq(picture)))


def refuse(root, folders, stop):
    """`store.sh push` refuses a pack whose pictures break the rule: raises `stop` naming them (FIX.588: 210 lossless
    pictures of eight install paths had reached the store). `folders` relative to `root`, the checkout; others skipped."""
    found = []
    for folder in folders:
        base = pathlib.Path(root, folder)
        if folder.startswith("assets/") and base.is_dir():
            found += sorted(str(p.relative_to(root)) for p, _, _ in scan(pathlib.Path(root, "assets"), base)[0])
    if found:
        raise stop("%d model pictures break the import rule, nothing pushed: run tools/texture_imports.py fix, then "
                   "./run.sh --headless --import:\n%s" % (len(found), "\n".join("  " + p for p in found[:20])))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("command", choices=("check", "fix"))
    parser.add_argument("--root", default=str(ROOT / "assets"))
    parser.add_argument("--only", default=None, help="a folder under the root")
    args = parser.parse_args()
    root = pathlib.Path(args.root).resolve()
    only = (ROOT / args.only).resolve() if args.only else None
    findings, strays, missing = scan(root, only)
    for picture in strays:
        print("warning: not named by its .glb: %s" % picture, file=sys.stderr)
    for picture in missing:
        print("warning: no .import yet (import once first): %s" % picture, file=sys.stderr)
    if args.command == "fix":
        coded = code_pictures(root)
        data_maps = {picture for picture, is_data in coded.items() if is_data}
        for picture, _, is_normal in findings:
            settings = picture.with_name(picture.name + ".import")
            hq = wants_hq(picture) or picture in data_maps
            text = settings.read_text()
            flat = picture not in coded and any(picture.match(pattern) for pattern in PAINTED)
            write_import(settings, lossy(text) if flat else rewrite(text, is_normal, res_path(picture), hq))
        print("fixed %d .import files (%d normal maps); %d strays, %d without .import" % (
            len(findings), sum(1 for f in findings if f[2]), len(strays), len(missing)))
        return 0
    for picture, broken, is_normal in findings:
        print("%s: %s%s" % (picture.relative_to(root.parent) if picture.is_relative_to(root.parent) else picture,
                            ", ".join(broken), " (normal map)" if is_normal else ""))
    print("%d model pictures break the rule" % len(findings))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
