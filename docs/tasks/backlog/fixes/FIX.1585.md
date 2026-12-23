---
id: "FIX.1585"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1585 — Dwarven kit walls hang over a lower floor: a slit under the wall shows the void or the lava behind (37879 north, 96472 north)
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

## Pictures of 2026-12-23

Seen on bake a7fb8319e3 in <storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/gate37879-straight.png and gate96472-straight.png (brighten them): the floor at the wall's line lies up to about a step below the wall's foot, so the room's floor ends and lava or black shows in a long slit under the wall; at 96472 it runs the whole side, both sides of the gate. Outcome: a kit wall's foot always reaches the floor drawn under it, by rule, on sloping and stepped floors too. The half unit between gate and wall is FIX.1566, this is the height.

## Cause being studied 2026-12-23

The session 'Bake and house workers' has a reader on the cause together with FIX.1566 (<storage>/topics/bake-house-workers/1566-study.md). Start no second worker on it before that result.

## Study 2026-12-23

1566-study.md (<storage>/topics/bake-house-workers) does not explain the slit: the bake's ground at the wall is the upper floor, but the game's floor bends down inside the wall line (pictures-bake2/third/gate96472-top.png). House kit takes FIX.1585 and FIX.1566 together.
