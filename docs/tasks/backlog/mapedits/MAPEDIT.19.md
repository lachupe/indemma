---
id: "MAPEDIT.19"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.19"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "696-761"
closed: "2026-10-24"
---

# MAPEDIT.19 The Grey Mountains: the block east of 7645, the climb 7649 - 7646, the peak 116257

## Current triage

Grey Mountains A/B and climb/shift baked 2026-10-09; C summit relocation remains unimplemented (FEAT.15(d)).

Evidence: ["TODO.md:696 (live snapshot 2026-10-12)"]

## Acceptance and validation

Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 696–761

- **MAPEDIT.19 The Grey Mountains: the block east of 7645, the climb 7649 - 7646, the peak 116257** *the user,
  2026-10-08, with two screenshots*: (A) at Grey Mountains 7645: "This is a very strange abrupt block on the eastern
  side." (B) at Foothills 7649: "I am not sure if it was fixed, but 7649 doesn't have to be that high. Also the water
  room 1s may be lower, aligned with the river. The rooms 1w and then both exits up could on the other hand also
  demonstrate a stronger decrease. May be this whole ansemble togther with 7646 could be more compact, if needed. But
  the exits down should form a real ladder." (C) "116257 Nothing changes about this peak being at the wrong place.
  Why?" **INVESTIGATED 2026-10-08, NOTHING APPLIED** (the user the same day: place readings first, hand edits of the
  map after). The proposal, the measured result and the pictures: `archive: tasks/grey-mountains/PROPOSAL.md (git tag docs-archive-2026-10-21)`,
  `proposed-sides.json`; before pictures `/home/aza/mume/captures-2026-10-08/grey-mountains/`.
  Built 2026-10-08/09 (branches grey-mountains, grey-mountains-bake 7e7bbfa5): A, B and the climb baked and the trail shift done; the investigation, the proposal, the readings' intake and the bake history are in docs/history/todo-done-2026-10.md.
  - *A trap for whoever reads the block again (the tool refuses it since 2026-10-08):* `tools/relief_read.py` works out its `ring` (the 255 rooms outside
    the block it stands, Eoghha's hills) against the shipped land, `--world`. Run on today's land, which already is
    the reading's, the ring comes out empty and a bake of that output throws 190 rooms of the Ettenmoors up by as
    much as 39 (measured). The reading must be given the land WITHOUT the block: a scratch bake with
    `--areas=<every applied area but misty-block>` as `--world`; then an unchanged re-read gives the shipped ring
    and moves 13 rooms by 0.1 to 2.4 (the spaces list changed since).
  - *The readings' intake, built 2026-10-08 (branch grey-mountains; archive: tasks/grey-mountains/READINGS-INTAKE.md (git tag docs-archive-2026-10-21)):*
    `tools/relief_reading_sides.py` turns the room readings' stated rises into sides for `tools/relief_read.py
    --sides` (a generated file, apart from the hand's), and relief_read now refuses a land baked with the area (the
    trap below). In the block: 387 sides. A scratch re-read with them supplies four of the seven sides above (the
    foothill under 7648, the ways up in their order) and leaves 7645 where it is: its sentence was read as the
    room's `elevation`, its east way only by context. Turned on for the whole block it moves 874 rooms, leaves 27
    sides unmet and tears 12 walked exits: a new reading of the block to judge, not applied. Every room of the area
    has a room reading; 45 read places hold 579 of its 1,526 rooms; the 919 open-country rooms are in no place.
  - *The trail west of the Dark Tower* is MAPEDIT.16 item 6. THE PLAN is the user's of 2026-10-08 (quoted in
    BRUINEN-SHIFT.md, with his bounds of the same day): 112 rooms and five places one cell west; 7625, 7626, 7627 in
    a row east of 7624; a made trail north to 7628, which stays. Checked: 7627 still lands on the stream's room 7695
    at (408,-58): one question for the user there. Earlier notes: the user's words of 2026-10-08 and the measured set
    (98 rooms, nine exits across the cut, one question) are in archive: tasks/grey-mountains/BRUINEN-SHIFT.md (git tag docs-archive-2026-10-21). The
    area's open items in the order to do them: archive: tasks/grey-mountains/NOC-OPEN-WORK.md (git tag docs-archive-2026-10-21).
  - *C, the peak:* At the Top 116257 (mume:2780839) stands at MMapper's cell (443,-48) at 143.8, with the two rooms
    of the climb under it at (443,-49) 133.9 and (443,-50) 120.1, two cells west of the climb's foot, Dangerous Climb
    8264 at (445,-51) 106.3. The request to stand them "on 8264's cell and the two empty cells east of it" is FEAT.15
    (d), filed 2026-10-07 and never started: no layer has a line for any of the four rooms but the reading's own two
    `climb` ledges and scales. So nothing changed because nothing was written. And a hand `position` alone would not
    do it: the summit is in the baked height field at those three cells (the relief reading's heights; the cells
    east of the foot stand at 107.4 and 102.5), so moved rooms would stand low on the old land and the empty peak
    would stay where it is. It needs, in this order: the three rooms' positions (hand lines, or B.3's grown layout,
    whose GROWN-0 moved 116255 three cells east), a re-read of the block on those positions (the trap above), and a
    bake. The mountains fixes of 2026-10-08 (FIX.100, 114, 115) are elsewhere and touched none of it.
  - **The bake, tried on the ThinkPad 2026-10-09** (branch `grey-mountains-bake`, 7e7bbfa5; archive: tasks/grey-mountains/TASK.md (git tag docs-archive-2026-10-21),
    "ThinkPad session notes"): the climb and the trail shift baked clean (7645 74.2, 7646 92.5, 7647 89.0, 7648 85.5,
    7649 82.0, the ford 79.7; no room outside the block moves against main rebaked), not landed: main's land is stale
    (the Great Gates 07a798e7, Durin's peak 30446b51, the perches and Moria's slopes landed after the last bake
    7a8b0ee0), so any bake moves land outside the block, and on the rebaked land the Gates' terrace (-0.58 over the
    Threshold: redhorn_pass_smoke, ledge_smoke) and 38006 by Zirakzigil (15.7 over its land: world_surface_smoke) come
    out wrong. **The user, 2026-10-09: one bake for all** — the next bake takes main's unbaked landings with the climb
    and the shift, fixes the terrace and 38006 so the three tests pass, and lists with pictures every place outside
    the block that moves.
    - Open questions: the Great Gates' land as docs/great-gates.md has it does not work in the bake (a compass exit
      between mountain rooms is capped at 4.6, so "terrace 7 over the Threshold" came out 3.0; the drops beside the
      terrace barely move, the cells are rooms'; nothing raises land for the cliff west of it; tried lines in
      storage/scratch-bake/gates-trial/gates-land.patch): new bake code, or another design?
      **The user, 2026-10-09: "Bake everything together, may be including the height change work".** So the one bake
      takes, besides main's unbaked landings, the climb and the shift: the Gates' land with the bake code it needs (a
      hand-listed exit may use the climb limit; a hand-listed raise of land for the cliff west of the terrace), and
      FIX.125's height work: P4 (readings_climbs layer, aaff4442), P1 (rule ledges in the solver, 61634826, with
      ledge_smoke reworked) and P3 (world_bake.py consuming relief pairs by the exit's direction). The coordinator
      finishes and lands it (the user, through "Open area room heights": "Ask coordinator to fix this and get it on
      main").
  - **A, B and the climb done** (grey-mountains-bake, landed 2026-10-09): 7645 74.2, 7646 92.5, 7647 89.0, 7648 85.5, 7649 82.0 (was 93.7), the
    ford 79.7. Open: C, the peak at 116257. Pictures (off screen):
    /home/db/mume/storage/captures-2026-10-09/grey-mountains-bake/ (climb-from-south, climb-from-7645, gates-terrace,
    gates-from-road, bluff-7027-over-7051). The Gates' land as docs/great-gates.md has it is done but the cliff west of
    the terrace, which is the gate model's job (the user: "Leave it to the model"; the land there is walked rooms at
    about 71): add rock and a cliff over the gate to the model.

## Handoff

### 2026-10-15 night-mapedits (batch night/mapedits: MAPEDIT.29, 23, 7, 18, 11, 6, 13, 19, 10)

State: open. Skipped in this batch: A, B and the climb are baked and landed (2026-10-09). C, the peak At the Top (116257,
mume:2780839, at 443,-48) with its climb rooms (443,-49), (443,-50), wants to stand on Dangerous Climb 8264's cell
(445,-51) and the two empty cells east: hand positions for the three rooms alone would leave them low on the old land
with the empty summit where it is (the relief reading's heights are baked into those cells). It needs, in order: the
positions, a re-read of the block on them without the block in --world (the trap in this record), and a bake: FEAT.15
(d), its own scope.

### 2026-10-15 bake-mapedits (batch bake-mapedits: MAPEDIT.8, 9, 10, 11, 19, 23, 27, with MAPEDIT.16/18's land parts and LEGACY-the-redhorn-pass-and-the-great-gates; branch worktree-agent-a912028c11e0dbb07)

The one combined land bake (tools/world_bake.py into data/world, the user's approval of 2026-10-15), then tools/found_refresh.sh (found.json byte for byte as it was: nothing to refresh). Bake log, movers and scratch bakes: /home/aza/mume/storage/scratch-bake/bake-mapedits-2026-10-15/ (movers-tickets.txt: the rooms these inputs move; movers-drift.txt: what main's unbaked found footprints since 2026-10-11 move). Pictures (off-screen, xvfb-run, Forward+, shipped layers): /home/aza/mume/captures-2026-10-15/bake/<view>-before.png / -after.png.

State: needs-decision (C only; A and B were done 2026-10-09). Not in this bake (adviser's advice, agreed): the
four rooms do not map one-to-one onto the three cells, and the Misty block's re-read (reproduce.sh, relief.json for the
whole block) would mix causes in a bake already carrying main's drift. Question for the user, with the options: At the
Top (116257) and its climb (116255, 116256) are to stand on Dangerous Climb's cell (445,-51) and the two empty cells
east. (A) along the ridge: 116255 at (446,-51), 116256 at (447,-51), the top stacked over 116256 at the east end;
(B, recommended) the peak in the middle: 116255 and 116256 stacked as the way up over 8264's cell, the top at
(446,-51), (447,-51) the steeper far side ("the other side seems even steeper"). The heights then come from the re-read
of Pandora's relief, its own bake. Pictures of today's place: MAPEDIT.19-8264-wide, -from-north (before/after: the
drift of this bake moves nothing there).

### 2026-10-16 bake-mapedits, round 2 (the user's answers of 2026-10-15; same branch, one combined bake)

After merging main (aaccd26c4) into the branch; the bake into data/world and tools/found_refresh.sh as the integrator's delegate (restamp: the same land). Pictures off-screen (xvfb-run, Forward+, shipped layers) in /home/aza/mume/captures-2026-10-15/bake/.

The user's answer: layout B, the peak in the middle (116255 and 116256 the way up over 8264's cell, At the Top
116257 at (446,-51), (447,-51) the steeper far side), then the Misty block re-read for its heights. Tried twice, both
re-read and baked, neither shipped (the shipped land and layers are as before for these rooms):
- literally, 116255 and 116256 as storeys 1 and 2 over 8264: the re-read stood the top at 120.7 only, and the two rooms
  were drawn as a pole and a slab in the air with arrows between the rooms (MAPEDIT.19-8264-*-stacked-tried.png);
- (adviser consulted) the way up inside 8264's cell on the ground: 8264 the north half, 116255 the south-west and 116256
  the south-east quarter, the top at (446,-51), with tools/relief_read.py taking rooms that share a cell's sides as
  side by side for their ledges: the re-read gave a real peak (8264 106.7, 116255 120.5, 116256 129.1, the top 142.9,
  24 over the trail south; MAPEDIT.19-8264-*-quarters-tried.png, -116257-top-eyes-quarters-tried.png), but the client
  reads the land a cell at a time (MapLayout.settle_surface(), land_at(cell)): the three rooms in one cell stand on one
  land, so it raises 116255 and 116256 by storeys over it again (pandora_areas_smoke: "upper room raised over its lower
  by 9.20 / 8.50"), figures stand 0.2 off the ground in 8264, and a dark gap shows under the ledges from the west.
Blocked on: the client standing a room a hand sized into part of a cell on the land under its own rectangle (a land
sampler by rectangle, MapLayout.settle_surface() and what reads land_at()); then the quarters layout ships as tried
(spec and layers kept in storage/scratch-bake/bake-mapedits-2026-10-15/peak-attempt/, block2-block4/ the re-read runs).
Side effect to remember for that run: Lost in a Blizzard (patch:mume:778446) turns into a two-cell miniature on the
cell 116257 leaves (443,-48), with an arrow; a hand entry (display portal, footprint one cell north of 8640) holds it.

### 2026-10-16 coordinator

C unchanged on main and on the bake branch (worktree-agent-a912028c11e0dbb07). The user, 2026-10-16, names the same case
at Path among the Mountains 8501 (MAPEDIT.35: its peak 8560 and 8559 into the empty cell west of it): bake C and
MAPEDIT.35 together.

**2026-10-24 audit:** done another way by MAPEDIT.53 (8264/116255 cell halves, 116256 a whole cell, 116257 alone).
