# 0295 — The edge step is Python; the Godot edge producer is deleted
Status: superseded by 0461
Date: 2026-12-07   Decided by: the user; supersedes 0257 in part (the Godot producer)
Tags: bake, architecture, edges   Tickets: FEAT.516

## The user's words
> finish edges in Python

(2026-12-07, to the coordinator, on the edges port.)

## Context
ADR 0257 made the edges pieces of the store and left the table's rules in a Godot producer (`bake/steps/bake_edges.gd`) that
computed the whole table and handed it to a Python exporter. The rules were then ported to Python (`bake/edges/`), proved equal
to the producer on proof maps and on the whole map by `tools/edges_parity.py`, and made per room (`bake/edges/per_room.py`).

## Decision
- The edge step is Python: `bake/transform_edges.py` with `bake/edges/per_room.py`. It runs after the rooms layout step, reads the
  `layout_room` and `layout_space` pieces, and decides again only the records an edit reaches. It writes `edges.json.gz`.
- The Godot producer `bake/steps/bake_edges.gd` is deleted, with its comparison mode `edges_parity ref` and the test that ran it.
  The kinds `edge_rank`, `edge_view` and `edge_named` that the producer's run kept are retired; the step removes them.
- The Godot steps that remain read a door's look through `src/shared/map/edge_doors.gd`, from the table.
- The rooms layout step decides a door's look at layout time. That is a registered mirror of the edge step's rule, held equal by
  `python3 tools/edges_parity.py looks`.
- The data files the producer read (`wall_kits.json`, the one-way words and the kit tables) are inputs of the Python step.

## Why
The user's word. One rule in one language removes the producer and its parity burden, and lets an edit decide only its records.

## Consequences
- The layout-time door look stays a mirror until the layout step is ported; the parity check is its guard.
- The Godot sources of the old producer under `bake/edges/` stay until the test helpers that load them move; they are mirrors,
  and the Python modules own the facts (`docs/contracts/facts.json`).
- Supersedes 0257 only where it names the Godot producer: D1 and D3 (Godot computes the table), D4 (Godot runs outside the
  transaction) and D10 (the file `bake/steps/bake_edges.gd`). Its pieces, keys, order, the exporter and the retired door re-bake stand.

## Sources
FEAT.516, ADR 0257, `bake/transform_edges.py`, `bake/edges/per_room.py`, `tools/edges_parity.py`.
