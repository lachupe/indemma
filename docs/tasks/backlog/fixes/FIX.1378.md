---
id: "FIX.1378"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 1280x800 and 1920x1080 the ground takes 30 to 36 percent on opening, the window reaches lower, and a split moved by hand is kept"}
topic_plan: "self"
fast_check: "rule test on the split"
deep_check: "not needed: one HUD window"
requests: ["MAPEDIT.1425"]
landed: "00fee9da0fae 2026-12-22"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["inventory_layout_smoke"], "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)", "landed": "00fee9da0fae 2026-12-22", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1378 — Inventory window: the ground list opens too small, and the window should reach lower
## Goal and scope

Request, the user's words:

- MAPEDIT.1425, 2026-12-10, 3854 By the Gate:
  > ground should have it's place - like 1/3 of the space. The window may be expanded a bit more to the lower part of the window too

Outcome:

The ground takes about a third of the split when the window opens, and the window's default height reaches further down.

Area: HUD. Priority: small; the meaning is our reading.

### Symptom

The split opens at a fixed offset of 96. The least height is 130 for carried things and 80 for the ground.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

- Read: `src/runtime/hud/inventory_window.gd` (split offset and least heights).
- Inferred: that the user means the inventory window. The kept picture shows only the map.

## Acceptance

- Made-up case: at 1280 x 800 and 1920 x 1080 the ground takes 30 to 36 percent on opening. A split moved by hand is kept.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.

## Decisions and evidence

- Map edits: MAPEDIT.1425
- None found.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing (filed while covering all open map edits)
Validation: none
Next action: refine and route, then a fixer
Blockers / unverified: see the proof levels under Cause

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: inventory_layout_smoke
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Verification 2026-12-22: failed

The landing efd2add3708f names it in a `Fixes:` trailer, but its rooms (3854) printed the same before and after the package (tools/room_changes.py show FIX.1378): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The 'Verification 2026-12-22: failed' above is void. It came only from an unchanged room print, and the landing efd2add3708f baked nothing, so no room could change (FIX.1571). It also removed the stored review; the same review of 2026-12-22 is recorded again below, unchanged.

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: inventory_layout_smoke
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the inventory window: both pictures show only the room and the HUD hotbar, so the ground list's share of the split and the window's lower reach cannot be judged.
Missing view: room 3854, player view with the inventory window open at 1280x800 and 1920x1080, showing the ground list's share and the window's lower edge
Capture plan: 3adb7ba5346c6854676ab192d079b735d61e389547a52fcf5005c50829371356

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
