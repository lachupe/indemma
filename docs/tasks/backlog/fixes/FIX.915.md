---
id: "FIX.915"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.915 — Hand layers keyed by the map file's hash: any map edit or re-export silently drops 94 hand entries (found.json 65)
Area: map keys (`src/shared/map/map_catalogue.gd` index_fingerprints() / room_of_key(), `bake/keys.py` overlay_keys()); every hand layer
Depends on: none
Owner: coordinator (worker session)
Branch / worktree: fix/local-keys-915 (mume3d-k915)

## Goal and scope

31 rooms of the map have no server id and no fingerprint of their own (alike to another room even with their neighbours' words). They
are keyed `local:<sha256 of the map file>:<map id>` (MapCatalogue.index_fingerprints(), map_catalogue.gd:792; the same in
bake/keys.py overlay_keys()), and `room_of_key()` (map_catalogue.gd:836) answers such a key only when the hash equals the loaded file's.
So **any change to the map file** (a moved room, a hand map edit, a re-export from MMapper) turns every hand entry on those rooms off,
silently: no warning, no failed test. Today 94 such keys stand in the layers against the current map (`local:541dc62a...`):

| Layer | Keys | Rooms | What they guard |
|---|---|---|---|
| data/overlays/found.json | 65 (64 room keys + the layer's own `found.map.sha256` stamp) | 3218, 3239, 3240, 3248, 3292, 3294, 6584, 13383, 60845, 95615, 95624, 103990, 103992-103997, 104064, 113304, 113305, 113338, 113339, 119439-119442, 119702, 119703, 120220, 120221 | space membership (`spaces/*/rooms`, `own`: the Old Forest 6, Ost-in-Edhil 5, a Solitary Mountain 2, Antti's cottage 2, Dunland 2, the eight special-in-the-wild spaces, the Coastal Path, the Grey Havens, the White Ship, Valinor-2), `facts/sky` 11, `facts/ways` 6, `facts/maze` 2 |
| data/overlays/space_ids.json | 8 | 103990, 103992-103997, 104064 | the spaces' stable ids |
| data/overlays/layout_hand.json | 5 | 60845, 95615, 95624, 120221 | hand placement; the White Ship's rooms |
| data/props/murals.json | 4 | 113304, 113305, 113338, 113339 | wall murals |
| data/overlays/drafts/place-readings/unqalome-chasm-7103648.json | 6 | 60845, 120221 | Pandora area members and falls (draft) |
| data/overlays/pandora_seed.json | 2 | 60845, 120221 | Pandora seed |
| data/overlays/readings.json | 2 | 95615, 95624 | readings |
| data/world/readings/retired/pandora.json | 2 | 60845, 120221 | retired readings |

It has happened already: 5 keys in data/world/reading_targets.json name an older export (`local:9c10a6c64e509b...`) and apply to nothing.

Found by the bake-model proof (storage `bake-model/PROOF.md`, finding 6): the edge bake of a map with one room (11998) moved one
cell north, run once with the layers as they are and once with these keys re-pointed at the moved map's hash, differs in 18 pieces:
the frames of Dunland, the Coastal Path, the Grey Havens and the White Ship (1 and 2), and the edges of rooms 95615, 95624 and 60845:
the hand entries on those rooms fell off. (The rest of that run's map-wide change is another cause, the layout's, PROOF.md finding 7.)
Two runs of the same map are byte-equal, so it is not noise.

The same fault one level up: whole layers are stamped with the map file's sha256 and thrown away on any other map. found.json's
header (`found.map.sha256`; FoundLayer.check(), found_layer.gd:207, "other map") and readings_light.json and readings_materials.json
carry it. On "other map", SpaceRulesLoad.for_load() and derive() compute every space with today's rules, give fresh ids and adopt none
of the stored ones (space_rules_load.gd:63, :211). On the moved-1N map the whole found layer (1,154 stored spaces) was ignored: the
edge output differed from the base in 872 rooms' spaces (Rivendell-2 gone, a new 234-room Old Forest patch, 37 spaces renamed). That
is the drift between found.json's stored answers and today's rules, brought in by one moved room. In a landing the found refresh
(tools/found_refresh.sh, land_package) re-matches and refuses the unexplained diff, so it is not shipped silently. But every load of
another export, a preview or an edited map shows the fresh rules, and every re-export means re-reviewing that whole drift.
Fix with the keys: stamp per stored space (its members' stable keys, checked per space), not per file, so an edit elsewhere keeps
every stored space that it does not touch.

Fix at the source (principle 1): a key for such a room that outlives an edit of any other room and a re-export, never the file's
hash. Candidates, for the implementer to weigh: the MMapper map id within the map's lineage (MMapper keeps ids across saves; record
the lineage beside the map in the store, and refuse a map of another lineage loudly); or a fingerprint widened until unique (words,
exits' targets' keys, area). Then rewrite the 94 keys once by a script, delete the `local:<hash>` form from both key makers, and make
`room_of_key()` warn when a stored key resolves to no room (today it answers "" silently).

Fact and owner: new: `room.key` (the key a hand layer names a room by), owner MapCatalogue.fingerprint_key() with bake/keys.py calling
it or mirroring it under a parity test.

## Acceptance

- No hand layer and no key maker uses the map file's hash; a contract test forbids the `local:<hex>` form across `data/` and the code
  (ratchet to 0).
- A contract test: a map with one room moved (and one with a room's words changed) keeps every hand key of every layer resolving to the
  same room as on the original map.
- A key that resolves to no room is a warning in the load and a failure in the overlay check, never silent.
- The 94 keys rewritten; the stale 5 in reading_targets.json made again or dropped.
- No layer is stamped by the map file's hash: an edit of one room keeps every stored found space it does not touch (contract test on a
  moved map: `FoundLayer.check()` is per space, and the untouched spaces load stored, not computed).

## Validation

The two contract tests; tools/quick_gate.sh; a bake whose found/space/edge output equals today's on the same map (the keys mean the
same rooms), then the edge bake of the moved-1N map differs from the base only near room 11998.

