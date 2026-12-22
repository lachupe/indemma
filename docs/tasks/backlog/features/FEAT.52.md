---
id: "FEAT.52"
kind: "feature"
status: "superseded"
priority: "P1"
area: "feature"
legacy_id: "FEAT.52"
owner: "unassigned"
closed: "2026-10-24"
---

# FEAT.52 — Misty block land rework: peaks on rising land, slopes not cell-line ramps
## Goal and scope

The user, 2026-10-16, on the Misty Mountains (NOC) block after the day's bakes: "Fix the heights! Check the land, may be
rework the land." On the proposal (land rises to the peaks; moderate steps drawn as slopes): "Ok, lets try. May be it
should be height dependent." DESIGN RECORD; nothing built yet. Block only (MMapper box x 430-470, y -75..-40; the relief
reading covers only `misty-block`).

Evidence: the coordinator's audit (/home/aza/mume/storage/noc-shift/height_audit.py over census_r3.json): 155 plain
compass ways ('touch') join rooms more than a storey (4.6) apart, 78 with no climb/cliff word in either text.

### Causes found (2026-10-16)

- **Not the client's raised rooms.** The pairs have `elevation_of` 0 (e.g. On Top of a Mountain 8314; Mountain Peak 8231);
  LayoutLand.raised_rooms() (src/map/layout_land.gd:1132; golden tests/golden/raised_rooms.json: 1379 raised, 118
  more_than_7, map-wide) is the MapElevation word solve and is NOT the cause here. Both A and B are in the LAND.
