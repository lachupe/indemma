# 0582 — Actions ignore speech unless the rule is written for it
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: input, language, protocol   Tickets: FEAT.871

## Evidence
Asked whether actions should "ignore speech by default, with rules written for speech, like $1 tells you, still working",
the user answered "Yes, would be fine" (2026-12-28).

## Context
An `#action` may send commands. `&n` takes any text, so `^&3 unlocks the $1.` also matched
`Bob tells you 'Orc unlocks the gate.'`: another player could set off the player's own action.

## Decision
`^`, `&n` and `$n` keep powwow's meaning (ADR 0481). An action does not fire on the quoted words of a line the core marks as
speech, nor on an emote. A rule counts as written for speech when a letter of its fixed text matches outside the quotes, as
"tells you" does. Socials are the game's fixed text and are heard. Gags, levels and marks are unchanged.

## Why
The exact ranges say what a player wrote, so no list of speech words is needed and no pattern changes meaning.

## Consequences
A pattern with no fixed letters (`&1`) no longer hears speech. An emote cannot set off an action. A rule whose fixed text also
matches the speaker's name can still be set off by that speaker. A separate MMapper sends no ranges: there every line fires as before.

## Sources
FEAT.871, indemma-libs `PowwowPattern::capturesUnsaid()`, TestLineEngine, tests/client_actions_smoke.gd.
