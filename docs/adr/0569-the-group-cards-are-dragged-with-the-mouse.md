# 0569 — The group cards are dragged with the mouse
Status: accepted
Date: 2026-12-27   Decided by: the user (the request); the session for the details below
Tags: hud, ui, settings   Tickets: FEAT.827

## Evidence
The user, 2026-12-27: "Allow moving and arranging group memeber bz mouse move". Earlier, 2026-12-03: "free drag would
be nice too" (FEAT.492).

## Context
ADR 0393 gave the cards set places only: an order made of hand choices, and a block fixed right of the player's frame.
Dragging cards was left open there.

## Decision
- One gesture, a drag on a card. While the pointer is over another card, the dragged card is lifted and that card is
  marked; let go there, it takes that card's place. Anywhere else the whole block follows the pointer and stays where
  it is let go. A right click ends the drag with nothing changed.
- A click acts when the button is let go, so a drag picks nobody. The double click (assist) is as it was.
- The block's place is one more entry of `WindowFrame`'s kept places (`hud.windows`, ADR 0435), for all characters,
  brought inside a smaller screen. There is no place per card.
- Like every window `WindowFrame` keeps, the block never covers Room Info: it stops at the panel's edge, and a place kept
  under a hidden or narrower panel is only moved aside while the panel is in the way.
- The order is `group_view.order`, names in the order of places, kept per character by `GroupView`. It ranks members
  only; it is no choice of core, small or hidden. A card dropped among the other kind changes kind, by a hand choice
  only where the order alone would not do it.
- A hand choice takes its core or small place before an automatic member, whatever the order.
- A block away from its own place reserves no room: windows may open over it.
- "Reset place and order" in a card's or the player's frame's menu puts both back; Reset in the Group window does too.

## Why
The user asked for moving and arranging with the mouse. One gesture needs no mode or handle on small cards. Keeping
windows clear of a block that may stand anywhere would leave them no room at all.

## Consequences
Refines ADR 0393: its open point on dragging cards is closed. Followers' lines move with the block and are not dragged.

## Sources
FEAT.827, FEAT.492, FEAT.684; `src/runtime/hud/group_frames.gd`, `src/runtime/session/group_view.gd`,
`src/runtime/hud/window_frame.gd`; `tests/group_cards_drag_smoke.gd`.
