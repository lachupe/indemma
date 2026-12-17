# 0274 — The zone music ships under CC BY-SA 4.0 in the base release, while alpha testing only
Status: accepted
Date: 2026-12-06   Decided by: the user (asked by the Coordinator before FEAT.529 landed)
Tags: assets, audio, release   Tickets: FEAT.529, FEAT.454

## The user's words
> Yes, use it / I am ok to take the risk, while alpha testing only.

## Context
FEAT.529 plays an area's track (43 tracks picked by Freyja, by Lewis Buckingham, CC BY-SA 4.0) and ships them in the
base release (+132 MB; Fable's Q5 recorded in FEAT.529). Share-alike music inside a game raises the question whether the
game around it must be shared alike as well; the user accepted that risk for now.

## Decision
1. The 43 tracks ship in the base release (store pack and release pack `zones`), credited on the Zone card
   ("Painting: Freyja · Music: Lewis Buckingham, CC BY-SA 4.0").
2. Only while the game is in alpha testing. Before any release beyond alpha testing the music's licence goes back to the
   user: keep, replace, or ask the composer for other terms.

## Consequences
- The release pack `zones` and data/release/zones.txt hold the tracks; tools/asset_census.py knows their use.
- A release step that widens the audience checks this ADR first (the user's call, not the release session's).

## Note, 2026-12-09
The user: "Freyja approved in discord. Just note it and keep using". The approval was given in a Discord conversation;
no link is kept. The decision above stands as it is.
