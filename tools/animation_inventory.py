#!/usr/bin/env python3
"""Turns tools/animation_inventory.gd's raw clip facts into data/animations/inventory.json.

    tools/animation_inventory.py RAW.jsonl [--out data/animations/inventory.json]

Every clip we have gets one row: its pack, length, loop, fingers, root motion, sex (Kevin Iglesias's M/F takes),
armed or unarmed with the weapon style, the rig it plays on, and notes. Duplicates are folded into the row they
copy (`same_as`): a clip's root-motion take (`has_root_motion_take`), a source GLB beside its baked library, the
Mesh2Motion human base's copies of UAL's clips, every Quaternius person's shared set. Tripo work drafts in keep/
are only counted. docs/current/animation-library.md says how the library (data/animations/library.json) uses it.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

# Which pack a file is, as data/animation_packs.json names them; 'baked' false where the game cannot play the clips
# yet (a KayKit source GLB whose clips were never carried onto the library's rig).
PACKS: list[tuple[str, str, bool]] = [
    (r"quaternius/UAL1\.glb$", "ual1", True),
    (r"quaternius/UAL2\.glb$", "ual2", True),
    (r"kaykit/kaykit_weapon_clips\.res$", "kaykit", True),
    (r"kaykit_bow_clips\.res$", "kaykit_bow", True),
    (r"grip/two_handed_grip_clips\.res$", "grips", True),
    (r"Rig_Medium/Rig_Medium_(\w+)\.glb$", "kaykit_medium_{0}", False),
    (r"animations/(kevin_\w+)/\1\.res$", "{0}", True),
    (r"animations/(m2m_\w+)/\1\.res$", "{0}", True),
    (r"creatures/quaternius/people/", "quaternius_people", True),
]
# Files that only repeat another: a source beside its bake, a root-motion copy of a whole library.
SKIPPED_FILES: list[tuple[str, str]] = [
    (r"_RM\.glb$", "UAL's root-motion copy of the in-place library (has_root_motion_take)"),
    (r"kaykit/KayKit_Weapon_Clips\.glb$", "the source of kaykit_weapon_clips.res"),
    (r"_Mesh2Motion\.glb$", "the body of a Mesh2Motion animal pack, whose clips are its .res"),
    (r"/work/", "a Tripo rigging draft in keep/"),
    (r"keep/meshy/.*/rigged\.glb$", "a Meshy rigging draft (bind pose only)"),
]
HUMAN_PACKS = re.compile(r"^(ual1|ual2|kaykit|kaykit_bow|grips|kaykit_medium_\w+|kevin_\w+|m2m_human_\w+|quaternius_people)$")

ANACHRONISTIC = re.compile(r"pistol|gun|rifle|bazooka|grenade|phone|golf|driving|dance|charleston|anime|"
                           r"jumping jacks|push.?ups?|sit.?ups|pushup|kaiju|zombie yell", re.I)
# Weapon style by name, first match wins; "" where the clip holds nothing.
STYLES: list[tuple[str, str]] = [
    (r"bow|arrow", "bow"),
    (r"2h_ranged|1h_ranged|crossbow", "crossbow"),
    (r"throw(weapon|spear|boomerang|ball)|throwspear|throw object|overhandthrow|^throw$|_throw$", "thrown"),
    (r"polearm", "polearm"),
    (r"dualwield", "dual"),
    (r"shield|block", "shield"),
    (r"2h|grip_|heavy_combo|attack2h|weaponhold2h", "two_handed"),
    (r"stab|dash|thrust", "one_handed_thrust"),
    (r"chop", "one_handed_chop"),
    (r"slice|slash|sword|attack1h|melee_hook|combatidle1h", "one_handed_slash"),
    (r"magic|spell|casting|levitate|power up|two-hand blast", "spell"),
    (r"mining|pickax|dig|hammer|saw|chop_tree|treechopping|^chop|fishing|farm|plow|lockpick|gathering|work_|working_",
     "tool"),
]
UNARMED = re.compile(r"punch|kick|unarmed|jab|fighting (left|right)|headbutt|ground_pound|kick_breach", re.I)
# Things a clip shows, by name: a hint for library.json's hand mapping and the gap list, not the mapping itself.
CUES: list[tuple[str, str]] = [
    (r"death|dead|die", "death"), (r"hit|damage|hitrecieve|knockback|shield_break", "hit"),
    (r"dodge|roll|backflip", "dodge"), (r"block|parry|defend", "parry"),
    (r"climb|ladder|ledge|pipe", "climb"), (r"fall|land|glide", "fall"), (r"swim", "swim"),
    (r"sneak|stealth|crouch|crawl", "sneak"), (r"ride|riding|driving", "ride"),
    (r"mining|pickax|dig", "mine"), (r"chest|pickup|pick_up|gather|interact|use_item|consume", "handle"),
    (r"lockpick", "lockpick"), (r"cast|spell|magic|summon|levitate|power up|blast", "cast"),
    (r"attack|slash|slice|stab|chop|punch|kick|jab|sword_regular|melee|dash|hook|scratch|bite", "attack"),
    (r"idle|pose", "idle"), (r"walk|run|jog|sprint|strafe|gallop|march|flying|turn", "move"),
    (r"sit|lay|lie|sleep|kneel|rest|meditate", "position"), (r"sheathe|unsheathe", "draw"),
    (r"throw|shoot|aim|reload|draw|release|load", "ranged"),
    (r"yes|no$|nod|wave|greet|cheer|salute|angry|insult|talk|victory|reject|confused|taunt|help|bow$|shiver|dizzy|"
     r"tired|listening|foldarms|yell", "emote"),
]
# Known faults, seen in the animation lab (FEAT.90) and the game: pack or "pack:clip" (a regex on the clip).
NOTES: list[tuple[str, str, str]] = [
    ("kaykit", r".", "KayKit, baked onto the UAL rig: no fingers; arms stay spread on the unarmed chop (both orcs); "
                     "the Tripo orc turns its head; the Meshy orc's feet slide. Unarmed mobs only (user's rule)."),
    ("kaykit_medium_\\w+", r".", "KayKit Character Animations 1.1 source, not baked yet: no fingers; mob-only like "
                                 "the baked KayKit clips."),
    ("kaykit_bow", r".", "KayKit bow, spliced in the bake: no fingers on the string."),
    ("kevin_\\w+", r"_RM_", "root-motion take"),
    ("kevin_\\w+", r"^Pose ", "hand pose only: keys the hands, layered over another clip"),
    ("kevin_\\w+", r".", "Kevin Iglesias rig with finger bones (weapon clips keep the hand still: layer Pose ObjectGripHands01); royalty-free in games, no redistribution of the files."),
    ("ual1|ual2", r"^Sword_Attack$", "swings the left arm nearly as wide as the right (entity_view.gd)"),
    ("ual1|ual2", r".", "Quaternius UAL: the game's base library; fingers; CC0."),
    ("m2m_human_\\w+", r".", "Mesh2Motion (CC0), on UAL's rig; fingers where marked."),
    ("grips", r".", "a UAL swing with the left hand put on the grip (RetargetedBody.GRIP_CLIPS)."),
    ("quaternius_people", r".", "the Quaternius people's own rig (old Ultimate Modular set): plays only on those six "
                                "bodies."),
]


def pack_of(path: str) -> tuple[str, bool] | None:
    for pattern, name, baked in PACKS:
        found = re.search(pattern, path)
        if found:
            return name.format(*[g.lower() for g in found.groups()]), baked
    if "/creatures/" in path or "/keep/" in path:
        return "own:" + Path(path).stem, True
    return None


def style_of(clip: str) -> str:
    low = clip.lower()
    for pattern, style in STYLES:
        if re.search(pattern, low):
            return style
    return ""


def cues_of(clip: str) -> list[str]:
    low = re.sub(r"^[mf] |^pose [mf]? ?", "", clip.lower()).replace(" _rm_", "")
    return [cue for pattern, cue in CUES if re.search(pattern, low)]


def notes_of(pack: str, clip: str) -> list[str]:
    found: list[str] = []
    for pack_pattern, clip_pattern, note in NOTES:
        if re.fullmatch(pack_pattern, pack) and re.search(clip_pattern, clip):
            found.append(note)
    if ANACHRONISTIC.search(clip):
        found.append("never: modern or out of setting")
    return found


# The rig families RetargetedBody.TARGET_RIGS knows, by the marker bone it finds them by.
FAMILIES: dict[str, tuple[str, str]] = {
    "LeftForeArm": ("meshy", "Meshy's rig (MESHY_BONES); the Fists bodies add finger bones"),
    "Index1.L": ("quaternius_modular", "Quaternius Ultimate Modular people (MODULAR_BONES), with fingers"),
    "upperarm_twist_01_l": ("tripo_unreal", "Tripo rig v3.0, spec 'unreal' (SOURCE_BONES), with fingers"),
    "mixamorig_LeftForeArm": ("tripo_mixamo", "Tripo's Mixamo-named rig (MIXAMO_BONES), no fingers"),
    "upperarm_l": ("ual", "the animation library's own rig (UAL, Quaternius Bestiary), with fingers"),
    "upperarm.l": ("kaykit", "KayKit's rig (KAYKIT_BONES), no fingers: the source of the KayKit clips"),
    "spine.001": ("rigify", "Rigify (RIGIFY_BONES)"),
}


def write_skeletons(path: str, bodies: list[dict], clips: list[dict]) -> None:
    """Which clips play on which skeleton: every body under assets/creatures by rig family, the humanoid packs that
    play on a family through the retarget (fingers where the family has finger bones), and the own-rig packs that
    play only on their own body."""
    humanoid_packs = sorted({c["pack"] for c in clips if c["rig"] == "humanoid" and c["baked"]})
    unbaked = sorted({c["pack"] for c in clips if c["rig"] == "humanoid" and not c["baked"]})
    clip_count = Counter(c["pack"] for c in clips if "same_as" not in c)
    families: dict[str, dict] = {}
    own: dict[str, dict] = {}
    for body in bodies:
        file = body["file"]
        if "/creatures" not in file or "/work/" in file:
            continue
        name = Path(file).stem
        where = re.sub(r"^.*?assets/", "assets/", file.replace("res://", ""))
        if body["marker"] in FAMILIES:
            family, title = FAMILIES[body["marker"]]
            entry = families.setdefault(family, {"title": title, "marker": body["marker"], "bodies": [],
                                                 "with_fingers": [], "packs": humanoid_packs})
            entry["bodies"].append(name)
            if body["finger_bones"] >= 8:
                entry["with_fingers"].append(name)
        else:
            packs = [p for p in clip_count if p == f"own:{name}"]
            own[name] = {"file": where, "bones": body["bones"], "packs": packs,
                         "clips": sum(clip_count[p] for p in packs)}
    for entry in families.values():
        entry["bodies"].sort()
        entry["with_fingers"].sort()
        entry["count"] = len(entry["bodies"])
    # Mesh2Motion's animal packs carry their own body, kept beside the clips.
    for pack in sorted(p for p in clip_count if p.startswith("m2m_") and not p.startswith("m2m_human")):
        own[pack] = {"file": f"assets/animations/{pack}/", "packs": [pack], "clips": clip_count[pack]}
    out = {
        "schema": 1,
        "_comment": [
            "Which clips play on which skeleton; made by tools/animation_inventory.py with inventory.json, do not edit.",
            "families: the humanoid rigs RetargetedBody.TARGET_RIGS retargets; every humanoid pack in `packs` plays on "
            "every body of a family, its fingers only on the bodies in `with_fingers`. own: bodies on their own rig "
            "(animals, beasts), which play only their own clips (`packs`); one with no pack has no clips yet.",
        ],
        "humanoid_packs_unbaked": unbaked,
        "families": dict(sorted(families.items())),
        "own": dict(sorted(own.items())),
    }
    Path(path).write_text(json.dumps(out, indent="\t", ensure_ascii=False) + "\n")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("raw")
    parser.add_argument("--out", default="data/animations/inventory.json")
    parser.add_argument("--skeletons", default="data/animations/skeletons.json")
    args = parser.parse_args()
    lines = [json.loads(line) for line in Path(args.raw).read_text().splitlines() if line.strip()]
    raw = [row for row in lines if row.get("kind") != "body"]
    bodies = [row for row in lines if row.get("kind") == "body"]
    skipped: Counter[str] = Counter()
    rows: dict[str, dict] = {}
    rm_takes: set[str] = set()
    people_seen: dict[str, str] = {}
    for fact in raw:
        path = fact["file"]
        reason = next((why for pattern, why in SKIPPED_FILES if re.search(pattern, path)), None)
        if reason:
            skipped[reason] += 1
            if path.endswith("_RM.glb"):
                rm_takes.add(fact["clip"])
            continue
        found = pack_of(path)
        if found is None:
            skipped["no pack"] += 1
            continue
        pack, baked = found
        clip = fact["clip"]
        if "|" in clip:
            clip = clip.split("|")[-1]
        if clip in ("T-Pose", "A_TPose") or clip.endswith("_Pose") and fact["length"] == 0.0:
            skipped["a bind or end pose"] += 1
            continue
        if pack == "quaternius_people":
            if clip in people_seen:
                skipped["the Quaternius people's shared set, listed once"] += 1
                continue
            people_seen[clip] = path
        if " _RM_" in clip or clip.endswith("_RM"):
            rm_takes.add(f"{pack}:{clip.replace(' _RM_', '').removesuffix('_RM')}")
            continue
        travel = fact.get("hip_travel")
        moves = travel is not None and (travel[0] ** 2 + travel[2] ** 2) ** 0.5 > 0.1
        human = bool(HUMAN_PACKS.match(pack))
        sex = clip[0] if pack.startswith("kevin_") and clip[:2] in ("M ", "F ") else ""
        style = style_of(clip) if human else ""
        row = {
            "id": f"{pack}:{clip}",
            "pack": pack,
            "clip": clip,
            "length": fact["length"],
            "loop": fact["loop"],
            "fingers": fact["fingers"],
            "moves": moves,
            "sex": sex,
            "armed": "unarmed" if human and UNARMED.search(clip) else ("armed" if style and style != "tool" else ""),
            "style": style,
            "rig": "humanoid" if human else pack,
            "baked": baked,
            "cues": cues_of(clip) if human else [],
            "notes": notes_of(pack, clip),
            "file": re.sub(r"^.*?/(keep|assets)/", r"\1/", path.replace("res://", "")),
        }
        rows[row["id"]] = row
    # Mesh2Motion's human base is UAL rebaked: same names, same moves.
    ual = {r["clip"]: r["id"] for r in rows.values() if r["pack"] in ("ual1", "ual2")}
    # Kevin Iglesias's packs each carry the same idles, walks and runs.
    kevin: dict[tuple[str, float], str] = {}
    for row in sorted(rows.values(), key=lambda r: r["id"]):
        if row["pack"].startswith("kevin_"):
            first = kevin.setdefault((row["clip"], row["length"]), row["id"])
            if first != row["id"]:
                row["same_as"] = first
    for row in rows.values():
        if row["pack"] == "m2m_human_base" and row["clip"] in ual:
            row["same_as"] = ual[row["clip"]]
        if row["pack"] in ("ual1", "ual2") and row["clip"] in rm_takes:
            row["has_root_motion_take"] = True
        elif row["id"] in rm_takes:
            row["has_root_motion_take"] = True
    ordered = sorted(rows.values(), key=lambda r: (r["rig"] != "humanoid", r["pack"], r["clip"]))
    by_pack: dict[str, int] = Counter(r["pack"] for r in ordered)
    out = {
        "schema": 1,
        "_comment": [
            "Every animation clip we have, made by tools/animation_inventory.gd (facts, on the Arch desktop) and "
            "tools/animation_inventory.py (this table); docs/current/animation-library.md. Regenerate, do not edit.",
            "id 'pack:clip'. length in seconds at speed 1. fingers: a finger turns more than 8 degrees. moves: the "
            "hips travel more than 0.1 rig units over the clip (root motion baked in). sex: Kevin Iglesias's M or F "
            "take. armed: 'armed', 'unarmed' or '' (neither: moving, emotes, tools). style: the weapon or tool by "
            "name. rig: 'humanoid' (plays on every retargeted body) or the one body/pack it plays on. baked: false "
            "where the game cannot play it yet. cues: what the name suggests (a hint for the hand mapping in "
            "library.json, not the mapping). same_as: a copy of that clip.",
        ],
        "counts": {"clips": len(ordered), "humanoid": sum(r["rig"] == "humanoid" for r in ordered),
                   "distinct_humanoid": sum(r["rig"] == "humanoid" and "same_as" not in r for r in ordered),
                   "by_pack": dict(sorted(by_pack.items())), "folded": dict(skipped)},
        "clips": ordered,
    }
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(out, indent="\t", ensure_ascii=False)
    # One clip a line keeps the file readable and its diffs small.
    text = re.sub(r"\{\n\t\t\t(\"id\".*?)\n\t\t\}", lambda m: "{" + re.sub(r"\n\t+", " ", m.group(1)) + "}", text,
                  flags=re.S)
    Path(args.out).write_text(text + "\n")
    write_skeletons(args.skeletons, bodies, ordered)
    print(f"animation_inventory: {len(ordered)} clips ({out['counts']['humanoid']} humanoid) -> {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
