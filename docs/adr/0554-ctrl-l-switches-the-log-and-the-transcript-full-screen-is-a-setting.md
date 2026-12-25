# 0554 — Ctrl+L switches the Log and the transcript; full screen is a setting behind the Log's gear
Status: accepted
Date: 2026-12-25   Decided by: the user (in the session Fixes)
Tags: hud, input, log, settings   Tickets: FEAT.778

## Evidence
- 2026-12-25: "Oh, right! The CTRL+L switching between 3 views on log & transcript is very counter-intuituve. Lets just add full screen
  transcript in the gear wheel of the Log session. Ctrl+L should switch only between the two modes - transcript (full or not, selected
  via gear) and log"

## Context
Ctrl+L stepped through the world, the opened-up Log and Transcript mode, after the user's words of 2026-12-19 ("Ctrl+L should switch the
transcript, log, full transcript"). A tap went to the last other one, so what the key did depended on what had been open before.

## Decision
1. There are two modes: the Log (the compact lines, the world in sight) and the transcript. Ctrl+L switches between them.
2. "Full screen transcript", in the Log & Transcript settings behind the Log's gear, says whether the transcript covers the screen.
   It applies at once and is kept with the player's settings.
3. The switch ships off (the assistant's choice): the opened reader leaves the world in sight.

## Why
A key that toggles does the same thing on every press. How the transcript looks is a preference, not a step on the way.

## Consequences
- Replaces the part of ADR 0483, rule 11, that says Ctrl+L steps world, log, transcript. The rest of 0483 stands.
- `#mode` knows `log` and `transcript`; kept settings and players' key files carry over once.

## Sources
FEAT.778, FEAT.670 (the earlier words); `src/runtime/hud/hud.gd`, `data/config/system/keys.txt`.
