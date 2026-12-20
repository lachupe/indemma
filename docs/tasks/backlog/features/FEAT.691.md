---
id: "FEAT.691"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The replacement occupies the existing socket once and aligns to the entrance. No stray platform, hidden route or terrain clash. Keep the existing icon when a fit is unproved."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Measure transformed mesh bounds, entry, scale and terrain against the original socket including a steep valley rejection."
deep_check: "After approval compare approach, selection, entry and return at Bree. Assess Rivendell independently before any switch."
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
