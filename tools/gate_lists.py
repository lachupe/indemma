#!/usr/bin/env python3
from __future__ import annotations

import argparse
import re
import sys
from fnmatch import fnmatch
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUICK_LIST = "tests/quick_tests.txt"
LAND_LIST = "tests/land_tests.txt"
VALID_SCOPES = frozenset({
    "any", "gd", "data", "overlay", "props", "assets", "warm_kinds",
    "py", "bake", "workflows", "rules", "overlay_merge",
    "slot", "landing", "gates", "hand", "readings", "made", "shader",
})
# What the text hash is made of (room_reading.text_hash): the readings test wakes when one of them changes.
READINGS_CODE = ("bake/inputs/room_reading.py", "bake/shared/exit_rule.py", "bake/shared/mapxml.py")
SCOPE_FILES = {
    "slot": ("tools/godot_slot.sh", "tools/lib/peak_rss.py"),
    "landing": ("tools/land.sh", "tools/sync_checkout.sh", "tools/changelog_*.py"),
    "gates": ("tools/quick_gate.sh", "tools/verifier.sh", "tools/test_cache.py", "tools/lib/gate_tokens.sh", "tests/run_all.sh"),
    "hand": ("tools/place_by_hand.py",),
    "made": ("data/things/*", "data/mobs/*", "data/release/*", "data/props/meshy_kits/*", "data/asset-provenance.json",
             "tools/thingsdb/*", "tools/images/*.py", "tools/asset_list.py", "tools/made_for.py", "tools/plain_words.py", "tools/player_bodies.py"),
}
TEXT_RE = re.compile(
    r"(^docs/|\.md$|^\.claude/|^\.gitignore$|\.png$|\.jpg$|\.svg$|\.import$|\.uid$|^CHANGELOG|^TODO)"
)
ASSETS_RE = re.compile(
    r"^(assets/|data/(creature_catalogue|weapons)\.json$|data/props/wall_kits\.json$"
    r"|data/render/|src/runtime/(bodies|rooms|ground|render|features|world)/"
    r"|src/shared/(rooms|map/wall_kits)|tools/warm_kinds)"
)
WARM_KINDS_PREFIXES = ("assets/", "data/render/", "data/house_kit/", "tools/warm_kinds")
WARM_KINDS_DATA = frozenset({
    "data/creature_catalogue.json",
    "data/players/body-plan.json",
    "data/weapons.json",
    "data/props/wall_kits.json",
    "data/props/imported_pieces.json",
    "data/props/murals.json",
    "data/props/mural_layout.json",
    "data/props/side_families.json",
})
WARM_KINDS_CODE = frozenset({
    "src/runtime/profile/avatar_catalogue.gd",
    "src/runtime/data/creature_catalogue.gd",
    "src/runtime/bodies/entity_view.gd",
    "src/runtime/bodies/body_model.gd",
    "src/runtime/bodies/retargeted_body.gd",
    "src/runtime/bodies/sign_kit.gd",
    "src/runtime/houses/street_dressing.gd",
    "src/runtime/render/cave_light.gd",
    "src/runtime/render/feature_warm.gd",
    "src/runtime/render/house_scans.gd",
    "src/runtime/render/kit_load.gd",
    "src/runtime/render/material_library.gd",
    "src/runtime/render/model_textures.gd",
    "src/runtime/render/shader_catalogue.gd",
    "src/runtime/render/shader_warmup.gd",
    "src/runtime/render/shape_library.gd",
    "src/runtime/render/warm_first.gd",
    "src/runtime/render/warm_materials.gd",
    "src/runtime/ground/palette.gd",
    "src/runtime/rooms/cave_formations.gd",
    "src/runtime/rooms/cave_kit.gd",
    "src/runtime/rooms/cave_shell_meshes.gd",
    "src/runtime/rooms/chamber.gd",
    "src/runtime/rooms/nature_meshes.gd",
    "src/runtime/rooms/rock_mass.gd",
    "src/runtime/rooms/town_kit.gd",
    "src/runtime/rooms/wall_pieces.gd",
    "src/runtime/features/container_view.gd",
    "src/runtime/world/land_shaders.gd",
    "src/runtime/world/side_dial.gd",
    "src/runtime/world/water_crash.gd",
    "src/shared/rooms/nature_kit.gd",
    "src/shared/map/imported_pieces.gd",
    "src/shared/map/wall_kits.gd",
})
WARM_DRAWN_DECL = "static func warm_drawn("
MERGE_CODE = frozenset({
    "src/shared/map/overlay_compiled.gd",
    "src/shared/map/overlay_io.gd",
    "bake/layout_py/overlay_bake.py",
    "tools/found_gd/layout/overlay_merge.gd",
    "src/shared/map/map_overlay.gd",
    "src/shared/map/overlay_keys.gd",
    "src/shared/map/overlay_schema.gd",
    "src/shared/map/space_schema.gd",
    "src/shared/map/space_ids.gd",
    "tools/found_gd/layout/found_layer.gd",
    "src/shared/map/overlay_provenance.gd",
    "src/shared/map/room_key.gd",
    "src/shared/map/map_catalogue.gd",
    "src/shared/map/prop_names.gd",
    "src/shared/core/json_file.gd",
})
RULES_HASH = "tools/found_gd/layout/rules_hash.gd"
DEFERRED_HEADERS = frozenset({"# reads: world", "# runs: godot"})
PY_TEST_RE = re.compile(r"^test_[A-Za-z0-9_]+\.py$")
SMOKE_RE = re.compile(r"^[A-Za-z0-9_]+_smoke$")
NON_GATE_TIERS = frozenset({"nightly", "live", "capture", "parked"})


