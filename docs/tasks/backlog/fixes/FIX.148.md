---
id: "FIX.148"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.148"
owner: "unassigned"
closed: "2026-10-14"
---

# FIX.148 — Seven map-tier tests red on main since before 2026-10-13
## Goal and scope

Found by the integrator's 43-test gate on 2026-10-13 (the parse-cache landing, 31c112f0), each red identically on
main (37208e08) and on b00f97ed (before FIX.131), so older than the landings of that day; the map tier had not been
verified since 2026-10-08 (FIX.144):

- havens_block_smoke: the Great River Lhun (104390-104392) lies lower than the gulf it runs into (-0.60 vs -0.57).
- sloping_runs_smoke: a wall piece of 119969 stands 0.18 over its sloping ground.
- rectangles_smoke: 18 failures of 127k (near/beside around 6942, 13801: the index and the rect queries differ).
- ceilings_smoke: cave 109236 has a built ceiling.
- readings_places_smoke: 11 rooms the layer gives a masonry are roofed, not under the ground (The Noble Room 17840,
  17841, A Warg Pen 104292, ...).
- big_places_smoke: Fornost is an instance of 171 rooms, not 152; five King's Road / wall ruin rooms left the world.
- readings_rule_fixes_smoke: A Lonely Flet (mume:2401953) is no longer a tree climb a storey up.
- lighting_smoke: "goblin_caves has 1 rooms that are not under rock" (also red on unmodified main 765712b1, 2026-10-14; seen while landing FIX.150): split off as FIX.157.

Each wanted its own verdict: a regression to fix, or an expectation a deliberate landing superseded (cite it), as
FIX.132 did. Split into separate tasks when one is taken up. buildings_smoke (FIX.131) and unit_frame_smoke (FIX.147)
are tracked apart.

## Current triage

havens_block_smoke taken up on branch `opencode/fix-148` (worktree `/home/db/mume/mume3d-fix148`, 2026-10-14):
four checks were red, and **none is a code regression**. No layout or rule code was changed by this fix; the
smoke was updated to what the game counts today, each superseding commit cited in the check.

| check | verdict | the commit that changed the result | what it did |
|---|---|---|---|
| The Great River Lhun (104390, 104391) and River Lhun (104392) lie no lower than the gulf | superseded expectation | `78d06d50` (2026-10-10, "The one bake of 'Wire what's read' (package 6): Y.1's readings on") | The bake raised The Gulf of Lhun (104376)'s baked land -0.610 -> -0.570 while the three rooms the user listed as open sea kept theirs (-0.602, -0.603, -0.604). At FIX.63 (9ada881d) the gulf lay under them and every room of the Lhun's course stood above its floor. Nothing is dipped: the rooms sit at their own land, and the FIX.63 sea rule still holds the rooms whose land lies above the sea at the sea (the mouth, 104375, held at exactly the gulf's floor, dip 0.0725 under its land -0.497). |
| A missing model file, a side up, an unknown part and a lone dictionary are refused | superseded expectation | `07a798e7` (2026-10-10, The Great Gates of Moria) | `size` became a valid part of an outside (the Great Gates' own model 11 across and 0.7 of its depth inside, data/overlays/spaces.json), so `"size": 2` is no longer an unknown part. A missing model file, a side `up`, an unknown part and an `outsides` that is no list are still refused. |
| A Lonely Flet (mume:2401953) is still a tree climb, a storey up and aloft | superseded expectation | `cb1cf1b9d` (2026-10-09, "Place readings, layouts: 18 tree perches stand over their foot", the user's answer "Over the foot") | The perch stands over its foot's spot a storey up in its own frame, so the elevation survey's find_pairs() counts the pair a crossing and leaves the flet no record: its raise is the space's storey (4.60) and it still reads aloft. Recorded and fixed under [FIX.156](FIX.156.md), the check's citings and table there. |

**What was done, per failure.** No assertion was weakened: each check keeps its teeth and names its exception.

- The sea checks now hold the rule, not the bake's ordering of two baked lands. The mouth of the Lhun (104375),
  whose land lies above the gulf, is held at the gulf's floor exactly (was: "lies no lower than" it); the three
  rooms of the course whose own land lies under it stand at their own land, not dipped for a bridge (each was
  being compared against the gulf's floor instead). The Estuary and The Gulf of Lhun still stand at their own
  land and the river under the Narrow Stone Bridge still lies no lower than the Estuary.
- The `outsides` refusals were split into one check each, with a genuinely unknown part (`colour`) in place of
  `size`, and the sized outside that superseded it is now covered: an outside with a size in metres and a front
  is valid (the Great Gates' own entry's shape), a size outside 2 to 32 metres is refused, and a `front` stands
  only with its size and no further out than the depth it has.
- havens_block_smoke passes on `/home/db/mume/adra.xml`: 67 checks (was 61), "havens_block_smoke: passed".
- readings_rule_fixes_smoke passes on the same map: "Readings rule fixes smoke: ok", 32 checks (the `trees()`
  check's terms changed; see FIX.156 for the bisect and the citings).

The other six cases were split off, each with its observed failure and its verdict to be made as FIX.132 did:
[FIX.151](FIX.151.md) sloping_runs, [FIX.152](FIX.152.md) rectangles, [FIX.153](FIX.153.md) ceilings,
[FIX.154](FIX.154.md) readings_places, [FIX.155](FIX.155.md) big_places, [FIX.156](FIX.156.md)
readings_rule_fixes. FIX.156 also took its verdict here (a superseded expectation, `cb1cf1b9d`) and its check was
fixed with it; the other five are still red on main as filed, and nothing was weakened or closed by this ticket.

## Acceptance

- Each test green on main or split off with its verdict; no assertion weakened without the commit that superseded it.

## Validation

Each test with --map=/home/db/mume/adra.xml; logs of the finding run: /tmp/mume3d-gate-308470/tests (temporary).
The fix: `./run.sh --headless --script tests/havens_block_smoke.gd -- --map=/home/db/mume/adra.xml` -- 67 checks,
passed. Land it through the integrator.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-148`, worktree `/home/db/mume/mume3d-fix148`, on main's 765712b1.
Owned paths: `tests/havens_block_smoke.gd`, `tests/readings_rule_fixes_smoke.gd`,
`docs/tasks/backlog/fixes/FIX.148.md`, `docs/tasks/backlog/fixes/FIX.15*.md`.
Next action: land (only the integrator pushes main), then the six split tasks take their own verdicts.
Blockers / unverified: headless layout smokes only; nothing drawn on screen. The gulf's room and the Lhun's are
baked lands, so a further bake moves the numbers the checks hold -- by design, as FIX.132's rows are.
