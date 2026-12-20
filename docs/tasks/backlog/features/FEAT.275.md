---
id: "FEAT.275"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Caves"
stage: "in-progress"
branch: "feat/fallback-275"
worktree: "mume3d"
stage_note: "Trace default pieces in Drawn and count supported fallback evidence by kind. Freeze in effect."
assignment: {"session": "01a292b2-0eca-72e1-9cbb-d44fd12c82a0", "name": "Caves", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/fallback-275", "started": "2026-12-20T21:05:18Z"}
---

# FEAT.275 — S2 Fallback census with a ratchet, and 'fallback' shown in the room panel's Drawn line

## Goal and scope

S2 Fallback census (ratchet). Count every place a fallback piece is drawn (grey slab, portal arch, generic town house, INDOORS interior, one-model icon) where any word source (room name, words, reading, door name) names something else; per piece kind; ceilings only fall (ratchet, rises only by the user's word). The room panel's Drawn line shows "fallback" for such a piece so the user sees it in play.

## Acceptance

- A census tool/report with per-kind counts, and a ratchet file whose ceilings only fall.
- Room panel Drawn line says "fallback" where a fallback piece is drawn (no extra tooltip in play mode; Drawn line only).

## Validation

The census run (counts per kind), ratchet test, `tools/quick_gate.sh`.

## Decisions and evidence

Starts from the known cases: slab (FIX.483), INDOORS caves 217 (FIX.482), mannish town house (FIX.484), portal city (FIX.485). Goes with FEAT.274. Source: HANDOVER-2026-11-13, S2.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: define fallback piece kinds and the word-source match; write the census
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main

## 2026-12-20 Model substitutions

Pushed feat/fallback-275 @ 1498b83189. Standalone room_record.py fallbacks and Drawn share placements. Read-only census at 37d342196a in storage/fallback-275-20261220/report.md. Twelve one-storey inn substitutions (only two-storey stock), two house conflicts, one natural cave conflict. Sent inn gap to House Kit in aad5f1d202e9. Coverage limited to baked selections and supported evidence, not runtime failures. No new tests, gates, bakes or captures during freeze. After clearance run focused tests, review, regenerate full records and notes with store available, verify card and gate.
