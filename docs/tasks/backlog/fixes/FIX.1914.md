---
id: "FIX.1914"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"test": "red before the cure, green after"}
topic_plan: "self"
fast_check: "rule test of the changed decision"
deep_check: "whole-map count before and after, and landing gate"
implementers: ["5e341e68-4e1d-42c8-b985-b59ab043149b", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "claude/fix-1902-1914-misread-texts-662018"
worktree: "eloquent-montalcini-c31023"
assignment: {"session": "5e341e68-4e1d-42c8-b985-b59ab043149b", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "eloquent-montalcini-c31023", "branch": "claude/fix-1902-1914-misread-texts-662018", "started": "2026-12-26T20:51:27Z"}
---

# FIX.1914 — White ice spikes close a side because the text calls the water icy (15558 to 15607; 103 sides carry ice)
## Goal and scope

Request: from the worker of FIX.1893 (## Decisions and evidence); the user, 2026-12-26: "Start misread texts", "fix bugs AT ROOT CAUSE".
Outcome: a side carries ice pieces only where the words put ice at that side; a word that describes water, wind or cold does not.
Depends on: none.
Constraints: a closed side never becomes an open hole; readings follow the words.

Fact and owner: the kind of barrier at a side: WORD_KINDS in bake/side_pieces/side_compose.py.

## Acceptance

- 15607 and its group carry no ice where only the water is icy.
- All 103 sides with ice judged against their sentence, with a list; sides where ice really stands keep it.

## Validation

test_side_word_kinds.py (new; the lead names it, the worker may rename it here): red before, green after. Whole-map count before and after. Landing gate. After a side bake: 15558 to 15607.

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

From FIX.1893's worker (storage/topics/bugfixing-1224b/1782-findings.md): bake/side_pieces/side_compose.py:142 reads 'icy' as an ice barrier. 15607: 'through an opening low down in the eastern wall the icy black water flows turbulently' describes the water. 103 sides on the map carry ice pieces; the other 102 are not judged. Needs a side bake.
