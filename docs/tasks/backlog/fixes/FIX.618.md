---
id: "FIX.618"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
superseded_by: "FIX.365"
closed: "2026-12-12"
---

# FIX.618 — Ground peaks: planes solve mechanism faults (A9)
## Goal and scope

The A9 cluster of the ground triage (storage laptop-channel triage-ground-walls-2026-11-22.md, 21 tickets: bumps, peaks, spikes that
should not be) by mechanism, not by room (the user: "fix the broken mechanics, so that all of the issues disappear"). Three planes-stage
faults were patched by hand statements and never fixed (HS.708-715, HS.716, NC.2); this ticket fixes each once and turns the detector
`tools/ground_spikes.py` into a ratchet in `bake/verify.py`. Owned paths: bake/story.py, tools/room_planes.py, tools/massifs.py,
bake/planes_region.py, bake/landform_field.py, tools/ground_spikes.py, bake/verify.py.

## Acceptance

- Each fault below fixed at its source; its hand patch dropped (HS.708-715, HS.716, NC.2) and the place still right in pictures.
- `tools/ground_spikes.py` rows only fall: a verify ratchet (`sides` joined, `cells` in stand, `stand`, `set_in`) at today's counts.

## Validation

Offline census: `python3 tools/ground_spikes.py WORLD` on the package's world, before and after; then the landing package's own bake,
pictures of 38005, 98040-98043, 111644, 16350 (Principle 2: the ratchet counts rule breaks, not rooms).

## Decisions and evidence

### The detector (tools/ground_spikes.py, branch fix/ground-mechanics)

Four censuses, each a rule any map keeps (docstring):
- `sides` land between two adjacent mapped cells over both floors by 3 (the first WIP census);
- `cells` land within half a cell of a mapped cell over every floor near by 3 and over the ring round it by 1 (peak) or over its own
  foot by 2.4 (needle); `core` > 0 marks a peak in a stand area;
- `stand` a room on the land whose stand area (core) holds land over its floor by 3;
- `set_in` a hand set_in side whose land (median of the band half a cell beyond) stands under the statement's height by over 0.5.

Totals, current main world (2026-11-22): sides 124 (105 joined, 7 at a portal door, 50 touching a canyon member); cells 134 (2 in a
stand area; 16 near a canyon room); stand 50 (36 in rooms with canyon walls); set_in 17 of the 34 named sides.
Pre-patch world (storage tmp preview-indemma-fix593, 2026-11-21, before HS.708-716/NC.2): sides 122, cells 133 (3 in stand), stand 53,
set_in 20.

False-positive sample: `stand` rows read as breaks (3291 The Old Forest "deep folds in the ground" 9.9 over in the stand; 98041 Rocky
Dale, the rim face 7.1 in the stand; 6051 Narrow Ravine and 107804 Bottom of a Crevice, canyon walls run into the floor). `cells` rows
with core 0 at the top are often mountain crags beside mountain rooms (119695 Misty Mountains cleft +33.9, 8557 A Landing +30.9,
14265 Forest at the Base of the Mountains +18.4): the relief's crags, map state; only `core` > 0 counts for a ratchet until a class filter
(rock/mountain land) separates them.

### Per-ticket (A9) catch table (main / pre-patch / 10-20 dressing world)

| ticket | room | caught by | note |
|---|---|---|---|
| 84 | 16350 | set_in (HS.38 n median 7.9 of 9) | Great Gates still short of its set_in |
| 951 | 98040 | set_in (HS.686 w,s median 6.1 of 8; pre-patch 2.0) | HS.708-715 only half did it |
| 752 | 38005 | cells+stand pre-patch (3.5, 4 stand points) | not on main: HS.716 holds it |
| 959 | 111644 | sides 116013 s 3.5 (portal) main; 6.0 in the 10-20 world | residual after NC.2 |
| 1141 | 15248 | sides 15248 s 7.3 | |
| 1146, 9 | 15267 | sides 16485 s 4.1 main; 15267 e 7.8 pre-patch | Redhorn pass |
| 992 | 15327 | cells 4.5 only in the 10-20 world | gone since |
| 720 | 3488 | no: the SE land is about 1.5 over the floor (under the 3 rule) | a small relief bump; user words "I dont mind it" |
| 721 | 4296 | no (verified fixed, stage user) | |
| 1014 | 22650 | no: storey 1 (stacked on 9108), not land frame | a shaping wish (move the peak east), not a rule break |
| 1019, 1142 | 9606, 15279 | no: rooms too low (raise), the opposite of a peak | |
| 995 | 115146 | no: not in heights.json | |
| 197, 325, 330, 502, 505, 903, 85 | | no: looks (waterfalls, molded stone pieces, acid green stones, gate faces, an icon) | not height rules |

