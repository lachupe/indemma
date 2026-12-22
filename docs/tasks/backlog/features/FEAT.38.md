---
id: "FEAT.38"
kind: "feature"
status: "done"
priority: "P1"
area: "gameplay/equipment"
legacy_id: "FEAT.38"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.38 — Equipment swap sets: owned gear per slot, swap aliases and offers on the panel
## Goal and scope

The user, 2026-10-15, reviewing their Powwow warrior setup (`/home/db/mume/powwow`, `m` and `pow/`) for mume3d. Their starter aliases are in the Core profile files in the user folder (aliases.txt, vars.txt, bindings.txt, gags.txt).

Players swap gear all the time and every slot has real choices:
- head: casting vs protection;
- cloak: moves, defence, offence, something in between, new cloaks for hit evasion;
- sleeves: removed for more mana from a wristband;
- rings: OB, DB, strength, fixing wounds, the wooden ring to escape, ...;
- boots: move cost vs protection;
- belts: defence vs moves vs spell save;
- weapons: type, offence, damage, alpha strike vs many hits, spell save, artefacts;
- shield: shield, buckler, staff or light.

"Probably we need the swap mechanics for like anything and notice which equipment is available and offer the option
on the panel." Know what the player owns per slot (worn, in containers, from the inventory dialog), and offer swaps.
Containers ($pack, $pouch) should also be found from the inventory or worn gear instead of hand-set variables
(related: 3.5 Containers, FEAT.25 inventory redesign, 8.12 weapons in hand). Weapon swaps and rings first, as a
starter. Everyone has their own aliases for this, so the mechanism must leave room for the player's own.

## Acceptance

- The client knows the player's gear per slot and where each spare piece is.
- A swap for a slot is offered on the panel and runs as one Command (remove, store, fetch, wear/wield).
- $pack/$pouch are filled from what the player carries/wears, still overridable.

## Validation

- `tests/command_engine_smoke.gd`: `#print` (a notice, its variables filled in, nothing sent; in an Alias after a
  `#var`) and an Alias of `#slot` lines (each line reaches #slot as written, a braced command keeping its `;`).
- The user's files loaded headlessly through `InputProfile`/`CommandEngine` (a throwaway script, not kept): no
  problems for Core, Woland, Idwar, Ennor; `swapbar` gives the twelve `#slot` lines per character; every swap alias
  expands to the expected MUME lines; Alt+2/5 bound for the warriors only, Alt+8/0 for all.
- The user's check: in play, `swapbar` once per character, the cells and the Alt keys doing the swaps.

## Decisions and evidence

Not started. Needs design questions to the user before building.

## Decision, 2026-10-15 (the user)

A swap is whatever the player's alias does, and that varies widely: remove one piece and wear another; use a new
item, remove it again and wear the old one; take things out of containers and put them back. So there is no
separate swap mechanism. The client provides aliases, and the player places them on the alias panel in the stats
corner (FEAT.46). The panel has small buttons in sections with a thin separator (cloaks, helm, rings, boots ...),
set up by the player, per character. The player clicks them.

- Parked as an option: tracking every remove/wear/get/put/give to know what is owned ("not sure we really want it").
- MUME's own mechanism: items focused in Valinor can be drawn with `draw <item>`. The user used it only for the foci
  and for a non-focused pale blue stone. Aliases cover it. Drawing is a delayed action, like using a skill: at most its own animation on the
  figure (8.3, the delayed-action ring), nothing else special.
- Containers ($pack, $pouch) stay variables in the profile for now.

Remaining scope here once FEAT.46 lands: a starter set of swap aliases and sections in the user's own profile, not
shipped defaults.

## Decision, 2026-10-17 (the user, feature discussion)

Unblocked (FEAT.46's buttons now live in FEAT.60's action bar). "Let worker draft aliases and bindings from my profile
and place them in core and maybe all warrior profiles. Also, make sure we have all internal commands done."

1. A worker reads the user's Powwow setup (/home/db/mume/powwow, `m` and `pow/`) and drafts swap aliases (weapons and
   rings first, then cloak, head, belt, boots, shield ...) and their key bindings, in mume3d's rule files: the general
   ones in the Core profile (user://aliases.txt, bindings.txt, vars.txt), the warrior-only ones in each warrior
   character's profile (aliases-<name>.txt etc.). Swaps also get action bar cells (FEAT.60; sections as the commands
   row's order). Nothing becomes a shipped default; the user's existing rules are kept (back them up before writing).
2. "All internal commands done": every Powwow internal command the user's setup relies on (`#alias`, `#action`,
   `#var`, `#bind`, `#if`, `#mark`, `#send`, ...) is listed with its mume3d Client command; any the drafted rules need
   and mume3d lacks is built (Client commands in src/runtime/app/command_runner.gd, CONTEXT.md terms), the rest listed here as
   not needed or as a follow-up.

