---
id: "FEAT.519"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.519 — World pack: the game reads the bake's JSON outputs as Godot-binary twins
## Goal and scope

The user, verbatim: "For the tests we were saying we want godot binaries, to improve loading. right?" and "Just do the conversion to
godots binary, no need to measure". Within the agreed storage plan (option A, ADR 0256; ADR 0220: Godot reads no SQLite), the world
pack is what Godot reads directly: each JSON bake output the game reads gets a Godot-binary twin and the game reads only the twin.
Decision: [ADR 0262](../../../adr/archive/0262-world-pack-files-the-game-reads-are-godot-binary-twins.md).

Fact and owner: new: world.pack_twins (owner bake/godot_variant.py:write_twin; reader src/shared/map/world_pack.gd).

Owned paths: bake/godot_variant.py, src/shared/map/world_pack.gd, the readers it replaced (BakeFolder.read_world/read_heights,
WorldSurface's surface/water/massifs/ledges/sea_mask documents, CaveMouth/InlayLook/BuildingFront/RoomExits/BankMouth's mouth seats,
PlayZone, RoomFloors, PlacePeople, EdgeWays.use_baked, WayRecords.read), the writers' calls (tools/world_bake.py before each manifest,
bake/transform_edges.py, bake/transform_people.py, tools/preview_bake.sh, tools/store_check.py pull).

## Acceptance

- Every TWINNED file (world, heights, ledges, massifs, sea_mask, surface, water, edges, ways, people, play_zones, room_floors,
  mouth_seats) has NAME.var beside it, Godot's Variant encoding in FileAccess's compressed file, from bake/godot_variant.py alone.
- The game path parses none of them as JSON (tests/test_world_pack_twins.py, ratchet 0; facts.json world.pack_twins forbid); a JSON
  without its twin is a loud error naming the step.
- Each twin deep-equals JSON.parse of its JSON in Godot, floats exactly (tests/world_pack_twins_smoke.gd); the encoder's bytes equal
  Godot's var_to_bytes on a fixture (tests/test_world_pack_twins.py).
- The manifest lists the twins as world-pack outputs; the store push carries them; .gitignore holds them; export presets pack them.

## Validation

tests/test_world_pack_twins.py, tests/world_pack_twins_smoke.gd, then tools/quick_gate.sh.

## Decisions and evidence

- Not twinned: found_land.json (a Godot step writes it after the bake; a twin would go stale on a local found refresh). Not bake
  outputs: exits.json, features.json.gz, room_notes.json.gz, map_lineage.json, rule_settings.json.
- No packed arrays: the twins hold exactly what JSON.parse gives, so every reader's code stays as it was.
- Workers do not bake: the twins in data/world come from converting the current data/world files with the writer (a one-off run; the
  store pull's write_missing does the same in every checkout); the next release bake makes them for real and its store push carries them.
- Progress notes: <storage>/bake-model/WORLD-PACK.md.

## Handoff / resume

Updated: 2026-12-05
Commit: feat/world-pack-binary
Implemented: encoder, reader, readers switched, writers called, manifest/store/gitignore/export, tests, ADR 0262.
Validation: see the hand-over.
Next action: the next release bake writes the twins and its store push carries them.
Blockers / unverified: none