class ListError(Exception):
    pass


def rule_code_files(root: Path = ROOT) -> set[str]:
    path = root / RULES_HASH
    if not path.is_file():
        return set()
    match = re.search(r"const SOURCES[^=]*=\s*\[(.*?)\]", path.read_text(encoding="utf-8"), re.S)
    return {RULES_HASH} | set(re.findall(r'"res://([^"]+)"', match.group(1) if match else ""))


def parse_list(path: Path) -> list[tuple[str, frozenset[str]]]:
    if not path.is_file():
        return []
    entries: list[tuple[str, frozenset[str]]] = []
    for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        if len(parts) > 2:
            raise ListError(f"{path}:{number}: expected NAME [SCOPES], got {raw!r}")
        name = parts[0]
        if not (PY_TEST_RE.match(name) or SMOKE_RE.match(name)):
            raise ListError(f"{path}:{number}: invalid test name {name!r}")
        scopes = frozenset(s for s in parts[1].split(",") if s) if len(parts) == 2 else frozenset({"any"})
        bad = sorted(scopes - VALID_SCOPES)
        if bad or not scopes:
            raise ListError(f"{path}:{number}: unknown scope(s) {bad!r} for {name!r}")
        entries.append((name, scopes))
    return entries


def _is_warm_kinds_path(path: str, root: Path) -> bool:
    if path.startswith(WARM_KINDS_PREFIXES) or path in WARM_KINDS_DATA or path in WARM_KINDS_CODE:
        return True
    if path.startswith("src/") and path.endswith(".gd"):
        full = root / path
        if not full.is_file():
            return True
        return WARM_DRAWN_DECL in full.read_text(encoding="utf-8", errors="replace")
    return False


def scopes_of(changed: list[str], root: Path = ROOT) -> set[str]:
    active: set[str] = set()
    rules = rule_code_files(root)
    for path in changed:
        if path.startswith(".github/workflows/") and path.endswith((".yml", ".yaml")):
            active.add("workflows")
            active.add("any")
            continue
        if TEXT_RE.search(path):
            continue
        active.add("any")
        if path.endswith(".gd") or path == "project.godot":
            active.add("gd")
        if path.endswith((".gdshader", ".gdshaderinc")):
            active.add("shader")
        if path.endswith(".json") and path.startswith(("data/", "tests/")):
            active.add("data")
        if path.startswith("data/overlays/"):
            active.add("overlay")
            active.add("bake")
        if path == "data/props/rules.json":
            active.add("props")
            active.add("bake")
        if ASSETS_RE.search(path):
            active.add("assets")
        if _is_warm_kinds_path(path, root):
            active.add("warm_kinds")
        if path.endswith((".py", ".sh")) and path.startswith(("bake/", "tools/", "tests/")):
            active.add("py")
        if path.startswith(("bake/", "data/props/", "data/world/", "data/sides/")):
            active.add("bake")
        if path.startswith(("data/map/", "data/world/readings/")) or path in READINGS_CODE:
            active.add("readings")       # a map edit, a reading change or the code behind the hash wakes tests/test_readings_stale.py
        active.update(scope for scope, files in SCOPE_FILES.items() if any(fnmatch(path, name) for name in files))
        if path in rules:
            active.add("rules")
        if path in MERGE_CODE:
            active.add("overlay_merge")
    return active


def _headers(path: Path) -> set[str]:
    return set(path.read_text(encoding="utf-8", errors="replace").splitlines()) & DEFERRED_HEADERS