- **A, the 13.8 steps** = relief_read PARAMS `ledge_max` (tools/relief_read.py:48). In read_area() (relief_read.py
  ~1806-1829) an exit "explained" as `the way onto a peak` (text p >= peak_p 0.9 entered from a lower class) or
  `valley beside height` (texts' classes differ by class_jump 0.4) gets cap ledge_max instead of graph.limit()
  (rough_step_max 4.6 between mountain rooms, :804-815); the peak's target drives the step to the cap. relief.json: 144
  climbs, 34 "valley beside height", 6 "the way onto a peak", ~17 at 13.8.
- **B, ramps on the cell line.** data/world/bake.json texels_per_room 2: a 16-unit cell is 2x2 texels, and
  relief_land() (tools/world_bake.py:2433) HOLDS every room texel at the room's level (the membrane's fixed seeds).
  The shader interpolates between texel middles, so the whole step between two joined rooms lies in the 8 units
  straddling the cell line: flat half-cell plates and a straight ramp (6 over 8 = 37 deg, A's 13.8 over 8 = 60 deg),
  which world_terrain.gdshader paints as rock/rock face (:260-300). The client agrees it is joined ground: across()
  (src/world/map_elevation.gd:361) gives no face for a joined side and controls() lays a bilinear surface through
  the cell centres; only the baked land disagrees.

### Design (adviser-reviewed)

1. **A, bake-time (relief_read.py).** `the way onto a peak` and `valley beside height` cap at climb_max 6.9, not
   ledge_max, unless a text says cliff/steep along that exit (those keep ledge_max and become scarps with a wandering
   lip via the existing scarp rule, scarp_least 16 - never a pillar on the cell line). The peak's joined neighbours
   get a SOFT target lift (~+3.5, falling off over 1-2 cells) rather than hard bounds; the solve settles; the reading's
   summit cue beside the peak (raise_summits()/place_cues()) carries the remaining height off-room, so the land rises
   to the peak. The room keeps no block raise (it has none today).
2. **B, bake-time "tilted plates" (world_bake.py relief_land()).** A room's 4 held texels take the bilinear surface
   through the cell centres (the client's controls() surface), per eased pair, symmetric for both rooms; an unjoined or
   missing neighbour counts as L; a corner texel uses N_e + N_n - L unless the diagonal room is joined to both sides;
   never pull height across a cliff side. Mean preserved for settle_surface() (map_layout.gd:814, the 4-texel mean):
   per-cell offset = -Laplacian/8 (closed form), clamped to |2|, or solved at the nodes c = L + Lap(c)/8 by Jacobi.
   2 texels per cell suffices (the cross-line span is one linear piece); no move to 4.
3. **Height-dependent rule S** (the largest step eased as slope; above it the plate edge stays and the scarp rule
   draws a wandering face): MOUNTAINS: S = 6.9 + 4.6 * smoothstep(0.6, 0.9, p) (p = the reading's band between floor
   and summit), rising above 8 only where h >= rock_line - 15 (80); all other terrain S = 6.9. Any STEP_WORDS
   `cliff` word, a ledge or a climb keeps the edge. Diagonals are sqrt 2 steeper: 6.9 gives ~31 deg (under the
   ~35 deg rock threshold: scree/grass), 11.5 ~45 deg (rock, near summits only - right).

Adviser (Opus, max effort, 2026-10-16): design sound; 2 texels enough; tie S to the band p, not raw altitude (altitude
is the reading's output and A changes it); do not split the peak excess with hard bounds (cascades into new B pairs or
an infeasible solve); cheapest probe first: relax plate texels by one texel for eased pairs; one golden refresh after
steps 2-3, not per step.

## Acceptance

- In the block, no plain compass way without a cliff/climb word draws a step steeper than ~31 deg across the cell
  line; audit rerun: 'UNSAID' rows over 4.6 fall from 78 to the steps S allows, none at 13.8.
- Peaks named in A stand on land that rises over 1-2 cells round them; no pillar, no face on a cell line.
- Cell mean minus room level within 0.05; land-to-room-mesh gap at cell lines within 2 (new smoke assertion).
- Rooms with cliff words keep a face, its lip wandering.

## Validation

Block rebake via docs/tasks/misty-block-ship/reproduce.sh (deleted: git log --diff-filter=D -- docs/tasks/misty-block-ship/reproduce.sh) --scratch=... (from a worktree); height_audit.py on a fresh
arrow_census dump; tools/quick_gate.sh elevation_smoke world_surface_smoke found_fresh_smoke pandora_areas_smoke
redhorn_pass_smoke way_placement_smoke local_spaces_smoke seat_vertical_smoke (the set the block's earlier rounds
moved); the user looks in game.

## Plan (each step lands alone)

| Step | What | Files | Goldens/data that change | Cost |
|---|---|---|---|---|
| 0 | Probe (scratch, not landed): relax plate texels by one texel for eased pairs; audit only | world_bake.py (scratch) | none | ~1%, 30-45 min |
| 1 | A in relief_read + rebake | tools/relief_read.py, data/world/relief.json, relief_climbs/relief_scale overlays, height/classes/ground.bin, world.json, terrain_facts.json | smokes naming block heights (pandora_case_noc, redhorn_pass, found_fresh) | ~4%, 1.5-2 h |
| 2 | B tilted plates, S = 6.9 constant | tools/world_bake.py (+ its self-test), bake.json option, baked bins, a smoke assertion | land bins; world_surface/elevation smokes | ~6%, 2.5-3 h |
| 3 | S(p, h) tuning + one golden refresh | bake.json numbers, goldens | as step 2 | ~3%, 1-1.5 h |

Total ~14% of a large budget, ~6 h wall (rebakes dominate). The user looks after: step 1 - the A peaks (8314, 8250,
8231, Edge of the Plateau) rise on their land; step 2 - the trails' slopes (e.g. Bend in the Trail 109561 / 8280) run
as ground, no rock band on the cell line; step 3 - high ground steeper and rockier than low ground.

## Decisions and evidence

- Bake-time only; no client drawing change (the client already treats these sides as joined slopes).
- Audit inputs: /home/aza/mume/storage/noc-shift/census_r3.json, height_audit.py.

- Superseded 2026-10-24: the height-field rework (FEAT.55) and the mountain bake rounds (FEAT.95 and before) replaced this block-only land rework.

## Handoff / resume

Updated: 2026-10-16 18:20 (Europe)
Commit: branch land-rework (A+B code 0258dc416's parent; bake 9c1900200; goldens c4c3d0668, 490f33ae0)
Implemented: A (tools/relief_read.py SOFT_LEDGES, ledge_most(), peak_lifts(); PARAMS soft_ledge_max 6.9, peak_lift 3.5,
peak_lift_reach 2) and B (tools/world_bake.py tilted_plates(), bake.json misty-block tilt_plates; bridges and their banks
keep their plates); the block rebaked with MAPEDIT.45 round 4 merged. 591 rooms tilted across 613 sides.
Validation: audit (plain ways > a storey) 166/83 unsaid -> 137/65; 13.8 steps 8 -> 2; FIX.232 proud 128 -> 127, buried
93 -> 95. Smokes green but world_surface_smoke (the Sloping Bridge's bank 8199 under its deck, red without A and without
B: MAPEDIT.45 round 4), pandora_areas moria (known), test_place_reading (main's farmhouse patch 8784039, shown by the
found refresh). Logs /home/aza/mume/storage/scratch-bake/land-rework.
Next action: none.
Blockers / unverified: the user's look in game.
Proposed TODO / changelog text: FEAT.52 A+B: the Misty block's peaks no longer stand on 13.8 pillars; joined steps up to
6.9 drawn as sloping land, not ramps on the cell line.
