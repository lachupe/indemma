---
id: "FIX.426"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

Updated: 2026-12-19 (CET)
Commit: 6edfdafde6 (fix/426-ceiling-seams-1217, slice 1, Refs: FIX.426)
Implemented: `RoomCeiling.drawn_alike()` + `floor_of()` gating hall/vault/timber `room_through`, world-space `lower` comparison, single hall `axis`, and per-side `top` fix in `add_skirts()`.
Validation: `ceilings_smoke.gd` on store map PASS (4427/4427; Hall of Lore 37246 and Great Hall 9242 at 0 gaps; 34285 at 10 cell / 42 laid gaps), `quick_gate.sh --landing` PASSED (4/4 Godot + 233 Python modules), `handover_check.sh` ok, independent review Verdict LAND.
Next action: coordinator landing of slice 1 (`PLEASE LAND` message `107cf3710fde`, report `f3abaf689142`; runtime-only, no bake); slice 2 to decide open sides across a storey step and restore `ceilings_smoke.gd` assertions.
Blockers / unverified: open sides across a storey step remain a design call for slice 2.

## Finding 2026-12-25 evening (Bugfixing)

No code changed. In the game's layout the slots are left in exactly seven pairs of hewn Moria rooms round 34285: 34063/34269, 34377/38128, 34354/34355, 34355/34356, 34356/34357, 34341/34378, 34379/34380; everywhere else there is none, the Great Hall included. At these the floors step by 4.0 to 9.2 without a stair or slope, so a skirt from the higher ceiling would stand as a wall in an open way. Proposal: no ceiling change; the slots go with the stairs or ramps of the parked Moria work (FIX.1232, FEAT.451 stage 5, FEAT.755; House kit), then the two assertions come back. With it: RoomCeiling.plan_for() compares nominal tops and leaves out the relief's lift. Details: storage/topics/bugfixing-1224b/426-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: Slots at seven Moria room pairs round 34285; goes with the Moria stair work.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
