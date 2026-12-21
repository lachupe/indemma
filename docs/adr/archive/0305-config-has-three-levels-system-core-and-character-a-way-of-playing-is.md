# 0305 — Config has three levels: system, core and character; a way of playing is an include
Status: superseded by 0480
Date: 2026-12-09   Decided by: the user
Tags: input, ui, client   Tickets: FEAT.575, FEAT.576, FEAT.577, FEAT.579   Amends: ADR 0304 (item 3)

## The user's words
Asked whether "player" in "system, core, player, character" meant a way-of-playing file between core and the character,
or the person's own main config:
> Yeah, we should distinguish player and character. Player is needed if there are more players, but i guess  we aligned
> that one account on the system plays one account in mume.

## Context
ADR 0304 item 3 recorded four levels with Fable's reading of "player" as a way of playing, marked to be confirmed.

## Decision
1. A player is the person; a character is one of their MUME characters. One account on the machine plays one MUME
   account, so there is no player level: the person's own config is the core.
2. The levels are **system < core < character**, joined by includes as ADR 0304 says; a character's file is the root
   and includes core.
3. A way of playing shared by several characters (a warrior's keys) is an ordinary include file, never a level. The
   shipped templates are one core and one file per kind of character (warrior, mage, cleric, thief, troll ...), copied
   into `core.txt` and the new character's file.

## Why
The user's words above.

## Consequences
ADR 0304 item 3's fourth level and its `player/` folder are gone; its other items stand. If several people ever share
one machine account, a player level comes back as a folder above core; nothing is built for it now.

## Sources
docs/tasks/client-language/design-1209.md, section 4; ADR 0304.
