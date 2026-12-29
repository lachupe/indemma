---
id: "FIX.646"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-646"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.646 — Cave in the Cliff 13237: an opening in its shell wall towards the river (FIX.636 inside)
## Goal and scope

Follow-up of FIX.636 (Fable's placement, point 5), for the Cave session. 13237 Cave in the Cliff, entered by a way up from 12721 River
Glanduin, "looks out over the valley through which the river" runs: its shell wall towards the river (west) should have the matching
opening, so that inside one sees the valley through the mouth one came in by, not a closed wall or a shaft landing.

## Acceptance

- Inside 13237 the wall towards the river opens where the bank mouth stands outside; no shaft or stair landing left inside.

## Validation

Capture 13237 eyes towards the west after the change.

Named checks: tests/test_cave_shell_ways.py covers the shell's way openings; a new test: test_cave_shell_mouth_opposite.py (to be written by the fix: the shell wall towards the outside bank opens where the mouth stands outside).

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

## Capture

Capture rooms: 13237
Look from the east at the west wall of the cave, towards the river.
## State 2026-12-17 (old-bugs batch 10): premise changed, needs a picture of today's main

On today's layout (store of main c52e8a20d8) space:cave-in-the-cliff is no longer a portal: its display is `miniature` (icon cave),
one room 13237, its front the way up from 12721 River Glanduin, drawn at 12721 as a front portal of look `window`, `inside`, set
toward (4.2, -6.3). FIX.636 (done) seated the outside mouth on 12721's EAST side (the clifftop, sill 1.53), not the west this
ticket names. So the "shaft landing inside the shell" this ticket was written against may be gone, and the side it should open to
is the one the outside mouth now faces.

Wanted: today's main, hour 12.0, eyes inside 13237 looking toward its mouth over 12721 (east, the cliff side) and toward the river:
is there a closed wall, a stair or shaft landing, or does it look out over the valley? If closed, the opening is a cave-shell job
(a vertical way whose outside is a side mouth cut as a side opening): its own design step, not a one-room fix.

## Decisions and evidence

2026-12-26, Bugfixing: still so on main 608a33c999. bank_of() in bake/planes/instance_rules.py gives the bank side, but only the outside reads it; the shell takes the map's exit direction (down) and cuts a floor shaft. A design piece, not a small fix. Notes: storage/topics/bugfixing-1224b/646-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: 13237 has floor shaft, no opening to the river.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
