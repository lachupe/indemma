---
id: "FEAT.394"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-28; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.394 — Config layers: shipped core, personal include files, character file; review every alias
## Goal and scope

The user's request, 2026-11-28: the client's text config gets three kinds of file.

1. **Core**: shipped with the game, always loaded. It holds the main default bindings, the communication
   bindings (tell, reply, narrate, say, group talk) and a few aliases that help everyone as opinionated
   defaults. Nothing that only one player finds useful.
2. **Personal, by include**: any config file can `#include NAME` another one. The user's own config is
   a file named `aza`: their aliases, binds and habits from powwow (`keep/powwow/`), which today are
   partly copied into the shipped class starters (`data/profiles/classes/*`).
3. **Character**: the small per-character file, loaded last (today `*-<name>.txt`).

Load order: core, then what the player's files include (for example `aza`), then the character file.
A later file wins.

Optional mechanic packs ship as include files, not in core. For example a gear pack for swapping
cloaks and furs and wearing rings. A player turns one on with `#include gear`.

## Review of every alias, bind and button

Go through `data/profiles/default`, `presets`, `classes/*` and the powwow files. For each entry pick
one place: core, a shipped pack (gear, doors, class), the user's `aza` file, or drop it (it confuses
and gains little). Write one table per source into this ticket (see Decisions). The user adjusts it later, so judge and move on.

## Acceptance

- `#include` works in every config file: no cycles, a missing file gives a notice, and `#help` and the
  keys window show which file each entry came from.
- Core holds only the shipped defaults. The class starters shrink to what is class mechanics.
- The `aza` file exists (shipped as an example under the presets, or written into the user folder by a
  one-time move with a .bak). The user's characters include it.
- ADR (number checked against main at landing) records the layers and the include rule.

## Validation

client_bindings_smoke, a new include smoke, scripts_compile_smoke, quick_gate. No bake.

## Decisions and evidence

- 2026-11-28, the user: "core" config shipped and always loaded; "aza" config with the user's own
  configuration; a config can import or include another; core loads, then aza, then the character's small
  file. Review all aliases: some are useful to everyone as opinionated defaults, the rest is confusing
  and gains little. Keep mechanics like swapping cloaks and furs and using rings, offered as a separate
  config. Keep the main default bindings and the communication bindings in core; the rest of the
  user's aliases go to their own config.
- The user: use your judgement; they adjust later. So the review decides and moves on, no question per entry.
- Review output (Coordinator): one table per source file, every alias, bind and button with where it went
  (core, a pack, aza, dropped) and why. Dropped entries stay listed.


### What was built (2026-11-28)

