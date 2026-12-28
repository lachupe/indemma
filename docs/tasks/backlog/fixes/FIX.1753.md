---
id: "FIX.1753"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Black slate ceilings in 119778 119779 and 119800 draw dark slate while white/unnamed elven stone stays pale"}
topic_plan: "self"
fast_check: "test_readings_materials.py, ceilings_smoke"
deep_check: "pictures of 119779 and 119800 after bake"
landed: "92a79ddf62ef 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "92a79ddf62ef", "verdict": "land", "check": ["ceilings_smoke"], "remaining": "Needs the bake; then lay_roof_record goes. A saved run of test_readings_materials.py.", "source": "storage/topics/bugfixing-1224b/review-independent-1753.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "92a79ddf62ef 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1753"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1753 — A ceiling of black slate is drawn as pale dressed stone (119778, 119779, 119800)
## Goal and scope

Request: found by the review of FIX.1702 (Bugfixing session, 2026-12-25).
Outcome: a ceiling the words call black or dark slate looks like dark slate, not like the pale stone of its people.

## Acceptance

- 119779 ("the ceiling is made of another massive sheet of black slate") and 119778 ("the large sheet of black slate") draw a dark slate ceiling.
- 119800 ("a huge piece of slate forms the ceiling") draws slate.
- Elven rooms whose words name white or no colour keep the pale dressed stone.

## Validation

test_readings_materials.py, ceilings_smoke; a picture of 119779 and 119800 after the bake.

## Decisions and evidence

No dark slate or dark stone ceiling exists: `slate` in materials.json is roof tiles, and the roof record holds one `named` layer per people, without a colour. Before FIX.1702 these rooms had white plaster.
Source: storage/topics/bugfixing-1224b/review-independent-1702.md.

## Independent review 2026-12-26 · 92a79ddf62ef · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 92a79ddf62ef
- verdict: land
- check: ceilings_smoke
- remaining: Needs the bake; then lay_roof_record goes. A saved run of test_readings_materials.py.
- source: storage/topics/bugfixing-1224b/review-independent-1753.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
