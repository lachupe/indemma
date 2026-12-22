---
id: "FIX.303"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.303"
owner: "unassigned"
closed: "2026-10-28"
---

# FIX.303 — World bake: the Arda warp fitted to hand-moved rooms (one moved room re-shapes the land map-wide)
## Goal and scope

A small hand edit gives a small, local height change. Found at MAPEDIT.140: moving the piece 119153-119162
beside 15235 (119159 Slopes of Caradhras 382,-138 -> 376,-143) raised Hollin and the western Redhorn road by
about 7 (15269 over 15270, `redhorn_pass_smoke`), dropped the Ancient Broken Road caves by up to 35 and moved
rivers by the Bruinen, 400 cells away. Owned paths: bake/warp.py, bake/spaces.py (mmapper_cells),
tools/world_bake.py (fit_stage), tools/relief_read.py (bake_heightmap), data/world/bake.json `named`.

## Acceptance

- The warp (fit_warp(): named places, river and road curve points, coast) is fitted to MMapper's own cells;
  no hand position changes it.
- Every named place of the fit stands for the place it names (audit below).
- The MAPEDIT.140 piece move changes heights near the piece only.

## Validation

- tests/test_warp_mmapper_cells.py (arch: OK).
- Trial release bakes on arch, caradhras branch bed9e8bd1, ~/mume/storage/warpfix/{o,f,g,h}{0,1}
  (o old code, f mmapper_cells only, g + Caradhras on its summit's cell, h + the whole audit;
  0 without, 1 with the MAPEDIT.140 piece; inputs/ holds the move's layout_hand, found and spec);
  `python3 compare.py A B` there.

## Decisions and evidence

Mechanism. bake.json `named` "Caradhras" was the single room 119159 (kind area), and read_stage applied the
hand positions (apply_positions) before fit_stage fitted the thin-plate warp of ME-DEM to MUME's cells. The
warp is global: fit_warp() on the real map with only 119159 moved shifts the warp 2.3 km at Hollin 15104,
1.1 km at 15269 and 5.6 km at Dark Stream 118959. Every room's prior (prior_of(): ME-DEM through the warp)
changes on steep mountain ground; the curve points the fit picks per pass (40/25/15/10 km reach, a 3-cell
thinning, at most 260) change with it, so rivers far away move too. The reading pass's extra round and the
story's ~55 other inequalities between the passing and failing bakes are downstream of the prior, not causes.

Fix. mmapper_cells(rooms) hands fit_warp the rooms on their `mmapper` cell.

The bug before and after (inputs2: the MAPEDIT.140 piece with 119159 a moved room at 376,-143, found refreshed):
| | rooms over 0.5 | over 5 | over 0.5 beyond 100 cells | 15104 | 15269 / 15270 | 118959 |
|---|---|---|---|---|---|---|
| old code, o0 -> o2 | 2154 | 308 | 143 | 64.3 -> 71.1 | 124.9 -> 131.9 / 128.6 -> 127.2 (broken) | 91.1 -> 57.2 |
| fixed, h0 -> h2 | 78 | 10 | 0 | 66.2 -> 66.3 | 122.2 / 126.3 (held) | 48.1 -> 48.1 |
(o1/f1 used the Caradhras session's workaround, 119159 a one-room miniature; f0 -> f1: 41 rooms over 0.5.)

Audit of the 29 named places against ME-GIS Combined_Placenames (the user, 2026-10-27: "Slopes tried to peak
is not correct ... check other points. Exactly for correctness"):
- Caradhras: was the slope room 119159; now {"summit": "LH.3"}, the hand summit's cell read from
  land_hand.json (with_summit_cells()), 119159 only where land_hand has no LH.3 (the Caradhras session's ask:
  the anchor follows the summit while it is still being placed).
- Bywater: room_name took 2477 (by the Pool, 165,-77) and 2478 (Bywater Road, 165,-64), pinned between them
  (kind point); now 2478: Arda's Bywater is 7.7 km east of Hobbiton, as 2478 is 6 east of 2432.
- Fords of Isen: room_name took 18274 (a ford of the Road to Isengard, 337,-251) and 18816 (336,-259);
  now 18816 beside the Eyot in the Isen 18815.
- Old Ford: 8817 West of the Old Ford -> 8816 Old Ford.
- Kept: the rest. Loose but sound: Bree (Bree-hill; the town is a local space), Fornost (before its gates),
  the seven area centroids (kind area). Arda's targets are label positions, not surveyed points.

The pin's one-time shift (f0 -> g0): 2352 rooms over 0.5, 1361 within 100 cells; Hollin 58.0 -> 66.0,
15269/15270 122.0/126.1 (order holds), Ancient Broken Road 118959 94.1 -> 48.5 (the direction the old failing
bake also went: its moved anchor was nearer the summit). 396 rooms over 100 cells away move up to 4.4 (the Road
to Tharbad 146, the Lhun Valley 88): the curve points' per-pass reselection (see Next action). g's verify flags
two: floor plate 119241 Mirror of Ice 18.45 over the land, bridge 13669 Mountain Bridge over nothing.

## Handoff / resume

Updated: 2026-10-27 CET
Branch: claude/fix-warp-mmapper-cells
Indemma commit 2a03a0a8c, based on origin/main ee2cbfdac
Implemented: mmapper_cells; named places on a cell or a hand summit; the audit's four anchors.
Validation: unit test OK on arch. redhorn_pass_smoke: o0 pass; f1, h1, h2 one check short, "15161
Terrain_boulder 0.33-0.36" over the 0.3 hang limit (the fix's one-time land shift; the road's orders and steps
hold). Verify: f1 clean; g and h also flag floor plate 119241 Mirror of Ice 18.6 (16 allowed) and bridge
13669 Mountain Bridge over nothing (from the summit pin); o0/f0/h0 rect parity 12 (stale found.json without
the move at bed9e8bd1, the old code too).
One-time shift of the whole fix (o0 -> h0): 4065 rooms over 0.5, 482 over 5; largest Eregion, Fangorn,
Dunland, the Ancient Broken Road (-43: the anchor now sits where the warp wants it, Caradhras 10.3 -> 4.0 km
off its Arda label), the Shire and the Isen (the audit).
Next action: before landing, the three findings above on the release bake (boulder at 15161, plate 119241,
bridge 13669), then the Coordinator lands with a release bake and the found refresh. Proposed follow-up: make the curve points' choice stable (pick them once
per map on MMapper's cells, not per pass from the moving warp), so an anchor edit stays local too.
Blockers / unverified: redhorn_pass_smoke on the h1 bake; captures of the Caradhras/Hollin land.
Proposed TODO / changelog text: The land no longer jumps map-wide when a room is moved by hand: the warp
that lays Middle-earth's heightmap onto MUME's cells is fitted to MMapper's cells, and its anchors were
checked (Caradhras now its summit, Bywater, the Fords of Isen and the Old Ford corrected).

### Landed (2026-10-28, branch fix/warp-slopes, release bake 2026-10-28c)

Merged on main 4af76eade with MAPEDIT.140's last step (119159 a plain room). The user saw the before/after captures
and the height difference map (the Caradhras pin 8 cells south-west onto the summit: the Ancient Broken Road
highlands north of it 30-43 lower, the pass road about 3 lower, Eregion mostly within 2, the Sirannon -13, Fangorn
and Dunland ripples to +10/-6, the Shire within 1.6, the Isen 0.3; 4039 rooms over 0.5, 484 over 5) and said:
"Fix Mirror of Ice". The three findings:
- 15161's boulder: redhorn_pass_smoke passes on the release bake.
- 119241 Mirror of Ice 19.36 over the Mountain Pass 119219 below its west wall: a rock wall seen from the pass (the
  cave in the mountain's face), no column. `held_over_drops` lists a floor of the rock class but fails only the
  others (ROCK_CLASS, failing_plates()); --verify all ok.
- 13669 Mountain Bridge: a note (a bridge over nothing no rule covers), not a failure.
data/sides/side_kinds.json rebuilt on the new land (it was stale on main since 2026-10-28a).
Unverified: not walked in the client.

