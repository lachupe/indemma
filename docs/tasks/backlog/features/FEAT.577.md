---
id: "FEAT.577"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "b45ed59bf19e 2026-12-10"
asked_user: "2026-12-16 b45ed59bf19e 763b104973992128 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/templates-577"
---

# FEAT.577 — Shipped templates: Mr. Azazello's, the class variations and a troll's
## Goal and scope

The user, 2026-12-09: "we need the initial "proposed by mr.Azazello" config, and a few additional variations for mage,
warrior, troll etc".

Design section "Templates": `azazello` (recommended; from today's shipped default, the `aza` include and the user's own
powwow files), `warrior`, `ranger`, `scout`, `healer`, `mage` (each includes azazello's base and adds its class's), `troll`,
`empty`. Each has a one-line description the setup field shows. The slot keys (`#bind F1=#slot 1` ...) live here, not in
system (FEAT.578).

Fact and owner: none new: data under data/config/templates/, read by FEAT.575's resolver

## Acceptance

- Every template reads with no diagnostic and no chord bound twice in one context.
- The user plays a warrior and a mage on theirs and says what is missing.

## Validation

A test reads every shipped template through the resolver; the user plays.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: with FEAT.575; the user's powwow files are on the edit machine
Blockers / unverified: the user's own powwow files for azazello's content

### 2026-12-09 (ADR 0304)

Changed by ADR 0304 items 4-5 (the user: "when I say MY. I mean exactly my configs"): the source is the user's powwow folder on the test machine (the main config file, the `pow` packs, the class and character files), not the earlier shipped include. One `templates/core.txt` and `templates/player/<way>.txt` files (warrior, mage, cleric, thief, troll ...), each in short sections opened by a comment saying what it is for and how it works. The blocker (files on the edit machine) is gone. Design section 5 as rewritten.

### 2026-12-09 (ADR 0305)

The templates are `templates/core.txt` and `templates/characters/<kind>.txt` (no player files).

### Slice 1 (2026-12-09, feat/templates-577): the templates written from the user's powwow folder

Source: the user's powwow folder on the test machine: the main config file `m`, the packs under `pow/` that `m` loads
and the class and character files beside them. The packs' rows stand as FEAT.394 reviewed them (its tables); `m` and the
character files were converted here. No code changed.

Files: `data/config/templates/core.txt` (sections: targeting, containers, looting, doors, equipment, things you use,
potions and scrolls, herb kits, group and talk, getting away, reactions, enemies leaving and tracks, keys every
character shares, five reading aids, Waiting for the language) and `templates/characters/`: `warrior`, `ranger`,
`scout`, `healer`, `mage` (the profile screen's five classes), `azazello`, `shaman`, `troll` (no class picks these:
copied by hand from the mirror until the profile screen offers them). `start_character()` writes `#include core`, so
no template carries it.

