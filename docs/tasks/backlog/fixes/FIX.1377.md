---
id: "FIX.1377"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Mapedits"
verification: {"scenario": "Developer switch off: neither the window nor Copy all has 'Drawn here'; on: both have it"}
topic_plan: "self"
fast_check: "rule test on made-up room details"
deep_check: "not needed: one HUD section"
stage: "handed-over"
branch: "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41"
worktree: "mume3d-fixmeclient"
stage_note: "review of the merge 2026-12-22: three faults, fixed in d893412e0c; no bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-fixmeclient", "branch": "fix/client-bundle-mapedits-1222@d893412e0ceddbd725e1c543cb19a6c49703aa41", "started": "2026-12-22T09:45:47Z"}
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
review: {"reviewer": "client-bundle-review-4", "model": "opus", "day": "2026-12-22", "sha": "d893412e0ced", "verdict": "land", "check": ["developer_words_smoke"], "source": "arch: storage/mapedit-batch/1221/wave3/client/REVIEW-4.md", "topic": {}, "recorded_by": "c6c9811a-82aa-45a9-bad3-5069b77dd55f"}
requests: ["MAPEDIT.1357"]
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
