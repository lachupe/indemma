# 0602 — The house you stand in opens; anything else in the way gets one lens
Status: accepted
Date: 2026-12-29   Decided by: the user
Tags: rendering, camera, sight, gates   Tickets: FEAT.903, FEAT.902, FIX.2247

## Evidence
The user, 2026-12-29, on the pictures of Tharbad 11543 and 11593: "Tbad gate seems ok, the others though do nit let you see much. The image is
distorted too much." House kit proposed (user's quote of it): "Roof: gone completely when you step in, with no glass left. Walls between you
and the camera: cut down to a low solid edge, so you still see where the wall stands. Far walls: solid, as normal. No dotted or milky
layer anywhere." The user answered: "The house you walk in (or complex of joint rooms) - yes, lid off etc. If something else is in the
way, like a solid roof of some other house - then probaby we need the lens, this opening in solid objects to play a role. Just its ipening
is sometimes very different".

## Context
What stood between the camera and the character was drawn as glass (whole pieces at 24 % or 17 %), as dots (house fronts, props) or with an
opening of leaf tufts (crowns). The openings had different sizes, centres and edges.

## Decision
1. The building the character is in, or the complex of joined rooms (ADR 0501 says which rooms are one building): its lid is not drawn. Its
   walls between the camera and the character are cut to a low solid edge with a closed top. Its other walls are solid and whole.
2. Anything else between the camera and the character stays solid and gets one lens: an opening round the line from the camera to the
   character, with the same size, centre and edge on every kind of solid object. Inside it nothing is drawn; outside it the object is whole.
3. Neither draws a milky or dotted layer.

## Why
Layers of glass over each other hide the room they are meant to show; openings of many kinds read as faults.

## Consequences
Replaces the glass walls of ADR 0311 for walls of the character's own building and the glass of ADR 0600 for a gate's walls. A closed side
stays readable by its low edge. ADR 0092 stands: a model opens only when it really covers the figure. Leaves keep their tuft edge, in the
lens's size, unless the user says otherwise.

## Sources
FEAT.903, `docs/current/room-rendering.md`.
