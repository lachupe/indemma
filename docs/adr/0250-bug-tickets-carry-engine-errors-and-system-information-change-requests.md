# 0250 — Bug tickets carry engine errors and system information; change requests do not
Status: accepted
Date: 2026-12-04   Decided by: the user via the coordinator
Tags: privacy, ui   Tickets: FEAT.505, FEAT.506

## The user's words
> Yes, plus attach the game version (setup versions), useful system information, drivers version, hardware. Though. We probably need different buttons and different types of tickets - bugticket, which collects all this info and changerequest, which may be good off with just software version.

## Context
FEAT.505 slice 5b added a ring of the engine's errors with their script backtraces (src/runtime/core/error_ring.gd). A review
asked whether those errors may ride a player's #createticket at all; the user answered as above.

## Decision
A request has a kind (MapeditRequest `kind`): a bug ticket or a change request. Only a bug ticket carries the run's engine
errors (`engine_errors`, ErrorRing) and a system report (`system`, src/runtime/core/system_report.gd: the game's and setup's
versions, OS, processor, memory, display server, graphics card, driver and renderer, screen). A change request carries the
request and the client's version only. Both extras are redacted (no quoted value, no folder, user or host name, address or
serial) and kept under the request's 12 KiB budget, the errors trimmed first. The data collection program's text names what a
bug ticket sends.

## Why
The user's words: a bug ticket "collects all this info"; a change request "may be good off with just software version".

## Consequences
#createticket stays a change request. The bug ticket's own button, and the list the player sees before sending it, are FEAT.506.

## Sources
FEAT.505 (slice 5b), FEAT.506; the coordinator's relay of the user's answer, 2026-12-04.
