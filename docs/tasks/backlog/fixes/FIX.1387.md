---
id: "FIX.1387"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A sentence about a level side says nothing about the way up or down"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Big Stabilization", "Mapedit orphans", "Mapedits", "aa82079d-2d62-4806-aa7d-f30a19e14972"]
review: {"reviewer": "Fresh Opus review of orphan batch", "model": "opus", "day": "2026-12-27", "sha": "9b8c5f559c", "verdict": "land", "check": ["test_way_kinds.py"], "remaining": "Spec applied, a new measurement and the 5926 picture.", "source": "Opus re-review at 9b8c5f559c, 2026-12-27", "topic": {}, "recorded_by": "5ca783d7-c4f8-40ba-9cc1-e11b40cb304e"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1387 — A sentence about a level side decides what a way up or down looks like
## Goal and scope

Request, the user's words:

- MAPEDIT.1359, 2026-12-05, 5926 Secluded Valley:
  > exit down is quite broken

Outcome:

Drop a sentence that names a level side the room has an exit on, unless it also names up, down or the way itself.

Area: ways / words. Priority: up to 112 sentences, an upper bound.

### Symptom

5926 down is a `climb`. Its evidence speaks of "The western side of this bowl in the terrain". The down way is a hidden door named "tangle". Picture: `<keep>/finds/request-pictures/MAPEDIT.1359.webp`, a black pit with two rocks.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: the kind and its evidence.
- Read: `gather()` in `bake/ways/kinds.py` keeps a sentence with neither an up nor a down word at score 1.
- Not proven: that the kind makes the black pit. The cut in the ground may do it.

## Acceptance

- Made-up case: "The western side is steep" with an exit west says nothing about the way down.
- 5926 down is no `climb` from that sentence, and its picture shows no black pit.
- The 112 sentences are listed before and after.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
dip:5926:orbit:334:0.58:30
```

## Decisions and evidence

- Map edits: MAPEDIT.1359
- FIX.1192 (ways down).

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Refined 2026-12-22 (plan only)

Corrections. The count: 47 deciding sentences name a level side with an exit and no up or down (101 with any level side); 112 was not reproduced. The pit in the picture fits WayBuilder.throat(), the painted opening deleted by 91a2d3c278 (FIX.879), drawn for every kind, so the kind did not make it; that the player's client still lacked that commit is inferred, and a new picture of 5926 is needed. The ticket's rule (drop the sentence) changes 32 pairs and makes 12 worse; a gentler rule (count it only when nothing else speaks, keep built devices) changes 22 and makes 5 worse. No code changed; the adviser must choose. Plan and all sentences: <storage>/topics/stabilize-1221/plans3/FIX.1387.md and FIX.1387-sentences.md.

## Decided by Fable, 2026-12-22

The rule waits: first FIX.1384 lands, then FIX.1441 (one door name per way), then cracks and crevices read as holes, then this ticket is measured anew with the gentler rule. No hand line for 5926; one picture of it on the 13:00 bake goes to the user, but the ticket does not close on it (ADVICE3.md).

## Independent review 2026-12-27 · 9b8c5f559c · Fresh Opus review of orphan batch

- reviewer: Fresh Opus review of orphan batch
- model: opus
- day: 2026-12-27
- sha: 9b8c5f559c
- verdict: land
- check: test_way_kinds.py
- remaining: Spec applied, a new measurement and the 5926 picture.
- source: Opus re-review at 9b8c5f559c, 2026-12-27
- recorded_by: 5ca783d7-c4f8-40ba-9cc1-e11b40cb304e

## Handed to the coordinator 2026-12-27

Its work is on claude/mapedit-orphans-1227-abd506 at ba7ff617707a34f188d30e357562076b5b1240c7, sent with PLEASE LAND (message 898010e3ea45). No Fixes trailer; after landing, what the review record names as remaining is still open.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
