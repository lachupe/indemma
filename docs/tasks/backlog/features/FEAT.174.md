---
id: "FEAT.174"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.174 — Covered floors as a ground texture: what the reading says covers the floor (flowers, rugs, leaves, moss) drawn as a texture or decal
## Goal and scope

A floor or ground the room's reading says is covered (`amount: covers` in data/overlays/props.json.gz items, from the
FEAT.126 amount reread in data/props/readings_rr7.jsonl.gz: flowers, rugs, leaves, moss and the like) gets a ground
texture or decal under the scattered pieces, or instead of them, so that a carpet of flowers reads as a carpet and not
as a dozen separate plants. The texture may later follow the time of year (season-dependent flowers and leaves).
Builds on FEAT.126's `amount` field and the client's PropAmounts (src/runtime/rooms/prop_amounts.gd). Later work, not now
(the user, 2026-10-31: covers stays as pieces for now).

## Acceptance

- A room whose reading gives a ground kind `covers` shows that ground's texture or decal over its floor, clear of the
  ways and doorways, from the layer's data only (no word reading in the client).
- Which kinds have a ground look is data (a kind's spec in data/props/rules.json), not a list in code.

## Validation

A smoke over a synthetic `covers` room; tests/run_all.sh --tier=fast.

## Decisions and evidence

- 2026-10-31: the amount reread found 825 `covers` items (flowers 94, rubble 88, cobweb 80, crops 46, mushrooms 31,
  rugs 12 among the drawn ones); they stand as a dense scatter of pieces until this lands.

## Handoff / resume

Updated: 2026-10-31 (CET)
Commit: none
Implemented: nothing yet
Validation: none
Next action: decide which kinds get a ground look and how it meets the terrain's own ground
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
