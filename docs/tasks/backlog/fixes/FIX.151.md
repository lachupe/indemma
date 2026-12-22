---
id: "FIX.151"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.151"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.151 — sloping_runs_smoke red on main: a wall piece of 119969 stands 0.18 over its ground

## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`:

```
ERROR: FAIL Round 38132 every wall piece of a sloping room stands on its ground: ["119969 side 0 @MeshInstance3D@23317: 0.18 over the ground", "119969 side 0 @MeshInstance3D@23318: 0.18 over the ground"]
sloping_runs_smoke: in all { "pairs": 138, "decks": 0, "floor_steps": 0, "open_sides": 135, "ceiling_gaps": 0, "pieces": 3849, "posts_off": 26, "floating": 2, "walls": 314, "short": 0 }
```

One room (119969, Middle-earth 69605 by the smoke's `Round 38132`) has two wall pieces standing 0.18 over
the sloping ground they are seated on. Give it its verdict, as FIX.132 did for pandora_areas_smoke: a
regression to fix in the sloping runs' seating, or an expectation a deliberate landing superseded, citing the
commit that changed the result.

## Acceptance

- The smoke green on main, or the check updated to what the game counts today with the superseding commit
  cited in the check; no assertion weakened without that cite.
- If it is a real seating defect, a focused regression stays behind the fix.

## Validation

`./run.sh --headless --script tests/sloping_runs_smoke.gd -- --map=/home/db/mume/adra.xml`; the worker gate is
`tools/quick_gate.sh sloping_runs_smoke` at handoff.

## Decisions and evidence

The room is **119969 A Guard Station** (INDOORS, a dwarf hall of Moria, in the patch `mume:1399634`; its
west side faces a 2.75 drop to End of the Hidden Tunnel, 38090). Its floor runs 2.25 down the slope to the
north (the relief's lift), so the two wall pieces at the north end of the west side are seated on the
*lowest* ground a pitch either way (FIX.20 / R.3 P3, `lowest_ground()`) at **-2.2505**, which sinks them
under the middle of the floor (-1.5824).

**Verdict (2026-10-14, branch `opencode/fix-151`, worktree `/home/db/mume/mume3d-fix151`, on main's
555ecf9f9): a real seating defect in the code, not a superseded expectation — so the check keeps its teeth
and the code is fixed.** Bisected with a probe of the room alone (the two wall pieces' feet against the
ground under them, built as the window builds them; the full smoke is unusable at the older revisions, where
`InstanceSurround.Field.s_base` throws and the run times out):

| commit | date | 119969's worst wall foot over the ground | the room's floor |
|---|---|---|---|
| `400604a31`, `d17970f05` | 2026-10-09 | 0.0974, 0.0000 (green) | relief lift north -1.25, step to 119971 -2.5 |
| **`299463e97`** | 2026-10-09 | **0.1753 (red)** | relief lift north **-2.2505**, step to 119971 **-4.501** |
| `2600ebe7a`, `59474e36e`, `555ecf9f9` (main) | 2026-10-09+ | 0.1753 (red) | as `299463e97` |

`299463e97` ("Moria's slopes: a run held at both ends keeps the reader's slope, hung from the harder end",
2026-10-09, the coordinator's: *leaving them flat took back more than half the slopes the user approved*)
changed `data/overlays/readings_ways.json` and nothing else. It made Moria's slope runs keep the reader's
slope, which steepened this room's floor (the step to Wide Tunnel, 119971, from 2.5 to 4.501). It did not
touch the wall seating, and nothing in it decided a wall may float.

**The defect.** `RoomSides.stand_in_tiers()` set a tiered wall's foot as
`piece.position.y = piece.position.y * low + foot`, scaling the *foot's height* by the tier's share. On a
level floor the seat is 0 and the formula is a no-op, so the bug only shows on a sloping floor: here the
seat -2.2505 was scaled by `low` (0.625, the wall's share of the 2.75 drop) to -1.4071, lifting the piece
0.175 clear of the floor under its middle and 0.84 clear of the ground at its north end. An end post on the
same face was lifted the same way (the smoke's `posts_off` 26 -> 25 with the fix).

**What was done.** The foot stays on the ground the cave boundary seated it on
(`lowest_ground()`, a pitch either way, which sinks it where the floor falls away) and the tier only
shortens the wall from its top: `piece.position.y += foot`. Same result wherever the seat is 0; on sloping
ground the wall now stands on the floor rather than over it. The existing map-tier check -- every wall piece
of a sloping room stands on its ground -- is the focused regression that stays behind the fix; no assertion
was weakened and no new check was needed.

Closed 2026-10-25 by test: sloping_runs_smoke (every wall piece of a sloping room stands on its ground, 119969 included), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-151`, worktree `/home/db/mume/mume3d-fix151`, on main's 555ecf9f9.
Owned paths: `src/runtime/rooms/room_sides.gd`, `docs/tasks/backlog/fixes/FIX.151.md`.
Implemented: the `stand_in_tiers()` foot above; the bisect table; this record.
Validation: `./run.sh --headless --script tests/sloping_runs_smoke.gd -- --map=/home/db/mume/adra.xml`:
"test_support: ok", 56 checks ran (none changed), `"floating": 0, "posts_off": 25, "walls": 314,
"short": 0`. Worker gate at handoff, forced cold:
`tools/quick_gate.sh sloping_runs_smoke --map=/home/db/mume/adra.xml --no-cache` — PASSED in 196 s (4 of 4);
logs in /tmp/mume3d-gate-236161.
A wider gate on this branch (`sloping_runs_smoke ceilings_smoke buildings_smoke way_kit_smoke`) gives 5 of 7:
`ceilings_smoke` is FIX.153's red (109236) and `buildings_smoke` is FIX.131's (6894) — both reproduced on
unmodified main at `555ecf9f9`, neither touched by this change (both are sky checks; every wall-foot count in
both smokes is 0).
Next action: land (only the integrator pushes main). The bisect ran in a sibling worktree
(`/home/db/mume/mume3d-b151`), removed after use; its logs were in /tmp.
Blockers / unverified: headless smokes only; nothing drawn on screen. The tiered wall is now shorter at its
top by the amount its foot no longer floats (0.84 at this room); a face side's wall is deliberately not held
to a ceiling (`raise_walls()` skips face sides, and the smoke's `short` check skips them too), so the face
slab between the two rooms' walls covers the drop. Whether it reads well on screen is unverified.

Proposed TODO / changelog text (the integrator's): **FIX.151: a wall of a face between two rooms no longer
floats over the sloping floor it stands on. `RoomSides.stand_in_tiers()` scaled a tiered wall's foot height
with the wall's share of the drop, which lifted a wall seated on a slope clear of the floor under its middle
(0.18 over it in A Guard Station, 119969, exposed when `299463e97` kept Moria's slope runs at the reader's
slope). The foot now stays on the ground the cave boundary seated it on and the tier shortens the wall from
its top. sloping_runs_smoke is green again (56 checks).**

Integrator, 2026-10-14: landed with FIX.153 after a combined gate. Status set to needs-verification rather than
done: the code change alters how tiered face walls are drawn wherever a face side sits on sloping ground, and
nothing has been seen on screen. Acceptance: a look at A Guard Station (119969) west side and one other sloping
Moria face. Follow-up noticed in review: the non-tier stretch branch of `build_side()` still writes
`position.y * stretch + minf(0.0, rise)`, which sinks (not lifts) a seated foot on a slope; harmless today, check
it if a stretched face wall shows a buried foot.