| Group of lines | Source | Went | Why |
|---|---|---|---|
| `tt`, `t1`, `t2`, `trt`, `lt`, `eye` | `m` | core, Targeting | as written; `$target1`/`$target2` start as orc and troll (the user's were names of the day) |
| `1` `11` ... `6` `66`; `puke`'s `3` `33` | `m`, `puke` | core as `tman` `tman2` `telf` `tdwarf` `thobbit` `tbear` `torc` `ttroll` (+`2`); originals under Waiting | an alias name may not begin with a digit here (`CommandEngine.valid_name`), and 1-4 are the action bar's keys; no ticket yet |
| `lp` `lpo` `gp` `gpo` `pp` `ppo`, `set_pack`, `set_pouch` | `m` | core, Containers | as written, `$pack`=backpack, `$pouch`=sable |
| `ec` `ga` `gaa` `gc` `gs` `sar` `ep` `gi`, packrat action | `m` | core, Looting | as written |
| doors: `do` `dtmp` `do1` `td` `dir` `swapdoors` `pd` `bb` `lr`, the door actions, Keypad +/-, Alt+B | `doors.pow`, `oldbinds`, `secrets.pow` | core, Doors | FEAT.394's rows kept |
| F5-F8, Ctrl+F5/F6 on `$door` | `binds.pow` | core, Doors | the user's own keys back (FEAT.394 had moved them to Alt+F5-F8); they take the action bar's cells 5-8 from the F keys, said in the section |
| F11 pick | `binds.pow` | core, as Alt+F11 | F11 is the bug report |
| `set_onhead` `set_cloak` `set_fur`, `coif` `crown`, `def` `moves` `ob`, `sla` `sta` `smite` `po`, `boots` `snow` `boot` `gloves` `belt`, `copper` `ruby` `manaring` `sapp` | `m` | core, Equipment | as written; replaces FEAT.394's generalised `fur`/`cloak`/`rings`/`ringon` and its three buttons, which were not the user's lines |
| `cuc` `strr` `rempr` `wood` `pipe` `pow` `rock` `rox`, rocks1-3 (off) | `m` | core, Things you use | as written |
| `qa` `qc` `qd` `qm` `qz`, `parch` `par` `vel` `azu` `bla` `ra` `rb` `blue` `sanc` | `m` | core, Potions and scrolls | as written |
| the eleven herb kit aliases | `m` | core, Herb kits | as written |
| `te` and the tell action, `rep` and its two actions, `rdy`, evilgroup | `m` | core, Group and talk | `$tell` starts as nobody; the colour-coded tell pattern became `^$1 tells you` |
| `agroup_on`/`agroup_off`, the group action (off) | `group.pow` | core, Group and talk | FEAT.394's rows kept |
| `f`, autostand; willow | `elestir.pow`; `m` | core, Getting away | FEAT.394's rows; willow as written |
| 16 affect-down notices | `magic.pow` | core, Reactions | FEAT.394's rows kept |
| antidote, watch room, failed rescue, underwater, portal sensed, linkdrop, idle (off), zblam (off), the stat line | `m` | core, Reactions | `#print` banners became `#show notice`/`banner`; the stat line prints the spare targets and doors (the target itself is in the target frame) |
| poisons, presence, blood, bash, recovered, morgul, portal | `elestir.pow` | core, Reactions | FEAT.394's rows kept |
| leaves (5), tracks, the 12 capdir words | `m` | core, Enemies leaving | `${capdir_$3}` says it; the colour is left to FEAT.456 |
| F1 kill, Keypad 3, Keypad Divide/Multiply, Alt+1, Ctrl+1, Alt+6, Alt+7, Alt+Keypad +/- | `binds.pow` | core, Keys / Doors | as written; Ctrl+Tab `label buh` is on Alt+Keypad 3 (Ctrl+Tab picks an ally here) |
| herbs 68, keys 143, lockpicks 8, scroll runes 7, spell words 38 | the packs | core, five Reading aid sections at the end | FEAT.394's rows kept, on from the start |
| F2 bash, F3 bash target, F4 bash dis | `binds.pow` | `warrior`, `troll` | the general set; today's Alt+Y/Alt+X and buttons folded in |
| F2/F3 bash, F4 shocking grasp, F12 block door, Alt+Y harm, Alt+2/3/4 | `azazello` | `azazello` | the user's own character |
| F2-F4, F10, F12, Alt+Y/X, Alt+2/3/4/5, `qq` `sl` `bl` `csh` `cma` `cs` `css` `bob`, `portkey` `lockey`, `v` `y` `c` | `bn`, `vasilisa`, `lost` | `mage` | `c` rescues `$me`, not a named character |
| F2-F4, F10, F12, Alt+Y/X, Alt+2/3/4, `bll` `bl`, `portkey` `lockey` | `cleric`, `baba`, `babaxp` | `healer` | the profile screen's name for the cleric |
| F2 shoot target, F3 backstab, F4 shoot | `thief` | `scout` | |
| F2 shoot, F3 backstab, F4 lightning bolt, Alt+2/3/4 | `tauriel` | `ranger` | |
| F2-F4 casts, Alt+2/3/4 `cha spell`, Alt+Y | `shaman` | `shaman` | |
| troll | `binds.pow`, `m` | `troll` | the general set; the two riding keys switched off; no line of the user's reacts to the sun: the dawn reckoning waits for FEAT.545 |

Waiting, kept as comments in core's last section (the original line each):

| Group | Lines | Waits for |
|---|---|---|
| numbered target aliases | 12 | alias names beginning with a digit: no ticket yet |
| experience since the last look (`xp`, `axp`), loot on a kill (`aloot`, `m_rip`, `p_rip`) | 5 | FEAT.545 |
| the hour with dawn and nightfall (`time`, `time2`, `timegag1`) | 3 | FEAT.545 |
| the group tell list (`gtell`, `gadd`), `agroup` | 3 | FEAT.545 |
| the marks of `m` | 26 | FEAT.456 |
| lines shown again in colour (`shatters`, `shatter`, `exits`, `cast`) | 4 | FEAT.456 |

Left out:

| Group | Source | Why |
|---|---|---|
| `#delim`, `#movie`, `#capture`, `#option`, `#ed`, `load` and its lines, 33 line-editor keys | `m`, `binds.pow` | powwow's own settings; the client's Transcript, Log and command line |
| `cmume` `cwarp` `cloc` `cloc2` `cloc4` `ramiris`, warptell | `m` | connections to other hosts and another game's tell |
| `create_troll*` (5) | `m` | character creation macros |
| keypad walking, flee, look, score, stat on Keypad Enter | `binds.pow` | system keys (`data/config/system/keys.txt`) |
| Keypad 5 `exits` | `binds.pow` | system has Keypad 5 as escape |
| Shift/Ctrl/Alt with a keypad direction (`maction`, open exit, close exit), `mregion`/`mgetdoor`/`malias` keys and aliases | `binds.pow`, `oldbinds`, `secrets.pow`, `pandora.pow`, `mapper.pow` | native: Ctrl, Ctrl+Shift and Ctrl+Alt with the keypad and the map's door words (`$map.door.*`, FEAT.400) |
| `oe` `ce` `le` `ue` `pe`, `x`, `gt` | `doors.pow`, `condition.pow`, `group.pow` | system aliases |
| the tell reply as a prompt | | native too: Alt+R (`#reply`); `te` kept beside it |
| xplead, xpride | `m` | they name one other player; off in the source |
| F12 `{}`, F10 break door and Alt+Y blind of the general set | `binds.pow` | in the caster files, with `$spellcasting` |
| `bn`'s F11 block door, `cb`/`cbl`, `broga`, `ennor`, `gjurza`, `sardar`, `bn_missile`, `harm`, `whip`, `wormhide`, `timer` | character files | F11 is the bug report; the rest are one character's variants of a kind already there (one F key or weapon words) |
| condition recolours, affect-up clocks, wimpy and autobash logic, the list engine, the elestir marks, `whois`/`hid?` greps, mapper plumbing | `condition.pow`, `magic.pow`, `elestir.pow`, `mapper.pow` | dropped by FEAT.394's review (its tables); not reopened |
| `users.pow`, `backup/`, `powxel/`, `info/` | | not part of what `m` loads |

Judgement calls to check with the user: (1) `elestir.pow`, `condition.pow`, `magic.pow`, `herbs.pow`, `keys.pow`,
`lockpicks.pow`, `magsubs.pow` say "by Duke" in their headers; kept as FEAT.394 kept them because `m` loads them
(`keys.pow` and `secrets.pow` are commented out in `m`, and `m` ends with `herbs_off`: the key and herb aids are on
here all the same). (2) F1 and F5-F8 in core and F2-F4, F10, F12 in the kinds' files take those action bar cells'
F keys. (3) `azazello`, `shaman` and `troll` are not offered by the profile screen. (4) `ob` is `rem cloak;pp cloak`
as `m` has it, with nothing put on after.

Validation: tests/config_include_smoke.gd (`template_shape`: every template reads with no diagnostic, a chord once a
file, every section opened by a comment, every alias a comment names defined, a template for each class of the
profile screen), map_doors_smoke; the gate. Unverified: nothing was played; MUME's lines in the new actions are the
user's powwow patterns with the colour codes taken off, not checked against a log.

### Slice 2 (2026-12-09, feat/templates-577): Duke's packs out of the user's template

The user: "BTW, when I say MY. I mean exactly my configs, not "dukes"". Seven packs in the user's powwow folder say
"by Duke" in their headers: `condition.pow`, `herbs.pow`, `elestir.pow`, `lockpicks.pow`, `magsubs.pow`, `magic.pow`,
`keys.pow`. Nothing from them stays in the templates, though `m` loads them and FEAT.394 kept them. This replaces
Slice 1's rows for those packs and its judgement call (1).

| Group of lines | Source | Went | Why |
|---|---|---|---|
| Duke's packs: herbs 68, keys 143, lockpicks 8, spell words 38, 16 affect-down notices, 11 reactions (poisons, presence, blood, bash, recovered, morgul, portal), `f`, autostand | the seven packs | moved to the optional include `data/config/system/include/duke.txt` | the user: not dukes |
| what the seven packs hold beyond that (wimpy by percent, autobash, list helpers, affect clocks, health words, marks) | the seven packs | named by group in duke.txt's own "Waiting for the language" (FEAT.545, FEAT.456) | FEAT.394 had dropped them; none was quoted in core |

- core.txt now holds 104 aliases, 23 keys, 47 actions, 22 variables (347 lines); duke.txt 1 alias, 285 actions (321
  lines). No template includes duke.txt; a player switches it on with `#include duke` in core.txt or a character's
  file. `ConfigTree.include_path` finds it as a shipped include; the export's include_filter already holds
  `data/config/system/include/*.txt`.
- Sections of core.txt gone: the four Duke reading aids (scroll runes, from `scrolls.pow`, stays) and "Getting away"
  (its one line of the user's, the willow action, is under Reactions).
- References of the user's own lines to Duke's dropped: `m`'s `herbs_off` and its commented `keys_off` (they switch
  Duke's herb and key aids; with the include not taken in there is nothing to switch); core's Reactions comment named
  `armour_down` as its example and now names `antidote_down`. Kept as they are: `group.pow`'s `gtell` and `gadd` under
  core's Waiting, which call Duke's list helpers (`put_in_list`, `doincr`): they need those said too when FEAT.545 comes.
- **Open question to the user:** whether duke.txt ships at all.
- The shape test covers the shipped include files too (no diagnostic, a chord once a file, a section opened by a
  comment where the file has sections, every alias a comment names defined).

### Slice 3 (2026-12-09): Duke's packs are part of the user's setup

Asked about the seven packs that carry "by Duke" in their headers, the user (verbatim): "That is ok, this were imported and
adapted by me back in the day." So they belong to the proposed setup. Decided by Fable: they stay one shipped file
(data/config/system/include/duke.txt, so an update can mend a reading aid) and templates/core.txt takes it in with
`#include duke` in its first section; a player removes that line to play without them. The question "does duke.txt ship at
all" is closed: it ships. Not gated alone: gated with the merge of main (see the hand-over).

### Slice 4 (2026-12-09, feat/templates-577): one core file with everything, two character templates

The user (verbatim), on Duke's packs: "That is ok, this were imported and adapted by me back in the day." Then: "This
is a misunderstanding, i guess. All my settings should be core-template. My player additions are mind, not for release.
But pick a mage and a warrior as two classes or character templates. I will curate the core.txt myself. We need some
for the general play, but not all of my stuff. It is too opinionated"

- **core.txt is the whole setup, for the user to curate.** `data/config/system/include/duke.txt` is folded back into
  `templates/core.txt` and deleted, with Slice 3's `#include duke` section: Duke's sections (getting away, spells that
  leave you, poisons and the fight, the four reading aids) stand at the end, before "Waiting for the language", which
  now also names by group what Duke's packs hold beyond them. Every section is headed and stands alone; where it
  needs another, its comment says so (the words that use `gp`/`pp`/`gpo` need Containers; the stat action needs
  Targeting's spares and Doors' `$tmpdoor`; the three aiming keys need Targeting), so a section can be deleted whole.
- **Two character templates: `mage.txt` and `warrior.txt`.** `azazello`, `healer`, `ranger`, `scout`, `shaman` and
  `troll` are deleted: the user's own characters' additions are his, not for release. A ranger, scout or healer starts
  with `#include core` alone, as `ConfigTree.start_character` already decides; the test holds that rule for every
  class the profile screen offers. Slice 1's rows for those six files, and its judgement call (3), no longer apply.
- **Dropped question:** whether an alias name may begin with a digit. Decided by Fable: not now; the user curates the
  names (`tman`, `telf` ... stand in core; the numbered originals stay listed as comments).
- Counts: core.txt 667 lines.

