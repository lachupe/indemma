---
id: "FEAT.911"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
requests: ["MAPEDIT.1787"]
track: "Combat track"
---

# FEAT.911 — Fighters ready the next blow and strike when it lands, timed from the fight so far
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Request link 2026-12-30

IDEA, not to be built yet. The user, 2026-12-30: "That is just an idea, do not push it yet. But a promising one. Hard, but promising. File a ticket, rank it high". From the report MAPEDIT.1787: "In combat we can time hits with our current weapon and choreograph the whole preparing for strike, getting very ready, landing a strike. just by knowing timings and state of the combat". Design so far (30 Dec, nothing built): Facts we have: a blow event arrives when MUME prints it, with actor, target, verb (weapon class), outcome; Char.Vitals gives the opponent and position; Room.Chars who fights whom; bash, flee, cast events interrupt. Nothing announces the next blow. Today the swing starts when the line arrives and contact follows by the clip's impact time (CombatBlows, queue capped at 0.5 s for the player, 0.9 s others). Measured from the captures in the private backup (arrival gaps between blows of one actor): own median 4.8 s (p10 3.0, p90 9.1, 175 gaps); others median 3.1 s (p25 2.5, p75 3.8, 503 gaps; same-named fighters and switched-off misses blur these). So the beat is only loosely predictable. Phases: guard (in a fight), ready (weapon drawn back slowly, a pose that can be held; entered from the early edge of that fighter's expected gap), strike (starts only on the real event, from whatever pose the figure is in), recover. The estimate is a running median per fighter and weapon, forgotten when the fight or weapon changes; one timer per fighter, no per-frame work beyond the animation. Wrong prediction: blow early, blend from guard straight into the swing as today; blow late, hold the ready pose, and past the late edge (p90) relax to guard; several attacks in one round, the queue plays them as now with no new ready pose. Risks: a ready pose reads as information the game did not give; with this spread it may often be held for seconds; bash, spells, flight and position changes must cancel it; lag shifts arrivals; it needs a readied pose per weapon class in the library (not checked whether one exists). Recommended first step: measure the gap per weapon from play logs.
