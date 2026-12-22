---
id: "FIX.157"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.157"
owner: "unassigned"
closed: "2026-10-14"
---

# FIX.157 — lighting_smoke red on main: a goblin_caves room not under rock
## Goal and scope

`lighting_smoke` fails on main with one check: "goblin_caves has 1 rooms that are not under rock". It is red on
unmodified main 765712b1 (2026-10-14, seen while landing FIX.150) and was listed under FIX.148, which split its
other reds into FIX.151 to FIX.156 and is done. Find which room it is and since when (bisect, as FIX.148 did), then
decide: a real regression (the room lost its rock), or a superseded expectation (cite the landing that changed it).

## Acceptance

- lighting_smoke green on main, with the verdict and the landing it traces to written here.

## Current triage

The room is **9340 Forest Clearing** (goblin-town, `mume:4299876`; FIELD terrain, no sun flag), and the check
expects every room of `goblin_caves` and `moria` -- bar one the map flags SUNDEATH -- to read UNDERGROUND, since
both regions say so in `regions.json`. It is red on main (5db846e07) with `--map=/home/db/mume/adra.xml`:
`ERROR: goblin_caves has 1 rooms that are not under rock`.

Verdict (2026-10-14, branch `opencode/fix-157`, worktree `/home/db/mume/mume3d-fix157`): **a superseded
expectation, not a code regression.** The room's sky is stated, and the landing that stated it was approved by
the user. Bisected by running the same smoke on the landing and on its parent:

| commit | date | goblin_caves rooms not under rock | what |
|---|---|---|---|
| `ebd827892` (parent) | 2026-10-10 | none: `goblin_caves has 0 ...`, "Lighting smoke: ok" (5662 rooms underground) | — |
| `5e6241b2b` | 2026-10-10 | **two**: 6894 An Abandoned Cellar (roofed), 9340 Forest Clearing (open) | the landing that turned it red |
| `8788bee0` (package 3b) | 2026-10-10 | one (6894 leaves) | its `sky: roofed` row became `look_sky: roofed` (look only), so the rule answers `underground` again |
| 5db846e07 (main) | 2026-10-14 | **one**: 9340 Forest Clearing, sky `open` | the remaining red |

`5e6241b2b` ("Place readings P3: the room-moving lines, Y.8's held rooms and Bear Market applied", 2026-10-10)
applied the user's answer 1 of 2026-10-10 ("Apply them") to the 129 room-moving reading lines, place by place.
Its row for this room is in `archive: tasks/place-readings/APPLY-2026-10-10.md (git tag docs-archive-2026-10-21)`:
`goblin-town-15758418 | Forest Clearing | mume:4299876 | sky | underground -> open | implied | moves its place |
applied (P3-moves)`, written to `data/overlays/readings_places.json` as `"sky": "open"`. The reading is
`outdoor_level, natural`, implied by the room's own words ("The lack of ambient sound in this part of the forest is
a fitting accompaniment to the lack of trees"): a barren clearing inside the goblin town, FIELD terrain, reached
only by its area's place line. No layout, rule or rock code changed; nothing lost its rock — the region's default
`underground` was the only thing over this room, and a reader's line now answers for it.

**What was done.** The census keeps its teeth and names its exception, as the `islands` check two loops above
already does (`resolve(...).get("sky")`): a room whose own overlay entry states a sky is drawn as the entry says
(`SkyRule.sky()`: "A room's own `sky` in the overlay has the last word"), so it is not the region's census to
count. Every other room of both regions still has to stand under rock, and the rooms excused are printed:
`goblin_caves: 1 room the hand states a sky for: 9340 Forest Clearing (open)`. The cite (`5e6241b2b`, the user's
answer 1 of 2026-10-10, the doc's row, the room's words) is in the check.

## Validation

`./run.sh --headless --script tests/lighting_smoke.gd -- --map=/home/db/mume/adra.xml`: "Lighting smoke: ok",
284 checks ran (none added; the census loop changed). Worker gate at handoff:
`tools/quick_gate.sh lighting_smoke --map=/home/db/mume/adra.xml` — PASSED in 64 s; logs in /tmp/mume3d-gate-28320.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-157`, worktree `/home/db/mume/mume3d-fix157`, on main's 5db846e07.
Owned paths: `tests/lighting_smoke.gd`, `docs/tasks/backlog/fixes/FIX.157.md`.
Implemented: the region census's stated-sky escape and its print; the bisect table; this record.
Validation: headless smoke and the gate above; nothing drawn on screen.
Next action: land (only the integrator pushes main). The bisect ran in two sibling worktrees
(`/home/db/mume/mume3d-bisect157` at `ebd827892`, `/home/db/mume/mume3d-bisect157b` at `5e6241b2b`), which can be
removed once landed; their logs were in /tmp.
Blockers / unverified: none. A later rebake or another place reading moves the skies the census counts, by design.

Proposed TODO / changelog text (the integrator's): **FIX.157: lighting_smoke's goblin_caves red is a superseded
expectation — the Forest Clearing (9340, mume:4299876) reads open sky by the reading 5e6241b2b applied on the
user's "Apply them" of 2026-10-10, so the census now counts only the rooms of a region that no hand entry states a
sky for.** lighting_smoke is green on main again (284 checks).
