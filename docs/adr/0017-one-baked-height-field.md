# 0017 — One baked height field; every consumer reads one ground height
Status: accepted
Date: 2026-10-16   Decided by: the user
Tags: heights, land, bake, architecture   Tickets: FEAT.55

## The user's words
> When i complain, you fix single entries, but the problems persist.

## Context
A day of per-room fixes (MAPEDIT.35/36/45) kept failing because several pieces of code computed heights on their own.

## Decision
The mountains (and the land) get one baked height field (8x8 points per cell, edge bands); the game's second height
solver is removed and every consumer reads one ground-height function. Built in careful steps, each landed and reported.
From 2026-10-18 the method is refactor by class: one height source, one ground (surface owns all outdoor; decks, built
floors and water sit on it), placement with footings.

## Why
Several height sources made fixes per entry useless.

## Consequences
The general rule is [0019](0019-remove-bug-class-at-source.md). Heights serve play; figures, props, walking and picking agree with the
ground actually drawn.

## Sources
The coordinator's notes, 2026-10-16 to 2026-10-18; FEAT.55; docs/decisions/current-project-decisions.md "Overlays, readings and the land".
