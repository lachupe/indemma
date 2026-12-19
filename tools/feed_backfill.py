#!/usr/bin/env python3
"""The tied feed run backwards over landed packages (the verification feed, slice 1, E; the review of 2026-12-03, 3.A:
"Run it once backwards over w3b-w5 with the store's kept worlds so FIX.792/795/796/793 get their queue").

    python3 tools/room_changes.py backfill w3b w4 w5 [--roots=FIX.792,FIX.795] [--print [--fetch]] [--apply]

Per package, from its log folder (<storage>/packages/NAME: room-plan.json's `base`, steps.log's `merged BRANCH` and
`LANDED SHA` lines): the roots it named (`Root:` and `Fixes:` trailers of base..LANDED, the records whose `branch:` names
a merged branch, and --roots), the active tickets tied to them (tools/land_stages.py tied(), the records as this checkout
holds them) with their rooms, and the two worlds: data/store.json's world pack at `base` and at LANDED, found in the
store checkout (tools/store_paths.py repo) by the pack's store commit.

The default is a DRY RUN: it prints all of that and whether each world is here, and changes nothing (no Godot).
--print   (a Godot slot: tools/room_prints.sh, one map load and the rooms, twice per package) extracts each world pack into
          <storage>/feed-backfill/worlds/<sha>-<pack>/ (the commit's git-kept data/world, the store commit's pack over
          it: one complete bake folder) and prints the tied rooms on it through
          MUME_WORLD_FINE, in THIS checkout: the same code and layers for both prints, so a print differs where the
          package's world (the bake's outputs) differs, which is where the root-cause work of FIX.792-798 lands; a change
          drawn only by game code or a hand-layer edit is not seen (it shows in the next package's own prints). Writes
          <storage>/feed-backfill/NAME/{before,after,feed}.json and prints the per-root report and what would be staged.
--fetch   (with --print) a world not in the store checkout is fetched from GitHub by its store commit first (the world
          branch is force-pushed by each release; only world and world-prev are kept, so w3b's worlds need this).
--apply   (implies --print) stages them on this checkout's records (tools/land_stages.py feed: landed: <LANDED> and
          stage shots for a changed print; never backwards), published on the records branch at once. A world that is not here: that package is skipped, said so.
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT))
import land_stages  # noqa: E402
import room_changes  # noqa: E402
import records  # noqa: E402
import task_index  # noqa: E402


def git(repo: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def storage() -> Path:
    from bake.shared import paths  # noqa: PLC0415
    return Path(paths.storage())


def store_repo() -> Path:
    return Path(subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "repo"], capture_output=True,
                               text=True).stdout.strip())


def package_facts(folder: Path) -> dict:
    """base, landed and merged branches of a landed package, from its log folder; ValueError when it did not land."""
    plan_file = folder / "room-plan.json"
    steps = (folder / "steps.log").read_text() if (folder / "steps.log").is_file() else ""
    landed = re.findall(r"^== \d\d:\d\d LANDED ([0-9a-f]{7,40})", steps, re.M)
    if not plan_file.is_file() or not landed:
        raise ValueError(f"{folder.name}: no room-plan.json or no LANDED line in steps.log")
    merged = re.findall(r"^== \d\d:\d\d merged (\S+)", steps, re.M)
    return {"base": json.loads(plan_file.read_text())["base"], "landed": landed[-1], "merged": merged}


def world_of(sha: str) -> dict | None:
    """data/store.json's world pack at an Indemma commit: {"store": "packs/world-<id8>", "commit": store commit}."""
    shown = git(ROOT, "show", f"{sha}:data/store.json")
    if shown.returncode != 0:
        return None
    pack = json.loads(shown.stdout).get("packs", {}).get("world")
    return {"store": pack["store"], "commit": pack["commit"]} if pack else None


def world_here(world: dict, repo: Path, fetch: bool = False) -> bool:
    """The world's store commit is in the store checkout; with `fetch`, asked of GitHub by its sha first (a force-pushed
    world branch's older commit: GitHub may still serve it, about 150 MB)."""
    if git(repo, "cat-file", "-e", f"{world['commit']}^{{commit}}").returncode == 0:
        return True
    if fetch:
        git(repo, "fetch", "-q", "--depth=1", "origin", world["commit"])
        return git(repo, "cat-file", "-e", f"{world['commit']}^{{commit}}").returncode == 0
    return False


def extract(world: dict, sha: str, repo: Path, into: Path) -> Path:
    """One complete bake folder for the Indemma commit `sha` (made once): its git-kept data/world (world.json, the
    manifest, edges ...: what the release commits) and the store's world pack over it. What MUME_WORLD_FINE reads."""
    folder = into / f"{sha[:12]}-{Path(world['store']).name}"
    if (folder / "world.json").is_file() and (folder / "side_pieces.bin").is_file():
        return folder
    folder.mkdir(parents=True, exist_ok=True)
    for cwd, rev, path in ((ROOT, sha, "data/world"), (repo, world["commit"], world["store"])):
        archive = subprocess.run(["git", "-C", str(cwd), "archive", rev, path], capture_output=True)
        if archive.returncode != 0:
            raise ValueError(f"git archive {rev[:12]} {path}: {archive.stderr.decode()[:200]}")
        subprocess.run(["tar", "-x", "-C", str(folder), f"--strip-components={len(Path(path).parts)}"],
                       input=archive.stdout, check=True)
    return folder


