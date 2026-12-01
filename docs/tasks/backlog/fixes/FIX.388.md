---
id: "FIX.388"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
