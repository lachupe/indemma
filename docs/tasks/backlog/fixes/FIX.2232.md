---
id: "FIX.2232"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "props_smoke checks 118890 chains and 784 lamp within existing shell wall clearances"}
topic_plan: "self"
fast_check: "props_smoke"
deep_check: "hung_rock_smoke and hung_ways_smoke check drawn rock and way clearance"
implementers: ["01a2ba4d-b192-75e2-bff2-b749acf4a276", "01a2c100-e535-7072-8621-61f15c1e2549"]
landed: "d112c8969164 2026-12-29"
landed_work: "01eca710ecfd"
review: {"reviewer": "rock_high", "model": "Codex", "day": "2026-12-29", "sha": "01eca710ecfd", "verdict": "land", "check": ["props_smoke", "hung_rock_smoke", "hung_ways_smoke"], "remaining": "Visual check after package", "source": "Independent reviews storage/ered1228/shackle-first.md and shackle-second.md", "topic": {}, "recorded_by": "01a2ba4d-b192-75e2-bff2-b749acf4a276", "landed": "d112c8969164 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