## Outcome, 2026-10-17 (worker, branch feat38-powwow-aliases)

Read: `/home/db/mume/powwow/m`, `users.pow`, `pow/binds.pow`, `pow/oldbinds`, `pow/doors.pow`, `pow/group.pow`,
`pow/scrolls.pow`, `pow/pandora.pow`, the per-character files (azazello baba babaxp bn broga cleric ennor gjurza sardar
shaman tauriel thief vasilisa whip wormhide harm puke timer) and, for the command census only, Duke's package
(`elestir.pow`, `condition.pow`, `magic.pow`, `magsubs.pow`, `herbs.pow`, `lockpicks.pow`, `keys.pow`).

Warriors, from the client's profiles (`profiles/index.json`, `class`): **Woland** (orc) and **Idwar** (dwarf). Ennor
is a mage.

Most of Powwow's swaps were already in the Core profile (2026-10-15): sla sta smite po (weapons with the shield),
copper ruby manaring sapp cuc rempr strr wood (rings), def moves ob (cloak), coif crown (head), boots snow boot
(feet), gloves, belt, pipe. Powwow bound none of them to keys; they were typed.

**Backup** before writing: `user://rules-backup-2026-10-17-feat38/` (aliases*, bindings*, vars*, gags.txt,
highlights.txt, profiles/index.json and each profiles/<name>/profile.json). Every existing rule was kept unchanged;
the drafts are appended under a `FEAT.38, 2026-10-17` comment. Nothing is shipped.

Written (all in the user folder, `~/.local/share/godot/app_userdata/MUME · Room Playground/`):

