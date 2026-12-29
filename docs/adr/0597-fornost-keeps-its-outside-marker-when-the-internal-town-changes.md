# 0597 — Fornost keeps its outside marker when the internal town changes
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: instances, walls   Tickets: MAPEDIT.1634, FIX.2318

## Evidence
The user asked to “keep changes internal”, to “move this Dreary glade and its stair, but keep the square form for the walls” and to “Keep the towers at the gate same height. just make the eastern higher as well”.

## Context
The northeast corner projected 32 m to accommodate the glade. The small town on the big map also drew from the interior layout.

## Decision
Keep the city walls rectangular. Fit the temple, glade and stair in narrow plots inside the east wall. Match the eastern gate roof to the western roof at 13.8 m. Extend the ladder from the existing 4.6 m landing without adding a playable floor.

## Why
A straight wall leaves room for the crossing in ADR 0591. Separate placement for the miniature lets the town change inside without moving its outline on the big map.

## Consequences
The miniature in ADR 0496 uses its own exterior placement data in fornost_small.json and still takes its models from the House Kit. Check all three detail levels against the same kit inputs when changing the interior.
