---
id: "FIX.2201"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Carry tree cover down Rivendell's slopes from rim to river in groups. Preserve water, roads and the sightlines to the dome, bridge and falls."}
topic_plan: "self"
fast_check: "Check distribution across heights and exclusions"
deep_check: "7995 and 8036 matching camera captures"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "a16d33e19be9 2026-12-29"
review: {"reviewer": "boughreview and boughfresh", "model": "Codex", "day": "2026-12-28", "sha": "a16d33e19be9", "verdict": "land", "check": ["test_hillside.py"], "remaining": "Inspect the baked descent, bridge, gallery plaque and rim on the combined map.", "source": "storage/topics/rivendell-final-1228/bough-review.md and bough-fresh.md", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "a16d33e19be9 2026-12-29"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2201 — Carry Rivendell tree cover down the valley from rim to river
## Goal and scope

User, 28 December 2026, “Can we add more trees in the valley? From top to bottm, basically. I still do not like that its so bald”

Follow ADR 0548 and ADR 0171. Preserve room layout and walking routes.

## Acceptance

- Carry tree cover down Rivendell's slopes from rim to river in groups. Preserve water, roads and the sightlines to the dome, bridge and falls.
- Inspect the entrance from the descent at 7995 in clear daylight.

## Validation

Check distribution across heights and exclusions. Check against storage/topics/rivendell-final-1228/entry-x on Arch.

## Decisions and evidence

The previous preview showed a thinly supported upper room and extensive bare hillside from the descent.

## Handoff / resume

House kit Rivendell. Based on fix/rv-light-28.

## Independent review 2026-12-28 · a16d33e19be9 · boughreview and boughfresh

- reviewer: boughreview and boughfresh
- model: Codex
- day: 2026-12-28
- sha: a16d33e19be9
- verdict: land
- check: test_hillside.py
- remaining: Inspect the baked descent, bridge, gallery plaque and rim on the combined map.
- source: storage/topics/rivendell-final-1228/bough-review.md and bough-fresh.md
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
