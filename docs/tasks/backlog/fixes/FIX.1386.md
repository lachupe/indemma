---
id: "FIX.1386"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Gathered berries and fruit draw plants, a grocer's goods draw crates"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "76766a4e4085 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_props_bake.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "76766a4e4085 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1386 — Wild berries and fruit are drawn as a grocer's crates
## Goal and scope

Request, the user's words:

- MAPEDIT.1209, 2026-11-25, 6075 Dreary Forest:
  > this shop like batch of bags with vegetables is not whast the props say here

Outcome:

For what is gathered, keep the registry's kind and take only amount and place from the reread. `produce` stays for rooms that sell.

Area: props. Priority: 108 rooms, by the worker's count.

### Symptom

6075 bakes `produce` from "ten piles of blackberries". 48 rooms do it from berries, 45 from fruit and 15 from crops. 6075 itself is set by hand in the map-edit package of 2026-12-21.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Proven in the data: 6075.
- Read: the registry sends berries to `bush`, fruit to `tree` and crops to `crops`. `bake/props/decide.py` (from line 690) takes the reread's kind instead (`reread_decision()` in `amounts.py`), and that is `produce`, the shop's prop.

## Acceptance

- Made-up case: gathered berries reread as `produce` draw a bush. A grocer's still draws crates.
- 6075 (hand row dropped), 10174 and 108300 show plants. Some of the 108 may be real stores: read the list.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
blackberry:6075:orbit:90:0.6:26
berries:10174:orbit:0:0.6:20
orchard:108300:orbit:0:0.6:26
```

## Decisions and evidence

- Map edits: MAPEDIT.1209
- FEAT.249 (named plants and crops). List of rooms: `<storage>/mapedit-batch/1221/wave2/trolls/fixes.md`, section 1.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Handoff 2026-12-22

Built on fix/1386-wild-berries-1222 @ dcd8ca20cb, not baked. Corrections: 113 rooms, not 108 (110 forage rows, two vegetation.crops, one crops prop); all read, none is a store. The registry sent every forage.fruit to a tree, so strawberries, grapes and inkberries needed a kind by their words. The reread's count is of piles of fruit, so count and amount go and only the place stays. Simulated on 999 rooms: 113 lose the crates, 5 more vineyard or garden rooms change to or gain vines. 6075 needs no hand row. 240 Python tests pass. Unproved: the bake and pictures of 6075, 10174, 108300, 10238.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_props_bake.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
