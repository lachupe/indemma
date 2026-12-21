# 0020 — The Pandora layer is applied and done; later hand moves win
Status: superseded by 0471
Date: 2026-10-21   Decided by: the user
Tags: pandora, layout, overlays, tests   Tickets: MAPEDIT.55

## The user's words
> Later hand moves win, pandora is just a recommendation, which we applied, estimated and now keep improving on it.

> we applied the offsets, keep the sources, we can regenerate offsets if needed. But we applied the offsets and we are done. Now the hand changes come on top. I do not want this layer to freeze the zones in stone.

## Context
Glacier caves 8624 against MAPEDIT.55: a test pinned the Pandora zones, so hand edits fought the layer.

## Decision
`data/overlays/pandora.json` is an applied, finished layer. It is not kept equal to the Pandora area tables, no test pins
the zones (`pandora_areas_smoke` removed), and no hand edit is undone for Pandora. The sources and generator stay;
regeneration is a deliberate act followed by a review of the hand edits it would override.

## Why
A recommendation that freezes zones blocks the hand edits that improve on it.

## Consequences
Supersedes [0004](0004-follow-pandora-layout.md); heights still follow [0005](../0005-pandora-z-is-an-order.md).

## Sources
The coordinator's notes, 2026-10-21; docs/decisions/current-project-decisions.md "Overlays, readings and the land".
