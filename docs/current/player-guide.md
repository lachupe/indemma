---
status: current
checked: 2026-10-30
---
# Player guide

What a player does and sees in Indemma today: starting, the screen, moving, fights, cards, the inventory, typing
commands and settings. How each piece is built is in [HUD and input](hud-and-input.md); the terms (Command,
Alias, Binding, Prompted binding, Close dialog ...) are those of [CONTEXT.md](../../CONTEXT.md).

## File map

| Path | Role |
|---|---|
| `run.sh` | Starts the development client with the tracked map seed |
| `data/config/system/keys.txt`, `src/runtime/hud/input_bindings.gd`, `src/runtime/hud/fight_keys.gd` | The keys and mouse Bindings this guide lists |
| `src/runtime/hud/keys_dialog.gd` | Keys and aliases window, where every Binding in effect is listed and edited |
| `src/runtime/app/input_controller.gd` | The in-game help text (`help_text()`), written from the key table |
| `src/runtime/hud/start_screen.gd`, `login_dialog.gd`, `account_screen.gd`, `profile_screen.gd` | The start, login, character and profile windows |
| `user://profiles/`, `user://map-loader.json`, `user://config/` … | What the game keeps for the player |

Command-line options read by the game (`src/runtime/app/map_explorer.gd`, `src/runtime/app/profiles_controller.gd`): `--map=`,
`--overlay=`, `--room=`, `--mmapper=`, `--profile=<name>`, `--no-profile`, `--developer`, `--mobs=`,
`--theory-mobs`, `--inventory` (opens the inventory at start).

## Starting

