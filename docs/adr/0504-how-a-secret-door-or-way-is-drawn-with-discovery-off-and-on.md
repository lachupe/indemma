# 0504 — How a secret door or way is drawn, with Discovery off and on
Status: accepted
Date: 2026-12-21; decisions of 2026-11-08 to 2026-12-11   Decided by: the user
Tags: doors, secrets, discovery, ways   Tickets: FEAT.144, FEAT.224, FIX.569, FIX.999, FIX.969, FIX.980, MAPEDIT.1385, MAPEDIT.1389, MAPEDIT.1391, MAPEDIT.1406, MAPEDIT.1410

Note: Accepted (merges accepted decisions; one new rule, for building models).

## Evidence
- "Doors are drawn as they are (secrets are sort of a bit conceled, like rootdoor is a root amongst rooms etc) Only in discovery mode we
  need the extra concealment." (2026-12-09)
- "Show, but exit works only after discovery." (2026-11-26, Birch Gate 10332 east)
- "I'd go for not showing anything." (2026-12-08, an unfound secret way down)

## Decision
**What a secret door is**
- Secret and hidden are one thing. (from 0039)
- Its concealment is its leaf. The door's word decides the leaf: a rootdoor is a root among roots, a web a web, a boulder a boulder, a wall
  panel a slab of the wall's own stone. Where the word names a thing of the surroundings the leaf is that thing, never a plain board. (from
  0297)
- It is a natural door with a leaf of the surround's stuff, never a built frame on a natural face. (from 0039)
- Only plain front doors whose words describe an ordinary door (Green Dragon, Church of Stock) are drawn as normal doors. No flag rule
  "opens" a secret door without such words. (from 0039)

**Discovery off**
- Every door is drawn as it is, a secret one as its own leaf: no cover, wall piece or block over it. (from 0297)
- A secret way down is drawn as the way it is, never buried by the land. (from 0327)

**Discovery on, not found by this character**
- A secret door has the extra concealment, the cover. (from 0297)
- Exception: a HIDDEN door whose own room's words describe the gate or door openly, as a thing standing there, is drawn as that gate or door
  from the start, by the same look rule as a found one. The way stays closed and counts as unfound in every other respect: the player cannot
  pass, and there is no exit hint and no path through it. One function decides "described openly". (from 0145)
- A secret way down shows nothing at its spot: no marker, patch, slab or hint. (from 0327)
- A house with only hidden doors shows a painted shut door; the working door appears once found. (from 0039; ADR 0085)

**Discovery on, found**
- Drawn as with Discovery off. (from 0297) The door is usable and shown as found but may keep its concealed look. (from 0039)
- A way down is drawn as the way it is, never buried by the land. (from 0327)

**One answer**
- `DiscoveryPolicy` (`row_known()`, `secret_known()`, `way_unknown()`) answers "is this secret known" for the drawer, the lids of ways up
  and down, a house model's door, labels, the minimap and paths. (from 0297)

## Why
Secret doors should stay secret-looking (from 0039), and only Discovery needs more concealment than that (from 0297). The pictures of a
marked unfound way down read "very mixed" (from 0327).

## Consequences
- ADR 0011 (Discovery hides what is not discovered) stands. ADR 0396 says which sides have a door at all.
- A drawn door needs a frame that stands in its side's course: see ADR 0493.
- One rule for building models and everything else: an outside door flagged HIDDEN in a building's model follows the rules above. This
  replaces ADR 0129's clause that such doors stay hidden "even when the words show them" (the user, 2026-12-22).

## Replaces
- 0039: carried. Dropped: "invisible until found" with Discovery off (replaced by 0297).
- 0145: carried, limited to Discovery on as 0297 states.
- 0297: carried. Dropped: face counts of the 2026-12-09 hunt and its lane history.
- 0327: carried. Dropped: the patch or texture of the first answer, which it withdrew; the bug pointers to FIX.969 and FIX.980 (closed),
  beyond "never buried by the land".

## Sources
The tickets above; tools/accept.py 2026-12-08-2309; fact rows `way.secret`, `door.found_leaf`, `side.unfound`.
