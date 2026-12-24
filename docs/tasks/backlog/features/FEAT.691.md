---
id: "FEAT.691"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "House Kit"
verification: {"visual": "The replacement occupies the existing socket once and aligns to the entrance. No stray platform, hidden route or terrain clash. Keep the existing icon when a fit is unproved."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure transformed mesh bounds, entry, scale and terrain against the original socket including a steep valley rejection."
deep_check: "After approval compare approach, selection, entry and return at Bree. Assess Rivendell independently before any switch."
implementers: ["01a290a3-bbc2-75e1-8f13-df40e1108778", "House Kit"]
stage: "in-progress"
branch: "feat/kit-fornost-wear-1221"
worktree: "mume3d-fornost-tharbad"
stage_note: "Readiness audit and prototype only. Trace the actual exterior owner and both approaches. Inventory ordinary standalone sites before any replacement. Preserve special and cultural models."
assignment: {"session": "01a290a3-bbc2-75e1-8f13-df40e1108778", "name": "House Kit", "machine": "archalpha", "worktree": "mume3d-fornost-tharbad", "branch": "feat/kit-fornost-wear-1221", "started": "2026-12-21T01:56:24Z"}
---

# FEAT.691 — Fit city miniatures to existing entrances and local terrain
## Goal and scope

House Kit chat, 2026-12-20. “Make a proper plan, create the tickets and start working on the root causes in Bree.”
Fit city miniatures to existing entrances and local terrain. See [goal 9 and its verification order](../../../plan/house-kit-track.md#prototype-roadmap).
Depends on FIX.1293 and user review. Cases include MAPEDIT.1477.
Capture rooms: 117097

Fact and owner: edge.portal_faces in bake/edges/portals.py.

## Acceptance

- The replacement occupies the existing socket once and aligns to the entrance. No stray platform, hidden route or terrain clash. Keep the existing icon when a fit is unproved.
- Preserve other cities and the Fornost entrance. No rollout or release from this work.

## Validation

Fast check — Measure transformed mesh bounds, entry, scale and terrain against the original socket including a steep valley rejection.

Deep check — After approval compare approach, selection, entry and return at Bree. Assess Rivendell independently before any switch.

## Decisions and evidence

[ADR 0439](../../../adr/0439-house-kit-prototype-uses-one-building-plan-and-measured-supports-acros.md) applies.
The prototype at 204b121891 separates roofs and restores ground openings. It still shows coarse rear surfaces and uncovered special plots.
Each linked player report needs separate evidence. A passing fixture alone leaves visual acceptance pending.

## Handoff / resume

2026-12-20 CET. Local prototype only. Start with the focused check above. Keep open through independent review and user recheck.

## Study and coverage checkpoint, 2026-12-21

The user reaffirmed external views and fixing ordinary buildings everywhere as core goals. The available surface hands Bree to GemStand. The separate outer plan has 3329 pieces including gables over both earth homes and cannot replace the site yet. Prototype 36f28a68d1 includes every declared entrance in the detached site's approach list. Recheck both sides at 117097 and 117063, then 11214 and 11603. One drawn site, no extra portal, no false passage. Verify gate and hedge, ditch and crossings separately. Preserve Fornost at 3373.

## All cities, 24 December 2026

The user: "What about the cities miniatures outside? walls, buildings?" State read from data/overlays/gems_hand.json, layout_hand.json and the crowns: only Bree's miniature is drawn from its own houses (47 of 47 crowns carry a small form; Fornost 0 of 15). Its enclosure there is the general hedge; the stone and timber walls beside the two gates (FEAT.739) are not confirmed in it. Fornost and Tharbad are composed of general pieces, Grey Havens, Caras Galadhon and Ost-in-Edhil are one bought model each, the Beorning village and the orc camp a stock icon. Plan of House kit: each city gets its real houses and its real wall, gates and towers in small, Fornost first after the bake of 24 December, the others as the last step of their own work. Entrances stay where they are.
