---
id: "FIX.2359"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "connected_profile_smoke over a change of character in every packet order"}
topic_plan: "self"
fast_check: "connected_profile_smoke"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-1784"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:47Z"}
---

# FIX.2359 — A change of character can count the first room for the character that left, or not at all
## Goal and scope

Request: found by independent review 173 of FIX.2320 (30 Dec), by reading; nobody has seen it in play.
Cause: CharVitals.clear() keeps the old `character` when a character leaves. If the next one's Room.Info and position come before Char.Name, note_visit() still takes it for the old one.
Outcome: the first room is counted for the character who stands in it, in every order of the packets.

## Acceptance

- A leaves, B's Room.Info and position come before Char.Name: the room is not counted for A's profile.
- The same order with B's profile already chosen on the account screen: B's first room is learned without a typed look.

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

## Independent review 2026-12-30 · 83af2e05aadf · Bugfixing main session (the held test corrected as review 174 asked; run 1230-012221 follow-up 4 of 4)

- reviewer: Bugfixing main session (the held test corrected as review 174 asked; run 1230-012221 follow-up 4 of 4)
- model: opus
- day: 2026-12-30
- sha: 83af2e05aadf
- verdict: land
- check: slot_switch_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
