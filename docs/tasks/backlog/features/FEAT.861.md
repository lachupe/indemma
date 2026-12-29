---
id: "FEAT.861"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Room-specific elven architecture follows the readings without changing movement or exposing hidden rooms"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Compare kit assignments against room texts and audit coverage"
deep_check: "Inspect generated exteriors and interiors on the next baked world"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit"]
landed: "afd13fdd763e 2026-12-29"
landed_work: "c6f6669b6688"
review: {"reviewer": "elvenfresh", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "273aa8e3b6dc", "verdict": "land", "check": ["test_outlying_elven.py", "test_homes.py"], "remaining": "Visual verification on the next baked world remains pending.", "source": "Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "afd13fdd763e 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FEAT.861 — Remaining outlying elven places fit the current elven house kit
## Goal and scope

The user on 28 December 2026 wrote “Yes, please. Have workers go through all the remaining elven places and adapt them to the new kit. Give Amanrandil a proper marble temple of his own.

And also start a very important worker on ost-in-edhil. At first just may be update the elven kit, and may be fix the low hanging fruits - most obvious issues”

Census and adapt outlying elven places outside the three existing kit towns, Alkarambar and Ost-in-Edhil.

## Acceptance

- Each candidate is accounted for. Eligible buildings use the kit and specialist, open or unrelated rooms retain their intended form.
- Preserve exits, room connectivity, hidden places and authored materials. Check each change against room evidence.

## Validation

Compare room assignments and kit plans, then inspect representative rooms in the next baked world.

## Note 2026-12-28

Elven places census and checks in storage/topics/elven-1228/outlying.md. Rural exteriors, 7 fitted rooms, 23 additional roofs, 13 weathered village covers and 6 Havens joined ridge variants. All 4,747 profiles fit after review. Preserve Lórien's specialist talans, carved pavilion 119481 and thatched workshop 21932. Check their custom artwork in future. Specialist exteriors delegated separately under FEAT.863. The cellar at 110628 and pasture fence portal stay. Earlier village trial rooms reproduce 13/13 original covers before the change. Regenerate on next combined baked world.

## Independent review 2026-12-28 · 00fa4749e601 · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 00fa4749e601
- verdict: land
- check: test_outlying_elven.py, test_homes.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh at 00fa4749e6, 25 fields across 16 rooms. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Independent review 2026-12-28 · 273aa8e3b6dc · elvenfresh

- reviewer: elvenfresh
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 273aa8e3b6dc
- verdict: land
- check: test_outlying_elven.py, test_homes.py
- remaining: Visual verification on the next baked world remains pending.
- source: Independent final comparison by elvenfresh, 25 fields across 16 rooms. Retry cleared at 273aa8e3b6, import order and Bake merges. See storage/topics/elven-1228/review2.md and review1.md.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