def _tiers(root: Path) -> dict[str, str]:
    path = root / "tests/tiers.txt"
    result: dict[str, str] = {}
    if not path.is_file():
        return result
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#"):
            words = line.split()
            result[words[0]] = words[1] if len(words) > 1 else "map"
    return result


def load_entries(mode: str, root: Path = ROOT) -> list[tuple[str, frozenset[str]]]:
    entries = parse_list(root / QUICK_LIST)
    if mode == "land":
        entries += parse_list(root / LAND_LIST)
    return entries


def select(changed: list[str], mode: str, kind: str, root: Path = ROOT) -> tuple[list[str], list[str]]:
    if mode not in ("quick", "land"):
        raise ListError(f"unknown mode {mode!r}")
    if kind not in ("python", "godot"):
        raise ListError(f"unknown kind {kind!r}")
    entries = load_entries(mode, root)
    active = scopes_of(changed, root)
    if kind == "python":
        picked: set[str] = set()
        deferred: set[str] = set()
        for name, scopes in entries:
            if name.endswith(".py") and (scopes & active) and (root / "tests" / name).is_file():
                picked.add(name)
        for path in changed:
            if path.startswith("tests/") and path.count("/") == 1:
                name = path.removeprefix("tests/")
                if PY_TEST_RE.match(name) and (root / path).is_file():
                    picked.add(name)
        if mode == "quick":
            for name in list(picked):
                if _headers(root / "tests" / name):
                    picked.discard(name)
                    deferred.add(name)
        return sorted(f"tests.{Path(name).stem}" for name in picked), sorted(deferred)
    smokes = {
        name for name, scopes in entries
        if name.endswith("_smoke") and (scopes & active) and (root / "tests" / f"{name}.gd").is_file()
    }
    return sorted(smokes), []


def check(root: Path = ROOT) -> list[str]:
    problems: list[str] = []
    tiers = _tiers(root)
    for rel, is_quick in ((QUICK_LIST, True), (LAND_LIST, False)):
        path = root / rel
        if not path.is_file():
            problems.append(f"{rel}: missing")
            continue
        try:
            entries = parse_list(path)
        except ListError as error:
            problems.append(str(error))
            continue
        seen: set[str] = set()
        for name, _scopes in entries:
            if name in seen:
                problems.append(f"{rel}: duplicate entry {name}")
            seen.add(name)
            if name.endswith(".py"):
                test_path = root / "tests" / name
                if not test_path.is_file():
                    problems.append(f"{rel}: missing test {name}")
                    continue
                headers = _headers(test_path)
                if "# runs: godot" in headers:
                    problems.append(f"{rel}: {name} declares # runs: godot")
                if is_quick and "# reads: world" in headers:
                    problems.append(f"{rel}: {name} declares # reads: world")
            else:
                test_path = root / "tests" / f"{name}.gd"
                if not test_path.is_file():
                    problems.append(f"{rel}: missing smoke {name}")
                    continue
                tier = tiers.get(name, "map")
                if tier in NON_GATE_TIERS:
                    problems.append(f"{rel}: {name} is in tier {tier}")
                if is_quick and tier == "map":
                    problems.append(f"{rel}: {name} is in tier map")
    return problems


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Fixed quick and land gate test lists")
    parser.add_argument("--mode", choices=("quick", "land"), default="quick")
    parser.add_argument("--kind", choices=("python", "godot"))
    parser.add_argument("--files", default="")
    parser.add_argument("--files-from", default="")
    parser.add_argument("--root", default=str(ROOT))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    root = Path(args.root)
    if args.check:
        problems = check(root)
        if problems:
            for problem in problems:
                print(f"gate_lists: {problem}", file=sys.stderr)
            return 1
        quick_count = len(parse_list(root / QUICK_LIST))
        land_count = len(parse_list(root / LAND_LIST))
        print(f"gate_lists: ok (quick: {quick_count}, land: {land_count})")
        return 0
    if not args.kind:
        print("gate_lists: --kind is required without --check", file=sys.stderr)
        return 2
    if args.files_from:
        changed = [line.strip() for line in Path(args.files_from).read_text(encoding="utf-8").splitlines() if line.strip()]
    else:
        changed = [item for item in args.files.split(",") if item]
    try:
        picked, deferred = select(changed, args.mode, args.kind, root)
    except ListError as error:
        print(f"gate_lists: {error}", file=sys.stderr)
        return 2
    if picked:
        print("\n".join(picked))
    for name in deferred:
        print(f"{name} runs at landing", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
