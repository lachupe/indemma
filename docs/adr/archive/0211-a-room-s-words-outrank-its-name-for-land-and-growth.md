# 0211 — A room's words outrank its name for land and growth
Status: superseded by 0498
Date: 2026-12-02   Decided by: the user
Tags: land-cover, readings, growth   Tickets: MAPEDIT.1194, FIX.798

## The user's words
> keep the grass etc, note it down, close the ticket

(The answer to: "Bald Hills 5911: its name says bald, its description says 'clad in grass, moss and young conifers'.
Should a room's name outrank its description?")

## Context
MAPEDIT.1194 asked for Bald Hills (5911) to be bald. The room's description says its sides are "clad in grass, moss and
young conifers"; the drawn hill already follows those words. The root-cause analyst for FIX.798 assumed the name would
win and planned a name-fact rule for it.

## Decision
When a room's name and its description disagree about land cover or growth, the description wins. The name only fills
what the description does not say (a name fact such as Bald, Forested, Thorny, Barren applies only when the words name
no cover or growth of their own). Bald Hills keeps its grass, moss and young conifers.

## Why
The user's call on the Bald Hills case: the description is the fuller and more specific text.

## Consequences
FIX.798 step 6: name growth facts rank below the room's own words (hand > words > name > default table). MAPEDIT.1194
is closed with no change.

## Sources
MAPEDIT.1194, FIX.798, storage root-cause run 2026-12-02 (SYNTHESIS "Open for the user").
