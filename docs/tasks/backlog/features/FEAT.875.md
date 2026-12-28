---
id: "FEAT.875"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the button beside the smileys opens stand, rest and sleep; the avatar no longer does"}
topic_plan: "self"
fast_check: "unit frame and console smokes"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "990338c5bbef 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "e3b6f25e697c", "verdict": "land", "check": ["posture_controls_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-124.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "990338c5bbef 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.875 — Posture menu (stand, rest, sleep) moves from the avatar to a button beside the smileys on the command line
## Goal and scope

Request: the user, 2026-12-28: "The sleep, rest, stand menu does not belong to the avatar. place it next to smileys icon?"
Today: the state word under the portrait is the button (FEAT.803, unit_frame.gd posture, posture_menu).
Outcome: a button beside the smileys button in the command line's row (console_panel.gd emote_button) opens the menu. The state word on the avatar stays as plain text.

## Acceptance

- The new button offers the same choices as today, by state (AvatarState.frame_choices), and dismount while riding; it is not shown or is greyed with its reason when nothing can be chosen.
- Nothing on the avatar opens the posture menu any more. The own card at a click on the figure keeps its posture words.
- It looks like its neighbour (size, hit area, tooltip) and fits small windows and every interface scale; pictures go to the user.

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

28 Dec: built and tested (red then green, worker's rented runs), pictures accepted by Bugfixing (874-sheet-1.png, 875-876-sheet-1.png). It is what the user ordered, so it lands without a further look (the user, 28 Dec: "No time for screenshots and complete proof"). With the reviewer (124).

## Independent review 2026-12-28 · e3b6f25e697c · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: e3b6f25e697c
- verdict: land
- check: posture_controls_smoke
- source: storage/topics/bugfixing-1224b/review-independent-124.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
