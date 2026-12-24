# 0541 — Every way out of an instance is named, in the room you stand in
Status: accepted
Date: 2026-12-23   Decided by: the user
Tags: instances, ui, discovery   Tickets: FEAT.325, MAPEDIT.908, MAPEDIT.487, MAPEDIT.491

## Evidence
Asked on 2026-12-23 whether each way out of an instance gets a small label such as "→ A Hidden Trail", shown only while you
stand in that room, in every instance: "Yes, please."

## Context
Three requests said a way out of an instance was not marked inside. A way with no door flag gets no door look.

## Decision
In every instance, each way to a room that is neither in the instance nor in a place inside it (the world, an outer place or a
neighbouring instance) carries a small "→ name of the room beyond" label at its opening, shown only in the player's own room.
With Discovery mode on, it shows only once that room has been visited, and never for a secret way not yet found (0011).

## Unseen details, settled in the work
A room with no name gets no label. Where the label and another exit word or way arrow crowd, the label stacks a line higher, so that a warning keeps its place and the name is still read; it gives way only where no line above is free.

## Why
Not recorded.

## Consequences
A miniature entered from the side is not an instance and gets no label; one entered from above or below is drawn as a
place of its own (0502) and does. The label brings no frame or arch (0427).

## Sources
FEAT.325, MAPEDIT.908.
