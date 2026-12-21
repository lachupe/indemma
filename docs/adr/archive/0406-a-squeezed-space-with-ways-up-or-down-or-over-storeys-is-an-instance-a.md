# 0406 — A squeezed space with ways up or down, or over storeys, is an instance; an instance is never split
Status: superseded by 0502
Date: 2026-12-16   Decided by: the user via the coordinator
Tags: instances, miniatures, layout   Tickets: FIX.380

## Evidence
The user, 2026-12-16, answering FIX.380's open questions:
> I cannot tell if general rule will make it better or worse. What I see is that miniatures do not work well if they are too small (fornost, possibly hobbiton), if they have exits down (overlaps, issues, defects). But sometimes they DO workd rather well. I do not like writing a general rule right now and changing 200+ places I possibly haven't thought about. But I tend to say - yes, make at least exits down an instance.

> This will not affect existing exits down in instance, will it?

> Once instance shall stay one instance, it is easier to navigate this way. There we have to solve storey rendering instead.

## Context
The auto display chose a miniature whenever a space's fit reached `miniature_floor` (0.25), in three places on each side
of the layout. Every space entered up or down with any fit became a miniature, and two-storey places were squeezed into
their front room (102652, 101581). FIX.380 measured 550 miniatures over the map seed.

## Decision
- When no hand states a display, `LayoutPlacement.auto_display()` decides it, one rule for both layouts.
- A space squeezed below full fit that is entered up or down, or laid over more than one storey, is an instance, never a
  miniature.
- An instance is never split: a space inside an instance stays drawn inside it, whatever its storeys. Storey rendering
  inside the instance is the fix there.
- Spaces at full fit (scale 1) are unchanged for now, including down caves and houses drawn at full size under their front
  room. They change only place by place, on the user's word.
- A hand's display, footprint or scale wins.

## Why
Miniatures with exits down show overlaps and defects. Some miniatures work well, so no general rule is made over 200+
places the user has not looked at. One instance is easier to navigate than nested ones.

## Consequences
Revises [0044](0044-underground-places-are-instances.md) in part: "every underground place is an Instance by default"
does not apply to spaces at full fit for now (185 down caves, 29 down houses) until the user decides them place by place.
Refines [0023](0023-prefer-instance-over-miniature.md). 30 spaces go from miniature to instance (FIX.380's list). Too-small
miniatures (Fornost, possibly Hobbiton) stay open.

## Sources
FIX.380; docs/contracts/facts.json row `space.auto_display`; the coordinator's notes, 2026-12-16.
