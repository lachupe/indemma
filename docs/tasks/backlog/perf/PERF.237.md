---
id: "PERF.237"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Compare header parsing and link construction CPU, total loading, packed size and retained bytes. Adopt only with measurable benefit and no stale links."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "side_draw_smoke and side_chunks_read_smoke with special key variants, missing endpoints, shared edges and deletions."
deep_check: "full forward-to-reverse parity on fresh, edited and resumed data, plus a reveal spanning tiles."
---

# PERF.237 — Read the reverse links from rooms to side tiles without splitting every edge key
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

SidePieces reads a large header and walks 45,972 tile-edge references to rebuild a local 30,308 distinct room-tile links. Profile this before extending bake/side_pieces/side_frames.py with packed endpoint IDs and reverse spans. Check consumers of tile_edges and only reuse immutable flags when layout and edge inputs agree.

## Acceptance

- Every room yields the same tiles, including lip, ring, rest and steps exceptions. Removals and edits invalidate all affected links. Keep exclusions, discovery, body and inside masking live.
- Compare header parsing and link construction CPU, total loading, packed size and retained bytes. Adopt only with measurable benefit and no stale links.

## Validation

- Fast check with side_draw_smoke and side_chunks_read_smoke with special key variants, missing endpoints, shared edges and deletions.
- Deeper check with full forward-to-reverse parity on fresh, edited and resumed data, plus a reveal spanning tiles.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
