---
status: current
checked: 2026-12-21
---
# Player guide

How to play Indemma: starting, the screen, moving, fights, cards, the inventory, typing commands, settings and
reporting a problem. To install the game, see [Installing Indemma](../../Installing.md).

The keys below are the ones the game ships with. You can change every one of them ([Keys](#keys-and-aliases)).

## Starting

1. Choose **Play offline** to explore with a local profile, or **Play online** to log in to MUME. For online play
   leave **Proxy** on **Built-in core**, which connects directly to MUME. Choose **Separate MMapper** to play through a
   [separate MMapper](../../Installing.md#play-through-a-separate-mmapper), alone or alongside another client; the
   **Address** and **Port** that appear under Proxy say where it runs (127.0.0.1 and 4243 unless you changed them), are
   the same settings as Settings > Connection & Proxy, and a change is looked for at once. If nothing answers there, the
   window names the address it tried. Started with `--mmapper=`, they show that address and cannot be changed.
   On a first start the game prepares its shaders; the connection to MUME waits for that and is then made by itself.
   The start window's Play buttons, Play offline too, open once that preparation is done.
2. When MUME asks for the account name and pass phrase,
   the **login window** asks for them; the pass phrase never reaches the transcript or the command history.
   "Use the terminal" or Escape answers on the command line instead; "Back to login form" at the top brings the window
   back, and Back on the pass phrase step returns to the start window.
3. At MUME's account menu the **character window** lists the account's characters by name, level and whether each
   can play now; a click shows the rest (race, profile, where, rent) with Info, and **Play [name]** plays it. Create
   character… at the list's head is its own step. Each character plays its own profile; one without a profile gets one
   made first. Opened while playing, the window names the character in the game and only shows.
4. If the connection closes, the start window shows the reason, and it stays in Communications under **System**. If the
   network stops answering while you are connected, after about 20 seconds the ping reads **no reply** in red, the link mark
   breaks and turns red, and a line above the bars and under **System** says so.

An online **profile** uses the MUME character's name. It stores sex, side, race and subrace, class (warrior, ranger,
scout, healer, mage), a body chosen in a turning preview, and the map mode. A click on the portrait top left opens
it. The profile's body is the player's figure, at its race's height.

The first character you make shows a page about keys, aliases and actions: **Use Azazello's** takes the proposed ones,
**Bring my own…** converts another client's or reads your files, and **Start empty** leaves only the shipped keys.
Later characters only choose a starter. With the **Profile** button at the bottom right, a click on a profile shows what its keys and aliases
start from; pick another starter, another character's file or nothing, then **Use this**. Lines of your own are asked
about first and kept as a `.bak` file.

## The screen

| Where | What |
|---|---|
| Top left | Your frame: portrait, hit points, mana and moves with MUME's words ("hurt", "tired"), experience as a hairline, the effects on you. A bar says "—" until MUME has reported; a word without figures shows over a hatched estimate |
| Under it | The **room card**: name, kind of place, who and what is here, the exits as MUME writes them (`[east]` shut, `(east)` open) and secret doors' names on their own line. The icons at the name's end copy the room number and open **Details** |
| Beside your frame | Your group: one frame per member, dimmed when in another room; a right click pins, auto-orders or hides a member |
| Top right | One strip along the top edge: the sound button; the auto-examine and consent **eye** (a click opens the switches for what is sent and what Indemma examines by itself, or the data collection program page while you share nothing); frames per second with the slow-frame time under it; ping with packet loss under it; the link mark (a click connects, or cancels a waiting connection; while you are connected it offers **Disconnect**), the report flag and, in the corner, the gear of the **game menu**. Point at either pair of numbers for what they mean, click to keep that open. The minimap lies under it, with the room grid and the magnifier (find a room) in its upper right corner, right below the gear, MUME's time and moon in its lower right corner, and the place picture under it (offline the time, weather and ground buttons stand left of the picture) |
| Bottom left | The **Log** and the command line. Ride, climb, swim, sneak and hidden show left of `>`; a click toggles one |
| Bottom middle | The target's line (in a fight: Flee, Look), the target and door you have selected, twelve slots for skills, spells, commands and aliases (F1 to F10 and F12 as shipped), and a commands row; the followers' orders above when you have any |
| Bottom right | System buttons (Account, Inventory, Info, Skills, Trading, Inn, Guild, …), mood, spellcasting effort and alertness, OB/DB/PB, your effects and the notices of them changing |

Holding **Alt** alone for a few seconds shows each control's key and a short note as small bubbles. Buttons carry
no key labels and play has no tooltips except the creature and item cards.

The **Log** shows recent lines flowing up over the command line; **Ctrl+L** switches between the Log and the transcript.
Scrolling back splits the view: history above, live lines below; Escape joins them.
Click the gear beside the command line to switch **Full screen transcript**, **Auto-resize Log**, **Auto-resize Transcript**, room descriptions, boards and viewed texts,
timestamps, or the Log’s own and automatic commands on or off. Choose **More settings…** for text size, backgrounds
and scrollback. Gags, levels and marks are at the bottom of that window. A right click on a Log line offers to
Gag it, Highlight it or rank it in MMapper.

**Communications** (O) lists what is said: tells, group, room, tales and the rest, one button each. **System** there
holds the client's own messages (something failed, was saved or sent, your position is unknown), which also show for a
moment above the bars. The dot on the button is yellow for something said, News included, and grey when only the
client has something to tell. The answer to a `#` command you type stays in the Log. **Pin** keeps the window on
screen while you play. Its gear opens the settings: whether the pinned window is transparent and has its border, title
and ornaments, and when the lines show their time: always, while Ctrl is held, or never. With the title off, point at
the window to get it back.

**War**, in the column of buttons on the right edge, opens the War window on **Warlords**: the Armies of the West on the
left and the Forces of the Dark Lord on the right. The other tabs are the **Joint list** over all armies, **Conquerors**,
**Explorers** and **War**, the balance of power. A tab asks MUME the first time; **Refresh** asks again.

## Moving

| Input | Action |
|---|---|
| Keypad 8 4 2 6, 7 / 1 | North, west, south, east, up, down, with Num Lock on or off, also while typing or with a menu open |
| W A S D, E / Q | The same in the high view. In third and first person W goes the way you look, S back, A left and D right |
| Alt + a direction | A ghost's step: a ghost goes ahead with the view while the body stays |
| V / Shift+V | Next / previous view, first person among them |
| `,` and `.`, or Left and Right | Turn the camera |
| Double click on a room | Travel there |
| M | The large map, and back |
| Escape | The first that applies: close the top window or card; leave a text field (the draft is kept); close the large map; in first person free the pointer or take it back; put the camera back on you |

Online, a movement key sends `north` and the rest to MUME, and your figure moves when MUME confirms the step. Until your
position is known the figure is a pale **spirit**. If another client plays the session through MMapper, Indemma only
follows it and the link mark says **Watching**. Offline you walk freely. `#goto ID` on the command line moves the
view to a room by its map id.

From the high view, **first person** opens looking the way your character faces. Going into or out of first person leaves the people in the room standing as they were, also those outside the picture. In first person the mouse looks around. Looking at the way up or down, W takes it. The keypad keeps its compass in
every view. Hold Ctrl to free the pointer for
a moment. Escape frees it until you press Escape again. A crosshair marks the middle; a left click examines whoever is under it.

**Drag with the left mouse button** to pan the main view. Middle drag and Shift + left drag also pan.
Choose **Reset view** on the quick-action bar to follow your character again. You can also use the minimap’s
View menu or type `#view reset`. A right click targets the thing under the pointer (on bare ground it does nothing), right drag orbits and the wheel zooms.
In high view the wheel sets two heights. Turned while you walk or run without pausing, it sets how far out the camera is on the move, for the
rest of the session. Turned while you stand, it sets the zoom at rest. Reset view puts both back.

When a room has artwork, hover over the thumbnail below the minimap to preview it or click to enlarge it.
Use the room settings gear to switch between Classic and Modern.

On the **minimap**, left drag pans, a double click recentres, the wheel zooms, and a right click opens the room
menu with Go to this room, the views (High view, Third person, First person, Reset view, Nearby view, Whole map,
Face north) and the map (Recentre, Large map, Find a room…, Go through, Discovery mode, Exit lines inside places). The large map shows the same map larger over the world;
the keys still play while it is open.

## Targets and fights

| Input | Action |
|---|---|
| Left click on a figure, or its row on the room card | Examine it: the details dialog with its condition, equipment and verbs. The figure is selected, the target stays |
| Right click on a figure, or its row | Make it your target; nothing is sent |
| Double click on a figure, or its row | Give it a new random label |
| Tab / Shift+Tab | Next / previous target in MUME's order (1.orc, 2.orc …, then the next kind); anyone in the room |
| Ctrl+Tab | Next ally |
| F11 | Report a bug: say what went wrong and press Enter |
| F1 to F10, F12 | Press the action bar slot of the same number (Slot 1 defaults to `kill $target`, Slots 5–8 to `open`/`close`/`unlock`/`lock $door`) |
| Keypad 0, also while typing or with a menu open | `flee` |
| Shift+F, Ctrl+Shift + keypad 5 / Ctrl+Shift + keypad direction | Escape / escape that way |
| Keypad 5, or Z | Peek at exits |
| Space | A tap flees when let go; held, a click on a neighbouring room escapes that way |
| Alt+1 to Alt+6 | Press the quick action button that shows that key, in the bar above the slots; `#quick -room Pull lever=pull lever` saves one for the room you stand in |
| Shift+F9 | Rescue the group member worst off |
| Keypad 9 / keypad ., or F / C | `look` / `score` |
| Hold keypad Enter or the key left of 1, or press Alt+P | Show MUME's `stat` |
| H / J | Swap the mood between aggressive and wimpy / the spellcasting between quick and normal |
| Ctrl+H / Ctrl+J | Step through every mood / spellcasting effort |
| O | Open or close Communications |

Hit, bash and assist have no key as shipped. Bind them in [Client Settings](#keys-and-aliases). A new character's
starter file places its class starter attacks in Slots 2 to 4 (F2 to F4); a mage's also places `break door` in Slot 10
(F10) and `block door` in Slot 12 (F12), and a scout's binds Alt+F11 to `pick $door`.

The key left of 1 is found by its place, so it is the same key on every keyboard layout. While a text field has the
keyboard it types its symbol.

F1 to F10 and F12 press the main slot of the same number as shipped; F11 reports a bug, so slot 11 has no key (on macOS, hold `Fn` or enable standard F-keys in
System Settings, or bind `1`–`9` in `core.txt`: `#bind 1=#slot 1`). Every slot can be rebound in Settings › Client
Settings › Bindings. A slot holds a skill, a spell, a command or one of your aliases, and its key stays with the slot
when you change what it holds. A slot can also be an action's switch (`#slot 2 Idle=#action !idle`): it shows on or off,
and a press turns it. The commands row's cells are slots 13 to 24, and take a key the same way.

Your followers take orders on Ctrl with a function key: **Ctrl+F1** assist, **F2** hit your target, **F3** kill it,
**F4** bash it, **F9** rescue you, **F12** stand.

The cells are filled from the character's own `prac` table; a right click on a cell opens the picker. An attack goes
at the first press, whoever is picked. Each blow plays as an exchange, and the camera closes in on a fight. A pick sends nothing.

Under the minimap three **quick action** cells can offer the next right thing to do (**Settings › Interface & HUD ›
Quick actions**; off as shipped). A press that MUME's rules would refuse says why in a line over the cells.

## Doors

One door at a time is your **current door**, `$door`.

| Input | Action |
|---|---|
| Ctrl + keypad direction | Open the door that way, by its name if the map knows it (`open gate north`, else `open exit north`) |
| Alt + keypad direction | Close the door that way |
| Shift + keypad direction, or a click on a door | Make it the current door |
| Ctrl / Alt + keypad 5 | Open / close the current door |
| F5 / F6 / F7 / F8 | Slots 5–8: open / close / unlock / lock the current door by default |
| X | Type the current door's word |
| Shift + keypad 5, or Shift+X | Set the current door back to `exit` |
| Double click / right click on a door | Open or close it / show its menu |

A secret door's name is used as the [Discovery setting](#discovery-mode) allows.

## Cards and keepers

The **details dialog** of a figure (a left click) has its verbs as buttons: Ask, Say, Tell, Follow and Protect.
Ask, Say and Tell put words on the command line and send nothing. A keeper's dialog has his
role's verbs first: **Trade** (shop), **Practise** (guild) and **Rent** at an inn, which asks the price and then reads
**Rent now**.

The **thing card** stands beside a thing with what is known of it and its verbs as buttons: Examine and Get for a
thing; Look in, Open, Close, Unlock, Pick the lock, Lock and Get for a container or a corpse. A creature that has
just died is a corpse like any other, with the same card and menu. The card closes on
Escape, a click elsewhere, the camera moving, the room changing or a fight starting. Resting the pointer on a creature
shows its hover card.

Loot on the ground shows as small pictures: a left click lists everything lying here with Grab all, a right click
gets that thing. Double click a thing in the room to take it.
On the Ground tab of Equipment & inventory one click on a row takes the thing, all of them where the row counts several; on a chest or a corpse it opens its card.

## Inventory and the character

**I** (or the Inventory button) opens the inventory: your figure with each worn item at its place on the body, two
Hands marked R and L, and on the right what you carry and each container, with the Room drawer beside them. Drag to
wear, wield, hold, remove, put, get or drop; each drag sends the MUME command it means, and MUME's refusal is shown
if it says no. Moves go out in a fight too. After something you carry changes, things that share a word (two helms)
wait a moment while the window says "Reading your inventory again…"; a thing with a word of its own works on. **P** (or Info) opens the character sheet from `stat`, `score` and
`info`; Skills opens your skills and spells in any room. Trading, Inn and Guild open the keepers' windows where a
keeper stands.

## When MUME asks

A question from MUME with listed answers, such as `[yes/no]`, shows as a card over the other windows, one button for each
answer. A press sends that answer as written. The card closes when the question is over. **Escape** hides it and sends
nothing; you can still type the answer. Nothing is answered for you: while the question is open the game sends nothing
by itself, your actions, timers and scripts do not send, and a #travel walk stops.

## Whether a command went

A button or window that sent something to MUME shows how that very command ended. While it waits the button is dimmed with a gold
line along its foot; you can still walk, flee and type. Then a mark says what came of it, in a window with the words beside it:

| Mark | Meaning |
|---|---|
| Green check | MUME did it |
| Red cross | MUME refused; its words say why |
| Grey cross | Not sent: it never reached MUME, and the words say why |
| Gold question mark | It was sent, but no clear answer came: MUME may have done it |

After an unclear purchase the button reads **Buy again**: look at your purse first, a second press may buy a second one. Buying more
than one asks you to press again. Hit, skills, doors and Flee take every press; they show a mark only when it failed. Where a
button has no room for words, a refusal or an unclear end is said on the line above the bars and under System.

## Typing commands

Enter reaches the command line, Escape leaves it. On an empty line Up and Down walk back through the lines sent, kept between
runs, never a line typed while MUME hides echo. **Type any part of a line and press Up** to search them, or press **Ctrl+R**
and type: the matches stand over the command line, newest nearest. Up or Ctrl+R again goes to an older one, Down to a newer
one and past the newest back to your line; with no match Up walks through them all. Enter sends the chosen line;
Tab, Right, End or a click puts it on the command line to change; Escape gives back what you had typed. Ctrl+U clears the line, Ctrl+W deletes a word, Ctrl+C copies selected
transcript text, Ctrl+V pastes. In the command line Tab completes the word.

- `;` separates commands: `kill orc;bash`.
- `#alias tt=tell $target $0` makes an Alias; `#var`, `#bind F9=kill $target`, `#button Flee=f` and `#slot` do the
  rest; `-char` keeps a rule for this character only. `#help` lists the Client commands; they are never sent to MUME.
- The game's data reads as `$gmcp.Char.Vitals.hp`, `$gmcp.Room.Info.name` and so on (what MUME sends), and
  `$map.door.west` is the map's word for the door west (`exit` where no name is known); bare `$map.door` is the room's
  secret door's word, else `exit`; you cannot `#var` them. A door line is a plain line over them:
  `#alias brk=cast quick 'break door' ${map.door.$1} $1` makes `brk w` send `cast quick 'break door' thornyshrubs w`.
  `$door`, the current door, reads as `$map.door` until you set it. The client never refuses a door line.
- `#rules` shows your config folder's path and copies it to the clipboard. Try `oe n` to open a door to the north or `ce n` to close it. The system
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
  **G** group tell, **N** narrate, **Y** the target, **X** the door, **Ctrl+W** wimpy. **Ctrl+L** steps the view.
  Alt with a letter is the alternative: Alt with W A S D Q E sends the ghost, **Alt+P** shows stat.
- **Shift+PageUp** and **Shift+PageDown** scroll the Log.
- `socials on|quiet|off` and `collect on|off|developer|careful|status` are the client's own.

### MMapper commands

Settings › Connection & Proxy › MMapper commands (off as shipped) lets lines from MMapper run here, typed, on keys and in
aliases: `_open north`, `_close n`, `_lock`, `_unlock`, `_pick`, `_rock`, `_bash`, `_break`, `_block`, `_knock`,
`_timer countdown NAME SECONDS`, `_map goto ID`. A door is called by the name the client knows; without a direction it is the
current door. `_help` lists them. The rest of MMapper's commands are answered with where the client has it, and never go to MUME.
The first character can be changed beside the setting or with `_set prefix`.

### Another client

Settings › Connection & Proxy › Let another client connect (off as shipped) opens a port on this computer, 4242 unless you change
it. Point a text client such as Powwow or TinTin++ at `localhost 4242`: it shows what the terminal shows, and what you type there
runs as if typed in the game, `#` commands and aliases included. One client at a time. A password is never shown there. Any
program of this computer may connect while it is on and play your character; with Player scripts on as well it can run scripts,
which can do anything on this computer. MMapper uses the same number, so choose another while MMapper runs.

### Keys and aliases

Press **Shift+/** to see the keymap. To change a key, open **Client Settings…** from the game menu or press
**Ctrl+Shift+Esc**. Select a binding and choose **Press…** to record a key or mouse button. Save it for all characters or the current one. **Unbind** disables a shortcut
and **Reset to built-in** restores the default. The command line has its own context so a history key can have
a different job in play. Search for `#edit` to find these shortcuts or `#camera` to change zoom and drag controls.
You can reopen the editor from the game menu if you change its shortcut.

Two keys can make a combo: `#bind W+E=we` runs `we` when you hold W and tap E, once for each tap. W and E alone then act
when you let them go, and only if you pressed no other key meanwhile.

**From** in each list names the file a line comes from. Choose a file to read it in its own order, or tick
**Show overridden** to see the lines another file replaces. **Copy file path** shows its path and copies it, and **Setup…** shows the
proposed setup again.

## Menus and settings

The gear in the top-right corner is the game menu: Settings…, Client Settings…, Keymap…, Guide…, Log off… and Exit
Indemma. **Settings** has these pages:

| Page | What is there |
|---|---|
| Interface & HUD | Palette, panels, quick actions, group frames, room description, key hints |
| Graphics | Preset, renderer and drawing options |
| Camera & View | First person, walking camera, labels, see-through walls, exit lines |
| Sound & Alerts | Sound |
| Gameplay & Discovery | Discovery mode, automatic examining, lightning flashes, ground mist, spell effects, spiders as ladybirds |
| Mouse & Controls | Mouse and movement options |
| Client Settings | Keys, aliases, actions, gags, variables and buttons |
| Connection & Proxy | The connection to MUME or MMapper; whether another client may connect to the game; MMapper commands |
| Profiles & Data | Session logs, map requests, the data collection program, run reports, Player scripts (off as shipped) |
| Log & Transcript | What the Log and the transcript show |
| Developer | One switch, Developer options, off as shipped; the page's other rows show once it is ticked |

Offline, the World menu and the buttons in the row under the minimap set the time, weather and ground. A click on Time, Weather or Ground (marked with ▾) opens its list with the present choice ticked. The small button at the row's end pauses the world at a clear, dry noon with the hour standing still and no weather changes; a press again goes on.

**Developer options** adds the props report of a room, the sky and weather preview, the mob panel (Ctrl+Shift+B,
with a "Save database" button; the mob database also saves itself) to the Developer page. Another
map folder is played with `#loadmap` (or `--map=FOLDER` at launch).

The game opens no folder or file: `#rules`, **Copy session logs path**, **Copy my sounds folder path**, **Copy import
folder path** and **Copy file path** show the path and copy it to the clipboard, for your file manager or editor. The
demo studio is started from a checkout with `./demo.sh`.

## Reporting a problem

### Something in the world or the game

Stand in the room, or look at it. Press F11, the flag in the top strip left of the gear, or type `#createticket` and what is wrong:

```text
#createticket The door north of here is drawn on the wrong side
```

Say it in a few words, up to 4096 characters. If it concerns several rooms, say so. The report goes to the Indemma
project with the room it is about and the map's version. It changes nothing in your game. If you are offline it waits
on your computer and is sent later; the Log says what became of it. In Discovery mode you can report only rooms your
character has entered.

The game asks once what you want to share. Everything is off until you tick it. Change it at any time under
**Settings › Profiles & Data**, on the page **Data collection program…** or, for what you discover, in the menu of the eye at the top right.

- **What you discover** has a **Send** switch each for rooms that differ from the map, exits, items, creatures and objects: what MUME writes
  about them goes to the project, without your character's name.
- Items, creatures and objects also have an **Examine** switch: Indemma then examines new ones by itself, never players and
  not during fights. It needs Send for the same kind. It never looks along exits by itself.
- **Your avatar**: other players who share theirs see you with it. Your name goes only in scrambled form.
- **Your tickets**: reports are sent only while this is ticked. You may say **how to reach you** with questions or feedback: a Discord name, an email address or a MUME
  character name. It is optional. It goes with your reports, only the project sees it, and it is never published. Change or
  clear it in the same window: the change goes with your next report. Unticking tickets clears it there too.
- Each report carries your character's name and the client's version. A bug report also carries the game's recent
  errors and details of your system, such as the graphics card and memory.
- The game asks whether to **add a picture**. The picture shows your whole screen as you saw it, **including open
  windows, chat and log text**. Answer No if something on it is private. **Always** and **Never** are remembered; change
  them under **Settings › Profiles & Data › Picture with map requests**.
- The game never sends your pass phrase.

### Slow or uneven play

Open **Settings › Profiles & Data › Send performance report…**. You can send it before exiting or after the next start.
Confirm to send your system details (operating system, processor, memory, graphics card, driver, screen and window size),
graphics settings, versions, and the game's frame records.
The frame records cover this run and the last ones: how long frames took, what slow frames spent the time on, memory use,
dates and times, the numbers of the rooms you were in, where the camera was and whether there was a fight. They are sent compressed, at most 1 MB, the newest kept.
You need not share anything else. The project receives the report under the installation ID. Chat, commands, character names and screenshots stay out.
Offline reports retry automatically. Sending a report leaves your sharing choices unchanged.

## Logging off

**Log off…** in the game menu rents at an inn after showing the price. Elsewhere it offers Disconnect from MUME, or
Quit and drop equipment, which drops all your equipment and is confirmed twice.

## Discovery mode

With Discovery mode on (**Settings › Gameplay & Discovery**, the minimap's Map menu, or chosen for a new profile), the
map shows only rooms your character has entered while connected. A room joins the map when MUME confirms you entered it;
until then it is on no map, menu, search or exit line, and nothing names it. A secret door becomes a door once MUME
shows it open where you stand or you walk through it. In first person you also see up to three rooms ahead along
open ways; those are never saved. Turning the mode off shows the whole map and forgets nothing. The same page
sets whether deadly exits are warned of before you find them, what the minimap shows (off, rooms you have been in, the
whole map), whether hidden exits and doors show before you find them, whether exit warnings (climb, fall, no riding) show
before you use an exit, and what door commands use the door's name for: *Doors I have found* puts a door's name (a
secret door's once found) into `$map.door`, the door row and the keys, *Never, always 'exit'* puts `exit` and leaves the
name to you. With Discovery mode off the map's name is used, secret doors too. Entering a new Zone shows a notice; a click on it
opens the Zone card.

## For developers

[HUD and input](hud-and-input.md) says how each piece is built. The keys come from `data/config/system/keys.txt`.
Players' own files are in the user folder (`user://`): `profiles/`, `config/`, `map-loader.json`.

The game reads these command-line options (`src/runtime/app/map_explorer.gd`,
`src/runtime/app/profiles_controller.gd`): `--map=`, `--overlay=`, `--room=`, `--mmapper=`, `--profile=<name>`,
`--no-profile`, `--developer`, `--mobs=`, `--theory-mobs`, `--inventory` (opens the inventory at start).

### How to verify

The controls listed here are checked by `tests/client_bindings_smoke.gd`, `tests/fight_keys_smoke.gd` and
`tests/menu_smoke.gd` (fast tier) and `tests/input_routing_smoke.gd` (map tier); the windows by the tests listed in
[HUD and input](hud-and-input.md#how-to-verify).

### History

`git show docs-archive-d6:docs/guide/play.md`.
