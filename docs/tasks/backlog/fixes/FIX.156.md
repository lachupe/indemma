---
id: "FIX.156"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.156"
owner: "unassigned"
closed: "2026-10-14"
---

# FIX.156 — readings_rule_fixes_smoke red on main: A Lonely Flet (mume:2401953) is no longer the survey's tree climb
## Goal and scope

Split out of FIX.148 (2026-10-14, branch `opencode/fix-148`), which triaged the seven map-tier tests red on
main. Observed on main (765712b1), `--map=/home/db/mume/adra.xml`:

```
ERROR: FAIL: A Lonely Flet (mume:2401953) is still a tree climb, a storey up and aloft: <null>, raised 4.60
```

## Current triage

Verdict (2026-10-14, branch `opencode/fix-148`): **a superseded expectation, not a regression.** Bisected to the
landing by probing the room on main's history (`--map=/home/db/mume/adra.xml`, a probe printing the room's space,
raise, elevation record and aloft reading):

| commit | date | what the layout says of A Lonely Flet |
|---|---|---|
| `abaa98f54` (R.3 P2) and `922f7d810` | 2026-10-05, 2026-10-09 | space `perch:mume:7708257`, raised 2.30, **record `kind: "tree"`** ("raised 4.60 over A Lonely Mallorn Tree (21592)"), aloft |
| `cb1cf1b9d` and everything after | 2026-10-09 | space `perch:mume:7708257`, raised 4.60, **record `{ }`**, aloft |

`cb1cf1b9d` ("Place readings, layouts: 18 tree perches stand over their foot", 2026-10-09, the user's answer
"Over the foot") laid a perch over its foot room's spot a storey up (`layout: over`,
OverlaySchema.LAYOUT_OVER) where the perch rule had put it beside the foot at half width. The perch's two rooms
now stand in the space's own frame, so the elevation survey's find_pairs() counts the pair (the foot 21592 in the
world, the flet 2401953 in the perch) a **crossing** and leaves it: the flet keeps no survey record. Its raise is
the space's storey (4.60) and it still reads aloft (RoomFacts.stands_aloft(); the same commit added
RoomFacts.over_its_tree(), "such a perch of a tree is up its tree"). The other three climbs (Small Talan
mume:14241063, Ranger's Flet mume:4804875, Up in the Oak mume:11083176) are rooms of the world and keep the
survey's record, kind "tree", raised 3.76 to 5.03.

**What was done.** The `trees()` check holds what the game still guarantees: a real climb stands a storey up
(> 2.0), reads aloft, and either the survey's `kind: "tree"` or a space that carries it, citing `cb1cf1b9d` in
the check. The six rooms that must not be tree climbs are unchanged.

## Acceptance

- The smoke green on main, with the check holding what the game still guarantees — a climb stands a storey up
  and aloft, and a room its space carries takes its raise from the space — and the superseding commit cited in
  the check; no assertion weakened without that cite.

## Validation

`./run.sh --headless --script tests/readings_rule_fixes_smoke.gd -- --map=/home/db/mume/adra.xml`; the worker gate
is `tools/quick_gate.sh readings_rule_fixes_smoke` at handoff.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Branch: `opencode/fix-148`, worktree `/home/db/mume/mume3d-fix148`, on main's 765712b1.
Owned paths: `tests/readings_rule_fixes_smoke.gd`, `docs/tasks/backlog/fixes/FIX.156.md`.
Implemented: the `trees()` check above; the bisect table in the triage.
Validation: `./run.sh --headless --script tests/readings_rule_fixes_smoke.gd -- --map=/home/db/mume/adra.xml`:
"Readings rule fixes smoke: ok", 32 checks ran (none added; one check's terms changed). The gate at handoff.
Next action: land (only the integrator pushes main).
Blockers / unverified: headless smoke only; nothing drawn on screen. The bisect's log lived in /tmp; its result
is the table above, so this record stands on its own.
