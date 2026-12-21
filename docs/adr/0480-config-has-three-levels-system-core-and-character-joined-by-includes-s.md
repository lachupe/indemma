# 0480 — Config has three levels, system, core and character, joined by includes; starters are copied once and hold nobody's habits
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-11-28 to 2026-12-19)   Decided by: the user; items 6 and 7 of 0304 by an adviser on the user's questions
Tags: input, ui, client   Tickets: FEAT.394, FEAT.575, FEAT.576, FEAT.577, FEAT.579, FEAT.619, FIX.1113, FIX.1278
Replaces: 0159, 0304, 0305, 0359, and the config items of 0302 and 0338

## Evidence
- 2026-12-09: "once they are take over by the player - they become player templates." "Yeah, we should distinguish player and character", "one account on the system plays one account in mume."
- 2026-12-12: "we only have default shipped settings and shouldnt have more".
- 2026-12-14: "Actually move my files into some folder, where I can import them from as a normal player would." "we should not clutter and keep only the most required aliases."

## Decision
**Levels and files**
1. Three levels, later wins: **system < core < character**. No player level: one account on the machine plays one MUME account, so the person's own config is the core. (from 0305) One order answers aliases, bindings, variables, actions and buttons. (from 0159)
2. System is always read, named by no line. A character's file is the root and holds `#include core` and its own lines. An included file is laid where its `#include` stands. (from 0304, 0305)
3. System and the templates are shipped and replaced by every update; core and character are the player's and an update never writes them. On disk under the user folder: `config/system/` and `config/templates/` (a read-only mirror of the release), `config/core.txt`, `config/characters/NAME.txt`, `config/include/NAME.txt`. Log rules and highlights live in these files too. (from 0302, 0305)
4. A way of playing shared by several characters is an ordinary include file, never a level. (from 0305) Include files are the player's own; the game ships none. (from 0338)
5. A file is laid once, where first named. A cycle, a missing file or a bad name is a notice in the Info tab and the rest is still laid. Includes nest at most 8 deep. `#include [-char] NAME`, `#uninclude [-char] NAME`; `#include` alone lists the files laid. (from 0159)
6. Include files are read only: an edit goes to core or the character, which wins. Switching an included action off copies it into the file that includes it. (from 0159)
7. Buttons: the character's (its includes' and its own) show alone when there are any, else the core's, else the shipped ones. (from 0159)

**Templates**

8. The shipped templates are one core and one file per kind of character (warrior, mage, cleric, thief, troll and so on). (from 0305) They are copied at setup and are the player's from then on; the originals stay to read, compare and copy again, and an update does not reach a copy. (from 0304)
9. Personal rule files stay outside the distribution. A player imports shared rules into core and class rules into the current character. (from 0359)
10. The starter core teaches door names and group chat. Class examples are movable buttons. No template reassigns the system's starter keys or reacts to MUME messages. (from 0359) The class starters bind attacks on F2 to F4. (the user, 2026-12-19, FIX.1278; confirmed in 0452)
11. Each shipped file is in short sections, each opened by a comment saying what it is for and how it works. (from 0304)

**Setup and editors**

12. First setup explains the proposed setup once, by the template's own sections, and offers: use it, bring my own (the prompt and the manual, then Import), or start empty. A player who brings their own config makes a core and a character file with the conversion prompt, and the client imports them as theirs. (from 0304, 0305)
13. The editors show, a tab a kind, the whole effective list of the character, sortable, with the file each line comes from and a file filter. A player's line is edited in place in its file. A system line is overridden in the file chosen in "Save to", never edited. A file's comments and order are kept. (from 0304)

## Why
Two players can have different meanings for the same short word; each should choose what to import. (0359) One stack for every kind of rule keeps one answer to "where does this come from". (0159)

## Consequences
- Player copies already on disk stay theirs. (0359)
- If several people ever share one machine account, a player level comes back as a folder above core; nothing is built for it. (0305)
- Collecting players' Log levels to weigh the shipped ones is for later. (0304)

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0159 | 1 (one order), 5, 6, 7 | Layers default, preset and include:NAME: 0302, 0304, 0305. Shipped `aza`, `gear`, `doors` and the core's personal aliases: 0338, 0359. Class starters: 0359. The one-time move: done, replaced by FEAT.575's. |
| 0304 | 2, 8, 11, 12, 13 | Items 1 and 2: ADR 0481. The fourth level "player": 0305. Item 5, "the user's own powwow setup, exactly": 0359. |
| 0305 | 1, 2, 4, 8 | Nothing. |
| 0359 | 9, 10, Consequences | Command line, camera and function keys, the mouse route to Settings: ADR 0483. |
| 0302 items 7, 9 | 3 | Four layers, layered not copied, the template list: 0304, 0305. |
| 0338 | 4 | Setup choices: ADR 0486. "Only the default keys": ADR 0483. |