For packaged builds, follow the [installation instructions](../../README.md#playing).

1. Choose **Play offline** to explore with a local profile. For **Play online**, select **Integrated MMapper core**
   to connect directly to MUME. To play alongside another client, run the [MMapper fork](https://github.com/lachupe/MMapper/tree/mume3d)
   with a map loaded and the local proxy enabled. Connect your other client to it, then choose **MMapper** in Indemma.
   The default endpoint is `ws://127.0.0.1:4243`. Use `--mmapper=ws://127.0.0.1:PORT` for a different port.
2. When MUME asks for the account name and pass phrase,
   the **login window** asks for them; the pass phrase never reaches the transcript or the command history.
   "Use the terminal" or Escape answers on the command line instead; "Back to login form" at the top brings the window
   back, and Back on the pass phrase step returns to the start window.
3. At MUME's account menu the **character window** lists the account's characters by name, level and whether each
   can play now; a click shows the rest (race, profile, where, rent) with Info, and **Play [name]** plays it. Create
   character… at the list's head is its own step. Each character plays its own profile; one without a profile gets one
   made first. Opened while playing, the window names the character in the game and only shows.
4. If the connection closes, the start window shows the reason.

An online **profile** uses the MUME character's name. It stores sex, side, race and subrace, class (warrior, ranger,
scout, healer, mage), a body chosen in a turning preview, and the map mode. A click on the portrait top left opens
it. The profile's body is the player's figure, at its race's height.

The first character you make shows a page about keys, aliases and actions: **Use Azazello's** takes the proposed ones,
**Bring my own…** converts another client's or reads your files, and **Start empty** leaves only the shipped keys.
Later characters only choose a starter. In **Game › Profile…**, a click on a profile shows what its keys and aliases
start from; pick another starter, another character's file or nothing, then **Use this**. Lines of your own are asked
about first and kept as a `.bak` file.

## The screen

| Where | What |
|---|---|
| Top left | Your frame: portrait, hit points, mana and moves with MUME's words ("hurt", "tired"), experience as a hairline, the effects on you. A bar says "—" until MUME has reported; a word without figures shows over a hatched estimate |
| Under it | The **room card**: name, kind of place, who and what is here, the exits as MUME writes them (`[east]` shut, `(east)` open) and secret doors' names on their own line. The icons at the name's end copy the room number and open **Details** |
| Beside your frame | Your group: one frame per member, dimmed when in another room; a right click pins, auto-orders or hides a member |
| Top right | MUME's time, the magnifier (find a room) and the **game menu**; under them the minimap |
| Bottom left | The **Log** and the command line. Ride, climb, swim, sneak and hidden show left of `>`; a click toggles one |
| Bottom middle | The target's line (Flee, Hit), the target and door you have selected, twelve slots for skills, spells, commands and aliases (bind your own keys to them), and a commands row; the followers' orders above when you have any |
| Bottom right | System buttons (Account, Inventory, Info, Skills, Trading, Inn, Guild, …), mood, spellcasting effort and alertness, OB/DB/PB, your effects and the notices of them changing |

Holding **Alt** alone for a few seconds shows each control's key and a short note as small bubbles. Buttons carry
no key labels and play has no tooltips except the creature and item cards.

The **Log** shows recent lines flowing up over the command line; **Ctrl+L** opens the full transcript as a large
reader and closes it again. Scrolling back splits the view: history above, live lines below; Escape joins them.
The gear right of the command line opens the Log and Transcript settings. A right click on a Log line offers to
Gag it, Highlight it or rank it in MMapper.

## Moving

| Input | Action |
|---|---|
| W A S D, E / Q | North, west, south, east, up, down |
| Keypad 8 4 2 6, 7 / 1 | The same, with Num Lock on or off, also while typing or with a menu open |
| Alt + a direction | A ghost's step: a ghost goes ahead with the view while the body stays |
| V | First-person view, and back |
| M | The large map, and back |
| Escape | The first that applies: close the top window or card; leave a text field (the draft is kept); close the large map; in first person free the pointer or take it back; put the camera back on you |

With a session attached and this client driving, a movement key sends `north` and the rest through MMapper, and
the body moves when MMapper reports where it went. A session another client drives is watched only; the link mark
at the top says driving or observing. With no session the explorer walks by itself. Until MMapper has reported a
position the body is a pale **spirit**. `#goto ID` on the command line moves the view to a room by its map id.

In **first person** the mouse looks around; W goes the way you face, S back, A and D to the sides, Q and E down
and up, and looking at the way up or down W takes it. The keypad keeps its compass. Escape frees the pointer to
click in the world, again to take it back. A crosshair marks the middle; a click picks whoever is under it.

**Drag with the left mouse button** to pan the main view. Middle drag and Shift + left drag also pan.
Choose **Reset view** on the quick-action bar to follow your character again. You can also use the minimap’s
View menu or type `#view reset`. Right click opens the room menu, right drag orbits and the wheel zooms.

When a room has artwork, hover over the thumbnail below the minimap to preview it or click to enlarge it.
Use the room settings gear to switch between Classic and Modern.

On the **minimap**, left drag pans, a double click recentres, the wheel zooms, and a right click opens the room
menu with Go to this room, the views (Room view, Nearby view, Whole map, Face north) and the map (Find a room…,
Go through, Discovery mode, Exit lines inside places). The large map shows the same map larger over the world;
the keys still play while it is open.

## Targets and fights

| Input | Action |
|---|---|
| Left click on a figure, or its row on the room card | Select it and open its card. Double click to target it |
| Right click on a figure | Examine it: the details dialog with its condition, equipment and verbs |
| Tab / Shift+Tab | Next / previous target in MUME's order (1.orc, 2.orc …, then the next kind); anyone in the room, friends too |
| Ctrl+Tab | Next ally |
| Keypad 0 | `flee`, also while typing or with a menu open |
| F | `flee` |
| Keypad 5 / Ctrl+Shift + keypad 5 / Ctrl+Shift + keypad direction | Peek at exits / escape / escape that way |
| Space | A tap flees when let go; held, a click on a neighbouring room escapes that way |
| F1 | Hit the target |
| F5 / F6 / F7 / F8 | Open / close / unlock / lock the current door |
| Alt+1 to Alt+6 | Press the quick action button that shows that key, in the bar above the slots; `#quick -room Pull lever=pull lever` saves one for the room you stand in |
| Shift+F9 | Rescue the group member worst off |
| Keypad 9 / keypad . | `look` / `score` |
| Ctrl + keypad direction / Alt + keypad direction | Open / close the door that way by its name (`open $map.door.north north` sends `open gate north`, or `open exit north`); keypad 5 the current door |
| Shift + keypad direction | Make the door that way the current door, `$door` (`thornyshrubs west`), secret doors included as the Discovery setting allows |

Assist has no key as shipped. A new character's starter file binds F2 to F4 to attacks of its class.

The twelve slots of the action bar have no keys as shipped, but every one can be bound: `#bind 1=#slot 1`, or
Settings › Client Settings › Bindings. A slot holds a skill, a spell, a command or one of your aliases, and its key stays with
the slot when you change what it holds. A slot can also be an action's switch (`#slot 2 Idle=#action !idle`): it shows on or off, and a press
turns it. The commands row's cells are slots 13 to 24, and take a key the same way. To report a bug, click the flag at the top right.
The cells are filled from the character's own `prac` table; a right click on a cell opens the picker. An attack on
a friend or a keeper waits for a second, deliberate press. Each blow plays as an exchange, and the camera closes in
on a fight. A pick sends nothing.

Under the minimap three **quick action** cells can offer the next right thing to do (Settings › Interface › Quick
actions; off as shipped). A press that MUME's rules would refuse says why in a line over the cells.

## Cards and keepers

The **thing card** stands beside a figure or a thing with what is known of it and its verbs as buttons: Examine,
Ask, Say, Tell, Follow, Protect, the friend marks for people; Examine and Get for a thing; Look in, Open, Close,
Unlock, Pick the lock, Lock and Get for a container or a corpse. Ask, Say and Tell put words on the command line and
send nothing. A keeper's card has his role's verbs first: **Trade** (shop), **Practise** (guild) and **Rent** at
an inn, which asks the price and then reads **Rent now**. The card closes on Escape, a click elsewhere, the camera
moving, the room changing or a fight starting. Resting the pointer on a creature shows its hover card.

Loot on the ground shows as small pictures: a left click lists everything lying here with Grab all, a right click
gets that thing.

## Inventory and the character

**I** (or the Inventory button) opens the inventory: your figure with each worn item at its place on the body, two
Hands marked R and L, and on the right what you carry and each container, with the Room drawer beside them. Drag to
wear, wield, hold, remove, put, get or drop; each drag sends the MUME command it means, and MUME's refusal is shown
if it says no. Moves go out in a fight too. **P** (or Info) opens the character sheet from `stat`, `score` and
`info`; Skills opens your skills and spells in any room. Trading, Inn and Guild open the keepers' windows where a
keeper stands.

## Typing commands

Enter reaches the command line, Escape leaves it. Up and Down walk back through the lines sent, kept between runs,
never a line typed while MUME hides echo. Ctrl+U clears the line, Ctrl+W deletes a word, Ctrl+C copies selected
transcript text, Ctrl+V pastes. In the command line Tab completes the word.

- `;` separates commands: `kill orc;bash`.
- `#alias tt=tell $target $0` makes an Alias; `#var`, `#bind F9=kill $target`, `#button Flee=f` and `#slot` do the
  rest; `-char` keeps a rule for this character only. `#help` lists the Client commands; they are never sent to MUME.
- The game's data reads as `$gmcp.Char.Vitals.hp`, `$gmcp.Room.Info.name` and so on (what MUME sends), and
  `$map.door.west` is the map's word for the door west (`exit` where no name is known); bare `$map.door` is the room's
  secret door's word, else `exit`; you cannot `#var` them. A door line is a plain line over them:
  `#alias brk=cast quick 'break door' ${map.door.$1} $1` makes `brk w` send `cast quick 'break door' thornyshrubs w`.
  `$door`, the current door, reads as `$map.door` until you set it. The client never refuses a door line.
- Open your config folder with `#rules`. Try `oe n` to open a door to the north or `ce n` to close it. The system
  supplies those two aliases and the starter controls. A new `core.txt` adds `gt ready` to tell your group you are ready.
  Your characters share that file. Each `characters/NAME.txt` begins with `#include core` and can override it.
  Mage and warrior starters add two example buttons to the action bar. Drag a button to choose its slot.
- Put a file of your own in the config folder and use `#import shared.txt` for all characters or
  `#import -char mage.txt` for just the one you are playing. Matching definitions are replaced. Keep original
  files outside `system/` and `templates/` because updates refresh those folders. For a shared file you want
  to edit in place, put it in `include/` and use `#include NAME` without the extension.
  Lines after an include take precedence. Type `#include` alone to list active files from lowest to highest priority.
  When the game updates a line, it keeps your comments and file order.
- Prompted bindings open a small field over the command line. A plain letter acts: **T** tell, **R** reply,
  **G** group tell, **N** narrate. Ctrl with a letter sets: **Ctrl+T** the target, **Ctrl+D** the door,
  **Ctrl+W** wimpy, **Ctrl+M** steps the mood, **Ctrl+L** the view. Alt with a letter is the alternative:
  Alt with W A S D Q E sends the ghost, **Alt+P** shows stat beside P's sheet.
- `socials on|quiet|off` and `collect on|off|developer|careful|status` are the client's own.

Open **Keys and aliases** from Settings or press **Ctrl+Shift+Esc**. Select a binding and choose **Press…**
to record a key or mouse button. Save it for all characters or the current one. **Unbind** disables a shortcut
and **Reset to shipped** restores the default. The command line has its own context so a history key can have
a different job in play. Search for `#edit` to find these shortcuts or `#camera` to change zoom and drag controls.
You can reopen the editor from the game menu if you change its shortcut.

**From** in each list names the file a line comes from. Choose a file to read it in its own order, or tick
**Show overridden** to see the lines another file replaces. **Open file** opens it as text, and **Setup…** shows the
proposed setup again.

## Menus and settings

The button in the top-right corner is the game menu: Settings…, Keys and mouse…, Log off…, Exit client. **Settings** has
the tabs Graphics, Interface (palette, panels, quick actions, group frames, room description, key hints and the
views), Discovery, Keys and aliases, Comfort (lightning flashes, ground mist, spiders as
ladybirds) and Profiles & Data (capture, session logs, picture with map requests, mobs where they belong, Developer menu, Player scripts).
The Developer menu adds the overlay editor (Ctrl+Shift+E), sky previews, the mob panel (Ctrl+Shift+B, with a "Save
database" button; the mob database also saves itself), the collector and the demo studio to the game menu. Another map
folder is played with `#loadmap` (or `--map=FOLDER` at launch).

To report slow or uneven play, open **Settings → Profiles & Data → Send report about this run…** before exiting.
Confirm to send frame statistics so far, timings for up to 12 slow frames, graphics settings, system details and versions.
The project receives the report under the installation ID. Chat, commands, character names and screenshots stay out.
Offline reports retry automatically. Sending a report leaves your data collection choice unchanged.

**Log off…** rents at an inn after showing the price; elsewhere it offers Disconnect from MUME or Quit and drop equipment, which drops all
equipment and is confirmed twice.

## Discovery mode

With Discovery mode on (Settings › Discovery, the minimap's Map menu, or chosen for a new profile), the map shows
only rooms your character has entered while connected. A room joins the map when MUME confirms you entered it;
until then it is on no map, menu, search or exit line, and nothing names it. A secret door becomes a door once MUME
shows it open where you stand or you walk through it. In first person you also see up to three rooms ahead along
open ways; those are never saved. Turning the mode off shows the whole map and forgets nothing. The Discovery tab
sets whether deadly exits are warned of before you find them, what the minimap shows (off, rooms you have been in, the
whole map), whether hidden exits and doors show before you find them, whether exit warnings (climb, fall, no riding) show
before you use an exit, and what door commands use the door's name for: *Doors I have found* puts a door's name (a
secret door's once found) into `$map.door`, the door row and the keys, *Never, always 'exit'* puts `exit` and leaves the
name to you. With Discovery mode off the map's name is used, secret doors too. Entering a new Zone shows a notice; a click on it
opens the Zone card.

## The live link

[Choose a connection](#starting) before going online. Both modes use the same MUME parser.
The integrated core runs inside Indemma. With a separate MMapper, the mapper supplies the current
room ID. Indemma uses its own map for rendering. If the mapper cannot identify a room, positioning
resumes when it recognizes a room again.

## How to verify

The controls listed here are checked by `tests/client_bindings_smoke.gd`, `tests/fight_keys_smoke.gd` and
`tests/menu_smoke.gd` (fast tier) and `tests/input_routing_smoke.gd` (map tier); the windows by the tests listed in
[HUD and input](hud-and-input.md#how-to-verify).

## History

`git show docs-archive-d6:docs/guide/play.md`.
