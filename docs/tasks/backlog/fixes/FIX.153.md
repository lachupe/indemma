---
id: "FIX.153"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.153"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.153 — ceilings_smoke red on main: one cave, 109236, has a built ceiling

## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`: the smoke runs 4,441 checks and fails with
"Cave 109236 has a built ceiling" — the check in tests/ceilings_smoke.gd (`CaveKit.applies_to(terrain)` and
sky UNDERGROUND, the ceiling kind must be neither RoomCeiling.TIMBER nor RoomCeiling.VAULT). Room 109236's
words or the room beside it give it a built ceiling where a cave has rock.

Give the case its verdict, as FIX.132 did for pandora_areas_smoke: a regression in the ceiling rule, or an
expectation a deliberate landing superseded, citing the commit that changed the result.

## Acceptance

- The smoke green on main, or the check updated to what the game counts today with the superseding commit
  cited; no assertion weakened without that cite.
- If the room is genuinely underground with a built ceiling, the rule that made it so is fixed and a focused
  regression stays behind.

## Validation

`./run.sh --headless --script tests/ceilings_smoke.gd -- --map=/home/db/mume/adra.xml`; the worker gate is
`tools/quick_gate.sh ceilings_smoke` at handoff. Python companions: tests/test_readings_ceilings.py.

## Decisions and evidence

The room is **109236 Cluster of Cocoons** (TUNNEL terrain, in the spider place inside-a-dark-trunk,
`mume:10843050`; its words describe a cocoon chamber spun in web). The check reads the room's **structural**
sky (`RoomSky.sky_of()`: UNDERGROUND, by its tunnel terrain); the ceiling itself is read over the sky the
room is **drawn** under (`RoomCeiling.ceiling_kind()` -> `RoomSky.look_sky_of()`). The room's own overlay
entry is `"look_sky": "roofed"`, so it is drawn roofed and takes a timber ceiling, while the structural sky
stays underground.

Verdict (2026-10-14, branch `opencode/fix-153`, worktree `/home/db/mume/mume3d-fix153`, on main's
555ecf9f9): **a superseded expectation, not a regression in the ceiling rule.** Bisected by running the same
smoke on the landing and on the commit before it:

| commit | date | result |
|---|---|---|
| `719aab78e` (before) | 2026-10-10 | "test_support: ok", 4,441 checks: **green** |
| `8788bee03` | 2026-10-10 | **red**: `ERROR: Cave 109236 has a built ceiling` |

`8788bee03` ("Wire what's read, package 3b: the look-only sky", 2026-10-10, the user's "Look-only sky") made
`RoomCeiling.ceiling_kind()` (and `area_votes()`) read `RoomSky.look_sky_of()` where they had read
`RoomSky.sky_of()`, and applied P3's 105 stopped sky lines of 23 places as `look_sky` lines (accept batch
P3b-look), this room's among them. Its structural sky was never meant to move — the room stays cave terrain
under rock for spaces, the found layer, storeys and the maze rule — but it is *drawn* as its reading says, so
its ceiling is the built one its words give it. `tests/look_sky_smoke.gd` and `tests/buildings_smoke.gd`
(buildings' lid check, FIX.131) already read the look sky for exactly this reason.

**What was done.** The check holds both halves of the rule and names the exception: no TIMBER or VAULT over a
room *drawn* under rock, with `8788bee03`, the P3b reason and the room named in the check. The escape fires
only where the look leaves the room above rock, which is where a reading says it is drawn; a room the look
leaves under rock still takes no built ceiling — the teeth the check keeps.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-153`, worktree `/home/db/mume/mume3d-fix153`, on main's 555ecf9f9.
Owned paths: `tests/ceilings_smoke.gd`, `docs/tasks/backlog/fixes/FIX.153.md`.
Implemented: the cave-ceiling check above; the bisect table; this record.
Validation: `./run.sh --headless --script tests/ceilings_smoke.gd -- --map=/home/db/mume/adra.xml`:
"test_support: ok", 4,441 checks ran (none added; one check's terms changed). Worker gate at handoff:
`tools/quick_gate.sh ceilings_smoke --map=/home/db/mume/adra.xml` — PASSED in 232 s (4 of 4); logs in
/tmp/mume3d-gate-199727.
Next action: land (only the integrator pushes main). The bisect ran in two sibling worktrees
(`/home/db/mume/mume3d-bisect153b` at `719aab78e`, `/home/db/mume/mume3d-bisect153c` at `8788bee03`), removed
after use; their logs were in /tmp.
Blockers / unverified: headless smoke only; nothing drawn on screen. Whether the cocoon chamber looks right
under a timber roof when seen on screen is the reading's own acceptance record's, not this check's.

Proposed TODO / changelog text (the integrator's): **FIX.153: ceilings_smoke's one cave with a built ceiling is
a superseded expectation — the Cluster of Cocoons (109236) is drawn roofed by the look-only sky 8788bee0
applied on the user's "Look-only sky" of 2026-10-10, while its structural sky stays underground. ceilings_smoke
is green on main again (4,441 checks).**