| File | Added |
|---|---|
| aliases.txt (Core) | `set_fur` (with #print), `fur` (drafted: Powwow kept $fur, "active ob fur", but no alias wore it), `gear` (#print of $onhead $cloak $fur $pack $pouch), `swapbar` (cells 13-24: Copper Ruby Mana ring Sapphire Wood · Moves Def OB fur · Crown Coif · Belt · Boots) |
| bindings.txt (Core) | Alt+8 `moves`, Alt+9 `def`, Alt+0 `wood` (the escape ring) |
| aliases-woland.txt, aliases-idwar.txt (new) | `swapbar`, weapons first: Slash(sla) Stab(sta) Smite Crush(po) · Copper Ruby Wood · Moves Def · Crown Coif · Belt |
| bindings-woland.txt, bindings-idwar.txt (new) | Alt+2 `sla`, Alt+3 `sta`, Alt+4 `smite`, Alt+5 `po` |
| aliases-ennor.txt | `coif`/`crown` with the circlet (Powwow's ennor file), over the Core's |

Keys: Alt+1, Alt+6, Alt+7 stay free for Powwow's `search quick`, `'open`, `call open` (not swaps, not drafted);
Powwow's Alt+2-4 (spellcasting speed) is the status line's Cast menu, so the warriors' weapons take Alt+2-5. F1-F12 stay
the slots'. The action bar cells are laid by the `swapbar` Alias (`#slot N LABEL=command`, the commands row 13-24),
not by writing profile.json (the game was running and owns it) nor by buttons.txt (its one-time move fills free
*keyed* cells first).

### Powwow internal commands and mume3d

| Powwow | Where the user's setup uses it | mume3d | State |
|---|---|---|---|
| `#alias` | everywhere | `#alias [-char]`, aliases*.txt | done |
| `#var`, `#($x = "...")` | set_*, doors, targets | `#var [-core\|-char]`, vars*.txt | done (plain values; no expressions) |
| `#bind` | binds.pow, char files | `#bind [-char] [context:]input`, bindings*.txt | done; Powwow's escape sequences and `&prev-word`-style editing functions not needed (the command line has its own keys) |
| `#print TEXT` | set_* feedback, every bind's echo | `#print TEXT` | **built here** (CommandEngine built-in, variables filled in). The binds' echo of what they send is not needed: the Log shows sent lines |
| `#print ("..."+$x)`, `attr`, `#printf` | colours, door/target notices | `#print` with `$vars` | expressions/colours not needed |
| `#send` | te, exa | `#send TEXT` | done |
| `#mark` | m (26 lines) | Highlights (highlights.txt, the Log rule editor; started from these #mark lines) | done, as Line rules; no `#mark` command (not needed) |
| `#action` (`>+name pattern=...`, `#action +/-name`) | m, doors, scrolls, group, condition | none: Line rules are Gag and Highlight; triggers were left outside the MVP (9.7, 2026-10-10: they would react to MMapper's events) | follow-up, not needed by the swaps. Several are client features now: $tell (FEAT.41), time and dawn, exits, leaves/tracks, condition words, scroll runes |
| `#if` / `#else` | do, swapdoors, axp, aloot, xp, agroup | none | not needed by the drafts (two cells instead of a toggle); follow-up if the toggles (swapdoors, axp, aloot) are wanted |
| `#(...)` expressions, `@` numbers | xp counter, time, lists | none | not needed (XP and time are on screen) |
| `#exe`, `load` | loading pow/ files, gtell | profiles load themselves; `#import` for rules | not needed |
| `#for` | gtell list, Duke's lists | none | not needed (`tell group`, G) |
| `#in` | Duke's condition timer | none | not needed |
| `#emu` / `#emulate` | shatter substitutes | none | not needed (a Highlight does it) |
| `#zap`, `#con`, `#connect` | cmume, cwarp, cloc | the account screen's connect | not needed |
| `#option`, `#setvar`, `#delim`, `#ed`, `#movie`, `#capture` | m's setup lines | client settings, Transcript | not needed |
| mapper commands (`maction`, `mregion`, `mdoor`, `mtimer`, `mevent`) | doors, users.pow | sent as typed lines | not Powwow's; unchanged |

### Left

- The user: type `swapbar` once as Woland, Idwar and Ennor (the bar keeps the cells per character); check that the
  item keywords (sweapon, stweapon, tweapon, cweapon, copperring, forest, wargfur, coif, crown, circlet) still fit
  the gear. `#slot` works in today's client; `set_fur` and `gear` need `#print`, i.e. this branch landed.
- Not drafted: Powwow's `wormhide` file (sla/sta/smite/po with a worm hide instead of the shield; an item, no
  character): add as the warriors' own if still used. The sleeves/wristband swap from 2026-10-15 had no Powwow alias.
- Follow-ups if wanted: `#if` (toggles), text triggers (`#action`).

## Handoff / resume

Updated: 2026-10-17 (Europe/Berlin)
Commit: branch feat38-powwow-aliases (see the hand-over message for the SHA)
Implemented: `#print`; swap aliases, keys and the `swapbar` cell sets drafted into the user's Core, Woland, Idwar and
Ennor files (backup `user://rules-backup-2026-10-17-feat38/`); the Powwow command table above.
Validation: command_engine_smoke PASS; the user's files loaded headlessly without problems; quick gate in the hand-over.
Next action: the user runs `swapbar` per character and tries the Alt keys.
Blockers / unverified: in-game use; the item keywords.
Proposed TODO / changelog text: see the hand-over.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
