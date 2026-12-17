---
id: "FIX.1207"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1207 — A way whose words name a ladder (or a climb) is drawn as stairs, a slope, a hole or a trapdoor when nothing stands beside it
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

## Decision (2026-12-17)

The user, asked whether a ladder named in the words should always be drawn as a ladder: "Always a ladder (Recommended)". The option asked: against a deck side, wall or cliff when there is one, otherwise standing free; the fallback reversed; the 34 change and the climbs follow the same rule. Recorded as ADR 0408 (supersedes ADR 0228's free-standing fallback).

Next action: port every support ADR 0228 names to bake/ways/way_lean.py, delete stand_free()'s stairs/slope turn for climbed kinds, stand the way free as its own kind (`branch: "free"`), a rule test; needs a bake.
