---
id: "FIX.248"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.248"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.248 — Water spikes in the flume at 8197 River: the stands held over the ramped water
## Goal and scope

The user, 2026-10-21, at 8197 River (Misty Mountains, the flume of 8195-8198, near 8205/8211 and A Crude Camp 8236), on main
1e1ef118c / release bake 968d9904: "the water spikes are still there". The river was drawn as big dark-green tilted triangles rising
over the banks, with the figure standing on one like a pyramid (the "water bumps" reported before).

Owned paths: `src/shared/map/water_sheet.gd`, `src/runtime/world/water_reaches.gd`, `src/shared/map/world_surface.gd` (`water_sheet_at()`),
`bake/ground/ground_height.gd` (`swum_level()`, `water_sheet()`), `tools/water_bake.py` (`sheet_beds()`), `tools/water_spikes.py`,
`tests/water_flume_smoke.gd`, `tests/test_water_spikes.py`. Related: FIX.246 section 1 (the water model this goes toward).

## Acceptance

- No spike in the client's water sheet: no two joined water points side by side differ by 2.5 or more (`tools/water_spikes.py`).
  Map-wide 249 points over 52 reaches before, 0 after.
- No more banks overflowed by the sheet than before (`tools/water_spikes.py --banks`, 1.0 or more): 307 before, 307 after (the
  coordinator's bar: never above 307).
- No water drawn under its own bed (`--banks`, bed 0.05 or more over the sheet): 154 on 968d9904, 8 on c84c1d5c.
- In a room of water the figure stands on the water drawn at its point, not on the reach's level over it, and the bed is under it:
  `tests/water_flume_smoke.gd` at 8196/8197/8198.

## Validation

- The release bake c84c1d5c (desktop, `storage/height-field/release_waterspikes.sh`, release_cliffs.sh on this branch; logs in
  `storage/height-field/waterspikes/full/logs/`): verify 0; shape checks as 968d9904's except blades 63 -> 57, cones 4 -> 3
  (affinity steep edges 20069 -> 19989); `tools/water_spikes.py --banks`: spikes 0, banks overflowed 307, beds over the water 8.
  The grid is in mume3d-store 9a165f7.
- `tests/water_flume_smoke.gd` on c84c1d5c: SPIKES and the STAND of 8196, 8197 (on the water at 113.79, its bed 113.44) and 8198
  (119.19, bed 118.88) pass. On 968d9904 the STAND of 8197/8198 failed (the bed raised under the old pins stood over the water),
  and the first bake of this branch still left 8198's bed over it: `sheet_beds()` ran its chamfer only 12 rounds, so a ramp longer
  than 12 points never reached 8198; now it runs to rest, as the client's passes do.
- `python3 -m unittest tests.test_water_spikes`; the quick gate (see Handoff). `water_depth_smoke` fails as in 968d9904's release
  suite (the same lines: 5939, 12192 waders), and the six Python failures of a fresh bake before its commit are the same.
- Off-screen captures, desktop: `storage/height-field/waterspikes/captures/{before,after-client,after}/flume-{south,west,north,high}.png`
  (before: the pyramids under 8197's and 8198's figures; after-client: option A, rejected; after: B on c84c1d5c, a rapid down the
  flume, the swimmer in it).

## Decisions and evidence

**Cause.** `WaterSheet.sheet()` ramps every unnamed step at SLOPE 0.3 a unit and, since fix10 round 2, pinned each room's stand
(1.5 points round its plate's middle) at its reach's level so the figure stood in its water. 8197's stand lies 5 points from its
10.3 step down to 8196 (reaches 2685 at 120.50 and 2686 at 110.19), so the ramp lowered the water round the stand to about 113 and
the pinned disc stayed at 120.5: a pyramid 7 high under the figure. 8198 (2682, 123.62, 3.1 over 2685) did the same. The water
itself and the steps were sane.

**Under it, the land.** The planes-and-faces land runs one smooth ramp through 8196-8198 (bed about 110 to 123 over 20 points; banks
beside 8197's stand 114 to 119, under its level), while the reach levels step 10.3 and 3.1. No flat sheet at 120.5 fits there.

**Options weighed** (the coordinator chose B, 2026-10-21):
- A, tried and dropped: each reach ramps as steeply as its stand's run to its step needs (up to 0.75), and steeper steps become falls
  (51 of them). Spikes went 249 to 8, but overflowed banks went 307 to 491 (a slab of flat water over 8197's south bank,
  after-client captures), and it undid "a real fall only where named".
- **B, done:** no stand held. The sheet ramps freely, and `GroundHeight.swum_level()` reads the drawn sheet at the figure's point
  (`WorldSurface.water_sheet_at()`, the same `WaterSheet.sheet()` per chunk, kept). The flume reads as a rapid, swum down.
  `water_bake.sheet_beds()` lets the bed down under the same sheet (pins dropped there too), so this needs the release bake.
- **C, follow-up for the bake's step work** (terrain/updown-steps, word-cliffs; `planes_faces.py`): where the rooms' floors step
  (8197 to 8196: 10.3), shape the land to the step: banks held at the reach's level plus bank_over beside each reach, and the drop at
  the step, so a reach's water is flat inside its banks again. `tools/water_spikes.py --banks` lists the 307 overflowed bank points
  (43 reaches; worst 5441-5445 by 12, 104302-104303 by 10) as its acceptance count.

**Also found, not fixed here (planes_faces.py is owned elsewhere):** reach 2686 (8195, 8196) has flow [+1, 0], east, up its river.
The planes-faces stage's reach flow sums its room pairs' segments; the pair 8195-8196 is one reach at one level, so it runs the way
the loop meets it (east), and counts once for each of its two rooms, outweighing the two real westward pairs. Count a pair only
when its way down is known (a FLOW exit or a level difference). Effect: the water shader's ripples, and a step's `way`
(2686 to 2684 says east though its lip falls west).

## Handoff / resume

Updated: 2026-10-21 (Europe)
Commit: branch fix/flume-water-spikes, merged with origin/main b882f8c33 (dc80b5620) and this record after it; the bake is
c2f864c79 (its message says FIX.247: renumbered to FIX.248 after, the number went to the vegetation doors).
Implemented: B above; `sheet_beds()` to rest; the release bake c84c1d5c (grid in mume3d-store 9a165f7); the map-wide check
`tools/water_spikes.py` (spikes, `--banks`: overflowed banks, beds over the water), its unit test, the flume smoke; `WaterSheet`
on the map layer (`tests/architecture_layers.txt`: it is pure, and WorldSurface reads it).
Validation: quick gate on the desktop at dc80b5620 with water_flume_smoke, water_sheet_smoke, under_bridge_smoke: every Godot test
passed (scripts_compile, architecture, overlay_source, the three named); python 2 failures, test_world_bake test_self_check and
test_world_bake_found test_the_shipped_bake_is_stamped_as_the_header, both red on a clean origin/main too. water_depth_smoke fails
with the same lines as 968d9904's release suite. The release's full suite was not run to its end (stopped: the tree moved under it).
Next action: the coordinator lands the branch with its bake; C (the banks and the drop where the floors step) goes to the step
sessions; the reach flow of pairs at one level (planes_faces.py) goes with it.
Blockers / unverified: the play view walked live at 8197; Compatibility renderer not captured (no shader changed); main's
data/world/pandora_areas.json changed after this bake's inputs were taken (1e1ef118c).
Proposed TODO / changelog text: FIX.248, the flume's water spikes (8197 River): no stand of a room of water is held at its reach's
level any more; the water sheet ramps freely down a river and a figure in the water stands on the water drawn at its point, so the
flume of 8196-8198 is a rapid swum down, not a pyramid of water under the figure. The bake lets the bed down under that sheet, now
to rest (a ramp longer than 12 points left beds over the water). Release bake c84c1d5c: spikes 249 -> 0, banks overflowed 307 ->
307, water under its own bed 154 -> 8; blades 63 -> 57, cones 4 -> 3, other shape counts unchanged. tools/water_spikes.py counts
all three. Remaining: the land where the floors step (C).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