## Decisions and evidence

- 2026-12-04, coordinator: P1, a bug of its own apart from the bake model.
- 2026-12-05, the user: "Send to coordinator to fix asap" (about the 94 hand entries keyed by the map file's hash).
- Evidence: storage `bake-model/PROOF.md` (finding 6), `bake-model/edges/` (base, base2, moved, moved-fixed runs).
- 2026-12-05, the user (via the coordinator): "This is wrong. We are only tied to inputs and one and the same game and it's server
  IDs. inputs are coordinates, facts about rooms. terrains etc. Specific facts we get as inputs. We should never reference the map
  hash. [...]" and "Ok, this gets the highest priority." Then, for the rooms with no server id: "For them we write down current
  mmapper ID, if that works. It will break if someone will load another map, but alas. No other way around." ADR 0255.
- Key form (decided): `mume:<server id>`, else `mm:<MMapper id>`; never the map hash, never content. The "widened fingerprint"
  candidate is rejected (content as key; Fable's review, storage `bake-model/FABLE-REVIEW.md`). The user, 2026-12-05: "I dont
  quite understand this, but no old ways should stay": `fp:` and `local:<x>:<id>` are read nowhere (unplaced, said). One maker: MapCatalogue.stable_key() / unserved_key(); bake/keys.py overlay_keys() mirrors it (tests/test_room_keys.py).
- Evidence that MMapper ids hold (MMapper branch mume3d, read only): XmlMapStorage.cpp saveRoom writes `id` from room.getId() (an
  ExternalRoomId, :775-776) and loadRoom reads it back (:385-386); mapstorage.cpp (.mm2) writes and reads the same id (:257, :561);
  a new room takes the highest id + 1 (Remapping::addNew/getNextExternal). Only by hand do ids change: `map compact-ids`
  (Remapping::compact via world_change_types::CompactRoomIds, AbstractParser-Commands.cpp:919) renumbers every room, and File >
  Merge gives merged-in rooms new ids. Data: the stored exports adra-2026-09-20 and nazgum-faine-2026-11-25 share all 29,991 ids of
  the older, 29,971 with the same name and description, 27,364 with the same server id (9 differ). Those two cases break `mm:` keys:
  reported unplaced, never silent.
- The 5 stale keys of data/world/reading_targets.json (`local:9c10a6c6...`, rooms 17535, 17537, 3218, 3292, 3294): the file is
  ignored and generated (tools/reading_targets.py --out); made again by its next run, or rewritten in place by
  `tools/fix915_rekey.py --write data/world/reading_targets.json` (17535 and 17537 have server ids now: `mume:`).
- The `local:reading:<id>` keys (143, made with a salt by the readings' tools, the same fault) are rewritten too: 26 of them named
  rooms that had gained a server id and applied to nothing until now.

## Handoff / resume

Updated: 2026-12-05 (local time)
Branch: fix/local-keys-915 (worktree mume3d-k915); handoff storage `coordinator/FIX915-HANDOFF.md`
Implemented: slice 1, the keys: one maker (server id, else `mm:<MMapper id>`), the lineage record and check, unplaced keys said,
18,537 keys rewritten in 250 files, contract tests (tests/test_room_key_stable.py), fact `room.key` re-owned with its drawn check,
ADR 0255.
Validation: Python key tests green; Godot tests written, not run (no Godot that night: a bake package owned the machine).
Next action: the coordinator runs the Godot tests and the gate (handoff), then lands it in the next bake package (bake inputs);
at landing `tools/fix915_rekey.py --write --world-overlay` in the main checkout, after the found step, before the gate.
Follow-ups to file: the profile's words matching (profile_knowledge.gd:197-199) and its `local:<map id>` scheme.
Next slice: no layer stamped by the map file's hash (found.json per stored space; readings_light, readings_materials), stored
answers tied per entry to their input facts; with Bake reshaping's stored answers and its space-id rule.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: keys915 landing 85dc3bf31 per FIX.937; 4487f2f580 mm: keys bind by lineage; follow-ups FIX.936/937.
