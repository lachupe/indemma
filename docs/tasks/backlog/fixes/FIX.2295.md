---
id: "FIX.2295"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "a second configure drops the old cuts and holes"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
---

# FIX.2295 — After the world is set up anew the land keeps old floor cuts and holes for a moment
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2E-7, storage/topics/house-kit-proofread-1229/findings.md); by reading.
Outcome: WorldTerrain.configure() forgets what it knew of the last layout, and floor cuts are not asked of a missing ground.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- After a second configure() the cuts and holes are those of the new layout (red before); no error without a ground.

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
