---
id: "FIX.792"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.792 — One support surface: nothing stands on a number, everything stands on drawn ground (flying rocks; root cause 2026-12-02)
- kind: fix
- priority: P1 (proposal). 45,000 side pieces on 2,671 sides hang in the air in the shipped world; it is the "flying rocks" of the user's
  words, and it came in with one landing on 2026-11-30.
- analyst: floating (Fable), 2026-12-02. Notes and measurements: `storage/rootcause-2026-12-02/findings/floating.md`.

## Problem

Things stand at a height taken from a room's floor NUMBER, not from the ground that is drawn under them.

1. **The rocks and walls (measured).** `bake/side_stand.py: stand()` returns `Stood(ground, floor)` for every closed or void edge whose
   two rooms' floors differ by `FACE_STEP` (3.0) or more, and `Stood.at()` answers one constant, the higher room's floor
   (`np.full(shape, self.floor)`). `bake/side_pieces.py: run()` (line 855, `gnd = sstand.stand(...)`) lays the whole course on it.
   The side's band lies on the cell line, where the land has already fallen away from the upper room, so the course hangs over the
   lower room at the upper room's floor. The `wall` guard spares natural courses only for steps under 3.0.
   In the release world of 2026-12-02 03:30 (main 2ee3a12a3), world frame, storey 0, read with the bake's own `Ground.at()`:
   - 38,118 of 465,246 natural pieces (rock, stone, thicket, scree, tuft, mound) stand more than 1.5 over the land; 37,867 of them
     (99.3 %) sit at the higher room's floor of their edge; 9,935 hang more than 5 up, 2,206 more than 10;
   - 6,965 of 72,735 built pieces (wall blocks, fences, kit walls) more than 1.5 over the land, 6,335 at the higher floor;
   - 2,671 sides, 3,936 rooms.
   Examples: 8442 north (`8443:west|8475:east`: rocks at 73.4-73.8, land 48-57), 5925 (`5924:south|5925:north`, `5890:east|5925:west`,
   `5918:west|5925:east`: boulders at 12.9-13.1, land 7.9-10.7), 15690 (`15690:south|97263:north`: wall blocks at 13.86, land 9.6).
2. **The check agrees with the bug.** `bake/side_checks.py: check_footing()` takes `FLOOR` per piece and replaces the land by it
   (`G = np.where(isnan(FLOOR), G, FLOOR)`); `side_pieces.floors_of()` and `floored()` feed it the level the piece was laid on. T1 can
   never fail for a piece laid on a wrong level. Every land.log says "T1 failures: 0".
3. **The game draws the number.** `src/runtime/world/side_draw.gd` (about line 502) places a piece at the file's z as is. Side pieces
   do not pass `Placement.place()`, so `tests/placement_contract_smoke.gd` and the architecture rule `placement_y` do not see them.
4. **Way-in models (read, not measured).** `src/runtime/world/model_footing.gd: seat()` has nine branches; `stood` and `INTO_FACE` hang
   the model at `door_floor()` = `RectIndex.room_transform(layout, outside, ...).origin.y`, the outside room's floor number, with
   `no_foot`. No test reads the model's sill against the ground at its front. 145 ways in get no setting from the bake at all
   (land.log WARNING) and fall back to a door at the floor number on whatever face is there (14677 north).
5. **Frames.** In a frame with a land of its own (`bake/frame_land.py`), the points under a room are left to the room's floor
   (`UNDER_ROOM`), and a room shown from outside as a model draws no floor: the model stands on nothing drawn (Fornost 3956, 3974).

## Why it was possible

- **Three owners of height and no single question.** The bake's land (`Ground.at()`), the bake's floor levels (`Stood`,
  `side_small.Scaled`, `side_frames.flat_ground()`/`rooms_flat`, `high_over()`, `lifted()`, all from `bake/spaces.py: drawn_floors()`),
  and the game (`Placement`, `ModelFooting`). A floor level is only true inside the footprint of a floor that is DRAWN. Nothing
  says so in code: a land room has a `floor` number in heights.json although the land holds it and no plate is drawn
  (`GroundHeight.land_holds()`), and `Stood` uses that number as if a plate were there.
- **A rule written for caves and towers was applied to the whole land.** docs/tasks/blocks/BLOCKS.md line 234 (caves/b5-walls-at-floor,
  caves/b5-shared-walls, 2026-11-30): "a wall shared by floors FACE_STEP or more apart is the HIGHER room's, laid at its floor ... The old
  'floors disagree: the land at the line' fallback is gone." Correct for rooms with built floors; it has no condition "the room has a
  drawn floor", so every hill, cliff and ridge side took it.
