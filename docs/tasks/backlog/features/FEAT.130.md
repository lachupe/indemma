---
id: "FEAT.130"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/miniatures"
legacy_id: "FEAT.130"
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.130 — Miniatures final steps: the ledges on their slopes, Slopes of Caradhras a room, the walk, retiring the seat

## Goal and scope

The user, 2026-10-28: "I'd file a ticket for the very next implementation after analysis is over. Name is
'Miniatures final steps' or so." It closes the "make miniatures great again" plan: FEAT.119 (miniatures on their own
cells are world rooms, caves and misfits instances) and FEAT.118 P1/P2 (miniature rooms on the land are rooms of the
bake) are landed, the climb fix too (release bake 2026-10-28b, 1eba25d69). What is left, in order:

1. **Slopes of Caradhras a plain room (MAPEDIT.140), with FIX.303.** 119159 is a one-room hand miniature
   (space:slopes-of-caradhras) only because the Arda warp was fitted to hand-moved rooms and its "Caradhras" pin was
   119159. FIX.303 (branch claude/fix-warp-mmapper-cells, needs-review) fits the warp to MMapper's cells and pins
   Caradhras to the hand summit LH.3. Land them together: merge FIX.303 on main, settle its three findings (boulder
   at 15161 over the hang limit, floor plate 119241 Mirror of Ice over the land, bridge 13669 over nothing), drop the
   hand miniature so 119159 is a plain room at 376,-143, one release bake. The user, 2026-10-28: "slopes are still not
   finished - finish it together with warp rooms".
2. **The ledges back onto their slopes.** The six climbs of the 2026-10-28b fix (113193 Dry Gulch, 97983 At a Cliff,
   17263 Before the Top of the Hill, 12535 Foot of the Hill, 114558 Narrow Goat Trail, 22650 The Valley Edge) stand 8
   over their lower room, but as free-standing blocks: a face on all four sides, straight on the rect's lines. The
   words put them on a valley's or gulch's side ("a rocky ledge higher on the gulch's steep side"). Only the side
   toward the lower room is the climb's face; the others meet the land behind (the land rises to the ledge, not
   falls from it), and the face wanders (natural edges wander). Stage: the land room's block core
   (`planes_region` core_box for `land_room`) and the side kinds.
3. **Captures, then the user's walk.** Off-screen views of the lifted 2-room places, the six ledges after 2, and
   A Space in Dunland 2's house 14140 (verify note: floor plate 46.23 over the land beside it); the user walks the
   ones that look wrong.
4. **The three whole-cell land spaces** (Slopes of Caradhras until 1, Shaded Dry Gulch, East Road): the rule keeps
   their own land, so they are no-ops. Close as is, or raise `LayoutLand.LAND_ROOM_SCALE` so the rule leaves them out.
5. **FEAT.118 P3, retire the seat**, once 1-3 hold over the whole map.

Not here: instances that share the outside world's relief (Bree-hill inside space:bree, the Carrock's top, the
Barrow-downs in the Old Forest patch): the landmarks pass and its own study.

## Acceptance

- 119159 Slopes of Caradhras a plain room beside 15235; no map-wide land change from its position (FIX.303's audit);
  redhorn_pass_smoke and `--verify` green on the release bake.
- Each of the six ledges reads as a shelf on its slope with the climb on its one face (captures).
- miniature_census_smoke and the gate green after each release bake; the user's walk.

## Validation

Trial bakes on arch against a control, captures under storage/tmp, then a release bake per landing.

## Decisions and evidence

- The climb fix (FEAT.118 P2 follow-up, `surface_io.climb_lifts()`): the six ledges at 8 over their lower room
  where the words name a step in the land; 17175 Lookout (a tree's crown) left out.
- MAPEDIT.140 outcome, FIX.303 record: see those tasks.

## Handoff / resume

Updated: 2026-10-28 CET
Commit: none (this record)
Next action: step 1.
Blockers / unverified: FIX.303 is another session's branch (none alive on 2026-10-28); it was cut from an older main.

## Refresh 2026-12-22

Step 1 is done: FIX.303 (the warp fitted to moved rooms) and MAPEDIT.140 are both done, and the blocker line goes with them. Start at step 2, the ledges.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
