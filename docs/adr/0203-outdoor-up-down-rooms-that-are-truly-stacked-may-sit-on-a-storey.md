# 0203 — Outdoor up/down rooms that are truly stacked may sit on a storey
Status: accepted, revised in part by [0586](0586-rooms-joined-by-up-and-down-in-the-open-stand-side-by-side-with-a-prop.md) (only where the stacking explains itself)
Date: 2026-12-01   Decided by: the user via the coordinator
Tags: heights, layout   Tickets: FEAT.445

## The user's words
> yes, not sure if this is supported technically

## Context
The user's question was whether an outdoor up/down room may sit on a storey above another. ADR 0018 (2026-10-16) said never to give an outdoor room a storey, because the storey window hides other storeys.

## Decision
An outdoor room that is genuinely stacked on another by up/down exits may sit on a storey above or below it. This supersedes ADR 0018's "never a storey for an outdoor room" for such rooms. The rest of 0018 stands in effect: to make one outdoor room higher or lower than its neighbours, use the land (relief) or a hand `elevation`, never z+1 or z-1.

## Why
The user's words above.

## Consequences
Whether bake and render support outdoor rooms on storeys is not known; FEAT.445 studies it. Until it does, hand specs do not rely on it.

## Sources
The user, 2026-12-01, answering the pre-public audit's open questions (given to the arch coordinator); the audit hand-over, section 4.
