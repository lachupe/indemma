---
id: "FIX.657"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.657 — Trollshaws cave (the Warrens, from 109641 Rocky Shelter) drawn with no walls and no cave shell; cave PackedByteArray out-of-bounds error
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Goal and scope

The user, 2026-11-26: "Warrens caves, starting with room 109641, for example, are completely broken. No wall, no cave
system." And: "there is an error message, about cave PackedByteArray accessing out of bounds".
109641 Rocky Shelter (mume:7501073, trollshaws; a hollow in a ravine wall, a bear fur over the inner way north to 109642)
belongs to space:the-trollshaws (rule displaced S-2). found.json spaces lists 234 rooms for it, the bake section 170:
the new map (nazgum+Faine 2026-11-25) changed this cave. Find why the place draws neither walls nor the cave shell, and
the out-of-bounds read (likely a cave_shell.bin index past its array for rooms the new map added), and fix both by rule.

## Acceptance

- 109641 and the rooms north of it: inside the cave shell (rock round them, a ceiling), the ravine mouth south.
- No PackedByteArray out-of-bounds error at load or in play anywhere; the reader guards its index and a check says why.
- Census: every cave-kind space room is in the shell or drawn by its own rule; 0 rooms with neither.

## Validation

Pictures after the bake: 109641 (play, eyes0), 109642, two deep rooms of the place.

## Decisions and evidence

The user 2026-11-26: works after a reload; stale data in the running game. Closed with a reader bounds guard.
(Evidence: the error is in the session log archived at 00:19, a session that ran across the 00:05 landing that renamed a new
cave_shell.bin over the name. CaveShellFile now reads every section through the handle its header came from, holds each section and
record to its bounds and warns once why; tests/cave_shell_file_smoke.gd. The bake's cave step also checks the file reads whole,
bake/cave_shell/checks.py file_faults(). No census, per the coordinator.)
