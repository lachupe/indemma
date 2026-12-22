---
id: "FIX.216"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.216"
owner: "unassigned"
closed: "2026-10-16"
---

# FIX.216 — Column model: small sharp edges stick out at the joins of the drum segments (A Great Hall 34276)
## Goal and scope

The user, 2026-10-15, in first person in A Great Hall (34276, Moria), with a screenshot: "columns are great, but
there is this little sharp edges sticking out at the joining". The stone column model (the hall's pillars; MAPEDIT.20
set them in two rows) shows small sharp spikes/flanges where its drum segments and the carved band meet. Find the
model (the readings' column prop for 34276) and fix the geometry or pick a variant without them; check the other rooms
that use the same model.

Owned: the dwarven pillar's three cut parts (assets/wallkits/dwarven/pillar-{foot,shaft,head}.glb and their Low
texture copies under assets/texture_variants/meshy/low/wallkits/dwarven/), their provenance rows, and the join check in
tests/wall_kits_smoke.gd. The source pillar (pillar.glb) and the code (CaveKit.pillar_stack()) are unchanged.

## Acceptance

- The hall's columns (and every dwarven, dwarven_ruined and dwarven_defiled-with-the-plain-pillar column) show no
  flange or spike where one shaft course meets the next; the foot and capital keep their look.
- Every pillar in parts has a shaft whose top outline is its foot outline and which reaches no wider than its ends
  (wall_kits_smoke, check_shaft_joins()).

## Validation

Focused: `./run.sh --headless --script tests/wall_kits_smoke.gd` (ok, 3113 checks). Gate: `tools/quick_gate.sh
wall_kits_smoke props_smoke props_golden_smoke`. Visual: the user in first person at 34276 (not done here; no
captures were asked for).

## Decisions and evidence

- What stands: the hall's `column` prop (the hand `add` of MAPEDIT.20 in readings.json, rows of three) is drawn
  `of_walls` from the room's wall kit, dwarven: CaveKit.pillar_stack() stands pillar-foot, five pillar-shaft and
  pillar-head (headless probe of 34276/34277, 2026-10-16).
- The cause is the cut, not the code or the model: the dwarven parts were recut on 2026-10-09 (commit 4c8081eb1,
  "cut at its course joints") with the shaft from 3.02 to 3.59 of the 4.23 pillar. The source's shaft is an even
  0.74-0.75 from the axis from 3.02 to 3.545, necks in to 0.64 by 3.569, and the capital's flare starts at 3.570 with
  its corners at 0.90-0.98. The slice took in the flare's first 0.02: its top ring reached 0.954, its foot 0.735, so
  every stacked join had a thin square flange 0.22 wide. (The provenance rows still named the first cut, 2.65 /
  2.7-3.35 / 3.4, which no longer matched the files.)
- Fix: recut with tools/blender/pillar_parts.py `--foot 2.99 --shaft 2.99,3.545 --head 3.545`, High and Low alike (the
  Low pillar.glb has the same 1283 vertices). The shaft is 0.555 tall and keeps the stone's own groove at 3.0 at its
  foot, so each join still reads as a course joint; foot ring 0.745, top 0.739, widest 0.745. The head now starts
  under the necking and carries the whole flare. No credits; no Meshy remesh needed (the geometry is the source's).
- Other kits measured the same way (shaft foot / top / widest): dwarven_defiled chained 0.709/0.740/0.740, elven
  0.360/0.362/0.362, mannish 0.888/0.895/0.900, orcish 0.463/0.459/0.468, timber post 0.298/0.297/0.298: no flange.
  Not in scope, noted: the mannish foot ends at 0.80 inside a moulding (1.10 from the axis against the shaft's 0.89),
  a ledge once per column at the foot's top.
- Things database: the dwarven pillar has no record there (it predates it); its parts' provenance is
  data/asset-provenance.json, updated (bytes, sha256, the cut and why).
- Users of the dwarven shaft (headless census, shipped layers, 2026-10-16; 1528 rooms of the dwarven kits built, 207
  draw the shaft). As the `column` prop (75) and as a cave hall's colonnade (TerrainDressing, 132):
  prop: 5,38,14197,17808,34276,34277,34322,34358,34359,34372,34419,34421,34431,36309,36312,37246,37247,37248,37249,37250,37251,37253,37271,37272,37274,37275,37276,37313,37345,37410,37413,37418,37450,37457,37459,37461,37462,37464,37476,37503,37517,37762,37764,37816,37845,37848,37865,37938,37964,37965,37967,37979,38001,38002,38034,42156,95760,95762,96473,96684,96688,96943,97325,97326,97327,97328,99350,102623,105068,111033,111036,113424,119178,119446,119805
  dressing: 735,766,17646,17656,17683,34061,34063,34271,34289,34290,34292,34294,34300,34308,34309,34311,34317,34319,34321,34329,34331,34334,34341,34347,34350,34353,34357,34367,34370,34381,34396,34404,34408,34411,34432,34433,34438,34439,34442,36315,37075,37219,37396,37405,37414,37419,37447,37456,37460,37463,37469,37479,37486,37495,37534,37539,37541,37581,37593,37823,37854,37855,37859,37981,37987,38038,38040,38045,38050,38078,38103,38117,38118,38125,38128,38139,38153,38154,38194,38238,38242,38244,38247,38249,38265,95818,95842,95843,95855,95859,95936,102618,102727,104899,112620,113378,114813,116587,116597,116602,119185,119186,119189,120065,120068,120070,120071,120072,120076,120077,120081,120083,120093,120098,120100,120101,120104,120106,120107,120108,120109,120110,120111,120112,120113,120145,120149,120150,120151,120157,120158,120160

## Handoff / resume

Updated: 2026-10-16 (CEST)
Commit: see branch claude/fix-216-column-joins
Implemented: the dwarven pillar's foot, shaft and head recut so the shaft no longer holds the capital's flare
  (High and Low); provenance updated; wall_kits_smoke check_shaft_joins().
Validation: quick_gate wall_kits_smoke props_smoke props_golden_smoke on 713cad479+this: 5 of 6 passed;
  props_golden_smoke fails on drift already on main (17898 natural bridge, 17903 The Great Gates column/archway,
  118068 High in a Tree: MAPEDIT.13 / FIX.159 landed after the golden of 4356ad9aa), none of it pillars.
Next action: the user looks at the columns in first person at 34276 (and any Moria hall with a colonnade).
Blockers / unverified: no picture made; the look of the joins is unseen.
Proposed TODO / changelog text: The dwarven columns' joins are clean (FIX.216): the shaft slice that is stacked to
  a column's height had taken in the foot of the capital's flare, a thin flange at every join (the user in A Great
  Hall, 34276). Recut from the same pillar so the shaft is the even stretch between the course groove and the
  necking; every column of the dwarven halls (207 rooms) benefits. Check in first person at 34276.

The user, 2026-10-16, in first person at A Great Hall 34276: "Columns look good, fix 216 done". Done.
