# 0347 — Heard rescue calls and Save's pick are quick action buttons
Status: accepted
Date: 2026-12-03   Decided by: the user (answers on FEAT.483; built 2026-12-12)
Tags: hud, input, ui   Tickets: FEAT.483, FEAT.490

## The user's words
> Ignore the PK rules for now, we will likely implement a "in case of PK this that and that other thing turn off"

> Keep both on the quick panel, one asking, one clients things needs resquing

And on 2026-12-12: "Why is FEAT 483 still not gone from acceptance? My point was - implement it. Do it."

Asked whether a click should take the asked button away, and whether Save stays on the fight bar too:
> Keep the button, if it is a fight, the person is low, you might need the button a lot.

## Context
GroupCalls already heard "resc"/"rescue" from a member and showed a banner, and the fight bar's Save named the member
worst off (GroupState.endangered()). MUME's rules forbid computer-enhanced reaction in PK (FEAT.483's study).

## Decision
- The quick action bar shows two rescue buttons, told apart: "Rescue Gandalf · asked" for the one a heard rescue call
  names, and "Rescue Sam · hurt" for Save's pick. Both are presses the player makes; nothing is sent by hearing.
- An asked button comes from a group member's call, or a same-side player's in the room; "resc", "rescue me" name the
  speaker, "resc Tipp" names Tipp. The one named must be in the room and an ally; anyone else gets nothing. It stands
  the banner's seconds (GroupCalls.BANNER_SECONDS); a click does not take it away.
- The fight bar keeps its own Save beside the quick panel's hurt button.
- A click runs `#rescue WORD` (asked) or `#rescue worst` (hurt); both share the fight bar's one rescue wait.
- No PK gate now: the switch that turns these off in PK is FEAT.490.

## Why
The user wants a one-click answer to a call for help, and the client's own judgement beside it, both visible.

## Consequences
- RescueOffers (src/runtime/hud/rescue_offers.gd) owns the buttons and `#rescue`'s arguments; fact hud.rescue_offers.
- FEAT.483's acceptance line on PK is superseded by this until FEAT.490.
- Refines 0156: a shipped heard call still only shows; the button it raises waits for the player's click.

## Sources
FEAT.483; data/ui/group_calls.json (`names`); tests/rescue_call_smoke.gd.
