---
id: "FIX.2411"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the wall at 5581 south is plain until the way is found, or the words are quoted"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/hidden-looks-1231"
worktree: "mume3d-bf-1784"
stage_note: "worker D1"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/hidden-looks-1231", "started": "2026-12-31T08:48:21Z"}
---

# FIX.2411 — A faint blind arch in a tower's court wall marks the place of a hidden door before it is found (5581 south)
## Goal and scope

Request: seen in the pictures of FIX.2389 on 2026-12-30, on main too; not reported by a player.
Outcome: before a hidden way is found, no wall piece stands on its place that a wall without a way would not have.
Depends on: nothing. FIX.2389 opens the wall once the way is found and does not touch this.
Constraints: ADR 0504 (hidden ways are never given away); the words of a room are never dropped: if the room's own words describe an arch there, it stays.

## Acceptance

- The writer of the arch at 5581 south is named: the room's words, the wall kit, or the way itself.
- If the way causes it, the wall is plain there until the way is found, and all such sides of the map are counted.
- If the words cause it, the ticket is closed with the words quoted.

Capture rooms: 5581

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

## Decisions and evidence

Pictures: storage/topics/bugfixing-1224b/2389-sheet.png, first row. A blind arch in a wall comes also from a reading archway on a side without an open way (FIX.1241, side_kits.py blind_of), so the cause is open. A cure in the wall pieces needs a bake.

## Cause, 2026-12-31

No code change. The arch is the frame of a door that the room's own words describe from the start (ADR 0145), so the acceptance holds by the words, quoted: "...a bronze door, which still guards the entrance to the tower, has turned green...". Owed: a follow-up decision, not built: such an openly described door stands behind the tower body until found (tower_ways.gd doorways() cuts only where the face is known secret from the tower side), so only a faint ring shows. Counted: 4 places of that kind, before and after. Proposal: cut the tower body for a described door too and draw it as the words say.
