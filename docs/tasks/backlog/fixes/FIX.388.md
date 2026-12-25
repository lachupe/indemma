---
id: "FIX.388"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.388 — A dock or pier in a realised hand space escapes the bake's dock rule (Hobbiton pier 114593 stands dry)
## Goal and scope

MAPEDIT.328 (the user, 2026-11-04: "Pier is dry", Docks on the Bank of the Water 114593, Hobbiton). `bake/water_bake.py` (docks, ~line 684) gives a dock or pier beside water a deck DOCK_OVER (0.3) over the water and extends the water body under it, but skips every room with `realised` set. 114593 is a room of the hand miniature space:road-to-the-hill (with 2433, floor_by cells), so it is realised, never enters water.json `docks` (9 docks on the whole map, none of them this one), keeps its built floor 1.76 (the road's) and the bank stands between it and The Water 2465 (reach 129, level 1.2227 in the bake of 2026-11-07; the ticket's 0.14 was an older reach id), 0.54 below. The class: a dock or pier whose room belongs to a hand space or miniature never gets the dock rule. Owned paths: bake/water_bake.py (the `realised` skip), bake/hand.py (water_floors / hand_floors for realised rooms).
Interim by hand (batch e3-shire): HS.640 sets 114593 to 1.5234 (what the rule gives); a realised room may ignore it: check heights.json hand_floors at the next bake.

## Acceptance

- 114593 is in water.json `docks` (deck 1.5234 = level + 0.3), the water body reaches under the pier, no bank between.
- A rule: a dock-worded room with a side touching water gets the dock rule also when realised in a hand space, or an explicit hand list of such docks; no check keyed to this room.
- Way to 2433 (road 1.77) from the deck (1.52) stays a short gangway, not a step.

## Validation

Release bake (water stage), then captures of 114593 from the water and the bank; `tools/quick_gate.sh`; list water.json docks before/after (9 -> 10 expected, no other room newly caught). No bake in batch e3-shire.

Named checks: tests/test_dock_water.py asserts that a dock-worded room beside water gets the deck rule also in a hand space.

## Decisions and evidence

Evidence: MAPEDIT.328 and its Outcome; data/world/water.json (arch bake 2026-11-07 22:09) rooms 2465, docks; surface.json plates 114593 (f 1.7628, part [16,8], class city), 2465 (water 1.2227); found.json space:road-to-the-hill (rooms 2433, 114593).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## State 2026-12-17 (old-bugs pass, batch 4): still open, skipped

Today's bake (water.json and heights.json, landing worktree, 2026-12-17): 9 docks, 114593 not among them; it is only in
`deck_fronts` ("dock"). Partly handled since: `bake/water/dock_water.py` `rects(own=False)` lets the water's half toward a
miniature's dock join the dock's body (MAPEDIT.328 named in its docstring), but `bake/water/water_bake.py` still writes a deck floor
only `if not r.get("realised")`, and `dock_water.pier_decks()` skips realised rooms, so a realised dock gets no deck from the rule.
The Water 2465 now stands at 0.2705 while HS.640 holds the pier at 1.5234 (set from the old level 1.2227): the hand interim is now
1.25 over the water, stale. space:road-to-the-hill is still a hand miniature (found.json), and FIX.380's audit lists it as "kept
miniature: hand display or footprint wins (candidate for a hand change)": drawn full size, 114593 would not be realised and the
dock rule would apply with no code change. Either that hand change (the user's) or a rule worker on realised docks (deck floor,
verifier R4, dock_wet) with a bake; HS.640 must go in the same change.

## Capture

Capture rooms: 114593
Look from the west at the pier over the water, then from the east at the bank.

## Map-edit package 2026-12-21

MAPEDIT.328, 114593. Today's numbers: the water is at 0.2705 and the pier at 1.25, still dry. The height statement HS.640 is stale and should be looked at with this fix.

Capture lines: `lhun328:114593:orbit:180:0.5:36`

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commits cd5771dbb5 and 367707430f, a dock of a hand space gets the dock rule. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
