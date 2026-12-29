---
id: "FIX.1985"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "111187 and 111188 north open onto a short passage that fades into shadow, never a wall"}
topic_plan: "self"
fast_check: "instance_floors_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "32a69d4a28ff 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "624f8b7cfbc6", "verdict": "land", "check": ["face_opening_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-132.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "32a69d4a28ff 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1985 — Rivendell 111187 north: a stone wall stands behind the open double door
## Goal and scope

Request: found by the bug fixing session on 2026-12-27 in the pictures of FIX.1921; no words of the user.
Outcome: an opened door shows the room or the way behind it, never a wall across the opening.

## Acceptance

- 111187 north and 111188 north open onto the next room, in a picture with the doors open.
- The same case is counted over the map and cured by one rule, not by rooms.
- A hidden way keeps its closed side until it is found (ADR 0504).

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

## Independent review 2026-12-27 · 6507f5d6bf39 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 6507f5d6bf39
- verdict: hold
- check: instance_floors_smoke
- remaining: the stone face stands one cell further back in the same doorway; the count sees only the first cell; no hidden/found test; no measured gather time; 111188 not shown open
- source: storage/topics/bugfixing-1224b/review-independent-55.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-28

2026-12-28 user decision for what appears through the open double door into a separately drawn room before crossing: “A short passage that fades into shadow”. Preserve normal room visibility where the room actually draws and keep hidden exits undiscovered. Applies to the ledge above the Bruinen.

## Decisions and evidence

28 Dec, pictures judged by the bug fixing session (storage/topics/bugfixing-1224b/1985-sheet.png, fix/1985-passage-shadow-1228 @ 8ef0e97fd7): the stone wall is gone at 111187, 111188 and 84 east, shut doors unchanged; cause and rule accepted (the dark stood behind the land's face; 113 of 140 ways into another space had none). NOT yet the user's words 'A short passage that fades into shadow': the opening is nearly flat black. Back to the worker for a visible stretch of floor and walls before the dark.

## Decisions and evidence

28 Dec, second round accepted by the bug fixing session (1985-sheet-2.png, fix/1985-passage-shadow-1228 @ 5a71b7ab4e): behind the open door at 111187 north a short passage with floor, side walls and arch fades into shadow, from the front, the side and above; hidden ways 84 south and 3879 west unfound are plain wall; the cave exit 113256 east is as before. Weakest: from above the fade is slight. To review 115, then batch 1228h.

## Independent review 2026-12-28 · 5a71b7ab4ec7 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 5a71b7ab4ec7
- verdict: hold
- check: face_opening_smoke
- remaining: the panel's side and top faces are pulled through the wall: black line beside the arch, black bars over the doors from above
- source: storage/topics/bugfixing-1224b/review-independent-115.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, 2b7dc64941 judged by Bugfixing on 1985-sheet-3.png: the black line beside the arch is gone, the black bars above the doors seen from above remain. Goes on: the panel draws only inside the opening.

## Independent review 2026-12-28 · 624f8b7cfbc6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 624f8b7cfbc6
- verdict: land
- check: face_opening_smoke
- source: storage/topics/bugfixing-1224b/review-independent-132.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