On main 6 of 21 caught (84, 951, 959, 1141, 1146, 9), 752 pre-patch; the rest are not height-rule kinds.

### Fault (a): set_in read only by the planes stage (HS.708-715 patched MAPEDIT.951)

- Where: bake/story.py story_set_in() (returns `[]` valid rows: "The story only checks it"); tools/room_planes.py solve, the set_in
  branch (`ineq.append((hi, lo, height, "set_in", pf.FACT_INEQ_MOST))`, about line 515).
- Mechanism: the story solve never sees a set_in; it places the rims from their walks. The planes stage then adds the set_in as one
  more inequality room middle to room middle, capped at FACT_INEQ_MOST (640) while the rims stay tied to their own neighbours by walk
  caps and stays, so the rims stay where the story put them (offline 4b17: 98105 at 8.28 where the order wants 9.68).
- Never built: set_in was made 2026-10-21 (cb454836d, the Great Gates) for a held miniature room; the story side was left as a check.
- Fix (one place): story_set_in() emits, per named side, story `above` rows (room across over the set-in room by by_at_least, the
  form HS.708-715 wrote by hand) for every land-frame room across that side (cell adjacency from the story's rooms); the planes branch
  stays as the face order. Then drop HS.708-715.
- Rows it should remove: the 17 `set_in` rows on main (HS.38 Gates 2, HS.39 1, HS.99 0, HS.118 1, HS.604 0-1, HS.685-688 the dale
  and 104195 ~12). Some may stay where a held room across cannot move (report them, do not loosen the rule).

### Fault (b): a massif's `flat` cannot reach a tilted stand area (HS.716 patched MAPEDIT.752)

- Where: tools/massifs.py plateau step, `m = rooms_m & (label == rid) & ~stand` then `T[m] = f if flat else plane` (about line 277);
  the tilt itself from tools/room_planes.py solve (a free room's plane (f, gx, gy)).
- Mechanism: the massif never touches a room's own stand area, so the plane the planes solve gave the room survives there. 38005's
  plane tilted 0.49 a unit (193.5 at the west edge, 186.5 east), and its stand area, the whole north band of the cell, carried it: a
  wedge 3.5 over the summit floor. A summit whose every side is a drop was tilted toward a lower side.
- Never built: `flat` was added 2026-11-22 (3356539bf) and only reaches the non-stand points; no stage bounds a room's tilt.
- Fix (one place, room_planes.solve): a plane's rise over its floor anywhere in its stand area is capped at the highest floor of the
  rooms across the sides it rises toward (a tilt leans up only toward a higher neighbour; a summit, every side down, gets (f, 0, 0)).
  Then drop HS.716 (and MS.2's `flat` if the pictures hold).
- Rows it should remove: `cells` in stand (2 on main: 11383, 15651; 38005 pre-patch) and the non-canyon `stand` rows that are tilts (up
  to 14: 3291, 7298, 98041, 121029, 4660, ...; some are faces, checked after).

### Fault (c): the tile solve leaves peaks between a door's held band and a canyon wall in a neighbour's cell (NC.2 patched MAPEDIT.959)

- Where: bake/planes_region.py, the door merge (`pf.door_openings(...)` about line 1011: band_w, top_w, ledge_w cleared in the opening,
  side_t blended) and `ctx.canyon_held = canyon_planes.settle(ctx)` (about line 1135: the canyon's profile held, not weighted, FEAT.227 R2);
  the wall's place from bake/landform_field.py canyon_pairs()/_canyon_rules() (a one-room canyon's wall inside the neighbour's cell).
- Mechanism: the door holds its band at the room's floor; the canyon's wall profile is held (hard) a point or two away; the free points
  between take the membrane between two fixed sets of very different heights plus the side strips' `max(land_before, ...)` target, and a
  two-point peak 14.5 over the floor stood on the north side of 111644, over its exit n.
- Not a fresh regression: the 10-20 dressing world (keep readings-sides) already has 116013 s / 111644 at 6.0 over both floors.
- Fix (one place): a canyon wall never stands on a side an exit joins (exits never solid walls): _canyon_rules() skips a wall toward a
  room joined to the member by a level exit, and the door merge also clears canyon_held inside the opening. Then drop NC.2.
- Rows it should remove: the 7 `sides` rows at a portal door (8166 s 12.5, 116709 s, 5267 s, 104780 e, 112281 s, 116013 s, 113908 e),
  and of the 50 `sides` rows touching a canyon member those joined by an exit; the 36 canyon `stand` rows (canyon walls run into a stand
  area) are the same family (a wall placed in the stand) and should be checked after this fix.

### Fixes (a) and (b), 4e22c115b (2026-11-22)

- (a) bake/set_in.py story_set_in() (moved out of bake/story.py): every hand set_in gives the story solve `above` rows, each land room
  across a named side (shared over 0.05 of a cell, no plain walk between; a CLIMB counts as a face's way) over the set-in room by
  by_at_least; rows to rooms off the land are left out. Found offline on the map grid: 24 rows (HS.38 2, HS.40 1, HS.99 5, HS.100 1,
  HS.118 1, HS.666 1, HS.685 6, HS.686 2, HS.687 4, HS.688 1; HS.39's across rooms stand where the client moves them, not on the grid).
  A second fault found on the way: tools/room_planes.py skipped a set_in on every walked side, CLIMB included, and the dale's rims all
  climb down into it (98105 east CLIMB to 98041 ...): the planes never ordered them. Now only a plain walk skips a set_in.
  HS.708-715 dropped: each restated an order HS.685/686 now make, with a smaller height (6, 5, 3.5 against the set_in's 7 and 8).
- (b) tools/room_planes.py refine(): a free room's plane rises toward a side at most to the highest floor across it (a side with no room
  across is not capped); a summit, every side down, is level. HS.716 dropped (38005's 190 is the horn LH.H2's seat already). MS.2 kept.
- heights.json `statements` now carries the set_in's rows (kind above, `set_in` the side, the set_in's id); bake/verify.py
  statement_faults() reads them back like any `above`, so a rim the story cannot raise is a verify fault, not silent.
- Tests: tests/test_planes_rise.py (rise caps on a sloped base; set_in on climbed vs walked sides), tests/test_bake_rules.py (story rows).

### Trial bake read back, fix (b) withdrawn (2026-11-22)

Method: `room_planes.solve` replayed offline from each bake's own write snapshot; the replay gives the main and the trial planes exactly (0 rooms differ).

- **Why 2,273 rooms moved over 0.25: fix (b).** (b) alone on main moves 2,167 of them; (a) alone moves 117. The rise caps were rows on every side of all
  18,078 free rooms, so every tilt changed and the global solve carried it across the map (119103 -8.0 at 18 hops from any set_in, 20806 +5.0 at 117). The
  story solve itself is not churning: its floors differ in 388 rooms, 70 over 0.25.
- (b) made walks worse: 52 walked sides went over the 4.6 walk cap. All 15 new `sides` rows and the new `stand` row 121028 are (b)'s: (a) does not move their rooms.
- **Why (b) missed 38005:** the room has no pair in the solve (its rects share no side with 38006/7/8), and a side with no room across was uncapped, so the
  plane stayed at gx -0.49. **(b) is removed and HS.716 restored.** The summit's shape belongs to fix/fall-rooms (coordinator, 2026-11-22).
- **(a) is local:** 238 rooms over 0.05 in 16 groups; the 7 groups holding a set_in have 209 of them, the 9 others 29 (largest 0.45, 101674-5, whose miniature
  level differs between the two bakes' inputs). 98040-98043 dropped because the story lowers the set-in room as well as raising its rims. One walked side crosses the
  cap: 15032-15033, 3.52 -> 4.91, a hill raised with the Moria wall (HS.39) beside a held stream.
- **The census read the face's foot.** `set_in` now reads the line half a cell beyond the side (median), not the band that includes the climb from the floor. Under this
  reading main has 14 rows, the trial 4 (the old reading: 17 and 7).
- The 4 left: HS.38 17903 n 8.31 of 9: 97472 is held by a statement and the set-in room is off the story's land, so no story row lifts it. HS.118 7893 s and HS.688 104195 w:
  the side is a plain walk (7894, 104177), so exits decide and the statement asks for what a walk forbids. HS.688 104195 s 2.06 of 3: no room across, only the side fact's land.

## Handoff / resume

Updated: 2026-11-22 (Europe)
Implemented: detector; fix (a) (set_in orders in the story, climbed sides in the planes); HS.708-715 dropped. Fix (b) withdrawn, HS.716 back. (c) untouched.
Validation: planes replay (HEAD's solve on the trial's inputs equals the (a)-only solve) and unit tests. No bake of this head yet.
Next action: one trial bake after the package, then `python3 tools/ground_spikes.py OUT`: rooms moved over 0.25 from main about 120 (not 2,271); `set_in` 4 or fewer;
`sides` at most main's 124 with none of the 15 rows of (b); 38005 and 121028 off `stand`. Then (c).
Open for the user: HS.118 and HS.688 w state a face on a side the map walks.
Closed/marked by the wide round 2026-12-03: step (a) done (HS.708-715 gone from data/overlays; set_in orders in bake/set_in.py, imported bake/story.py:20); step (c) moved to FIX.798 (land owner). Status unchanged.

## Ratchet scope (coordinator, 2026-11-22, after the user's "check")

- Counted in the bake-verify ratchet: `stand` peaks (land inside a room's stand area), `sides` rows on an exit, unmet `set_in`.
- Not counted: `cells` rows outside a stand area. Checked on main: 78 of 134 are MOUNTAINS/HILLS rooms (the mountains' own
  crags, map state); about 48 lie by FIELD/FOREST/WATER/ROAD rooms (7180 Old Trail +14, 108008 Black Forest +14, 661 Dense
  Grove +13): a picture review list; only those that look wrong become rows of the ratchet later.
- MAPEDIT.720 (small bump) and MAPEDIT.1014 (peak moved east) are outside the mechanism fix: single hand edits (decided by the
  coordinator, the user left it to us).

Capture rooms: 38005, 111644, 16350

## B7 (caves track, 2026-11-29)

The ground mechanisms now run as block B7 of docs/tasks/blocks/BLOCKS.md (its State notes hold the numbers).
- Step 1, fix/b7-planes-hold @ fc656deb3 (queued for package s1129b): the detector reads each level exit's walk core to core of the
  drawn layout (the old cell pairing made 8171 S and 105693 E, detector faults); bake/doorways.py holds the land between two joined
  cores at the walk's grade; verify counts ground_walk_peaks, ground_stand, ground_seams (bake/ground_census.py). Dry run: walk peaks 38 -> 11.
- Step 2, fix/b7-step2: the set_in sides on a walked exit retired, as this ticket's "Open for the user" asked (decided by the coordinator,
  2026-11-29: exits decide passage, land follows passability): HS.118 south (7894) and west (7892), HS.688 west (104177). HS.688 north is
  walked too but met (104194 stands over it) and stays. The set_in census skips walked sides as the story's rows already do. Then
  every room's stand area held in straight_faces.wander_off() (3291: a face nudged a point into a core that fills its cell, 9.6 over the
  floor) and no cut through a floor (bake/floor_cuts.py).
- HS.716 stays (fault (b), the summit's tilt: not a doorway or stand matter).

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (high): handoff says landed/fixed and names main commit cb454836d; main commit 50132d0a4: FIX.618: stage note for fixe
- the branch field was: fix/ground-mechanics

## Under FIX.365 (2026-12-03)

Acceptance item of FIX.365 (P0, room.floor, one owner): this is a kind of bake/verify.py guarantee_faults()'s read-back list, closed when its kind reads 0 broken on a release.

## Superseded 2026-12-11 by FIX.365

An acceptance kind of FIX.365's read-back list (planes solve ground peaks); it closes when that kind reads 0. Closed 2026-12-11 in the Track C triage: duplicate of FIX.365.
