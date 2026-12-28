# 0579 — The modern room view keeps MUME's order, sets its lines as syntax and folds only mobs
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: hud, input, settings   Tickets: FEAT.862, FIX.2165, FIX.2166

## Evidence
The user on 28 December: "Order is actually given by the game and it is sometimes important. we should just provide additional syntax", "try to take away some of the text part, but without looking the meaning" and "folding in the same mobs, may be ok (but not players)". On clicks: "We changed the logic for the main view, follow the same logic."

## Context
The modern view of the room card showed the same sentences as the classic one. Drafts with pictures, badges and sorting by danger were shown and set aside.

## Decision
- People and things keep the order MUME sends. Nothing is sorted.
- A line is text: the name in bold, state words, `→` and the opponent, then what else the sentence says. Only filler words go. A sentence the reader does not understand is drawn whole.
- Marks are few: `!` for one that attacks you, a red dot for the target, a blue ring for the selection.
- Only neighbouring, identical, calm mobs fold (things on the ground likewise) to `×N`. Players never fold, nor does a mob that fights, is the target or is selected. A click on `×N` unfolds it and sends nothing.
- A row defines no clicks of its own: they are those of a figure in the world (ADR 0574).
- In both views the fight field wins over a sentence that is older than it, and a left click on an exit known as a death trap asks for a second click.
- The classic view stays, and stays the default.

## Why
The order carries meaning in MUME, and a player reads the list in a fight; fewer words and steady places make it quicker to read.

## Consequences
- Folding depends on the whole line being equal, so a mob with another state or label keeps its own row.
- Open: whether MUME sends glowing, hidden and auras in its room data is not proven from recorded sessions.

## Sources
FEAT.862, FIX.2165, FIX.2166, `docs/current/hud-and-input.md`.
