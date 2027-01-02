---
id: "FIX.2558"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixes"
verification: {"test": "shown_people_smoke: the snaring roots are in the room until they are listed, leave or die"}
topic_plan: "self"
fast_check: "tests/shown_people_smoke.gd"
deep_check: "landing gate"
implementers: ["Bugfixes", "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"]
review: {"reviewer": "indemma-reviewer a2cc5f196b7227df2 (independent, read only)", "model": "opus", "day": "2027-01-02", "sha": "4dae25bd26be", "verdict": "land", "check": ["shown_people_smoke"], "source": "storage/topics/bugfixes-session-0102/review.md", "topic": {}, "recorded_by": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f"}
stage: "baking"
branch: "fix/death-and-unlisted-0102"
worktree: "mume3d-bf-session-0102"
stage_note: "package nobake0102d"
assignment: {"session": "ff9fa78b-5f42-53b0-a09d-bdf550cc413f", "name": "Bugfixes", "machine": "archalpha", "worktree": "mume3d-bf-session-0102", "branch": "fix/death-and-unlisted-0102", "started": "2027-01-02T10:59:14Z"}
---

# FIX.2558 — Roots that snare the player are missing from the room panel: a creature the room shows but Room.Chars leaves out is nowhere in the client
## Goal and scope

Request: the user, 2027-01-02, in chat: "There was at least one case when I was in a room with the roots and couldn't see them in the room info. I had to check the transcript and hit them directly."
Outcome: whoever MUME's room display names is in the room panel, drawn and can be targeted, also when Room.Chars leaves them out.

## Acceptance

- In Dense, Tangled Bushes (server id 16765941) the snaring roots are listed and drawn from the first look on.
- Once MUME lists them (they fight) they stay the same figure; they go when they die, leave or the player walks on.
- Nobody MUME lists is shown twice.

## Validation

Checks: shown_people_smoke, room_chars_smoke.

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

## Facts found 2027-01-02

- Session log 11:25:26-11:26:14: "A small tangle of roots is here, snaring YOU." with `Room.Chars.Set []`; the roots came into Room.Chars
  only after "k roots". The room's MMapper.Xml.Element names them in a `character` child.
- All recorded sessions: 1178 creatures in room displays, 14 not in Room.Chars: 5 are roots, 9 left in the same moment.

## Independent review 2027-01-02 · 09e4cb487069 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 09e4cb487069
- verdict: land
- check: shown_people_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Low findings of the review, left open 2027-01-02

None seen in a log: an unlisted creature stays until the next display if a listed look-alike was removed without a line; a line before the Remove takes the unlisted twin; a flee with both an escaped event and a move_out would take two; on walking into an empty room the roots' figure fades instead of vanishing at once; no smoke checks the SessionReaders wiring of RoomChars.watch.

## Independent review 2027-01-02 · 89c02d134e34 · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 89c02d134e34
- verdict: land
- check: shown_people_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f

## Independent review 2027-01-02 · 4dae25bd26be · indemma-reviewer a2cc5f196b7227df2 (independent, read only)

- reviewer: indemma-reviewer a2cc5f196b7227df2 (independent, read only)
- model: opus
- day: 2027-01-02
- sha: 4dae25bd26be
- verdict: land
- check: shown_people_smoke
- source: storage/topics/bugfixes-session-0102/review.md
- recorded_by: ff9fa78b-5f42-53b0-a09d-bdf550cc413f
