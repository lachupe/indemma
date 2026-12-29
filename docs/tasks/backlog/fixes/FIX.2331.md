---
id: "FIX.2331"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2331 — The land in front of 16 rock mouths lies higher than their sill and covers the foot of the opening
## Goal and scope

Request: rest of FIX.2312, counted 2026-12-29: 780 west, 8598 east, 14674 east, 106158 north, 106628 east, 107238 east, 108027 west, 111475 east, 111713 south and north, 111856 east, 112226 west, 113099 north, 114131 west, 119310 north, 119318 east.
Outcome: the baked land in front of a rock mouth is level with its sill.
Depends on: FIX.2312
Constraints: the bake cures the land; knob_seat_smoke (no air under the rock) is not loosened; goes with a bake.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Mouths with land over the lowest quarter of the opening: 16 of 83 today, 0 after the bake, or each rest named with its reason.
- knob_seat_smoke stays green.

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
