---
id: "FIX.261"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.261"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.261 — Doors and doorways: a shut leaf leaves open gaps round it (595 the Mystical Ring)
## Goal and scope

The user, 2026-10-23: "Can we improve the doors and doorways a bit? Door leafs leave open gaps, which are way too big.
This mystical ring place for example" (595, the stone leaf in End of a Corridor's cave mouth, FEAT.92). A shut leaf must
fill its doorway: sized to the opening (or the opening to the leaf), shaped to an arched top, no open gap round it, in
the muted look, with existing kit pieces. Linked from FEAT.92.

Code: CaveKit.opening() / doorway_cells() (src/runtime/rooms/cave_kit.gd), RoomDoors.shut_clear(), hang_kit_leaf(),
hang_own_leaf(), hang_clump_leaf() (src/runtime/rooms/room_doors.gd), PortalIcon.build_cave_mouth()'s stone leaf and add_door()
(src/runtime/rooms/portal_icon.gd). Census: tools/door_gaps.gd.

## Acceptance

- tools/door_gaps.gd over the whole map: every kind of shut leaf leaves under ~10% of its opening open, but doors of
  growth (two halves of foliage, see-through by nature) and an iron gate (bars).
- Only door pieces change: space_dump --all/--walker/--discovery 0, --nodes and room_fingerprint only door leaves.
- Captures of 595 and doors of other kinds, before and after.

## Validation

Desktop (`ssh arch`): `tools/door_gaps.gd` on main e04fe9f81 and the branch (~/mume/storage/tmp/fix261/gaps-*.json);
proof dumps ~/mume/storage/tmp/fix261/m8 (base main); captures ~/mume/storage/tmp/fix261/caps/{before,after};
`tools/remote_gate.sh fix/door-gaps --auto`.

## Decisions and evidence

Measured (2,754 doorways, 27 kinds; share of the opening left open by the shut leaves, mean):

| kind | doorways | main | branch |
|---|---|---|---|
| the dungeon kit's shared leaf in its arch (timber, most doors) | 1851 | 13% (worst 40%, 41094) | 4% |
| dwarven kit's own leaf | 184 | 17% (worst 40%, 38009) | 0% |
| a boulder in a rock's mouth (natural kit) | 180 | 30% (worst 56%, 120320) | 9% |
| elven, elven house, mannish own leaves | 231 | 4% | 0-2% |
| dwarven defiled / ruined | 82 | 21% / 15% | 0% / 0% |
| orcish, orcish hewn | 74 | 26% | 7% |
| timber gate pair | 5 | 10% | 0% |
| the Portal's stone leaf at 595 | 1 | 33% | 13% (all under the floor: the hole's round reaches below it) |
| the Portal's castle door in its arch (burial crypt, 2152) | 1 | 9% | 8% |
| doors of growth (DoorLeaf + DoorLeafB) | 94 | ~88% | ~87%: foliage, see-through by nature, unchanged |
| mannish iron gate | 2 | 55% | 44%: its bars |
| no leaf at all (7430, a hidden unnamed door in shallow water) | 2 | 100% | 100%: no leaf look applies; left |

Causes: the leaf was sized to CaveKit's swing clearances (GATE_CLEAR 2.7 x 3.41 less 0.03 a side), not to the arch's
real opening (3.0 x 3.55, measured by rays); a kit's own leaf hung at its modelled size (dwarven 1.38 x 2.69 in 1.56 x
3.12; orcish 1.38 x 2.69 in 1.68 x 2.88); a boulder's rough outline covers far less than its bounds; the stone leaf
at 595 stopped short of the crown.

Fix: CaveKit.opening(mesh) measures each doorway piece once by rays (up the middle from the foot; a row whose open run
reaches the piece's edge is left out, for a hewn kit's rough outline), kept on the mesh. RoomDoors.shut_clear() carries
it through the arch's place and stretch into the leaf's frame. The shared leaf fills it jamb to jamb and to the crown
(an arched top keeps the leaf's corners in its stone); a kit's own leaf is stretched per axis to it, hung as a pair
where one leaf would be far out of shape; a boulder is drawn CLUMP_FILL (1.35 x 1.15) larger than its hole. The
Portal's stone leaf and castle door fill theirs. No new models.

Side effects: a wider leaf swings wider (a 3.0 leaf in the usual arch; 4.05 in a stretched one); the arch's
swing-clearance constants stay as they were for the arch itself.

## Handoff / resume

Updated: 2026-10-23 (Europe)
Commit: branch fix/door-gaps (see the hand-over note for the head)
Implemented: as above; tests door_leaf_kits_smoke, doors_smoke, wall_kits_smoke check that a leaf fills its opening.
Validation: proof m8 -- all/walker/discovery 0; nodes 2 (the crypt's door, the 595 leaf); room_fingerprint 567 of 3094
rooms, every differing line a door leaf (DoorLeaf 1350, DoorLeafPair 112, DoorLeafB 18). Gate: see the hand-over note.
Next action: the user's look at the captures.
Blockers / unverified: growth doors and the iron gate left as they are; 7430's leafless door.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
