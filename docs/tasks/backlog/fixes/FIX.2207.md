---
id: "FIX.2207"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Hardening"
verification: {"scenario": "warm_held_smoke finds every shader kind in the list"}
topic_plan: "self"
fast_check: "warm_held_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2207-warm-list-1228"
worktree: "mume3d-bf-1784"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/2207-warm-list-1228", "started": "2026-12-28T18:31:23Z"}
---

# FIX.2207 — The rock of a cave gate is missing from the list of shaders prepared at the start (one short hitch)
## Goal and scope

warm_held_smoke: rock_mass.gdshader on Side_kit_cavekit_gate-rock (tile 833,-1,-5,-15), a kind made by FIX.1911 (ddcfd1466b) after data/render/warm_kinds.json was last written (e8382d4ca2). The first such gate in view costs a compile; its length is not measured. Cure: write the list anew with tools/warm_kinds.sh on the rented machine. No bake.

Found 28 Dec 2026 in the map tier on main 98a5503365 (release 0.5.1), sorted by reading only; no test was run for the sorting. Notes: storage/topics/bugfixing-1224b/map-tier-reds-98a5503365.md.

## Acceptance

- The list holds the kind, and warm_held_smoke and warm_kinds_smoke bring no new red.

## Validation

warm_held_smoke, warm_kinds_smoke.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decisions and evidence

2026-12-29: given to the session of fix/fade-owner-1229, which adds the missing row today.

## Decisions and evidence

29 Dec: the fades session tried the missing row and withdrew it: the census never produces rock_mass f=536870935 (Side_kit_cavekit_gate-rock), so an owner in tools/warm_kinds_census.gd has to declare it. Tonight's bake removes the cavekit gates: look again after it, the ticket may fall away.
