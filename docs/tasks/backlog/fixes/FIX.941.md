---
id: "FIX.941"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4487f2f58032 2026-12-05"
stage: "shots"
prove_by: "body_scale_smoke,test_room_keys.py,overlay_keys_smoke,found_ids_smoke"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.941 — The shipped layers' mm: keys bind to a made-up map's rooms (body_scale_smoke red)
## Goal and scope

Since FIX.915 (keys915) the shipped layers (MapOverlay.DEFAULTS: found.json, layout_hand.json, ...) key rooms MUME gave no
id as `mm:<MMapper id>`, good within the map lineage of data/world/map_lineage.json. A test's made-up map (or any map holding
fewer than LINEAGE_MIN_ANCHORS anchors) is "unchecked", and on it MapCatalogue.room_of_key() binds `mm:N` to its room N. The
shipped data names `mm:3`, `mm:4`, `mm:6`, `mm:12`, `mm:13`, `mm:17`, `mm:19`, `mm:79` (rooms of space:dum-khazdul and
hand positions), so a made-up map's rooms of those ids are pulled into the Blue Mountains' space and moved by its hand lines.

Seen: body_scale_smoke red on main (every step_way() of its lane is a frame crossing, "leave"); rectangles_smoke red until
FIX.940 made it load its own file alone. Before FIX.915 the keys were `local:<export hash>:<id>` and `fp:`, which never
matched a made-up map.

Fact and owner: room keys, MapCatalogue.room_of_key() / check_lineage() (mirror bake/keys.py lineage()).

## Acceptance

- The shipped layers' `mm:` keys name no room of a map that is not of their lineage (made-up maps included), while a test's
  or a user's own file keeps binding its `mm:` keys on its own map (found_ids_smoke, found_stale_smoke, overlay_keys_smoke).
- body_scale_smoke passes.

## Decisions and evidence

A design call (FIX.915's owner): the same key text names two rooms on an unchecked map, so the rule needs the key's source:
the shipped layers are of the lineage file's lineage, a map's own file is of that map. Merged overlay data loses the source
(space_rules_load, space_rules, surround_mesh resolve keys after the merge), so a fix at merge time must drop or mark the
shipped layers' `mm:` entries on a map not of their lineage. Notes: `<storage>/main-reds-1205/NOTES.md`.

## Handoff / resume

Updated: 2026-12-05
Commit: none
Implemented: nothing (diagnosed in the main-reds batch, FIX.940).
Validation: none
Next action: decide the rule with FIX.915's owner, then one change in the overlay merge.
Blockers / unverified: the design call above.
Commit: branch fix/shipped-mm-lineage-941
Implemented: the rule (ADR 0255 addendum, decided by FIX.915's owner): RoomKey.Source {SHIPPED, OWN}, the one parameter of
MapCatalogue.room_of_key(); a SHIPPED `mm:` key binds only on lineage "same" (unchecked and other: unresolved, said), an OWN one
binds on its map. OverlayIO.key_source(path) says each layer's source (MapOverlay.DEFAULTS are shipped), passed through
OverlayKeys.bind_rooms/bind_spaces/bind_found/room_binding/found_room, SpaceIds.bound_key/bound_space_id and RoomKey.resolve();
every reader of a key after the merge takes the default, SHIPPED. The found tool (bake/steps/found_tool.gd, OverlayIO.key_source(found_path)) binds
its keys as a load reads its found file. bake/keys.py resolver(own=) mirrors it. Also: OverlayCompiled.unplaced_summary() read the
pre-FIX.915 count names (fp, local) and crashed on the first compile with unplaced keys; it reads mm and old now.
Validation: overlay_keys_smoke, found_stale_smoke, found_ids_smoke, rectangles_smoke (with OverlayIO.stack(), no FIX.940
workaround needed), (contract: shipped mm: key unbound on an unchecked and another-lineage map, own one bound, also
through a load of layout_hand.json), tests/test_room_keys.py, body_scale_smoke; quick_gate.
Next action: land.
Blockers / unverified: none.
