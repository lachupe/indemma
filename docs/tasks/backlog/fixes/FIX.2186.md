---
id: "FIX.2186"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Hardening"
verification: {"scenario": "no porch lamp and no lit window marks a hidden way before it is found; both show once it is"}
topic_plan: "self"
fast_check: "a smoke red before the cure"
deep_check: "landing gate and night pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "1376400bbfc3 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "6c27e9c6447f", "verdict": "land", "check": ["secret_lamp_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-135.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "1376400bbfc3 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2186 — A porch lamp and lit windows show where a secret way is
## Goal and scope

Request: filed with the title only; rooms and author not named. Case and count to be found first.
Outcome: no porch lamp, lit window or other light points at a hidden way before it is found (ADR 0504); ways the rooms describe openly keep theirs.

## Acceptance

- Unfound: no porch lamp and no lit window that marks the hidden way. Found, or discovery off: both show.
- An openly described way (covered: false) keeps its lamp and window.
- The places are counted over the whole map; the cure is a rule with a test red before it.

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

28 Dec, Bugfixing: House kit built the same cure (fix/secret-way-lamp-1228 @ 2c5fcbb0b5, handed to the coordinator, gate and two reviews by their word); theirs lands, fix/2186-secret-lamp-1228 @ 5947bdd2c2 is dropped. Left, by reading: secret ways described openly (covered: false; ADR 0504) go dark too in their version. Small follow-up fix/2186-open-ways-1228 on top of theirs.

## Decisions and evidence

28 Dec: follow-up fix/2186-open-ways-1228 @ 2078675274 judged on 2186-sheet.png: the openly described house keeps its lamp, the covered one is dark. Test red on 3 new cases before, 4 of 4 green after (worker's runs). Rulings: houses whose picked front is plain stay lit though another side hides a way (26 places); the model's own shut door on a covered house stays (the user accepted painted shut doors). With the reviewer (121). Lands only after House kit's fix/secret-way-lamp-1228 @ 2c5fcbb0b5.

## Independent review 2026-12-28 · 2078675274ee · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 2078675274ee
- verdict: hold
- check: secret_lamp_smoke
- source: storage/topics/bugfixing-1224b/review-independent-121.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec: review 121 HOLD on 2078675274: after a visit inside, a covered unfound door gets its lamp back. Back to the worker: ask the street face's own rule, turn the smoke case round.

## Decisions and evidence

28 Dec: the fault of review 121 is cured on fix/2186-open-ways-1228 @ 716e0408e5 (asks HouseDoor.kept_from; smoke red before, 4 of 4 green after, worker's runs). With the reviewer (123). Lead: HouseDoor.drawn_face asks side_concealed too; being proved on fix/drawn-face-kept-1228.

## Independent review 2026-12-28 · 716e0408e58a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 716e0408e58a
- verdict: land
- check: secret_lamp_smoke
- source: storage/topics/bugfixing-1224b/review-independent-123.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-29 · 6c27e9c6447f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 6c27e9c6447f
- verdict: land
- check: secret_lamp_smoke
- source: storage/topics/bugfixing-1224b/review-independent-135.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
