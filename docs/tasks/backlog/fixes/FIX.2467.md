---
id: "FIX.2467"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Rock texture outside a mountain mouth, no black underside under a water exit"}
topic_plan: "self"
fast_check: "smoke of the outside land"
deep_check: "quick_gate --landing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/cave-mouth-land-0101"
worktree: "mume3d-bf-2143"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2143", "branch": "fix/cave-mouth-land-0101", "started": "2026-12-31T19:47:41Z"}
stage_note: "In work since 31 Dec evening, brief in storage/topics/bugfixing-1230/o4-mouths"
---

# FIX.2467 — The land outside a cave's way out has no rock texture and no trees, and black rock shows under the sill at water exits
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: The land outside a cave's mouth looks like the place it leads to, the second step of FIX.2308.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Outside a mountain mouth the land has its rock texture.
- No black underside of the cave shell shows under the sill of a water exit.
- A mouth not found yet shows nothing of its outside.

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

## Note 2026-12-31

Second step of FIX.2308 (the user, 2026-12-31: "Yeah this is already much better, land it"). Seen in storage/topics/bugfixing-1230/way-land-2.jpg: mountain exit has the right colours but no rock texture; no trees outside the forest cave; water pale; at water exits the cave shell's black underside with ragged holes shows under the sill. The last was there before the new land, more of it is exposed now.
