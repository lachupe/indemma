---
id: "FIX.1377"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Developer switch off: neither the window nor Copy all has 'Drawn here'; on: both have it"}
topic_plan: "self"
fast_check: "rule test on made-up room details"
deep_check: "not needed: one HUD section"
requests: ["MAPEDIT.1357"]
landed: "00fee9da0fae 2026-12-22"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["developer_words_smoke"], "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)", "landed": "00fee9da0fae 2026-12-22", "topic": {}, "recorded_by": "10891b12-1c87-4741-ab79-29a7d9ac4a96"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1377 — "Drawn here" in the room details is shown to every player
## Goal and scope

Request, the user's words:

- MAPEDIT.1357, 2026-12-02, 102616 Dining Hall of the Crown:
  > The room info drawn details should be a developer enabled feature

Outcome:

Add the section only with the developer switch on. Update `docs/current/hud-and-input.md`.

Area: HUD. Priority: small and clear.

### Symptom

The room details window has the section "Drawn here" for everyone.

### Cause

"Proven" means a function was run or the baked data shows it. "Read" means the code only. "Inferred" means neither.

Read: `src/runtime/hud/room_notes_lines.gd:36-45` adds the section always. `FOLDED_SECTIONS` at `room_details_window.gd:56` only folds it.

## Acceptance

- Made-up case: with the switch off, neither the window nor Copy all has "Drawn here". With it on, both have it.

## Validation

A rule test on the made-up case above; the rooms on pictures after the bake.
Capture lines:

```
details:102616:orbit:0:0.6:20
```

## Decisions and evidence

- Map edits: MAPEDIT.1357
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
- check: developer_words_smoke
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md
- recorded_by: c6c9811a-82aa-45a9-bad3-5069b77dd55f

## Verification 2026-12-22: failed

The landing efd2add3708f names it in a `Fixes:` trailer, but its rooms (102616) printed the same before and after the package (tools/room_changes.py show FIX.1377): an unchanged room cannot pass, so it is open again.

## Note 2026-12-23

The 'Verification 2026-12-22: failed' above is void. It came only from an unchanged room print, and the landing efd2add3708f baked nothing, so no room could change (FIX.1571). It also removed the stored review; the same review of 2026-12-22 is recorded again below, unchanged.

## Independent review 2026-12-22 · d893412e0ced · client-bundle-review-4

- reviewer: client-bundle-review-4
- model: opus
- day: 2026-12-22
- sha: d893412e0ced
- verdict: land
- check: developer_words_smoke
- source: arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md; restored 2026-12-23, wiped by the void print check (FIX.1571)
- recorded_by: 10891b12-1c87-4741-ab79-29a7d9ac4a96

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture shows the room details window with the 'Drawn here' section, nor the developer switch off/on: both pictures only show the room info bar (whose Drawn/Read lines appear in the offline free-travel capture), so the developer-only gating of the room details section cannot be judged.
Missing view: room 102616, the room details window open with the developer switch off and on (and the room info bar for a live player), showing 'Drawn here' absent when off and present when on
Capture plan: c74a2ba0d0b3066bd49af540319f8e97873b60c36147a5e9635c103f666539a8

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
