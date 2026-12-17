---
id: "FIX.426"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.426 — Open neighbours' ceilings run on as one where the game draws them unlike (the Great Hall's rock seams; vaults of rooms of other sizes, scales or floors)
## Goal and scope

In the game: two rooms open to each other, under ceilings the client treats as one running on across the side between them (a vault running
through, one hall's rock), meet at different heights there with nothing between them, so a slot shows overhead along the opening. Owned paths:
`src/runtime/rooms/room_ceiling.gd` (plan_for(): `room_through`, `lower`; rock_height(): a hall's band). Found by the verifier of
2026-11-09 (main e76838d97, the Great Hall) and on fix/67-verifier-reds (the game's layout); not caused by FEAT.67 (below).

Seen, world heights of the two ceilings a hand's breadth either side of the side, this room's against the neighbour's:

- The Great Hall, Goblin-town (round 9242, on the map's own cells and as the game lays it): 9309|9313 north 9.38 against 10.67 (1 unit from
  the corner), 10.40 against 10.51 (3 units); 9310|9321 north 9.49 against 10.80 (1 unit from the corner). Both rooms of each pair are one hall
  (h9242), one rock dome, ceiling sides marked as running on (through) on both sides of the seam. Likely cause: rock_height() in a hall keeps
  the hall's dome away from the room's own sides that do not run on (`band` from the nearest such side); 9309 has walls on its other three sides
  and 9310 on two, the rooms across (9313, 9321) have none there, so near the corner where a wall of 9309 meets the seam one room's rock comes
  down to its edge and the other's stays up in the dome: up to 1.3 m apart.
- As the game lays the map out (MapSource.layers(); rooms drawn stretched over their rectangles, ceilings drawn at their room's scale, floors
  at their storey's height), vaults marked as running on into a vault drawn unlike them: The Central Gathering Hall's round (34285) 34276|34277
  west 4.58 against 6.37 (34277 drawn 1.5 cells deep beside a room of one: the vault's cross-section is 24 long on one side, 16 on the other),
  34370|34371 east (1 cell against 0.75); Hall of Lore (37246) 37322|37323 west 71.63 against 70.97 (1 against 0.75 deep), 37323|37325,
  37392|37393 west (ceiling scales 0.71 against 0.87, floors 61.7 against 62.7), 37393|37394 (scales 0.87 against 1.0, floors 62.7 against
  64.7). Likely cause: plan_for()'s vault `room_through` (and the hall's) asks kind, axis, rise, edge and hall in a room's own unscaled terms,
  not whether the two are drawn alike along the side (the timber beams' rule asks size, alignment and scale: aligned()); and `lower` (the skirt
  carried down to a lower neighbour) compares the two edges without the floors' heights. Where they do not run on, the vault's end face and the
  skirt are the rule's own way of closing the step; they are not drawn because through says the ceilings are one.
- Also listed by the survey on the game's layout, smaller or not yet looked at: 34463|34464, 34388|34389 (an unseen hall), 34384|34385,
  34346|34347, 38077|38078, 38098|38099, 34350|34364, 34353|34359, 37209|37210, 37210|37211, 37210|37395 (a rock room 0.87 beside vaults).

Not FEAT.67: on fix/67-verifier-reds, with RoomSides.side_top()'s reading of the bake's wall (65ce7baec) turned off, the survey lists the same
seams at the same heights (side_top() moves only a ceiling's skirts over a wall, not its edge over an open side); the Great Hall's seams were red
on main before that commit (the verifier's map run of e76838d97).

## Acceptance

- Rule, on any map and on the game's layout: across a side open between two rooms with ceilings, the two ceilings meet in the world (within
  0.06) or something of one of them closes the step between them (a skirt, a vault's end, a rib). tests/ceilings_smoke.gd survey_ceilings()
  measures it (world heights, each side in its room's drawn frame); its assertion comes back in both loops (the rounds on the map's cells and
  risen_walls() on the game's layout), where it now only prints with this id.
- A vault or a hall's ceiling runs on across a side only where the two rooms are drawn alike along it (same span and alignment along the side,
  same ceiling scale, same floor height); otherwise each closes its own end as with any other neighbour, and the higher one is carried down to
  the lower one's edge in the world.
- A hall's rock rooms agree along a seam they share, whatever walls either has elsewhere.

## Validation

`./run.sh --headless --script tests/ceilings_smoke.gd -- --map=$(tools/store_paths.py map)` with the two assertions restored; murals_smoke,
sloping_runs_smoke; the plain quick gate. Captures of the Great Hall's seams (9309/9313, 9310/9321) before and after.

## Decisions and evidence

Survey of 2026-11-09 (fix/67-verifier-reds; probe tests run in a slot, not kept): the earlier check compared each ceiling's height in its own
mesh frame (over its own floor, before its scale) and stepped half a cell from the room's middle in the world, so on the game's layout it
listed heights of the wrong points (e.g. 9308|9314 in Goblin-town, which meet: 9308 is drawn half a cell deep). The survey now reads world
heights through each room's drawn frame (ceilings_smoke world_over()); what is listed above is what remains.

## Handoff / resume

Updated: 2026-12-17 (Europe)
Commit: fix/426-ceiling-seams-1217 (slice 1)
Implemented: survey on main 1a36bd05f7 (ceilings_smoke on the store's map): the Great Hall 9242 has no seam any more; Central
Gathering Hall 34285 20 gaps on the map's cells and 117 as laid, Hall of Lore 37246 10 and 66. Two causes removed in RoomCeiling:
- running on (a hall's rooms, a vault, timber) now asks that the two rooms are drawn alike along the side: one rule,
  drawn_alike() (same scale, same rect size, aligned, floors within SEAM_LEAST); otherwise each closes its own end; `lower` compares
  the two tops in the world (each room's floor added), so the higher is carried down to the lower's edge where it stands over its floor;
- a hall's rooms take the hall's one axis (ADR 0190: one hall, one ceiling): outline_of() turned a room's vault across the hall where
  its open sides ran the other way, so two rooms of one hall met with two profiles (34430|34431 11.50 against 8.44, 37252|37257
  75.17 against 83.65).
After: 34285 10 on the cells and 42 as laid; 37246 0 and 0 (storage ticket-analysis-1216/ceilings-426-r2.log).
Left (why the assertions are not restored yet): open sides across a floor step of a storey or more (34063|34269, 34341|34378,
34353|34359, 34354|34355, 34355|34356, 34356|34357, 34377|38128, 34379|34380): the lower room's ceiling stands under the higher
room's floor, and carrying the higher ceiling down would close the way between them; the step needs its own closure (the rock
over the stair down), a design call. 34388|34389 (an unseen hall, 9.35 against 8.33) not looked at.
Validation: ceilings_smoke on the map (survey above; every other check green), the plain quick gate.
Next action: decide what closes an open side across a storey step (the rock over the way, or the lower ceiling raised to the higher
floor), then restore the two gap assertions; pictures of 34430/34431 and the Hall of Lore before/after (a hall's vault now runs one way).
Blockers / unverified: the hall axis change is visible (some hall rooms' vaults turn); not seen in pictures.

Capture rooms: 34430, 34431, 37252, 37257, 34276, 34277

(Older handoff below, history.)

Updated: 2026-11-09 (Europe)
Commit: fix/67-verifier-reds (the survey corrected, the assertion printed with this id)
Implemented: diagnosis; the survey made to measure the world on the game's layout
Validation: ceilings_smoke on the store's map: every other check green; the survey lists the seams above
Next action: make plan_for()'s running-on ask that the rooms are drawn alike (and `lower` read floors), fix the hall's rock band at a seam,
restore the assertions
Blockers / unverified: the hall band cause is read from the code and the heights, not stepped through
