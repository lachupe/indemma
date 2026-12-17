# 0009 — MMapper owns the integer grid and room graph; float layout lives in mume3d
Status: superseded by [0170](../0170-mmapper-core-embedded-as-a-library-mume3d-owns-the-map.md)
Date: 2026-10-12 (carried forward; first date not recorded)   Decided by: the user
Tags: architecture, layout, mmapper

## The user's words
Not quoted in the sources; recorded as an accepted constraint carried forward on 2026-10-12.

## Context
An MMapper float-layout experiment and an integer reshaper were tried as shortcuts.

## Decision
- MMapper owns the integer grid and the room graph; intentional hand-flattened subareas stay intentional.
- Float placement, local frames, scaling and 3D presentation belong in mume3d. The abandoned MMapper float layout and
  integer reshaper are not merged.
- A room is a rectangle in its authoring frame: schema 3 `position.at` is its centre in float cells, `size.cells` its size.
- MUME parsing lives in MMapper and reaches the client through documented `MMapper.*` packages.
- The minimap stays a 2D MMapper-grid view.

## Why
Not recorded beyond the split of responsibilities.

## Consequences
See [0034](../0034-one-mmapper-version.md) for the client's old text readings, and ADR [0002](../0002-space-is-a-local-frame.md) for local frames.

## Sources
docs/decisions/current-project-decisions.md "Map truth, coordinates and editing" and "MUME boundary and durable state";
AGENTS.md "Boundaries".
