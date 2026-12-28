---
id: "FEAT.876"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the Group button in the lower right column opens the Group window and nothing stands beside the cards"}
topic_plan: "self"
fast_check: "menu_smoke, group_frames_smoke, hud_smoke, group_cards_drag_smoke"
deep_check: "landing gate and pictures"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "720ee8e852eb 2026-12-28"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "a74c2dca910b", "verdict": "land", "check": ["menu_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-124.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "720ee8e852eb 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FEAT.876 — The Group button moves from the group cards into the people group of the lower right button column
## Goal and scope

Request: the user, 2026-12-28: "group button also takes a bunch of place. May be it belongs LEFT UP of the avatar", corrected at once: "No, place it with the other tools and buttons in the right lower corner, in the group it most belongs to".
Outcome: Group stands in the lower right column (side_column.gd) in the group of Who, Where, Whois and Comms; the room kept for it beside the group cards is given back.
Changes the place FEAT.812 gave it.

## Acceptance

- The button opens and closes the Group window from its new place, with picture, key hint and pressed state like its neighbours.
- No button and no empty room beside the group cards or in the top row, with a group and without one.
- The column fits at 1280x720 and at a large interface scale; pictures go to the user.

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

## Independent review 2026-12-28 · a74c2dca910b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: a74c2dca910b
- verdict: land
- check: menu_smoke
- source: storage/topics/bugfixing-1224b/review-independent-124.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
