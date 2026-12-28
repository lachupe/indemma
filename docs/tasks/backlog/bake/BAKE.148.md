---
id: "BAKE.148"
kind: "bake"
status: "done"
priority: "P3"
area: "fix"
renamed_from: ["FIX.1393"]
owner: "unassigned"
verification: {"scenario": "A wave list naming an unknown space gives one clear message before the bake and no crash"}
topic_plan: "self"
fast_check: "a rule test on a made-up wave list"
deep_check: "quick gate"
landed: "9e17d4546611 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "c412d436e2b6", "verdict": "land", "check": ["test_input_guards.py"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-1652.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "9e17d4546611 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.148 — A space named in the cave shell's waves that no longer exists stops the bake
## Goal and scope

Request, the user's words:

- MAPEDIT.1212, 2026-11-25, 109529 Troll Burrow:
  > join northern and this instances! its one space

Outcome:

Report a listed name without a frame before the bake, and name it.

Area: cave shell. Priority: does not show today; joining spaces can trigger it.

### Symptom

The user's words ask for the two instances to be joined, which the map-edit package of 2026-12-21 does. Joining takes a name away that `data/cave_shell_waves.json` still lists.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `bake/cave_shell/rooms.py:790` reads `table["frames"][frame]` with no check for each listed name. No listed name is missing today.

## Acceptance

- Made-up case: a wave list with an unknown space gives one clear message and no crash.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
join:109529:orbit:180:0.9:60
```

## Decisions and evidence

- Map edits: MAPEDIT.1212
- The map-edit package of 2026-12-21 takes the joined spaces out of the list.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-25 · c412d436e2b6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: c412d436e2b6
- verdict: land
- check: test_input_guards.py
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-1652.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
