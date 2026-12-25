---
id: "FEAT.275"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "d85ed13fc05e 2026-12-21"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## 2026-12-21 Shared walls and model fit

Engine follow-up. feat/fallback-275 @9cc93bea5fbdffc7283972c7705cd1c33dcbba0a keeps explicitly uncut natural interiors when adjoining worked walls win ownership. Existing edge 110062 north is the example, not a room override. feat/model-evidence-274 @4a823b2dd882873068695b1fdb7c9a30a059805b builds on settlement and entrance evidence. In-place selection and doorway replacements use storey fit, roof and edges share standing_for, and turned fronts take the actual exit. House Kit notified about seven named inns lacking a one-storey piece. Two branches pushed. Static git diff checks clean. Testing held. Run test_edges_kits, test_edges_houses, test_edges_portals, layout, model pool, facts, gate, and fresh review after thaw. Recount against new bake before adjusting any ceiling.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
