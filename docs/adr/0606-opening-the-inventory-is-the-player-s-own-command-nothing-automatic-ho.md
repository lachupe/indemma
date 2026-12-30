# 0606 — Opening the inventory is the player's own command: nothing automatic holds its reads, and both lists are read at login
Status: accepted
Date: 2026-12-30   Decided by: the user
Tags: hud, items, protocol   Tickets: MAPEDIT.1776

## Evidence
The user, 2026-12-30, on the 5 s wait and its exceptions:
> "This is not really feasible way. If i press inventory, i do want to see it. There is no getting in my way"

## Context
Every automatic command waits for one gate (FIX.714). The reads an inventory window sends on opening went through it,
so a first opening could take 5 s or more. Nothing read the equipment or the inventory before that first opening.

## Decision
1. Opening the inventory is the player's own command. Its equipment, inventory and ground reads are queued at the
   press, in that order, ahead of queued automatic reads. The core runs one quiet command at a time: `equipment` is
   sent in the frame of the press, `inventory` and the ground each on the reply before it; with a background read out,
   `equipment` goes right after its reply. No quiet time, fight or unanswered command holds them; an open question and
   a session that cannot send still do. With a window operation active or an item command unanswered, they go in the
   frame it ends.
2. Each of the two lists is read once after login, automatically, owed until the gate opens. A reconnect that kept the
   lists asks nothing, and a core without quiet commands asks nothing.
3. A pressed read goes without `auto`: from `quiet` 3 on the core queues it until MUME is idle and does not refuse it
   for a fight (protocol spec section 36). A read refused as `not idle`, `fight` or `busy` stays pressed at the queue's front and goes again after the settle
   until it is answered, fails otherwise, the window closes or a question opens.
4. Pressed reads go without the listing bracket, which the core gives only to `auto` reads. From `quiet` 3 on one
   follows another without the client's settle.
5. Contents the window already knows stay shown while they are read again.

## Why
The player asked to see the inventory; the client is not to stand in the way of the player's own request.

## Consequences
Narrows FIX.714: that rule is for the commands the client sends by itself. The login reads stay under it. The client's
log file gets one timing line for each opening, without item names.

## Sources
MAPEDIT.1776, FIX.714, `docs/current/session-and-protocol.md`, `docs/specs/mmapper_frontend_protocol_spec.md` section 36.