def plan_package(name: str, facts: dict, rows: list[dict], extra: list[str]) -> dict:
    """The roots and the tied tickets (with rooms) of one landed package."""
    import verify_tickets  # noqa: PLC0415
    named = sorted(land_stages.fixes(ROOT, facts["base"], facts["landed"], key="Root"))
    named += [i for i in sorted(land_stages.fixes(ROOT, facts["base"], facts["landed"])) if i not in named]
    for branch in facts["merged"]:
        named += [i for i in land_stages.branch_roots(rows, branch) if i not in named]
    named += [i for i in extra if i not in named]
    by_id = {r["id"]: r for r in rows}
    tied = {}
    for ident, root_id in land_stages.tied(ROOT, rows, named).items():
        rooms = verify_tickets.ticket_brief(by_id[ident], (ROOT / by_id[ident]["path"]).read_text())["rooms"]
        if rooms:
            tied[ident] = {"root": root_id, "rooms": rooms, "tip": None}
    return {"package": name, "roots": named, "tied": tied}


def run(packages: list[str], extra: list[str], do_print: bool, apply: bool, fetch: bool = False) -> int:
    rows = task_index.load(ROOT)
    repo = store_repo()
    out = storage() / "feed-backfill"
    code = 0
    for name in packages:
        try:
            facts = package_facts(storage() / "packages" / name)
        except ValueError as error:
            print(f"== {name}: skipped: {error}")
            code = 1
            continue
        plan = plan_package(name, facts, rows, extra)
        rooms = sorted({r for e in plan["tied"].values() for r in e["rooms"]})
        worlds = {side: world_of(sha) for side, sha in (("before", facts["base"]), ("after", facts["landed"]))}
        print(f"== {name}: main {facts['base'][:12]} -> landed {facts['landed'][:12]}; {len(facts['merged'])} branches merged")
        print(f"   roots: {', '.join(plan['roots']) or 'none'}")
        per_root: dict[str, list[str]] = {}
        for ident, entry in sorted(plan["tied"].items()):
            per_root.setdefault(entry["root"], []).append(ident)
        for root_id, ids in sorted(per_root.items()):
            print(f"   {root_id}: {len(ids)} tied ticket(s) with rooms: {' '.join(ids)}")
        print(f"   rooms to print: {len(rooms)}")
        ready = True
        for side, world in worlds.items():
            here = bool(world) and world_here(world, repo, fetch and do_print)
            ready &= here
            print(f"   world {side}: {world['store'] if world else 'none recorded'} (store commit "
                  f"{world['commit'][:12] if world else '-'}): {'here' if here else 'NOT in the store checkout'}")
        if not do_print:
            print(f"   dry run: --print would extract both worlds into {out / 'worlds'} and run tools/room_prints.sh "
                  f"twice ({len(rooms)} rooms, MUME_WORLD_FINE=<world>); --apply then stages the changed ones")
            continue
        if not ready or not rooms:
            print(f"   skipped: {'a world is not here' if not ready else 'no room to print'}")
            continue
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        try:
            shas = {"before": facts["base"], "after": facts["landed"]}
            places = {side: extract(world, shas[side], repo, out / "worlds") for side, world in worlds.items()}
        except (ValueError, subprocess.CalledProcessError) as error:
            print(f"   skipped: {error}")
            code = 1
            continue
        if not all(room_changes.prints_of(rooms, folder / f"{side}.json", places[side]) for side in ("before", "after")):
            print(f"   skipped: a print failed (see the Godot's output above; {folder})")
            code = 1
            continue
        before, after = (json.loads((folder / f"{side}.json").read_text()) for side in ("before", "after"))
        judged = room_changes.judge_tied(plan["tied"], before, after, facts["landed"][:12], folder / "judged", name)
        doc = {"head": facts["landed"], "package": name, "fixes": {}, "tied": judged}
        (folder / "feed.json").write_text(json.dumps(doc, indent=1) + "\n")
        for line in room_changes.report(doc, folder / "judged"):
            print(f"   report: {line}")
        if apply:
            with records.write(f"feed backfill of package {name}: tied tickets whose rooms changed", ROOT):
                result = land_stages.feed(ROOT, judged, facts["landed"], dry=False)
        else:
            result = land_stages.feed(ROOT, judged, facts["landed"], dry=True)
        for key in ("staged", "already", "unchanged", "gone"):
            word = key if apply or key != "staged" else "would stage"
            print(f"   {word}: {len(result[key])}" + (f" {' '.join(result[key])}" if result[key] else ""))
        if apply:
            rows = task_index.load(ROOT)
    return code


if __name__ == "__main__":
    print("run it as: python3 tools/room_changes.py backfill PACKAGE... [--roots=ID,..] [--print] [--apply]", file=sys.stderr)
    sys.exit(5)
