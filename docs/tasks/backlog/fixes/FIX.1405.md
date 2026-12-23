---
id: "FIX.1405"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The card names a missing and a drawn thing on the same side"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms after the bake or in play"
landed: "b729c1997ebd 2026-12-23"
landed_work: "b729c1997ebd"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_room_record.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "b729c1997ebd 2026-12-23", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1405 — The room card drops a missing thing on the same side as a drawn one
## Goal and scope

Request: found by the test review of 2026-12-21 (the user: "find uncovered places").
Outcome: the room card names a missing thing that stands on the same side as another drawn thing. `tools/room_notes.py` `stem_set()` takes the side word
as a word of the thing, so "ridge south" (stems ridg, sout) shares half its stems with a drawn "cliff south" and `room_entry()` leaves it out as the same
thing read twice.
Depends on: none
Constraints: FIX.490 (one thing, one line: a thing both drawn and missing stays on Drawn).

Fact and owner: none decided; the card's text only

## Acceptance

- With "cliff south" drawn and "ridge south" missing, the card names both.
- A "long hedge north" drawn and "hedge north" missing is still one line on Drawn (FIX.490).

## Validation

Test-only: `tests/test_room_record.py` with a case for each line above; then the shipped room notes before and after, with the number of lines that come back.

## Decisions and evidence

Read and run 2026-12-21: `stem_set("cliff south") & stem_set("ridge south") == {"sout"}`, half of two stems.

## Handoff / resume

Updated: 2026-12-22
Commit: branch fix/1405-card-same-side-1222
Implemented: tools/room_notes.py says_same(): two items are one thing only when half the words match and at least one shared word is not a side; a side of an unnamed kind ("other north", "built east") is still covered by any drawn thing on that side. Test in tests/test_room_record.py (Notes).
Validation: over all 29991 room records old and new room_entry differ in 126 rooms, 132 lines come back (all on Missing, none lost); thirty read, 29 are a different thing, one ("inn ruins south" beside "remains of a two-storey inn south") is the same inn, missed because stem_set() drops words of three letters.
Next action: regenerate data/world/room_notes.json.gz with tools/room_record.py notes (needs data/world/room_records of the main checkout); no bake, no client twin.
Blockers / unverified: the three-letter word gap is not part of this ticket.

## Lead's reading 2026-12-22

Code read and agreed (fix/1405-card-same-side-1222 @ 61483050a1): a shared side word is no shared thing; 132 missing lines come back in 126 rooms. NOT visible to anybody until data/world/room_notes.json.gz is made anew, and it must not be made from the main checkout's data/world/room_records: those are of 2026-11-12, older than the re-keying of every room (FIX.915, 2026-12-05). Order: a fresh room_record run on the world of the 13:00 bake, then room_record.py notes. Known leftover: words under four letters never match, so 'inn ruins south' stands beside 'remains of a two-storey inn south'.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_room_record.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