- Layers, lowest first, a later file wins: `default` (the shipped core, `data/profiles/default/bindings.txt` and the new
  `aliases.txt`) < `preset:NAME` < the Core's include files < Core < the Character's include files < Character. One
  stack (`CommandEngine.layers()`) answers aliases, bindings, variables, actions (FEAT.368's, which landed first) and
  buttons; `InputBindings.shipped()` expands the shipped files' includes.
- `#include NAME` in any rules file (ConfigIncludes): the player's `include/NAME.txt` in the rules folder, else the
  shipped `data/profiles/include/NAME.txt`; laid as `include:NAME` under the layer naming it, nested ones under it; a
  file laid once; a cycle, a missing file, a bad name: a notice, the rest still laid; 8 deep at most. Typed
  `#include [-char] NAME`, `#uninclude`, `#include` alone lists the files; `#help` (Rules) ends with them; the keys
  window's origin column names `include:NAME`. Include files are read only; switching an included action off copies it
  into the including profile. A saved profile writes its `#include` lines first in the file they stood in.
- Where `aza` lives (decided here): shipped as `data/profiles/include/aza.txt`, with the packs `gear` and `doors`. Why:
  versioned with the client, so it reaches the desktop and the laptop with no copy step; the review that made it sits
  beside it; other players can read it as an example. A player's own `include/aza.txt` stands in for it locally.
- The one-time move (RulesMigration, marker `rules-migrated-feat394`): a rules folder in use before gets `#include aza`
  at the head of the Core's `aliases.txt` (with a `.bak`); a new player's starts with the core alone. The user's live
  files held no powwow content (two dev aliases, F6, the old per-character Alt keys), so nothing else moves.
- `aza` includes `doors` and `gear`, as the user played with both.
- Class starters keep class mechanics only: door aliases to core, `pd` to doors, mage `v`/`y` to aza; the ranger and
  scout starters have no aliases file now.
- Named "default" in code: the user's "core" is the shipped `default` layer; the user-folder Core profile keeps its name.
- ADR 0159.

### The review

Counts per destination (every alias, bind, button, action and variable of the sources):

| Source | core | gear | doors | class | aza | dropped | total |
|---|---|---|---|---|---|---|---|
| shipped files (default, presets, classes) | 159 | 0 | 5 | 46 | 2 | 0 | 212 |
| powwow users.pow + pow/*.pow | 7 | 0 | 38 | 0 | 305 | 380 | 730 |
| powwow character files (gear only) | 0 | 5 | 0 | 0 | 0 | 5 | 10 |
| **all** | **166** | **5** | **43** | **46** | **307** | **385** | **952** |

Shipped "core" counts the presets (a preset stays a Settings choice laid over the core). The powwow review was made by
a Sonnet worker against the rules above and checked by loading the result: every shipped include file reads and lays
with nothing refused (tests/config_include_smoke.gd). In the powwow tables the herb, key and spell-word helpers are one
row per generated action (the powwow alias that generated them is listed as dropped).

Calls the user may want to overturn:
- `x` (examine the target) and `gt` (tell the group) in the core; door aliases `oe`/`ce`/`le`/`ue`/`pe` in the core.
- The herb (68), key (143) and spell-word (38) helpers in `aza` are on from the start; powwow had them off until
  `herbs_on`/`keys_on`. They only print a note when a line matches.
- doors pack keys: Keypad +/- close/open `$door`, Ctrl with them lock or unlock too, Alt+B swaps doors (powwow's Tab is
  `#target next` in core), Alt+F5-F8/F11 and Ctrl+F5/F6 for the F-key door keys (F1-F12 are the action bar's).
- Dropped as heavy: condition recolours, affect-up and affect-clock timers, wimpy and autobash logic, list and
  string-math helpers, the AuDa/Pandora mapper plumbing, 33 line-editor keys.
- `classic` and `f3-target` presets kept as Settings choices rather than moved to `aza`.

#### data/profiles/default/bindings.txt (the shipped core's bindings)

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Keypad 8` | bind | core | main default binding (walking) |
| `Keypad 4` | bind | core | main default binding (walking) |
| `Keypad 2` | bind | core | main default binding (walking) |
| `Keypad 6` | bind | core | main default binding (walking) |
| `Keypad 7` | bind | core | main default binding (walking) |
| `Keypad 1` | bind | core | main default binding (walking) |
| `W` | bind | core | main default binding (walking) |
| `Shift+W` | bind | core | main default binding (walking) |
| `A` | bind | core | main default binding (walking) |
| `Shift+A` | bind | core | main default binding (walking) |
| `S` | bind | core | main default binding (walking) |
| `Shift+S` | bind | core | main default binding (walking) |
| `D` | bind | core | main default binding (walking) |
| `Shift+D` | bind | core | main default binding (walking) |
| `E` | bind | core | main default binding (walking) |
| `Shift+E` | bind | core | main default binding (walking) |
| `Q` | bind | core | main default binding (walking) |
| `Shift+Q` | bind | core | main default binding (walking) |
| `Alt+Keypad 8` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Keypad 4` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Keypad 2` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Keypad 6` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Keypad 7` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Keypad 1` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+W` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+A` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+S` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+D` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+E` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Alt+Q` | bind | core | main default binding (a ghost looks ahead while alt is held; letting go of alt brings it home) |
| `Shift+Keypad 8` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 4` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 2` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 6` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 7` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 1` | bind | core | main default binding (out of a fight) |
| `Keypad 0` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 0` | bind | core | main default binding (out of a fight) |
| `Alt+Keypad 0` | bind | core | main default binding (out of a fight) |
| `Keypad 5` | bind | core | main default binding (out of a fight) |
| `Shift+Keypad 5` | bind | core | main default binding (out of a fight) |
| `Alt+Keypad 5` | bind | core | main default binding (out of a fight) |
| `Space` | bind | core | main default binding (space flees when let go; held, a left click escapes towards the room clicked instead) |
| `Keypad 9` | bind | core | main default binding (space flees when let go; held, a left click escapes towards the room clicked instead) |
| `Keypad Period` | bind | core | main default binding (space flees when let go; held, a left click escapes towards the room clicked instead) |
| `Ctrl+Keypad 8` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 4` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 2` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 6` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 7` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 1` | bind | core | main default binding (doors) |
| `Ctrl+Keypad 5` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 8` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 4` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 2` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 6` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 7` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 1` | bind | core | main default binding (doors) |
| `Ctrl+Shift+Keypad 5` | bind | core | main default binding (doors) |
| `Tab` | bind | core | main default binding (the fight) |
| `Shift+Tab` | bind | core | main default binding (the fight) |
| `Ctrl+Tab` | bind | core | main default binding (the fight) |
| `1` | bind | core | main default binding (the fight) |
| `2` | bind | core | main default binding (the fight) |
| `3` | bind | core | main default binding (the fight) |
| `4` | bind | core | main default binding (the fight) |
| `F1` | bind | core | main default binding (the fight) |
| `F2` | bind | core | main default binding (the fight) |
| `F3` | bind | core | main default binding (the fight) |
| `F4` | bind | core | main default binding (the fight) |
| `F5` | bind | core | main default binding (the fight) |
| `F6` | bind | core | main default binding (the fight) |
| `F7` | bind | core | main default binding (the fight) |
| `F8` | bind | core | main default binding (the fight) |
| `F9` | bind | core | main default binding (the fight) |
| `F10` | bind | core | main default binding (the fight) |
| `F11` | bind | core | main default binding (the fight) |
| `F12` | bind | core | main default binding (the fight) |
| `Shift+F9` | bind | core | main default binding (the fight) |
| `Ctrl+F1` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Ctrl+F2` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Ctrl+F3` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Ctrl+F4` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Ctrl+F9` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Ctrl+F12` | bind | core | main default binding (the followers' orders go to whom the order bar addresses ($follower)) |
| `Enter` | bind | core | main default binding (the interface) |
| `Keypad Enter` | bind | core | main default binding (the interface) |
| `Escape` | bind | core | main default binding (the interface) |
| `V` | bind | core | main default binding (the interface) |
| `Shift+V` | bind | core | main default binding (the interface) |
| `Comma` | bind | core | main default binding (the interface) |
| `Left` | bind | core | main default binding (the interface) |
| `Period` | bind | core | main default binding (the interface) |
| `Right` | bind | core | main default binding (the interface) |
| `M` | bind | core | main default binding (the interface) |
| `Shift+M` | bind | core | main default binding (the interface) |
| `Ctrl+T` | bind | core | main default binding (the interface) |
| `I` | bind | core | main default binding (the interface) |
| `Shift+I` | bind | core | main default binding (the interface) |
| `P` | bind | core | main default binding (the interface) |
| `Shift+P` | bind | core | main default binding (the interface) |
| `Ctrl+Shift+E` | bind | core | developer window; silent unless the Developer menu is on, so it costs a player nothing |
| `Ctrl+Shift+B` | bind | core | developer window; silent unless the Developer menu is on, so it costs a player nothing |
| `dialog:Escape` | bind | core | main default binding (the interface) |
| `text:Escape` | bind | core | main default binding (the interface) |
| `Left on mob` | bind | core | main default binding (clicks on things of the room) |
| `Double Left on mob` | bind | core | main default binding (clicks on things of the room) |
| `Left on player` | bind | core | main default binding (clicks on things of the room) |
| `Double Left on player` | bind | core | main default binding (clicks on things of the room) |
| `Right on mob` | bind | core | main default binding (clicks on things of the room) |
| `Right on player` | bind | core | main default binding (clicks on things of the room) |
| `Left on item` | bind | core | main default binding (clicks on things of the room) |
| `Right on item` | bind | core | main default binding (clicks on things of the room) |
| `Double Left on item` | bind | core | main default binding (clicks on things of the room) |
| `Alt+T` | bind | core | communication binding (`#prompt tell: tell $0`): kept in core by the user's word |
| `Alt+R` | bind | core | communication binding (`#prompt tell $tell: tell $tell $0`): kept in core by the user's word |
| `G` | bind | core | communication binding (`#prompt gtell: tell group $0`): kept in core by the user's word |
| `Alt+N` | bind | core | communication binding (`#prompt narrate: narrate $0`): kept in core by the user's word |
| `Alt+G` | bind | core | a prompted helper every player uses (`#prompt target: #var target=$0`) |
| `Alt+O` | bind | core | a prompted helper every player uses (`#prompt door: #var door=$0`) |
| `Alt+P` | bind | core | a prompted helper every player uses (`#prompt wimpy: wimpy $0`) |

#### data/profiles/presets/classic.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `F1` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F2` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F3` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F4` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F9` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F12` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F5` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F6` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F7` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F8` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F10` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |
| `F11` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |

#### data/profiles/presets/f3-target.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `F3` | bind | core (preset) | a preset is a choice in Settings, laid over the core for whoever picks it; stays shipped |

#### data/profiles/presets/indemma.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| (none) | | | the preset is the shipped core as it is |

#### data/profiles/classes/healer/aliases.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `bl` | alias | class:healer | class mechanic (`cast 'blind' $1`) |
| `bll` | alias | class:healer | class mechanic (`cast 'blind' $target`) |
| `blk` | alias | class:healer | class mechanic (`cast 'block door' $door`) |
| `oe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ce` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `le` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ue` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pd` | alias | doors | picks $door: part of the $door system, the doors pack |

#### data/profiles/classes/healer/bindings.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Alt+Y` | bind | class:healer | class mechanic (`cast 'blind' $target`) |
| `Alt+X` | bind | class:healer | class mechanic (`cast 'burning hands' $target`) |

#### data/profiles/classes/healer/buttons.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Burning hands` | button | class:healer | class mechanic (`cast 'burning hands' $target`) |
| `Lightning bolt` | button | class:healer | class mechanic (`cast 'lightning bolt' $target`) |
| `Harm` | button | class:healer | class mechanic (`cast 'harm' $target`) |
| `Block door` | button | class:healer | class mechanic (`cast 'block door' $door`) |
| `Flee` | button | class:healer | the class's own button row starts with Flee; kept with the class's buttons |

#### data/profiles/classes/mage/aliases.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `bl` | alias | class:mage | class mechanic (`cast 'blind' $1`) |
| `bll` | alias | class:mage | class mechanic (`cast 'blind' $target`) |
| `sl` | alias | class:mage | class mechanic (`cast 'sleep' $target`) |
| `qq` | alias | class:mage | class mechanic (`cast 'earthquake'`) |
| `csh` | alias | class:mage | class mechanic (`cast 'energy shield'`) |
| `cma` | alias | class:mage | class mechanic (`cast 'inertial armor'`) |
| `cs` | alias | class:mage | class mechanic (`cast 'stoneskin'`) |
| `css` | alias | class:mage | class mechanic (`cast 'steel'`) |
| `bob` | alias | class:mage | class mechanic (`cast 'refresh'`) |
| `brk` | alias | class:mage | class mechanic (`cast 'break door' $door`) |
| `blk` | alias | class:mage | class mechanic (`cast 'block door' $door`) |
| `v` | alias | aza | one-letter follower orders are a habit, not a mage mechanic (Ctrl+F1-F4 order in core) |
| `y` | alias | aza | one-letter follower orders are a habit, not a mage mechanic (Ctrl+F1-F4 order in core) |
| `oe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ce` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `le` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ue` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pd` | alias | doors | picks $door: part of the $door system, the doors pack |

#### data/profiles/classes/mage/bindings.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Alt+Y` | bind | class:mage | class mechanic (`cast 'magic missile' $target`) |
| `Alt+X` | bind | class:mage | class mechanic (`cast 'blind' $target`) |

#### data/profiles/classes/mage/buttons.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Burning hands` | button | class:mage | class mechanic (`cast 'burning hands' $target`) |
| `Lightning bolt` | button | class:mage | class mechanic (`cast 'lightning bolt' $target`) |
| `Fireball` | button | class:mage | class mechanic (`cast 'fireball' $target`) |
| `Colour spray` | button | class:mage | class mechanic (`cast 'colour spray' $target`) |
| `Magic missile` | button | class:mage | class mechanic (`cast 'magic missile' $target`) |
| `Break door` | button | class:mage | class mechanic (`cast 'break door' $door`) |
| `Block door` | button | class:mage | class mechanic (`cast 'block door' $door`) |
| `Flee` | button | class:mage | the class's own button row starts with Flee; kept with the class's buttons |

#### data/profiles/classes/ranger/aliases.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `oe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ce` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `le` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ue` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pd` | alias | doors | picks $door: part of the $door system, the doors pack |

#### data/profiles/classes/ranger/bindings.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Alt+Y` | bind | class:ranger | class mechanic (`shoot $target`) |

#### data/profiles/classes/ranger/buttons.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Shoot` | button | class:ranger | class mechanic (`shoot $target`) |
| `Flee` | button | class:ranger | the class's own button row starts with Flee; kept with the class's buttons |

#### data/profiles/classes/scout/aliases.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `oe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ce` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `le` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ue` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pd` | alias | doors | picks $door: part of the $door system, the doors pack |

#### data/profiles/classes/scout/bindings.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Alt+Y` | bind | class:scout | class mechanic (`shoot $target`) |
| `Alt+X` | bind | class:scout | class mechanic (`backstab $target`) |

#### data/profiles/classes/scout/buttons.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Shoot` | button | class:scout | class mechanic (`shoot $target`) |
| `Backstab` | button | class:scout | class mechanic (`backstab $target`) |
| `Flee` | button | class:scout | the class's own button row starts with Flee; kept with the class's buttons |

#### data/profiles/classes/warrior/aliases.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `bb` | alias | class:warrior | class mechanic (`bash $door`) |
| `oe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ce` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `le` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `ue` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pe` | alias | core | door alias every class had; one copy in data/profiles/default/aliases.txt |
| `pd` | alias | doors | picks $door: part of the $door system, the doors pack |

#### data/profiles/classes/warrior/bindings.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Alt+Y` | bind | class:warrior | class mechanic (`bash dis $target`) |
| `Alt+X` | bind | class:warrior | class mechanic (`kill $target`) |

#### data/profiles/classes/warrior/buttons.txt

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `Bash` | button | class:warrior | class mechanic (`bash $target`) |
| `Bash dis` | button | class:warrior | class mechanic (`bash dis $target`) |
| `Kill` | button | class:warrior | class mechanic (`kill $target`) |
| `Flee` | button | class:warrior | the class's own button row starts with Flee; kept with the class's buttons |

#### keep/powwow/pow character files (azazello, baba, broga, cleric, ennor, shaman and others): the gear entries only

The brief's sources were users.pow and pow/*.pow, which hold no gear; the gear pack the user asked for comes from these
files, so their gear entries are listed here. Their spells and attack keys were reviewed into the class starters before
(2026-10-30) and are not repeated.

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `copper` | alias | gear | ring swap; generalised as `rings` over `$ring`/`$ring2` (any two rings, not one character's) |
| `ruby` | alias | gear | ring swap; the same `rings`, or `ringon NAME` for a named ring |
| `manaring` | alias | gear | ring swap; `ringon NAME` |
| `crown` | alias | gear | the head swap for casting: circlet on, the hat into the pack (`$hat`, `$circlet`) |
| `coif` | alias | gear | the head swap back |
| `belt` | alias | dropped | `2.belt` and `wear all` belong to one inventory; little gained |
| `sta` | alias | dropped | one character's weapon names (stweapon, hide) |
| `smite` | alias | dropped | one character's weapon names |
| `sla` | alias | dropped | one character's weapon names |
| `po` | alias | dropped | one character's weapon names |
| (new) `fur`, `cloak` | alias | gear | the user's words: swap cloak and fur, over `$cloak`/`$fur`/`$pack` |
| (new) buttons Fur, Cloak, Rings | button | gear | the swaps on the alias row, under a `|gear` section |

#### users.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `show_exits` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mexit` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `madd` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `malias` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mdoors` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mremalias` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `pandora_ridegag` | action | dropped | empty action for the old Pandora mapper, hides nothing |
| `SHIFT+KP1` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP2` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP4` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP6` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP7` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP8` | bind | dropped | escape keys exist in core (Shift+Keypad); this one also set $door |
| `SHIFT+KP5` | bind | dropped | core has Shift+Keypad 5 escape |
| `CTRL+KP5` | bind | dropped | core has Ctrl+Keypad 5 open exit |
| `ALT+KP5` | bind | dropped | core closes with Ctrl+Shift+Keypad 5; Alt+Keypad is the ghost look |
| `ALT+KP1` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `ALT+KP2` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `ALT+KP4` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `ALT+KP6` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `ALT+KP7` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `ALT+KP8` | bind | dropped | core closes with Ctrl+Shift+Keypad; Alt+Keypad is the ghost look |
| `CTRL+KP1` | bind | dropped | core has Ctrl+Keypad open exit |
| `CTRL+KP2` | bind | dropped | core has Ctrl+Keypad open exit |
| `CTRL+KP4` | bind | dropped | core has Ctrl+Keypad open exit |
| `CTRL+KP6` | bind | dropped | core has Ctrl+Keypad open exit |
| `CTRL+KP7` | bind | dropped | core has Ctrl+Keypad open exit |
| `CTRL+KP8` | bind | dropped | core has Ctrl+Keypad open exit |
| `$dir` | var | dropped | not used by any alias or bind in these files |
| `$door` | var | doors | the door variable; no start value shipped (the game fills $door, Alt+O sets it) |
| `$tmpdoor` | var | doors | temporary door filled by the door-catching actions; start value "door" |
| `$door1` | var | doors | second slot for swapdoors; start value "door" |
| `$door2` | var | dropped | swapdoors now swaps $door and $door1, no second slot |
| `$doorpointer` | var | dropped | pointer needed #if; replaced by swapping values |
| `Tab` | bind | doors | swapdoors, moved to Alt+B because core Tab is #target next |
| `ce` | alias | core | door alias already decided for core (not repeated in core-additions) |
| `le` | alias | core | door alias already decided for core (not repeated in core-additions) |
| `oe` | alias | core | door alias already decided for core (not repeated in core-additions) |
| `ue` | alias | core | door alias already decided for core (not repeated in core-additions) |
| `pe` | alias | core | door alias already decided for core (not repeated in core-additions) |
| `pd` | alias | doors | pick $door |
| `bb` | alias | doors | bash $door |
| `do` | alias | doors | sets $door; simplified, always sets (no #if for an empty call) |
| `dtmp` | alias | doors | sets $tmpdoor; simplified like do |
| `td` | alias | doors | make $tmpdoor the door |
| `dir` | alias | doors | append a direction to $door |
| `do1` | alias | doors | sets the second slot $door1 |
| `do2` | alias | dropped | no second pointer slot any more |
| `swapdoors` | alias | doors | swaps $door and $door1 (no #if needed) |
| `setcurrentdoor` | alias | dropped | only fed by the mapper door action; same as do |
| `mgetdoor` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `secret_door_set` | action | dropped | reads old mapper "--[door:" output, which Indemma does not get |
| `SUPER+KP0` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP1` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP2` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP3` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP4` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP5` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP6` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP7` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP8` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `SUPER+KP9` | bind | dropped | asks the old mapper for a door name (mgetdoor) |
| `KP_Plus` | bind | doors | close $door, on Keypad Add |
| `KP_Minus` | bind | doors | open $door, on Keypad Subtract |
| `Ctrl+KP_Plus` | bind | doors | close and lock $door |
| `Alt+KP_Plus` | bind | dropped | same command as Ctrl+KP_Plus |
| `Ctrl+KP_Minus` | bind | doors | unlock and open $door |
| `Alt+KP_Minus` | bind | dropped | same command as Ctrl+KP_Minus |

#### binds.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `CTRL+Tab` | bind | dropped | "label buh" is a leftover; core has Ctrl+Tab target ally |
| `SHIFT+KP1 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP2 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP4 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP6 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP7 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP8 (maction)` | bind | dropped | asks the old mapper (maction); core has Shift+Keypad escape |
| `SHIFT+KP5 (do exit)` | bind | dropped | duplicate of users.pow; core escape |
| `CTRL+KP5 (open exit)` | bind | dropped | duplicate of the users.pow entry; core has it |
| `ALT+KP5 (close exit)` | bind | dropped | duplicate of the users.pow entry; core has Ctrl+Shift+Keypad 5 |
| `ALT+KP1 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `ALT+KP2 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `ALT+KP4 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `ALT+KP6 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `ALT+KP7 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `ALT+KP8 (close exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP1 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP2 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP4 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP6 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP7 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `CTRL+KP8 (open exit)` | bind | dropped | duplicate of the users.pow entry |
| `C+F5` | bind | doors | unlock and open $door; Ctrl+F5 is free in core |
| `C+F6` | bind | doors | close and lock $door; Ctrl+F6 is free in core |
| `C+KP6` | bind | dropped | open exit east; core Ctrl+Keypad 6 |
| `F11 (pick $door)` | bind | doors | F keys are action-bar cells in core, so Alt+F11 |
| `F5 (open $door)` | bind | doors | F keys are action-bar cells in core, so Alt+F5 |
| `F6 (close $door)` | bind | doors | Alt+F6 |
| `F7 (unlock $door)` | bind | doors | Alt+F7 |
| `F8 (lock $door)` | bind | doors | Alt+F8 |
| `alt+6` | bind | aza | say open (riddle doors); powwow wrote 'open |
| `alt+7` | bind | aza | "call open", kept as written, meaning unclear |
| `C+1` | bind | aza | "flush quick", kept as written |
| `alt+1` | bind | aza | "search quick", kept as written |
| `F1 (kill $target)` | bind | dropped | action-bar cell 1; warrior starter has Alt+X kill |
| `F10 (break door)` | bind | dropped | cell 10; mage starter has brk |
| `alt+y (blind)` | bind | dropped | class starters already bind Alt+Y/Alt+X spells |
| `F12` | bind | dropped | empty binding |
| `F2 (bash)` | bind | dropped | cell 2; bash with no target |
| `F3 (bash $target)` | bind | dropped | cell 3; warrior starter |
| `F4 (bash dis $target)` | bind | dropped | cell 4; warrior starter has Alt+Y |
| `F5 (again)` | bind | dropped | duplicate of the earlier binds.pow entry |
| `F6 (again)` | bind | dropped | duplicate of the earlier binds.pow entry |
| `F7 (again)` | bind | dropped | duplicate of the earlier binds.pow entry |
| `F8 (again)` | bind | dropped | duplicate of the earlier binds.pow entry |
| `KP0 (flee)` | bind | dropped | core keypad walking |
| `KP1 (down)` | bind | dropped | core keypad walking |
| `KP2 (south)` | bind | dropped | core keypad walking |
| `KP3 (tt buh)` | bind | dropped | tt is a character-file alias |
| `KP4 (west)` | bind | dropped | core keypad walking |
| `KP5 (exits)` | bind | dropped | core Keypad 5 is escape |
| `KP6 (east)` | bind | dropped | core keypad walking |
| `KP7 (up)` | bind | dropped | core keypad walking |
| `KP8 (north)` | bind | dropped | core keypad walking |
| `KP9 (look)` | bind | dropped | core keypad walking |
| `KP_Del (score)` | bind | dropped | core Keypad Period is score |
| `KP_Div` | bind | dropped | tt $target1 needs the character files' target aliases |
| `KP_Enter (stat)` | bind | dropped | core Keypad Enter opens the command line |
| `KP_Mult` | bind | dropped | tt $target2 needs the character files' target aliases |
| `ALT+KP_Plus` | bind | aza | stand, ride my (Alt+Keypad Add) |
| `ALT+KP_Minus` | bind | aza | lead, dismount (Alt+Keypad Subtract) |
| `BS` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-a` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-b` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-d` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-e` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-f` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-k` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-l` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-n` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-p` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-t` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-w` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `C-z` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Del` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Down` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `LF` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Left` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-Tab` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-b` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-d` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-f` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-k` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-l` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-t` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `M-u` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Ret` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Right` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `Up` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `ctrl+left` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `ctrl+right` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `end` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `escape` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `home` | bind | dropped | powwow line-editor key; the command line is a normal text field |
| `alt+2` | bind | aza | sets $spellcasting normal (read only by character files) |
| `alt+3` | bind | aza | sets $spellcasting fast |
| `alt+4` | bind | aza | sets $spellcasting quick |

#### condition.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `isawfl` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `isbad1` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `isbad2` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `iswnd` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `ishrt` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `isfin1` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `isfin2` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `ishea` | action | dropped | recolours a condition line the client already shows; was off unless x/exa switched it on 3 s |
| `exa` | alias | dropped | needs the 3-second #in timer |
| `x` | alias | core | examine the target; a short alias for everyone ($target is the client's) |
| `cond_on` | alias | dropped | switches the condition actions; no timers |
| `cond_off` | alias | dropped | switches the condition actions; no timers |
| `enable_cond` | alias | dropped | needs #in timer |

#### doors.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `$action` | var | dropped | not used |
| `$dir` | var | dropped | not used |
| `$door` | var | dropped | duplicate of the users.pow entry |
| `$tmpdoor` | var | dropped | duplicate of the users.pow entry |
| `unlocks` | action | doors | remember the door someone unlocked; the colour reprint is left out |
| `locks` | action | doors | remember the door someone locked; the colour reprint is left out |
| `picks` | action | doors | remember the door being picked; the colour reprint is left out |
| `manage` | action | dropped | only recolours the line |
| `yields` | action | dropped | only recolours the line |
| `trybash` | action | doors | remember the door someone tries to bash |
| `trypick1` | action | doors | remember the door someone tries to pick |
| `trypick2` | action | doors | remember the door someone tries to enable |
| `ynoticebeg` | action | doors | remember the door you notice |
| `bashdoor` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `doorshatters` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `seemsblur` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `breakdoor` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `blurs` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `doorpop` | action | dropped | recolours the line using capitalize (string math); no use without it |
| `door1` | action | doors | remember the door that closed; the colour reprint is left out |
| `door2` | action | doors | make an open door the door; the colour reprint is left out |
| `door3` | action | doors | remember the closed door; the colour reprint is left out |
| `door4` | action | doors | make a closed door the door; the colour reprint is left out |
| `door7` | action | doors | make the found hidden door the door; the colour reprint is left out |
| `door8` | action | doors | remember the door opened from the other side; the colour reprint is left out |
| `door9` | action | doors | remember the door someone opened; the colour reprint is left out |
| `door10` | action | doors | remember the door someone closed; the colour reprint is left out |
| `ce` | alias | dropped | duplicate of the users.pow entry |
| `le` | alias | dropped | duplicate of the users.pow entry |
| `oe` | alias | dropped | duplicate of the users.pow entry |
| `ue` | alias | dropped | duplicate of the users.pow entry |
| `pe` | alias | dropped | duplicate of the users.pow entry |
| `pd` | alias | dropped | duplicate of the users.pow entry |
| `td` | alias | dropped | duplicate of the users.pow entry |
| `dir` | alias | dropped | duplicate of the users.pow entry |
| `do` | alias | dropped | duplicate of the users.pow entry |
| `bb` | alias | dropped | duplicate of the users.pow entry |
| `lr` | alias | aza | look in all six directions |

#### elestir.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `qw` | alias | dropped | autowimpy percentage needs expressions |
| `autowimpy` | action | dropped | computes wimpy from the hit points; expressions |
| `s` | alias | dropped | arms the autowimpy action; gone with it |
| `f` | alias | aza | wimpy 999 then flee |
| `d` | alias | dropped | "min" is no MUME command and would shadow d for down |
| `poinsonpsylonia` | action | aza | PSYLONIA poison alert as a notice |
| `poisonarachnia` | action | aza | ARACHNIA poison alert as a notice |
| `poisonvenom` | action | aza | VENOM poison alert as a notice |
| `venom2` | action | aza | others hit by venom, as a notice |
| `arachnia2` | action | aza | others hit by arachnia, as a notice |
| `presence` | action | aza | hidden presence as a notice |
| `blood` | action | aza | smell blood as a notice |
| `bash_message1` | action | aza | you were bashed: banner |
| `bash_message2` | action | dropped | rewords other people's bash lines |
| `bash_message3` | action | dropped | rewords a dodge line |
| `recovered_message` | action | aza | recovered from bash as a notice |
| `avoidbash` | action | dropped | rewords other people's bash lines |
| `rec_senses` | action | dropped | needs #if on @autobash and @pk |
| `autostand` | action | aza | stand after falling to the ground |
| `abash` | alias | dropped | sets @autobash; needs #if in the action |
| `nbash` | alias | dropped | sets @autobash; needs #if in the action |
| `morgul` | action | aza | evil wound as a notice |
| `lowhps` | action | dropped | body is #(0), does nothing |
| `lostfol` | action | dropped | only recolours the line |
| `portal_in` | action | aza | a portal was made in this room: notice |
| `whois` | alias | dropped | looks the name up in an external grep file |
| `name?` | alias | dropped | shell grep of characters.txt |
| `hid?` | alias | dropped | shell grep of hiddens.txt and arda.haf |
| `h?` | alias | dropped | shell grep of arda.haf |
| `incr` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `doincr` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `decr` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `dodecr` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `list_help` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `put_in_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `put_in_list_v` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `is_in_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `show_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `show_list_from_to` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `show_2list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `show_2list_from_to` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `get_from_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `delay_rem_from_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `rem_from_list` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `rem_from_list_of_size` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `clearlist` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |
| `capitalize` | alias | dropped | list / counter / string-math helper; needs expressions and #exe |

#### group.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `@groupies` | var | dropped | counter for the tell list |
| `gadd` | alias | dropped | builds a list; needs lists |
| `gshow` | alias | dropped | list helper |
| `gtell` | alias | dropped | loops over a list of names |
| `gt` | alias | core | group tell shortcut: "tell group" as core G uses (list version impossible) |
| `gclear` | alias | dropped | list helper |
| `agroup` | alias | aza | split into agroup_on and agroup_off (no #if toggle) |
| `group` | action | aza | group a player who raises a hand; off until agroup_on |

#### herbs.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `hnam` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `hdsc` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `sdsc` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `ldsc` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `herbs_on` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `herbs_off` | alias | dropped | generator for numbered actions; replaced by the plain actions below |
| `@hdscnum` | var | dropped | counter of the generator |
| `hdsc A dark green, foul-smelling shrub grows to about...` | action | aza | herb text for Baneberry shrub; prints the herb name on its own line |
| `sdsc dark green shrub` | action | aza | herb text for Baneberry shrub; prints the herb name on its own line |
| `ldsc Some white, egg-shaped berries lie here.` | action | aza | herb text for Baneberries; prints the herb name on its own line |
| `ldsc white, egg-shaped berries` | action | aza | herb text for Baneberries; prints the herb name on its own line |
| `hdsc A flowering plant grows here, its fern-like foli...` | action | aza | herb text for Valerian; prints the herb name on its own line |
| `sdsc flowering plant with fern-like foliage` | action | aza | herb text for Valerian; prints the herb name on its own line |
| `sdsc flowering plants with fern-like foliage` | action | aza | herb text for Valerian; prints the herb name on its own line |
| `ldsc foul-smelling root` | action | aza | herb text for Valerian root; prints the herb name on its own line |
| `ldsc Some orange-red blossoms grow amid grey-green fo...` | action | aza | herb text for Poppy flowers; prints the herb name on its own line |
| `ldsc orange-red flowers` | action | aza | herb text for Poppy flowers; prints the herb name on its own line |
| `hdsc A slender plant grows here, with clusters of tin...` | action | aza | herb text for Milkweed; prints the herb name on its own line |
| `sdsc slender flowering plant` | action | aza | herb text for Milkweed; prints the herb name on its own line |
| `ldsc sticky mass of plant matter` | action | aza | herb text for Milkweed stem; prints the herb name on its own line |
| `ldsc sticky mass of stems, leaves and sap` | action | aza | herb text for Milkweed stem; prints the herb name on its own line |
| `ldsc sticky masses of stems, leaves and sap` | action | aza | herb text for Milkweed stem; prints the herb name on its own line |
| `ldsc A dirty root, with stringy limbs like a man, lie...` | action | aza | herb text for Ginseng root; prints the herb name on its own line |
| `ldsc man-like root` | action | aza | herb text for Ginseng root; prints the herb name on its own line |
| `hdsc A short evergreen plant, with slightly bluish ne...` | action | aza | herb text for Juniper; prints the herb name on its own line |
| `ldsc hard, round, black berries` | action | aza | herb text for Juniper berries; prints the herb name on its own line |
| `ldsc hard, round, blue-black berries` | action | aza | herb text for Juniper berries; prints the herb name on its own line |
| `hdsc A thin, hairy plant, with small, oval leaves, gr...` | action | aza | herb text for Marjoram; prints the herb name on its own line |
| `sdsc thin, hairy plant` | action | aza | herb text for Marjoram; prints the herb name on its own line |
| `ldsc pale-green, crushed leaves` | action | aza | herb text for Marjoram leaves; prints the herb name on its own line |
| `ldsc A pinch of aromatic, pale-green crushed leaves l...` | action | aza | herb text for Marjoram leaves; prints the herb name on its own line |
| `hdsc A small patch of clover grows here.` | action | aza | herb text for Clover; prints the herb name on its own line |
| `ldsc clover` | action | aza | herb text for Clover leaves; prints the herb name on its own line |
| `hdsc A woody evergreen plant grows here, with many st...` | action | aza | herb text for Rosemary; prints the herb name on its own line |
| `sdsc woody, many-stemmed plant` | action | aza | herb text for Rosemary; prints the herb name on its own line |
| `ldsc needlelike leaves` | action | aza | herb text for Rosemary leaves; prints the herb name on its own line |
| `ldsc Several grey-green, fragrant leaves are on the g...` | action | aza | herb text for Rosemary leaves; prints the herb name on its own line |
| `hdsc A tall plant grows here, with grey-green leaves ...` | action | aza | herb text for Figwort; prints the herb name on its own line |
| `sdsc tall, grey-green plant` | action | aza | herb text for Figwort; prints the herb name on its own line |
| `ldsc grey petals` | action | aza | herb text for Figwort petals; prints the herb name on its own line |
| `ldsc A handful of grey-green leaves have been left he...` | action | aza | herb text for Sage leaves; prints the herb name on its own line |
| `ldsc grey-green leaves` | action | aza | herb text for Sage leaves; prints the herb name on its own line |
| `hdsc A small evergreen plant grows here, its woody st...` | action | aza | herb text for Tarragon; prints the herb name on its own line |
| `sdsc woody, stemmed plant` | action | aza | herb text for Tarragon; prints the herb name on its own line |
| `ldsc A small pile of narrow, fragrant leaves has been...` | action | aza | herb text for Tarragon leaves; prints the herb name on its own line |
| `ldsc narrow leaves` | action | aza | herb text for Tarragon leaves; prints the herb name on its own line |
| `hdsc A low, many-branched shrub covers the ground her...` | action | aza | herb text for Thyme; prints the herb name on its own line |
| `sdsc many-branched shrub` | action | aza | herb text for Thyme; prints the herb name on its own line |
| `ldsc A small pile of crushed leaves gives off a pleas...` | action | aza | herb text for Thyme leaves; prints the herb name on its own line |
| `ldsc scented crushed leaves` | action | aza | herb text for Thyme leaves; prints the herb name on its own line |
| `hdsc A small plant grows here, with long, pointed lea...` | action | aza | herb text for Athelas; prints the herb name on its own line |
| `sdsc small plant, with long leaves` | action | aza | herb text for Athelas; prints the herb name on its own line |
| `sdsc small plants, with long leaves` | action | aza | herb text for Athelas; prints the herb name on its own line |
| `ldsc A few long dark green leaves lie on the ground.` | action | aza | herb text for Athelas leaves; prints the herb name on its own line |
| `ldsc long, slender green leaves` | action | aza | herb text for Athelas leaves; prints the herb name on its own line |
| `hdsc A large shrub grows here, filling the air with a...` | action | aza | herb text for Honeysuckle; prints the herb name on its own line |
| `sdsc sweetly-smelling shrub` | action | aza | herb text for Honeysuckle; prints the herb name on its own line |
| `ldsc A handful of tiny flowers lies here.` | action | aza | herb text for Honeysuckle flowers; prints the herb name on its own line |
| `ldsc fragile flowers` | action | aza | herb text for Honeysuckle flowers; prints the herb name on its own line |
| `hdsc A tall plant with a perfectly smooth stem gracef...` | action | aza | herb text for Hemlock; prints the herb name on its own line |
| `sdsc hemlock plant` | action | aza | herb text for Hemlock; prints the herb name on its own line |
| `sdsc the hemlock` | action | aza | herb text for Hemlock; prints the herb name on its own line |
| `hdsc A blooming water-lily floats on the surface of t...` | action | aza | herb text for Water lily; prints the herb name on its own line |
| `sdsc water lilies` | action | aza | herb text for Water lily; prints the herb name on its own line |
| `sdsc water lily` | action | aza | herb text for Water lily; prints the herb name on its own line |
| `ldsc white petals` | action | aza | herb text for Water lily petals or Foxglove petals; prints the herb name on its own line |
| `hdsc A slender plant grows here, a single cluster of ...` | action | aza | herb text for Ginseng; prints the herb name on its own line |
| `sdsc flowering plant` | action | aza | herb text for Ginseng; prints the herb name on its own line |
| `sdsc large thorny branched shrub` | action | aza | herb text for Blackberry shrub; prints the herb name on its own line |
| `ldsc Some blackberries grow on a bush nearby.` | action | aza | herb text for Blackberries; prints the herb name on its own line |
| `ldsc blackberries` | action | aza | herb text for Blackberries; prints the herb name on its own line |
| `ldsc Some dried mauve petals can be found here.` | action | aza | herb text for Mauve petals; prints the herb name on its own line |
| `ldsc sweet-smelling dried mauve petals` | action | aza | herb text for Mauve petals; prints the herb name on its own line |
| `hdsc A waist-high evergreen shrub grows here, with th...` | action | aza | herb text for Sage; prints the herb name on its own line |
| `sdsc evergreen shrub` | action | aza | herb text for Sage; prints the herb name on its own line |

#### keys.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `keyname` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `keyhelp` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `keyhelp2` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `key_message` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `keys_on` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `keys_off` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `defkeyaction` | alias | dropped | generator / emulate trick; replaced by the plain actions below |
| `@nkey` | var | dropped | counter of the generator |
| `key (defkeyaction)` | action | dropped | the emulate trick that routes lines through keyhelp; not needed |
| `keyname darkly stained metal key` | action | aza | key text -> Guardian NOC |
| `keyname plain metal key, covered with dark stains` | action | aza | key text -> Guardian NOC |
| `keyname rigid metal key` | action | aza | key text -> Ruin near GH - trapdoor |
| `keyname very rusty key` | action | aza | key text -> Nobleman east of Tharbad |
| `keyname old, rust covered metallic key` | action | aza | key text -> Theddin Mines chest |
| `keyname old metallic key` | action | aza | key text -> Theddin Mines chest |
| `keyname ancient silver key` | action | aza | key text -> Ost-in-Edhil book |
| `keyname silver key, tarnished with age` | action | aza | key text -> silver crown chest |
| `keyname tarnished silver key` | action | aza | key text -> silver crown chest |
| `keyname tarnished metal key` | action | aza | key text -> Vale Tower |
| `keyname simple metal key` | action | aza | key text -> Theddin Mines oakendoor |
| `keyname key made of a light metal` | action | aza | key text -> Theddin Mines oakendoor |
| `keyname metal key covered with some green slime` | action | aza | key text -> Shaghosh irondoor |
| `keyname blue steel-key` | action | aza | key text -> Liche in Dunland |
| `keyname blue steel-key of dwarven make` | action | aza | key text -> Liche in Dunland |
| `keyname shiny ebony key` | action | aza | key text -> Unknown1 |
| `keyname ebony key` | action | aza | key text -> Unknown1 |
| `keyname black stone key, apparently to a dwarven lock` | action | aza | key text -> panel at Vestibule |
| `keyname black stone key` | action | aza | key text -> panel at Vestibule |
| `keyname bright steel key` | action | aza | key text -> grille at Vestibule |
| `keyname untarnished steel key` | action | aza | key text -> grille at Vestibule |
| `keyname small rusted ironkey` | action | aza | key text -> Ruin near tower west of Warrens |
| `keyname small steel key` | action | aza | key text -> Unqalome zone fungus |
| `keyname fragile-looking stone key` | action | aza | key text -> Unqalome rat key |
| `keyname fragile stone key` | action | aza | key text -> Unqalome rat key |
| `keyname small copper key, covered with blood` | action | aza | key text -> Balrog - mezagor |
| `keyname small copper key` | action | aza | key text -> Unqalome entrance |
| `keyname icy key` | action | aza | key text -> Balrog's loot |
| `keyname slender key almost escapes your notice` | action | aza | key text -> Balrog's loot |
| `keyname old ornate key` | action | aza | key text -> Eregion - vellum scroll place |
| `keyname small key covered with dirt` | action | aza | key text -> Eregion - vellum scroll place |
| `keyname large key of black iron` | action | aza | key text -> Heavy metal moria |
| `keyname heavy iron key with a large handle` | action | aza | key text -> Malardil |
| `keyname heavy iron key` | action | aza | key text -> Heavy metal moria |
| `keyname large flint key` | action | aza | key text -> Irondoor under Aisle in Moria |
| `keyname large, precious-looking key` | action | aza | key text -> Fornost |
| `keyname Fornost gate key` | action | aza | key text -> Fornost |
| `keyname huge iron key` | action | aza | key text -> Shaghosh's key |
| `keyname large iron key` | action | aza | key text -> Shaghosh's key |
| `keyname slimy metal key` | action | aza | key text -> Shaghosh irondoor |
| `keyname bloody key` | action | aza | key text -> Balrog - mezagor |
| `keyname green iron key` | action | aza | key text -> Troll Prison near NOC |
| `keyname iron key with a green surface` | action | aza | key text -> Troll Prison near NOC |
| `keyname steel key with a complex set of notches` | action | aza | key text -> Umuk chest |
| `keyname intricate steel key` | action | aza | key text -> Umuk chest |
| `keyname big, heavy stone key` | action | aza | key text -> BBT out |
| `keyname big stone key` | action | aza | key text -> BBT out |
| `keyname small iron key` | action | aza | key text -> Overseer chest or Illusionist |
| `keyname iron key has` | action | aza | key text -> Overseer chest |
| `keyname small key carved from ebony` | action | aza | key text -> Necromancer chest |
| `keyname eerie black key made of bone` | action | aza | key text -> Nagrorh chest room |
| `keyname crude key made out of metal` | action | aza | key text -> ABR Tower |
| `keyname crudely wrought metal key` | action | aza | key text -> Filthy |
| `keyname crude metal key` | action | aza | key text -> Filthy or ABR Tower |
| `keyname metal key, stained brown by drained blood` | action | aza | key text -> OOC prison |
| `keyname heavy steel key` | action | aza | key text -> OOC entrance |
| `keyname rather heavy-looking steel key` | action | aza | key text -> OOC entrance |
| `keyname big metal key` | action | aza | key text -> Rohir Tower in Dunland |
| `keyname metal key` | action | aza | key text -> Necromancer or Chief of Tharbad |
| `keyname castle key` | action | aza | key text -> Malardil |
| `keyname Bree town key` | action | aza | key text -> Bree |
| `keyname Tharbad gate key` | action | aza | key text -> Tharbad |
| `keyname key to Tharbad's gates` | action | aza | key text -> Tharbad |
| `keyname silvery key` | action | aza | key text -> Ghostly Captain |
| `keyname ancient key, wrought from iron` | action | aza | key text -> GC Rockdoor |
| `keyname ancient key` | action | aza | key text -> LWW Smugglers |
| `keyname old looking key made of metal and stone` | action | aza | key text -> Woodhall |
| `keyname old looking key` | action | aza | key text -> LWW Smugglers |
| `keyname small key made of bronze` | action | aza | key text -> Outcast |
| `keyname carved wood key` | action | aza | key text -> Grey Spider Eregion |
| `keyname metal and stone key` | action | aza | key text -> Woodhall |
| `keyname granite key inlaid with wood` | action | aza | key text -> Woodhall chest |
| `keyname stone key, inlaid with wood` | action | aza | key text -> Woodhall chest |
| `keyname key, made of perhaps tarnished silver` | action | aza | key text -> Ghostly Captain |
| `keyname twisted iron key` | action | aza | key text -> Bloodwight |
| `keyname iron key, strangely wrought` | action | aza | key text -> Bloodwight |
| `keyname glass key` | action | aza | key text -> Death Knight |
| `keyname glassy key with an ebony handle` | action | aza | key text -> Death Knight |
| `keyname black bone key` | action | aza | key text -> Nagrorh chest room |
| `keyname silver rod, marked with glyphs` | action | aza | key text -> Weathertop |
| `keyname foot long silver rod` | action | aza | key text -> Weathertop |
| `keyname small twisted root` | action | aza | key text -> Bill Ferny's key |
| `keyname old key` | action | aza | key text -> Wightlord chest |
| `keyname small silver key with a fine silver chain` | action | aza | key text -> MA 1st key |
| `keyname small silver key is glittering in the dirt` | action | aza | key text -> Sage's chest |
| `keyname small silver key` | action | aza | key text -> MA 2nd key or Sage's chest |
| `keyname small key made of silver` | action | aza | key text -> MA 2nd key |
| `keyname blood-stained key` | action | aza | key text -> OOC prison |
| `keyname large key` | action | aza | key text -> Old Wight or Bree |
| `keyname large steel key` | action | aza | key text -> Old Wight |
| `keyname black and silver key` | action | aza | key text -> Old Wight Room |
| `keyname half broken rusted key` | action | aza | key text -> Old Wight Out |
| `keyname rusted key` | action | aza | key text -> Old Wight Out or Ruin west of Warrens |
| `keyname brass key tinted with green spots` | action | aza | key text -> Basket Door |
| `keyname tinted brass key` | action | aza | key text -> Basket Door |
| `keyname skull key` | action | aza | key text -> Strange Black Helmet |
| `keyname key shaped as a skull` | action | aza | key text -> Strange Black Helmet |
| `keyname old iron key` | action | aza | key text -> GC Rockdoor |
| `keyname polished copper key` | action | aza | key text -> Dark Tower |
| `keyname wooden key` | action | aza | key text -> Tree village on RTT |
| `keyname slightly bent iron key` | action | aza | key text -> Jade Bracelet in Moria |
| `keyname black key` | action | aza | key text -> Necro chest or Dunadan Fort |
| `keyname tiny stone key` | action | aza | key text -> Prison at Necro |
| `keyname small stone key` | action | aza | key text -> Bulag's key |
| `keyname beautiful key, encrusted with jewels` | action | aza | key text -> Balrog - grey spider |
| `keyname jewel-encrusted key` | action | aza | key text -> Balrog - grey spider |
| `keyname square stone key` | action | aza | key text -> Amon Othar in BM |
| `keyname stone key with square ends` | action | aza | key text -> Amon Othar in BM |
| `keyname chained silver key` | action | aza | key text -> MA 1st key |
| `keyname slightly bent bone key` | action | aza | key text -> Crack moria |
| `keyname bent bone key` | action | aza | key text -> Crack moria |
| `keyname huge iron key` | action | aza | key text -> Shaghosh's key - Steeldoor |
| `keyname large iron key` | action | aza | key text -> Shaghosh's key - Steeldoor |
| `keyname old dwarven key made of stone` | action | aza | key text -> Armoury |
| `keyname ancient dwarven key` | action | aza | key text -> circlet/crown |
| `keyname green key` | action | aza | key text -> Woodhall - Halldoor |
| `keyname stone key with some strange runes` | action | aza | key text -> Overseer |
| `keyname engraved stone key` | action | aza | key text -> Overseer |
| `keyname slimy iron key` | action | aza | key text -> Icedoor zone - Vaultdoor |
| `keyname key made of iron` | action | aza | key text -> Icedoor zone - Vaultdoor |
| `keyname rusted iron key` | action | aza | key text -> Orc caves southern Eregion - metaldoor |
| `keyname iron key lies on the ground, flaked with orange rust` | action | aza | key text -> Orc caves southern Eregion - metaldoor |
| `keyname tiny bronze key` | action | aza | key text -> Outcast |
| `keyname great bone key` | action | aza | key text -> Balrog - underwater |
| `keyname great key, carved from bone` | action | aza | key text -> Balrog - underwater |
| `keyname brilliant mithril key` | action | aza | key text -> Balrog - cabinet |
| `keyname mithril key` | action | aza | key text -> Balrog - cabinet |
| `keyname shining key` | action | aza | key text -> Muranog's key |
| `keyname key, shining like a star` | action | aza | key text -> Muranog's key |
| `keyname dirty key of stone` | action | aza | key text -> 2h-axe eregion key |
| `keyname dirty stone key` | action | aza | key text -> 2h-axe eregion key |
| `keyname dirty key` | action | aza | key text -> Bandit Leader Trapdoor |
| `keyname small brass key` | action | aza | key text -> ABR tower e of thorns/hedge |
| `keyname brass key` | action | aza | key text -> Bandit Leader Metaldoor |
| `keyname very battered iron key` | action | aza | key text -> Bloodwight chest |
| `keyname decayed iron key` | action | aza | key text -> Bloodwight chest |
| `keyname bronze key, covered with a green patina` | action | aza | key text -> Wolfgate |
| `keyname old bronze key` | action | aza | key text -> Wolfgate |
| `keyname copper key` | action | aza | key text -> Hobbit Smugglers |
| `keyname iron key` | action | aza | key text -> Tower west of warrens or grid key Unqalome |
| `keyname stone key` | action | aza | key text -> Armoury |
| `keyname key attached to a vine-rope` | action | aza | key text -> Ingrove |
| `keyname key tied to a piece of rope lies here.` | action | aza | key text -> Ingrove |

#### lockpicks.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `lockpicks` | action | dropped | switched the pick actions on for 2 s; they are now always on |
| `picks_on` | alias | dropped | needs the timer |
| `picks_off` | alias | dropped | needs the timer |
| `waryman` | action | aza | lockpick set improved by assassin guildmaster (now always on) |
| `mrass` | action | aza | lockpick set improved by master assassin (now always on) |
| `dwlsmth` | action | aza | lockpick set improved by dwarven locksmith (now always on) |
| `kraksh` | action | aza | lockpick set improved by Kraksh the orkish scout (now always on) |
| `gcm` | action | aza | lockpick set improved by grey-cloaked man (now always on) |
| `hecut` | action | aza | lockpick set improved by half-elven cut-throat (now always on) |
| `angdil` | action | aza | lockpick set improved by Angdil (now always on) |
| `saruman` | action | aza | lockpick set improved by Saruman (now always on) |

#### magic.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `stored_spell` | action | dropped | counts stored spells with expressions |
| `affected` | action | dropped | resets counters, uses #in timer |
| `$spells` | var | dropped | list for the stored spell counter |
| `$spellx` | var | dropped | list for the stored spell counter |
| `@affect_time` | var | dropped | timer setting |
| `spellaffect` | action | dropped | adds minutes on from the timer |
| `$spaffects` | var | dropped | list for the affects action |
| `$spaffectx` | var | dropped | list for the affects action |
| `goodaffectup` | alias | dropped | affect clock (timer, expressions) |
| `evilaffectup` | alias | dropped | affect clock (timer, expressions) |
| `goodaffectdown` | alias | dropped | affect clock (timer, expressions) |
| `verygoodaffectdown` | alias | dropped | affect clock (timer, expressions) |
| `evilaffectdown` | alias | dropped | affect clock (timer, expressions) |
| `armour_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `armour_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `armour_down` | action | aza | affect gone: notice without the "on for" time |
| `shield_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `shield_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `shield_down` | action | aza | affect gone: notice without the "on for" time |
| `strength_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `strength_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `strength_down` | action | aza | affect gone: notice without the "on for" time |
| `bless_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `bless_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `bless_down` | action | aza | affect gone: notice without the "on for" time |
| `senselife_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `senselife_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `senselife_down` | action | aza | affect gone: notice without the "on for" time |
| `sanctuary_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `sanctuary_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `sanctuary_down` | action | aza | affect gone: notice without the "on for" time |
| `detectmagic_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `detectmagic_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `detectmagic_down` | action | aza | affect gone: notice without the "on for" time |
| `tiredness_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `tiredness_down` | action | aza | affect gone: notice without the "on for" time |
| `haggardness_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `haggardness_down` | action | aza | affect gone: notice without the "on for" time |
| `lethargy_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `lethargy_down` | action | aza | affect gone: notice without the "on for" time |
| `blindness_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `blindness_down` | action | aza | affect gone: notice without the "on for" time |
| `depression_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `depression_down` | action | aza | affect gone: notice without the "on for" time |
| `nightvision_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `nightvision_down` | action | aza | affect gone: notice without the "on for" time |
| `battleglory_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `battleglory_down` | action | aza | affect gone: notice without the "on for" time |
| `sauronblood_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `sauronblood_down` | action | aza | affect gone: notice without the "on for" time |
| `bob_up` | action | dropped | only recolours the line and starts a clock; no clock here |
| `bob_re` | action | dropped | only recolours the line and starts a clock; no clock here |
| `bob_down` | action | aza | affect gone: notice without the "on for" time |
| `rem_darkie_only_affects` | alias | dropped | switches the actions above |

#### magsubs.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `formula` | alias | dropped | string table lookup; replaced by one action per spell below |
| `transla` | alias | dropped | string table lookup; replaced by one action per spell below |
| `formulas` | alias | dropped | string table lookup; replaced by one action per spell below |
| `translate` | alias | dropped | string table lookup; replaced by one action per spell below |
| `@magical` | var | dropped | counter of the table |
| `utters` | action | dropped | looked words up in the table; one action per spell below |
| `formula abrawajf` | action | aza | spoken words of "ARMOUR" |
| `formula fido` | action | aza | spoken words of "bless" |
| `formula noselacri` | action | aza | spoken words of "blindness" |
| `formula bfzat eaaf` | action | aza | spoken words of "BREAK DOOR" |
| `formula bfzahp ay bfugtizgg` | action | aza | spoken words of "BOB" |
| `formula judicandus noselacri` | action | aza | spoken words of "cure blind" |
| `formula judicandus dies` | action | aza | spoken words of "cure light" |
| `formula judicandus gzfuajg` | action | aza | spoken words of "cure serious" |
| `formula judicandus qfuhuq` | action | aza | spoken words of "cure critic" |
| `formula unsozfol efaui` | action | aza | spoken words of "energy drain" |
| `formula yzabra` | action | aza | spoken words of "FEAR" |
| `formula diesilla barh` | action | aza | spoken words of "LIGHTNING BOLT" |
| `formula qahijf gsfal` | action | aza | spoken words of "COLOUR SPRAY" |
| `formula eugszr zzur` | action | aza | spoken words of "DISPEL EVIL" |
| `formula yufzbarr` | action | aza | spoken words of "FIREBALL" |
| `formula pabraw` | action | aza | spoken words of "HARM" |
| `formula pzar` | action | aza | spoken words of "HEAL" |
| `formula canduswazz saugai` | action | aza | spoken words of "remove poison" |
| `formula gaiqhjabral` | action | aza | spoken words of "SANCTUARY" |
| `formula gunsogz ruyz` | action | aza | spoken words of "sense life" |
| `formula braqt eaaf` | action | aza | spoken words of "BLOCK DOOR" |
| `formula mosailla paieg` | action | aza | spoken words of "burning hands" |
| `formula qarr diesilla` | action | aza | spoken words of "CALL LIGHTNING" |
| `formula qpurr hajqp` | action | aza | spoken words of "chill touch" |
| `formula qaihfar xzahpzf` | action | aza | spoken words of "control weather" |
| `formula eugszr waouq` | action | aza | spoken words of "dispel magic" |
| `formula zabrahpdjatz` | action | aza | spoken words of "EARTHQUAKE" |
| `formula waouq wuggurz` | action | aza | spoken words of "magic missile" |
| `formula safhar` | action | aza | spoken words of "portal" |
| `formula gpuzre` | action | aza | spoken words of "shield" |
| `formula gpaqtuio ofags` | action | aza | spoken words of "shocking grasp" |
| `formula gpfaje` | action | aza | spoken words of "shroud" |
| `formula gurunsoqz` | action | aza | spoken words of "silence" |
| `formula grzzs` | action | aza | spoken words of "sleep" |
| `formula ghafz` | action | aza | spoken words of "store" |
| `formula hzrzsafh` | action | aza | spoken words of "teleport" |
| `formula xahqp faaw` | action | aza | spoken words of "watch room" |
| `formula gruugz oculoae` | action | aza | spoken words of "raise dead" |

#### mapper.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `$stopline` | var | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `$m_leader` | var | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `$m_leader (again)` | var | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `$m_lastdir` | var | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `getdesc` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `sendtomapper` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_following` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_fleeoff` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_fleeon` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapp2` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapp1` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `getroom` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `exits` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_following1` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_following2` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_youfollow` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperflee1` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperflee2` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperflee3` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail1` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail2` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail3` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail4` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail5` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail6` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail7` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail8` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail9` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail10` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail11` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail12` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail13` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail14` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail15` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfail16` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperfog` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mappernolight` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperblind2` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperblind3` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperblind` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mapperunblind` | action | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mflag` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `scout` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `look` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `exam` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mstat` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `minfo` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mtrack` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mautodesc` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mdesccheck` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `msave` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mreset` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `map_on` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `map_off` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_oneway` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `connect` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `m_und` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `adddoor` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `addexit` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `coord` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `KP1 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP2 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP4 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP6 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP7 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP8 (move + mapper)` | bind | dropped | core keypad walking; the mapper part is MMapper's |
| `KP9 (look)` | bind | dropped | core Keypad 9 is look |
| `mquit` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |
| `mhelp` | alias | dropped | old AuDa/powwow automapper plumbing; MMapper does this |

#### pandora.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `show_exits` | alias | dropped | duplicate of the users.pow entry |
| `mexit` | alias | dropped | duplicate of the users.pow entry |
| `pandora_ridegag` | action | dropped | duplicate of the users.pow entry |
| `madd` | alias | dropped | duplicate of the users.pow entry |

#### scrolls.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `scrollI` | action | aza | scroll marked "I" is MAGIC BLAST |
| `scrollY` | action | aza | scroll marked "Y" is SANCTUARY |
| `scrollQ` | action | aza | scroll marked "Q" is SILENCE |
| `scrollN` | action | aza | scroll marked "N" is CALL LIGHTNING |
| `scrollO` | action | aza | scroll marked "O" is BOB |
| `scrollM` | action | aza | scroll marked "M" is BLIND |
| `scrollE` | action | aza | scroll marked "E" is HEAL |

#### secrets.pow

| Entry | Kind | Went to | Why |
|---|---|---|---|
| `malias` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mdoors` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mremalias` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `mgetdoor` | alias | dropped | old mapper (mdoor/mregion/maction) command, MMapper has its own |
| `secret_door_set` | action | dropped | duplicate of the users.pow entry |
| `SUPER+KP0` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP1` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP2` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP3` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP4` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP5` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP6` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP7` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP8` | bind | dropped | duplicate of the users.pow entry |
| `SUPER+KP9` | bind | dropped | duplicate of the users.pow entry |
| `KP_Plus` | bind | dropped | duplicate of the users.pow entry |
| `KP_Minus` | bind | dropped | duplicate of the users.pow entry |
| `Ctrl+KP_Plus` | bind | dropped | duplicate of the users.pow entry |
| `Alt+KP_Plus` | bind | dropped | duplicate of the users.pow entry |
| `Ctrl+KP_Minus` | bind | dropped | duplicate of the users.pow entry |
| `Alt+KP_Minus` | bind | dropped | duplicate of the users.pow entry |
| `Tab` | bind | dropped | duplicate of the users.pow entry |
| `$dir` | var | dropped | duplicate of the users.pow entry |
| `$door` | var | dropped | duplicate of the users.pow entry |
| `$tmpdoor` | var | dropped | duplicate of the users.pow entry |
| `$door1` | var | dropped | duplicate of the users.pow entry |
| `$door2` | var | dropped | duplicate of the users.pow entry |
| `$doorpointer` | var | dropped | duplicate of the users.pow entry |
| `swapdoors` | alias | dropped | duplicate of the users.pow entry |
| `setcurrentdoor` | alias | dropped | duplicate of the users.pow entry |
| `ce` | alias | dropped | duplicate of the users.pow entry |
| `le` | alias | dropped | duplicate of the users.pow entry |
| `oe` | alias | dropped | duplicate of the users.pow entry |
| `ue` | alias | dropped | duplicate of the users.pow entry |
| `pd` | alias | dropped | duplicate of the users.pow entry |
| `pe` | alias | dropped | duplicate of the users.pow entry |
| `bb` | alias | dropped | duplicate of the users.pow entry |
| `td` | alias | dropped | duplicate of the users.pow entry |
| `dir` | alias | dropped | duplicate of the users.pow entry |
| `do` | alias | dropped | duplicate of the users.pow entry |
| `dtmp` | alias | dropped | duplicate of the users.pow entry |
| `do1` | alias | dropped | duplicate of the users.pow entry |
| `do2` | alias | dropped | duplicate of the users.pow entry |

## Handoff / resume

Updated: 2026-11-28 (Europe/Riga)
Commit: the branch head of feat/config-layers (this note is its last commit)
Implemented: config layers and `#include` (ConfigIncludes), the shipped core's aliases, include files aza/gear/doors,
class starters trimmed, the one-time `#include aza` move, ADR 0159, the review above. FEAT.368 (actions.txt) landed
before this branch was rebased: includes cover actions and Gags as well (effective_actions() over every layer).
Validation: tools/quick_gate.sh PASSED (gdlint nothing new; config_include_smoke, client_bindings_smoke,
profile_creation_smoke, scripts_compile_smoke, architecture_smoke, overlay_source_smoke; python 71 modules incl.
test_no_key_table). Also run by hand: command_engine_smoke, client_actions_smoke, alias_buttons_smoke,
input_layer_smoke, keys_capture_smoke. No bake: client only.
Next action: land (no bake); the user then plays and adjusts aza, gear, doors and the core aliases.
Blockers / unverified: the powwow translations in aza/doors were checked to read and lay with nothing refused, not
played live; the herb/key helper actions are on from the start (see the calls above).
