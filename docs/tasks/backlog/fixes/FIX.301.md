---
id: "FIX.301"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.301"
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.301 — Rock runs beside an obvious natural fall: the land closes the side
## Goal and scope

The user at 8175 A Steep Slope, 2026-10-26: "There may be a natural fall, natural rock drop. I very often see that we
underutilize this terrain trick." Then, when the narrow rule was approved: "However, the drop must be obvious."

`RoomBorders.rim_steps()` (`src/runtime/rooms/room_borders.gd`) adds two readings to today's, which reads 5 in and 8 across at
steepness 1.0, stepping by more than `close_step()`. Both new readings count only where the land steps by `TALL_STEP`
(a storey, 4.6) or more:

- **No room across** (`across_free()`): the land is read the whole cell across (`RIM_ACROSS_FREE` 16). The fall must begin
  within `FREE_BEGIN` 5 of the line (`steep_part()`'s `begin`). A fall behind a shelf is not seen from the room.
- **Any side:** the profile to 8 across, read at `TALL_SLOPE` 0.5. This catches the bake's long falls, such as 8175 west's
  9.8 units at 0.66.

A step under a storey keeps today's reading, so walkable slopes such as 7649 east (MAPEDIT.111-117) keep their barrier.
The study and the before census: [rim-reach-2026-10-26.md](../../map-analysis/rim-reach-2026-10-26.md).

## Acceptance

- Each side the land closes this way carries no rock, lip, cairns or unnamed-wall line, at most a few rim stones.
- Each kept side still carries its line: a step under a storey; a fall that begins past 5 units across where no room is
  across; a fall past 8 units where a room is across.
- Openings, scree and named walls are untouched.

## Validation

- `tests/rim_rule_smoke.gd` covers both readings and the obvious-drop floor (reach, tall, obvious): 1,219 checks.
- `tools/quick_gate.sh rim_rule_smoke borders_smoke barrier_rocks_smoke face_dressing_smoke`: PASSED on the Arch
  desktop.
- Census, `tools/rim_reach_census.gd`, map-wide: before at d71fbf52c, after on this branch. Files on the Arch desktop:
  `~/mume/storage/tmp/rim-reach/{before,after}.txt`.
- Captures, off-screen, angled, before and after: `~/mume/storage/tmp/rim-reach/{before,after}/`.

## Decisions and evidence

- **Census.** Runs on closed sides went from 4,165 to 4,079. The rule-read sides beside a step of the close step went
  from 1,371 to 1,289: **82 sides cleared, none gained.**
  - Rooms across: 54 have none, 28 have one.
  - Terrain: mountains 40, hills 27, field 11, water 3, forest 1.
  - Runs: rocks 37, lip 25, cairns 12, unnamed walls 8.
  - Where the fall starts: 52 inside the room, 16 at 0–4 across, 7 at 4–8, 7 past 8.
  - The study's first estimate was 154. The "obvious" floor (a storey, and a free side's fall begun within 5) took out
    the rest.
- **Captures.** In each one the land itself plainly closes the side:
  - 7436 east: the rise to the mountain stands bare, with one rim stone.
  - 16353 south: a ridge edge.
  - 16160 south: a hill rise.
  - 8666 west keeps its boulders: its fall starts 10 units out behind a snow shelf. That was the case that showed a
    plain 16-unit reach is not obvious.
  - 8175 west and 8580 west look the same before and after in the window build: no lip is visible there in either.
    Built alone, as the census builds rooms, 8175 west's 12-piece lip is gone.
- **Face dressing.** At 8099 east, which the change closes, the bake's face dressing (`FaceDressing.dress()`, which every
  rim-closed side gets) lays a flat brown slab and dark tufts on a rising slope. That code is unchanged, but this change
  brings it to more sides.

## Handoff / resume

Updated: 2026-10-26 (local)
Commit: study/rim-reach (see the branch tip)
Implemented: `rim_steps()` / `rim_rule(…, free)`, `across_free()`, `steep_part(…, slope, begin)`; the smoke; the census
probe.
Validation: the gate passed (7 of 7) on the Arch desktop; census and captures as above.
Next action: the user looks at the before/after captures, the coordinator lands.
Blockers / unverified: the face dressing slab at 8099 east and its like on other newly closed sides. The 8 unnamed walls
the rule now takes off fields (18525 south, 113998 west, 7533 south and others) are not checked by eye.
Proposed TODO / changelog text: Rock lines leave sides where the land plainly falls or rises a storey or more (82 sides,
8175 A Steep Slope among them); a fall behind a shelf, or under a storey, keeps its rocks.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 8175 A Steep Slope: the west side, where the land falls away, still carries a run of white blocky rocks and boulders along the drop (play-north, play-south, close), so the natural fall is not left open and obvious; the room's floor is also cluttered with many boulders.

Look at: 8175 west side: the line of white rock blocks along the fall

Pictures:
- <storage>/ticket-shots/2026-11-22-b1/FIX.301/8175-play-north.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.301/8175-play-south.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.301/8175-overview.png
- <storage>/ticket-shots/2026-11-22-b1/FIX.301/8175-close.png

Capture rooms: 8175, 7649, 7436

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: the 8175 pictures show steep grey rock and boulders round a slope with a river beyond, but from this height I cannot tell which sides of 8175 carry a rock line and where the land plainly falls; the player is not clearly seen. Failed once before.

Look at: 8175 A Steep Slope west side: no rock line where the land falls a storey (9.8 at 0.66), and 7649 east still keeps its barrier.

Pictures:

## Closed (2026-12-17)

Already done on main. The rule (RoomBorders.rim_rule(), rim_steps(), across_free(); tests/rim_rule_smoke.gd's `tall`, `reach` and
`obvious` cases) is on main unchanged. Measured on main's shipped world with tools/rim_rocks_census.gd (--rooms=8175,7649, the
rooms built as the game builds them):
- 8175 west: no border piece at all (0 barrier pieces, no Barrier<side> node, no face dressing), so no rock, lip, cairns or wall
  line; the side is not "lined" (0 of 1 drop-high sides). What stands in the rim band is the room's own terrain dressing, five
  pieces (rocks_large 1, head_stone_b 2, boulder 2), scattered, not a run. The 2026-11-22 verifier's "white blocky rocks along
  the drop" and "floor cluttered with boulders" are that dressing; the 12-01 verifier was unsure from the height. If the dressing
  itself is too much there, that is a terrain-dressing ticket, not this rule.
- 7649 east: closed by the land's face now (steps 4.8, 2.1, 4.7, 5.6, 5.2 across it: the land there was lowered by later bakes
  to a storey), with two terrain pieces. Whether 7649 east should read as a walkable slope again is MAPEDIT.111's (open).
A first-person picture of 8175 looking west would confirm the look; it is verification, not a fix left here.
