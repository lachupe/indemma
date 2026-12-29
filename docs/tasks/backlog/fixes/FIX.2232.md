---
id: "FIX.2232"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "01a2c100-e535-7072-8621-61f15c1e2549"
verification: {"test": "props_smoke checks 118890 chains and 784 lamp within existing shell wall clearances"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "hung_rock_smoke and hung_ways_smoke check drawn rock and way clearance"
review: {"reviewer": "rock_high", "model": "Codex", "day": "2026-12-29", "sha": "01eca710ecfd", "verdict": "land", "check": ["props_smoke", "hung_rock_smoke", "hung_ways_smoke"], "remaining": "Visual check after package", "source": "Independent reviews storage/ered1228/shackle-first.md and shackle-second.md", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276"}
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276", "01a2c100-e535-7072-8621-61f15c1e2549"]
stage: "baking"
branch: "fix/shackles-2232"
worktree: "mume3d-shackles-2232"
stage_note: "package nb15"
assignment: {"session": "01a2c100-e535-7072-8621-61f15c1e2549", "name": "01a2c100-e535-7072-8621-61f15c1e2549", "machine": "archalpha", "worktree": "mume3d-shackles-2232", "branch": "fix/shackles-2232", "started": "2026-12-29T08:54:58Z"}
---

# FIX.2232 — The chains in the troll cave 118890 hang half a metre inside the rock
## Goal and scope

The shared props test found the Wall of Crude Chains with shackles behind the cave surface. This blocks the Blue Mountains handover. Preserve the existing clearances for all wall props.

## Acceptance

- The backs of the shackles in room 118890 meet the rock within the existing wall tolerance.
- The lamp in the Glittering Caves in room 784 stays within the same tolerance.
- Keep the existing prop tests and all checks for clear doorways.

## Validation

Run props_smoke on the changed code and the combined landing gate. Compare both sites against the measurements below.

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

## Evidence

props_smoke is red on main 53af619a02 and on 73a015a387 (FIX.2182, the dwarven pier rule): shackles of 118890 hang at -0.48 and -0.59 off the rock. On its parent 08830d8261 these two pass, but the lamp of 784 (Glittering Caves) fails at -0.31. So the seat of hung things in shell caves shifts with the slot order; look at HungOnRock and the slot chosen, not at the piers (the cave has none). Runs: storage/rented/results/probe-hk-props-*.

## Independent review 2026-12-29 · 01eca710ecfd · rock_high

- reviewer: rock_high
- model: Codex
- day: 2026-12-29
- sha: 01eca710ecfd
- verdict: land
- check: props_smoke, hung_rock_smoke, hung_ways_smoke
- remaining: Visual check after package
- source: Independent reviews storage/ered1228/shackle-first.md and shackle-second.md
- recorded_by: 01a2ba4d-b192-75e2-bff2-b749acf4a276