- **The check was changed together with the rule.** T1 was given the layer's own level to check against, so the one rule that
  would have stopped the bake was switched off for exactly the new pieces.
- **The "one placement" contract has a hole.** Baked side pieces (836,077 of them) are the largest group of placed things and
  are outside `Placement` and its contract test.

## Why it was hard to fix

- Flying boulders were fixed per room before: MAPEDIT.10 (Redhorn 15257, "boulders floating in the air", 2026-10-08: "No boulder floats in
  today's ..."), FIX.36 (a portal's rocks "within -0.4..+0.7 of its ground"), MAPEDIT.90 C (the dolmen), FIX.308, FIX.531, FIX.665. Each
  added a branch or a constant for its case (`close_air`, `no_foot`, `SETTLED`, `DRAPED_MARKERS`, `AT_SIDE`, `high_over`), and each was
  verified in pictures of its room. `ModelFooting.seat()` is the sediment: nine branches.
- No count existed. A picture of one room cannot show 2,671 sides; the first whole-world number is the one in this ticket, and it
  takes 40 seconds to compute from the shipped files.
- The checks that exist pass on the wrong thing: T1 on the layer's own level, `placement_contract_smoke` on `Placement`'s own meta,
  the manifest on file sums. All green while a rock hangs 25 units up.
- The git history before 2026-12-01 is in the archived repository, so the landing could not be read commit by commit here; BLOCKS.md
  is the record used.

## Solution

One rule: **a thing stands on the support surface under its own footprint; the support surface is the drawn land, or a drawn floor
inside that floor's footprint, and nothing else.** One function gives it on each side (bake and game); levels as free numbers are deleted.

