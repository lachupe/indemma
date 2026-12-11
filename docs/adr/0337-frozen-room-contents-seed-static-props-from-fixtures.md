# 0337 — Frozen room contents seed static props from fixtures
Status: accepted
Date: 2026-10-17   Decided by: the user
Tags: props, bake   Tickets: FIX.245

## The user's words

> Such content should be regarded as the least important when rendering.

## Context

Deadend Tunnel's saved map contents describe a canoe that someone likely dropped. A mapper can capture a portable
object in the same list as a fountain, a well or a ferry moored to a quay.

## Decision

Loose contents supply zero static prop candidates. The shared policy in `data/props/rules.json` recognizes drop wording,
loose objects and evidence of fixtures. The props bake applies this policy before matching word rules, checking stored
reading quotes or filling in a catalogued fixture. A reading can still establish a prop with a quote from the room
description. The hand can place one directly.

## Why

The map captured an object at one moment. Keeping the object as scenery would give it a permanent place and let it
take a slot from room scenery.

## Consequences

Live room contents remain the source of current loose objects. The portable lines catalogued under `also_props` (the
skeletons) are still drawn, as the user decided on the sorted review of 2026-11-03 ("loot that may be predrawn,
actionable on entry"); they are no evidence for the word rules. The next bake applies the new eligibility rule.

## Sources

[FIX.245](../tasks/backlog/fixes/FIX.245.md), [prop rules](../../data/props/rules.json),
[room-object catalogue](../../data/items/room_objects.json).
