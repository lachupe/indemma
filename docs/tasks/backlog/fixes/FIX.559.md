---
id: "FIX.559"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.559 — Four fast-tier smokes red on main, uncached: wall_kits, door_words, outdoor_doors, unit_frame
## Goal and scope

Found 2026-11-19 by the uncached fast tier after package m1119f (8f3b2046f); the same four fail on c128fd162, before
the package, so they are older reds the cached gates never re-ran (the verifier last saw 54467107c).

- wall_kits_smoke: "Every model in a kit's folder is a piece a kit names": numenorean/corner, door-leaf, pillar-foot,
  pillar-head, wall-weathered (unused kit pieces; see the models session's plan to wire the Numenorean pieces).
- door_words_smoke: "A hidden door nothing names in a built wall is a flush leaf of the wall"; "A hidden door in a
  timber wall is a flush leaf, no stone arch".
- outdoor_doors_smoke: "The door of 130 is  from both rooms: fence, fence"; "The tree's door, oldbark, is a built door
  in the hall's wall, not a clump of growth: kit, kit (stone, stone)".
- unit_frame_smoke: "the frame comes after the opponent marker and right after the room panel".

Per AGENTS.md: a test that asserts an outdated rule is deleted; a real regression is fixed at its source.
Logs: storage/tmp/indemma-tests-504550.

## Acceptance

- `tests/run_all.sh --tier=fast --no-cache` green on main.

## Handoff / resume

Updated: 2026-11-19
Commit: none
Next action: decide per check (outdated -> delete, regression -> fix)
Blockers / unverified: none
Closed/marked by the wide round 2026-12-03: commit 94ccd5b9d on main (wall_kits_smoke checks the Grey Havens culture rule); record 2026-12-02: all four smokes pass; test-only (ADR 0222). Status done.

## Handoff 2026-12-02 (UI track session, the reds triage)

On main today door_words, outdoor_doors and unit_frame pass (a --no-cache run, <storage>/tmp/reds-triage). wall_kits_smoke
was red on one check that compared the areas' cultures to an exact dictionary ({"the Grey Havens": "elven"}); the Blue
Mountains became dwarven with the history import, rightly (Ered Luin). The check is now the rule its message states: the
Grey Havens elven, the Lhun Valley and the Tower Hills not (branch fix/559-wall-kits; tests guard rules, not map state).
wall_kits_smoke passes, 3283 checks. All four of the ticket's smokes pass: ready to close.

## Closed 2026-12-11 (Track C triage)

The record's own handoff (2026-11-19 / 12-02): all four smokes (wall_kits, door_words, outdoor_doors, unit_frame) pass; wall_kits_smoke now checks the rule, not an exact dictionary. Closed on that recorded check (ADR 0222); not re-run today, as a Godot run was in progress.
