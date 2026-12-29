---
id: "FIX.2252"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Fornost reshaping"
verification: {"visual": "The discovered climb between pond and tunnel has a dry connected landing and visible return above, and stays hidden below until known."}
topic_plan: "self"
fast_check: "Exercise mixed ground and shell landing, both discovery states, and existing cave passage control."
deep_check: "Compare actual floor triangles with the endpoint and approach and inspect both views."
requests: ["605de602ba55b452db4ce04b846928ac", "c7ea487e29e71d8e53dc8c690f305476", "5697625e299322936499acf0a492dba7"]
dropped_requests: ["FIX.1652"]
review: {"reviewer": "Fornost landing independent reviewer", "model": "gpt-6.3-astra", "day": "2026-12-29", "sha": "a97f797379ad", "verdict": "land", "check": ["test_cave_ground_landing.py"], "remaining": "Check recorded pond and tunnel views on the landing bake, including real discovery and descent. Water is separate.", "source": "storage/fornost-city29/landing-review.md", "held_by": ["Fornost landing independent reviewer"], "answers": "Height grid matches the packed discovered patch at all 48 samples, local wall base adjusts to floor while all sealed depths are preserved.", "topic": {}, "recorded_by": "01a2bf6d-e61c-7123-83cc-695339a64851"}
implementers: ["01a2bf6d-e61c-7123-83cc-695339a64851", "Fornost reshaping"]
stage: "handed-over"
branch: "fix/fornost-landing-2252@4c088f1a60be8f7ebdc779c8b94eec05b0982564"
worktree: "mume3d-fornost-2252"
stage_note: "264 tests and 48/48 samples pass after discovery, unchanged depth. Independent LAND a97f797379, only test lint cleanup after that. Final gate 34 modules passed. Inspect landing bake from both rooms and check hidden approach. Water is separate."
assignment: {"session": "01a2bf6d-e61c-7123-83cc-695339a64851", "name": "Fornost reshaping", "machine": "archalpha", "worktree": "mume3d-fornost-2252", "branch": "fix/fornost-landing-2252@4c088f1a60be8f7ebdc779c8b94eec05b0982564", "started": "2026-12-29T03:25:28Z"}
---

# FIX.2252 — Fornost 4020 — ground climb from 3852 ends inside rock outside the tunnel floor, hiding the return

## Goal and scope

The user, 2026-12-29, from A Low, Damp Tunnel 4020: "the cave is broken" and "or rather the landing in the cave, when you come from below. but then there is also no exit down. And no water flowing". From Small Pond under the Cliff 3852: "rusted gate is exit UP, not down". Fornost reshaping asks to keep changes internal.

This ticket covers the landing and return. The dry channel is a separate water issue under FEAT.137. FIX.1652 covers the pond. Keep the existing hidden UP flag on the pond side and the DOWN door in the tunnel. Retain the waterfall, approach, and existing city frame.

## Evidence

In the two builds compared in storage/topics/rv-outdoor-28/cavenotes.md the upper endpoint at x 3429 is 1.484375 m beyond even the furthest floor or wall vertex. The cap extends beyond that point. The current ways record has 4020 down at [5, 2.4, 0], ground true, branch ground, arrow true, no passage. In bake/ways/way_records.py shell_spots skips ground and shell_passages requires a side passage. Neither path feeds this landing to bake/cave_shell/rooms.py spot_ways. Check the actual grate from below and the reverse view after discovery. A changed arrow alone cannot restore the missing floor.

Fact and owner: cave.hidden_way_rock in bake/cave_shell/secrets.py, with the ground path endpoint owned by the way records. See FIX.1938 for the existing discovery rules.

## Acceptance

- Arriving from the pond on a known climb puts the player and return marker on connected tunnel floor. A walk west and back to the grate stays clear of the rock.
- The grate leads down from the tunnel. Hidden ways remain concealed from the unknown side. Preserve the existing exit graph and support, with no change to unrelated open-air climbs.

## Validation

Capture rooms: 4020, 3852

Compare triangle support at the endpoint and along the walk to the chamber with the undiscovered and discovered views. Check an existing two-cave passage and an outdoor climb as controls.

## Independent review 2026-12-29 · 57b436bab0e6 · Fornost landing independent reviewer

- reviewer: Fornost landing independent reviewer
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: 57b436bab0e6
- verdict: hold
- check: test_cave_ground_landing.py
- remaining: Actor height field still reads 1.31875 m at the arrow while the visible floor is 0.03125 m. Align terrain sampling and verify.
- source: storage/fornost-city29/landing-review.md
- holders: Fornost landing independent reviewer
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851

## Request link 2026-12-29

Use the actual 29 December 4020 landing and 3852 rusted grate report cameras. FIX.1652 is a separate pond rendering issue, cited only for scope. (requests 605de602ba55b452db4ce04b846928ac, c7ea487e29e71d8e53dc8c690f305476, 5697625e299322936499acf0a492dba7. dropped FIX.1652, which held requests of its own that are not settled there)

## Independent review 2026-12-29 · a97f797379ad · Fornost landing independent reviewer

- reviewer: Fornost landing independent reviewer
- model: gpt-6.3-astra
- day: 2026-12-29
- sha: a97f797379ad
- verdict: land
- check: test_cave_ground_landing.py
- remaining: Check recorded pond and tunnel views on the landing bake, including real discovery and descent. Water is separate.
- source: storage/fornost-city29/landing-review.md
- held_by: Fornost landing independent reviewer
- answers: Height grid matches the packed discovered patch at all 48 samples, local wall base adjusts to floor while all sealed depths are preserved.
- recorded_by: 01a2bf6d-e61c-7123-83cc-695339a64851
