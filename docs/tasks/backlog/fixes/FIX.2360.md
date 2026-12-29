---
id: "FIX.2360"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "29a42101-26b3-5da6-908d-7615aaec9d97"
verification: {"scenario": "in pictures of 21851, 21890 and 21807 the mallorns pass through openings in the flet deck"}
topic_plan: "self"
fast_check: "tests/dressing_flet_keep_out_smoke.gd"
deep_check: "pictures on the rented machine"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97"]
stage: "in-progress"
branch: "fix/flet-mallorns-1230"
worktree: "mume3d-red-woods"
assignment: {"session": "29a42101-26b3-5da6-908d-7615aaec9d97", "name": "29a42101-26b3-5da6-908d-7615aaec9d97", "machine": "archalpha", "worktree": "mume3d-red-woods", "branch": "fix/flet-mallorns-1230", "started": "2026-12-29T23:23:17Z"}
---

# FIX.2360 — Cerin Amroth: mallorns stand again, trunks through openings in the flet deck
## Goal and scope

Request: the user, 2026-12-30, on the session's proposal to stand the mallorns again with openings in the platform:
"Ok, bring them back and lets see how it looks like."
Outcome: the mallorns a943d715f8 dropped under elven flets stand again; the flet deck is cut round each trunk. The
commit's other parts (shrine, golden crowns, low side trees) stay.
Depends on: none
Constraints: walking space and ladder on the flet stay unblocked. Not to be landed before the user has seen pictures.

Fact and owner: none (`tools/facts.py who dressing_keep_outs.gd` names no fact).

## Acceptance

- A mallorn under a flet stands unless its trunk would cross the flet's exit lanes, its middle or its ladder opening.
- The flet deck has an opening round each mallorn trunk that passes it.
- Other tall trees under flets stay dropped.
- The user gets pictures of rooms 21851, 21890 and 21807.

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
