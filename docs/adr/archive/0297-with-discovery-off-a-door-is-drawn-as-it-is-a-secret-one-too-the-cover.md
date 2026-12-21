# 0297 — With Discovery off a door is drawn as it is, a secret one too; the cover is Discovery's
Status: superseded by 0504
Date: 2026-12-09   Decided by: the user
Tags: doors, secrets, discovery   Tickets: MAPEDIT.1385, MAPEDIT.1389, MAPEDIT.1391, MAPEDIT.1406, MAPEDIT.1410   Narrows: 0039, 0145

## The user's words
> That's the way it should be. Doors are drawn as they are (secrets are sort of a bit conceled, like rootdoor is a root amongst rooms etc)
> Only in discovery mode we need the extra concealment.
>
> Do check the rest of complaints - doors no opening, doors haning in just open air without sidewalls etc

(2026-12-09, after being told that secret doors are now drawn as doors when Discovery is off.)

## Context
The bug hunt of 2026-12-09 found that the way drawer asked the profile's finds and ignored the Discovery setting: with Discovery
off (the default, a cartographer, whose profile never records a find) every secret door stood behind its cover for ever, a wall piece
or a plain block per face, 1716 faces on the bake the players saw, 598 ways covered back to back. The words and the minimap already
treated those doors as known. Lane leaves made one answer (`DiscoveryPolicy.secret_known()`), lane ways made it the row's
(`row_known()`), and the user confirmed the behaviour with the words above.

## Decision
- With Discovery off every door is drawn as it is. A secret door is drawn as its own leaf: no cover, no wall piece, no block over it.
- A secret door's concealment is its leaf: the door's word decides what the leaf is (a rootdoor is a root among roots, a web is a web, a
  boulder a boulder, a wall panel a slab of the wall's own stone). Where the word names a thing of the surroundings the leaf is that
  thing, never a plain board.
- Only with Discovery on does a secret door that this character has not found get the extra concealment, the cover; once found it
  is drawn as with Discovery off.
- One function answers "is this secret known" for every reader (`DiscoveryPolicy.row_known()` / `secret_known()` / `way_unknown()`): the
  drawer, the lids of ways up and down, a house model's door, the labels, the minimap and the paths.

## Why
The user: "Only in discovery mode we need the extra concealment."

## Consequences
- Narrows [0039](0039-secret-doors-stay-concealed.md): "invisible until found" holds only with Discovery on. 0039's concealed look of a
  found secret (a leaf of the surround's stuff, never a built frame on a natural face) is how every secret door is drawn with Discovery off.
- Narrows [0145](0145-an-openly-described-secret-gate-shows-before-it-is-found.md) to Discovery on: only there is "before it is found" a
  state; an openly described gate still gets no cover there and its way still opens only once found.
- [0011](../0011-discovery-hides-undiscovered.md) is unchanged: it speaks of Discovery on.
- A door that is drawn needs something to hang in; the same day's rule (no leaf without a frame that stands in its side's course) is
  recorded in the hunt's frames findings and its rule test, not here.

## Sources
The coordinator's relay of the user's message, 2026-12-09; the hunt's findings (lanes doors, leaves, ways, frames) of that day.