1. **Bake: `bake/support.py`, one `Support` class** (new, small). `Support.at(X, Y)` = the land (`Ground.at`) everywhere, except
   inside the rectangle of a room that DRAWS a floor (a plate: PLATE_TERRAINS, `built_floor`, a deck, a room stacked off the land, a
   frame's room), where it is that floor. Built once per frame from heights.json and the edge table's world rows; it carries
   `water_at`, `cut_at`, `closed` through from `Ground`. `land_holds()` in Python is the one predicate (mirror of
   `GroundHeight.land_holds()`, with a parity test against the found layer's `bake.land_rooms`).
2. **Lay every course on `Support`.** In `bake/side_pieces.py: run()` the calls `sstand.stand(...)` and `sstand.lifted(...)` go; the
   course is laid on `support`. A wall of a built room stands on its floor because its pieces are inside that room's rectangle; a
   rock on a hillside stands on the hillside. Where a side's band straddles a plate's edge, the band is clipped to the owner's side of
   the line (the higher room's wall stays inside the higher room's rectangle), so no piece of a wall has half its foot on air.
3. **Delete the old paths.** `side_stand.Stood`, `stand()`, `lifted()`, `high_over()`; `Ground.rooms_flat`; `side_pieces.floored()`,
   `floors_of()`, `small_floors()` as a level source (corner posts read `Support`); the `FLOOR` argument of
   `side_checks.check_footing()`; `Piece.floor`. `side_stand.courses()` stays only as "how many courses and whose" (ownership), with
   no height in it. `side_small.Scaled` and `side_frames.flat_ground()` become thin adapters over `Support` (scale only), or go.
4. **T1 reads the support surface, built independently of the laying.** `side_pieces.verify()` builds a fresh `Support` from the
   files in the folder and checks every piece against it. The bake stops on any failure, as it claims today.
5. **The pack check** (below, test 1) runs in `tools/world_bake.py --verify` (release step 10) and in the Python gate against
   `data/world`.
6. **The game: side pieces join the placement contract.** `SideDraw` already reads the land per piece (`land.call(local.x, local.z)`
   for the dial, line 536). Add the contract probe (test 2) over built tiles. Then, as the last step of this ticket, change the
   record: z is stored as the piece's sink relative to its support, with one bit "on a floor" (schema 2 of side_pieces.bin), and
   `SideDraw` resolves y through `GroundHeight` for land pieces. After that a piece cannot leave the land whatever a later land
   stage, a hand height or a stale tile does. Steps 1-5 fix today's rooms without this; step 6's schema change makes the class
   impossible.
7. **Way-in models: the level comes from the ground at the sill.** In `ModelFooting.seat()` the branches `stood`, `INTO_FACE` and
   "on a room's floor" take `where.level` from `Placement.ground_under()` over the model's front strip (the support there), not from
   `door_floor()`; `door_floor()` and `miniature_floor()` are deleted with their callers' special cases (`on_floor` max-wrapper). The
   fallback door for a way in with no setting from the bake goes through the same seat. Bridges and piers: both ends of the model's
   long axis are read; where an end has no ground within `FOOT_LEAST`, the bake's deck-end rule (`bake/deck_ends.py`) lays the
   abutment, so the game adds no rock of its own.
8. **Frames: ground under every model's room.** `bake/frame_land.py: make()` lays kind `open` (drawn land at the room's floor) in
   place of `room` under a room that the edge table draws as a model from outside (`models`, `models_inside`), so a house in an
   instance stands on drawn ground. The paint and cover of frame land past the rooms is a separate wish (class G/J), not this ticket.
9. **Record:** an ADR "one support surface" superseding the B5 step 3-4 note in BLOCKS.md; ground-and-ways.md contract 1 extended
   to the bake ("what the bake stands on the ground reads `Support.at()`").

Order and landings: steps 1-5 in one package (one bake); step 7 and 8 in a second; step 6's schema change in a third.
Size: L in total (M + M + M). The first package alone removes the 45,000 hanging pieces.

## Contract tests

1. `tests/test_pieces_on_support.py` (Python, on any bake folder; rule, not map state): every piece of side_pieces.bin without a
   lift and not a canopy has its base within `[-bury_hi * h, +0.05]` of `Support.at()` on its ring, per frame and storey. Zero
   failures; no allowlist, no ratchet. Today: about 45,000 failures. It reads the files only, so it also runs on the user's install.
2. `tests/side_pieces_ground_smoke.gd` (game): for the tiles round a sample of rooms (the Misty block and 200 random rooms, as
   `placement_contract_smoke` does), each drawn piece's foot against `GroundField.surface().ground_y`. Folded into
   `placement_contract_smoke` once step 6 lands.
3. Architecture rule (forbids the old way across the tree): no `bake/` module but `support.py` builds a ground whose `at()` is a
   constant; `check_footing` has no level argument. Ratchet at 0.
4. `placement_contract_smoke` extended: every way-in model's sill (the base of its `FLOOR_CLIP` piece) within 0.1 of the ground at
   its front strip, for every branch of `seat()`; every bridge model's two ends on ground or on a laid abutment.
5. Frame land: under every room drawn as a model the land's kind is `open` (a property test on `frame_land.make()` with made-up rows).

## Verification on the user's rooms

- Numbers first (no pictures needed to know it worked): test 1 at zero; per room the script in the notes prints the air under
  the pieces near it. Expected 0 over 0.05 at 8442, 5925, 15690, 14677, 118834, 22650, 14631.
- Then one picture each through the verify pipeline, judged on the whole room: 8442 looking north (no rock chain in the air),
  5925 looking east over the forest (no dark boulders in the sky), 15690 (the wooden wall's foot on the ground), 86 west (the
  doorway's feet on the ground), 14677 north (the door at the foot of the face), 118834 (land under the bridge's end), 3959 north
  and 3973 south (ground under both houses).
- Census before and after: `tools/place_walls_census.py` and `tools/side_closers_census.py` classes may not rise (T0: a side whose
  course came down to the land must still close; the land's unwalkable span closes it, `side_census.gaps_of()`), every changed side
  listed.

## Covers

| Item | Room | What | By which step |
|---|---|---|---|
| REQ-35 | 8537 | a bridge whose sides look broken (sides held `bridge`; the gorge cliffs and the deck seating) | added 2026-12-02 |
| REQ-19 | 8442 Broken Trail | "strange stones flying in the air" north (the peak wish is not covered) | 1-5 |
| REQ-61 | 5925 On a Rocky Hilltop | "flying round things ... a boulder" | 1-5 |
| REQ-65 | 15690 Hidden Camp | "flying wall" | 1-5 |
| REQ-20 | 22650 On Top of the Huge Rock | the ring of rocks at the plate's rim (the peak as land: class G) | 1-5 |
| REQ-76 | 14631 In the Tree | pieces round the platform (the torn land skin: class G) | 1-5 |
| REQ-55 | 86 Marble Staircase | "entrance doorway is flying above the ground" | 7 |
| REQ-75 | 14677 A Small Knoll | "the door is a flying black square" (its height; the black is class F/J) | 7 |
| REQ-71 | 118834 On the Bank of a River | "the bridge is flying in the air" | 7 (and 1-5 for the rocks round it) |
| REQ-01 | 3959 Among the Trees | "no ground beneath the house north" | 8 |
| REQ-04 | 3973 End of the Old Street | "the building south is flying on no-terrain" | 8 |
| MAPEDIT.753 | 13325 | "walls on the west ... hanging in the air" (open) | 1-5, to confirm by test 1 |
| MAPEDIT.760 | (see record) | "What are this flying pieces??" (open) | 1-5, to confirm |
| MAPEDIT.743 | 5426 | "Its still flying up there on the 'ground' level, not in the room" (open) | 7, to confirm |
| MAPEDIT.930 | (see record) | a piece "flying in the air about 0.5m above" a way down (open) | 7, to confirm |
| MAPEDIT.329 | Fornost, a-space-in-fornost-1 | "the castle's plate floats over a hill" (open) | 8, to confirm |
| MAPEDIT.10 | 15257 Redhorn Pass | done in October; the same boulders will be back under Finding 1: re-check with test 1 | 1-5 |

The four open MAPEDITs marked "to confirm" were found by words in the backlog (`grep -i "flying|floating|in the air"` over
docs/tasks/backlog/mapedits); I did not look at their pictures. Test 1's per-room listing decides them.

## Not this class

- MAPEDIT.1150 (9175 A Hidden Cellar): the player stands 2.0 under land that is still drawn over the cellar (heights.json `stand` 5.48,
  `floor` 7.50). Cellars and ways down, class D; the user's new instruction: "Make lower room an instance then."
- MAPEDIT.1250 (117079 Prancing Pony Inn): no wall and no floor east of an indoor room: an uncovered side remainder and a missing
  floor across, class B/C (Cities' finding cities-uncovered-side-remainders.md).
- REQ-19, first half: "this peak in the west south corner is not really required": a terrain wish, class G.
- REQ-20 and REQ-76, the land itself: outdoor rooms stacked on storey 1 (`reason: stacked:9108`, `stacked:14702`) are plates, not land
  ("it is not part of terrain anymore, but it has to be"): class G, and against the user's rule "no storeys for outdoor heights".
  "The ledge flickers": class E.
- REQ-75, second half: "Rocks are too small. place them in THIS room and place a proper entrance to the north": a new request.
- REQ-55, second half: "the entrance dark slab is rounded, while above it is a slab": the dark panel's shape against the frame, class B/F.
- The tilted black and brown slabs in the sky of REQ-01 and REQ-04: stray planes, class C/E.

## Handoff / resume

Updated: 2026-12-02 (coordinator)
Commit: none (filed from the root-cause run; analyst notes storage/rootcause-2026-12-02/findings/floating.md)
Implemented: nothing yet; this record is the analyst's ticket as written.
Validation: none yet
Next action: the coordinator assigns a session; the Covers map edits point here.
Blockers / unverified: the analyst marked which backlog additions were found by title only; check them before closing any.

### Slice 2026-12-04 (wide5/blue-mountains, Worker A: steps 1-5 closed on the bake side)

- Found: steps 1-4 were already on main (98d7af384 and 392ad3baa, 2026-12-02, `Fixes: FIX.792`; this Handoff was never updated). The design
  taken differs from Solution step 1: the support is the drawn land ALONE (`bake/support.py: of_folder()`, side_pieces.Ground over height_fine,
  cuts, water); no plate is a ground of its own, because the planes stage holds a built or dug floor IN the land over its outline and a deck is
  a strip its way keeps clear. So there is no `Support` class and no `land_holds()` parity test: nothing in the bake reads a floor number as
  ground. Stood, stand(), lifted(), high_over(), courses(), floored(), floors_of(), small_floors() and check_footing()'s FLOOR are gone;
  side_small.Scaled is a scale adapter over the support.
- Step 5 (this slice): `tools/world_bake.py --verify` runs `pieces_on_support()` (tools/pieces_hang.py: every piece of the world's storey 0,
  no canopy, stands on the support or on a piece of its side that does); a hanging piece FAILS the verify, no band (a folder without
  side_pieces.bin is noted, not failed). Today's data/world (store of 2026-12-04): 0 of 546,008 pieces hang, so no warn period was needed.
  The Python gate already holds the same rule on data/world (tests/test_pieces_on_support.py).
- Contract test 3 (this slice): tests/test_support_surface.py forbids across bake/ an `at()` that answers np.full (a constant ground), the
  old level functions, a level argument of check_footing(), and any read of `rooms_flat`; facts row `ground.under_point` now owned by
  `bake/support.py:of_folder`, drawn check tools/pieces_hang.py, a forbid on `rooms_flat` with side_frames.py as its one known copy.
- Next action for the Cities files (their session; each a small change, none breaks today):
  - bake/side_frames.py `flat_ground()`: delete `ground.rooms_flat = True` (line ~119; nothing reads it); then take side_frames.py off the
    `known` list of the `rooms_flat` forbid in docs/contracts/facts.json (tools/facts.py check says so once the line is gone).
  - bake/side_pieces.py: `gnd = ground` (run(), line ~1061) is a leftover alias: use `ground` directly; the comments at lines ~1061 and ~1597
    still say "or a drawn floor inside its rectangle": the support is the drawn land alone (bake/support.py docstring).
  - bake/side_small.py: nothing to change for steps 1-5 (Scaled reads the support only).
- Left for later slices: the pack check covers the world frame's storey 0 only; frames (side_frames.flat_ground(): each room's floor spread
  SPREAD points past its rect, then the frame land) are not read by pieces_hang.py yet; that joins step 8 (frame land under every model's
  room). Steps 6 (schema 2, SideDraw on GroundHeight), 7 (way-in seats from the ground at the sill) and 8 are untouched.

### Step 7 measured, not built (2026-12-10, Bug Fixes session)

Census before the change (a print in ModelFooting.seat() of every stood, set-in or INTO_FACE model, driven by
placement_contract_smoke --random=300 on main's world: 319 models): the level door_floor() gives against the land under the model's
front strip (1 m deep, the sill). Stood fronts (129) and set-in mouths (99) sit at the lowest sill ground (median 0.00); the other
INTO_FACE seats (91) at a median 0.08 over it, the rest of the spread being the slope along the sill. Off the sill by more than
0.3 over or 0.5 under: only way heads standing at the upper storey on purpose (shafts 4.22, stairs 4.30), two bake-stood fronts
(18265's house in Rohan over a 2.6 dip under its front, 12861's stone dwelling with the land 1.0 to 2.1 over its front: the bake's
building_fronts land, step 8's side) and two free pieces floating 0.4 to 0.9 (111768's thicket, 120492's hornet nest). So door_floor()
is not a free number in practice: replacing it by the sill ground would move nearly nothing and touch every hand-tuned branch of
seat(). Not done; the four outliers are their own small tickets if the user sees them.

## Requests of 2026-12-01 held here (verbatim; filed 2026-12-02)

The user's own requests from their install, analysed in the root-cause run and taken off the requests Worker once held by this
ticket (the user, 2026-12-02: "If the tickets have either mapedit OR fix ticket filed, then they may be removed"). The picture of
each is kept at <keep>/finds/request-pictures/<request id>.webp.

- REQ-01, request 787be135079efb34d796ddf97bc0105e, 2026-12-01 20:32, room Among the Trees (3959): "no ground beneeth the house north. Somehow terrain is again broken. Fable to review it!"; picture <keep>/finds/request-pictures/787be135079efb34d796ddf97bc0105e.webp.
- REQ-04, request 0190f8dfcc8777abc10868bf137c40ee, 2026-12-01 20:34, room End of the Old Street (3973): "the building south is flying on no-terrain. Fable!"; picture <keep>/finds/request-pictures/0190f8dfcc8777abc10868bf137c40ee.webp.
- REQ-35, request b4981d99bed3963542ce15186aa656dd, 2026-12-01 21:26, room A Creaking Bridge (8537): "The sides are completelly broken. FABLE IT"; picture <keep>/finds/request-pictures/b4981d99bed3963542ce15186aa656dd.webp. New to this ticket: a bridge whose sides look broken (sides held `bridge`; the gorge cliffs and the deck seating).
- REQ-61, request ba029f6b953b278ba7d34a029229437c, 2026-12-01 22:10, room On a Rocky Hilltop (5925): "What are this flying round things? pointing mouse at them states a boulder"; picture <keep>/finds/request-pictures/ba029f6b953b278ba7d34a029229437c.webp.
- REQ-65, request 8405e673061d5d74f6cd5a8f7bc6b7f7, 2026-12-01 22:18, room Hidden Camp (15690): "WTF is this flying wall? How does it happen? Why?"; picture <keep>/finds/request-pictures/8405e673061d5d74f6cd5a8f7bc6b7f7.webp.
- REQ-71, request d5d929b138e336f36bcb7cf281efa9d1, 2026-12-01 22:26, room On the Bank of a River (118834): "The bridge is flying in the air. put some ground below its contact with the room!"; picture <keep>/finds/request-pictures/d5d929b138e336f36bcb7cf281efa9d1.webp.

## Covers (2026-12-02)

Open P1 fixes that are cases of this ticket (each carries `covered_by: "FIX.792"`); its proof checks each one's acceptance:

- FIX.596: Verifier red: Ground and heights disagree: room_ground() against resolve(), piers off the grid, water floors, 

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (392ad3baac 2026-12-02 FIX.792: nothing laid hangs: the support is the drawn land alone; ever); not re-verified by picture.
