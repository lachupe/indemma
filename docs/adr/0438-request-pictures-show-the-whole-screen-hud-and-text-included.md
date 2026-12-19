# 0438 — Request pictures show the whole screen, HUD and text included
Status: accepted
Date: 2026-12-20   Decided by: the user (via the coordinator)
Tags: privacy, ui, requests   Tickets: FEAT.686, FEAT.363, FIX.1269

## Evidence
The user, 2026-12-20: "Can we enable HUD for screenshots? Quite some bug reports will be about HUD." Offered the choice,
the user chose "whole screen".

## Context
FEAT.363 made the picture that goes with a player request (#createticket, mrequest) the 3D view only, drawn again in a
SubViewport, so no HUD window, chat or log text could be in it (privacy). FIX.1269's report picture then had no log
window in it, and that window was what the report was about.

## Decision
The picture with a request is the whole screen exactly as the player saw it when the command was typed: the root
viewport's last drawn frame, HUD windows, chat and log text included, read before the picture question is drawn.
The question says the picture shows the player's windows and chat. Ask / Always / Never stay as they are; the size cap
and WebP encoding stay.

## Why
Many bug reports will be about the HUD, and a picture without it cannot show them.

## Consequences
Replaces FEAT.363's "3D view only (no HUD windows, no chat/log text: privacy)". The player's consent is the picture
question and the kept Ask / Always / Never choice, which now names windows and chat. Implemented in
`src/runtime/features/request_picture.gd` (GpuReadback.screen()), described in `docs/mapedit-requests.md`.

## Sources
FEAT.686, FEAT.363, FIX.1269.
