---
status: current
checked: 2026-12-21
---
# HUD and input

What is drawn over the 3D world and how keys, the mouse and typed lines reach the game: the HUD's regions,
the menus and settings, the bindings (every input a command), the dialogs, the start and login windows,
the room and thing cards, the inventory, Discovery mode and where all of it is saved.
Colours, type, spacing, window frame and button order: [HUD and window style](ui-style.md).

Terms are those of [CONTEXT.md](../../CONTEXT.md) (Command, Alias, Binding, Input context, Prompted binding,
Client command, Core profile, Character profile, Close dialog, Locked fallback, Equipment doll). The layout's
target design is [HUD v1](../specs/hud-v1.md); this page says what the code does and links the spec's sections
rather than copying them. What a player sees and presses is in [the player guide](player-guide.md).

## File map

| Path | Role |
|---|---|
| `src/runtime/hud/hud.gd` | `Hud`: owns every region, its canvas layers and `layout()`; the room/log sizes and drags |
| `src/runtime/hud/hud_style.gd`, `hud_palette.gd`, `ui_theme.gd`, `hud_fade.gd`, `hud_icons.gd` | Shared type and colours, the live palette, the theme files' loader and the Theme's one writer (`data/ui/`), fading grounds, the generated spell/skill/effect pictures |
| `src/runtime/hud/unit_frame.gd`, `vital_bar.gd`, `xp_bar.gd`, `character_effects.gd` | The player's frame top left: portrait, three pools, experience hairline, watched effects |
| `src/runtime/hud/group_frames.gd`, `group_window.gd`; `src/runtime/session/group_view.gd` | The group's cards and small bars as `GroupView` arranges them, and the Group window that sets who is shown and how (FEAT.492). Dragging a card moves the whole block; dropped on another card it takes that card's place (FEAT.827) |
| `src/runtime/hud/info_bar.gd`, `room_list.gd`, `room_details_window.gd` | The room card under the frame, its people/things lists, the Details window |
| `src/runtime/app/world_hover.gd`, `thing_outlines.gd` | The pointer's pill, and the silhouettes and words of what can be used in the room |
| `src/runtime/hud/thing_card.gd`, `subject_verbs.gd`, `hover_card.gd`, `examine_popup.gd` | The thing card, the one list of a subject's verbs, the hover card, the details (examine) dialog |
| `src/runtime/hud/minimap.gd`, `map_clock.gd`, `clock_card.gd`, `game_clock_label.gd`, `zone_card.gd`, `zone_notice.gd` | The minimap and large map, MUME's time and moon under it with their card, the Zone card and Zone found notice |
| `src/runtime/hud/top_strip.gd`, `stat_field.gd`, `pinned_card.gd` (the card a click on a field or on the clock opens), `frame_stats.gd`, `delay_field.gd`, `ping_field.gd`, `mark_button.gd` | The top strip, its three explained number fields and its drawn state marks |
| `src/runtime/hud/edge_menu.gd`, `menu_registry.gd`, `settings_window.gd`, `system_buttons.gd`, `graphics_dialog.gd` | The corner game menu, the registry of every entry, the Settings window, the lower-right system buttons, the Graphics tab |
| `src/runtime/hud/target_bar.gd`, `action_buttons.gd`, `action_bar.gd`, `order_bar.gd` | Fight line, action cells, commands and followers' orders |
| `src/runtime/hud/variables_line.gd`, `door_row.gd` | The Stats header and its door actions |
| `src/runtime/hud/smart_panel.gd`, `quick_strip.gd`, `action_notice.gd` | Quick actions (ranking, press, arming) and the strip under the minimap; why a press sent nothing |
| `src/runtime/hud/status_corner.gd`, `effects_strip.gd`, `effect_notices.gd`, `effect_bubbles.gd`, `stats_bar.gd`, `mode_badges.gd`, `system_buttons.gd`, `mode_letters.gd` | Lower right: the one container (`StatusCorner`), the troubles' column, change notices, OB/DB/PB, mood/effort/alertness, the system buttons; the mode flags shown in the command row |
| `src/runtime/hud/input_bindings.gd`, `config_tree.gd`, `config_move.gd`, `rules_migration.gd`, `fight_keys.gd`, `group_calls.gd`, `key_hints.gd`, `key_presses.gd`, `held_keys.gd`; `data/config/system/`, `data/config/templates/` | The one resolver of keys and clicks, the one resolver of which config files a character reads (`ConfigTree`), the shipped config files, the one-time move of the flat files and rewrite of old `#do` lines, the cells, the calls, the Alt-held hints, when a key runs and what is held (FEAT.478) |
| `src/runtime/hud/input_bindings.gd`, `input_profile.gd`, `command_engine.gd`, `prompt_field.gd`, `keys_dialog.gd` | Inputs and contexts, Core/Character profile files, the Command language, the Prompted field, Settings › Client Settings (master-detail, `slots_page.gd` its Slots & Quick) |
| `src/runtime/hud/dialog_stack.gd`, `character_sheet_window.gd`, `inventory_window.gd` | The open dialogs, top-most last (Close dialog); the character sheet and the inventory window |
| `src/runtime/hud/start_screen.gd`, `offline_screen.gd`, `login_dialog.gd`, `account_screen.gd`, `profile_screen.gd`, `discovery_section.gd`, `avatar_picker.gd`, `log_off_dialog.gd` | Start window, offline profile list, MUME login window, character select, profile create/edit, Log off |
| `src/runtime/hud/inventory.gd`, `inventory_window.gd`, `inventory_model.gd`, `inventory_operations.gd`, `equipment_doll.gd`, `item_*.gd`, `ground_loot.gd`, `loot_dialog.gd` | The inventory feature, window, model, serialized operations, Equipment doll, item cells/cards/classifier, ground loot |
| `src/runtime/hud/character_sheet*.gd`, `skills_list.gd`, `skills_window.gd`, `trade_windows.gd` and the shop/guild/inn/trophies windows | Character sheet, skills in any room, the keepers' windows |
| `src/runtime/hud/link_status.gd`, `loading_panel.gd`, `floating_messages.gd`, `highlight_notice.gd`, `crosshair.gd`, `target_marker.gd` | Link mark, start-up progress, floating tells, Highlight notices, crosshair, opponent marker |
| `src/runtime/features/console_panel.gd`, `src/runtime/hud/gear_button.gd`, `log_settings_dialog.gd`, `log_menu.gd` | The Log, the transcript (Ctrl+L), the command row; Log & Transcript settings |
| `src/runtime/hud/comms_drawer.gd`, `src/runtime/session/comms_feed.gd` | The Communications window (FEAT.484): on/off chips per channel (tells, group, room, tales, songs, yells, prayers, watched, system), several at once, and All, which turns every one on; each chip runs `#comms CHANNEL` (bindable; `#comms only CHANNEL`, `#comms all`, bare `#comms` opens or closes the window) and the set is kept per character (`comms_channels`; a set kept before System existed shows it, `-system` keeps it off); System (FEAT.770) holds the words of `ui.tell()` and `#status`, which show on the line above the bars too and no longer in the Log, in a store of its own (`CommsFeed.system_feed`) so they push no speech out, and it never decides where a quick reply goes; the button's dot is yellow for speech and grey for System alone (`SystemButtons.BadgeOverlay`); `HH:MM` before every line, a click on a name narrows to that conversation with the player's own tells and asks to them, the emote switch while Room is on, MUME's own `listen tales`, `listen songs` and `ignore`, a quick reply to the one channel shown, else a tell back to a narrowed teller, else a say. **Pin** on its head keeps it on screen in play (FEAT.828; `comms_pinned` in the HUD settings): the head, the channel chips and the lines stay, the ground at `HudFade.PINNED_ALPHA` with outlined text; under the pointer or while a reply is typed it is solid and the reply line stands beside the window (`foot_flap`), so the lines never move. ⚙ opens the settings bar in the window; its switches are `CommsLook` (`comms_look` in the HUD settings): Transparent, Border, Title and Ornaments for the pinned window, Times (Always, Ctrl held, Never) for both; MUME's own switches are behind **MUME channels…** there. With the title off the head comes back beside the window under the pointer (`head_flap`). Ctrl is only read, never bound. Commands: `#comms pin|transparent|border|title|ornament [on|off]`, `#comms times always|ctrl|never`, `#comms settings`. Pinned it is no dialog to `DialogStack`, so Escape and Close dialog pass it by; × closes it until it is opened again or the next time the game is entered |
| `src/runtime/app/input_controller.gd` | Where every key and click goes: the pad ahead of the GUI, contexts, Play escape, help text |
| `src/runtime/app/command_runner.gd` | The Command language's sinks, the game's Client commands, key layers from the profiles, mouse Bindings |
| `src/runtime/app/main_menu.gd` | Registers the game's own menu entries; lays the key layers for whoever is played |
| `src/runtime/app/room_menu.gd` | The room menu (a right click on the minimap, or `#roommenu` at the pointer; a right click in the world only targets) and the minimap's View/Map sections |
| `src/runtime/app/start_controller.gd`, `log_off_controller.gd`, `profiles_controller.gd`, `discovery_controller.gd` | Start/login flow, Log off, who plays, Discovery evidence |
| `src/runtime/profile/discovery_policy.gd`, `src/runtime/profile/discovery_options.gd` | What may be drawn in Discovery mode; its per-profile options |
| `src/runtime/profile/profile_store.gd`, `profile_knowledge.gd`, `profile_xp_floors.gd` | Profile folders, map progress, experience floors (the group view keeps its own field: `src/runtime/session/group_view.gd`) |
| `data/keys/classes/*.json`, `data/keys/characters/*.json` | Shipped class and character key layers (seeds) |
| `data/ui/smart_panel.json`, `data/ui/skills.json` | Quick-action ranking; skill preference order |
| `user://map-loader.json` | Client settings (below); `user://profiles/`, `user://config/core.txt`, `user://config/characters/NAME.txt` etc. are the player's |

## HUD regions

`Hud` (`src/runtime/hud/hud.gd`) places independent regions, each anchored to its own corner or edge, with no continuous
bottom panel ([HUD v1 §2](../specs/hud-v1.md#2-approved-screen-geography)). `layout()` owns the geometry; it runs again
on every resize or shown/hidden panel and emits `laid_out`.
The shared dialog area begins to the right of the Avatar, Room Info and Log and ends above the action and Stats bars.
It uses the width remaining between the protected left column and the right inset, including at 1280×720.
[ADR 0491](../adr/0491-windows-keep-the-player-s-room-and-controls-in-view-fit-their-content.md) records the rule.

| Where | Region |
|---|---|
| top left | `UnitFrame`: portrait (a click opens the profile), hit points, mana, moves, experience hairline, and the good effects' row (`CharacterEffects`), its own child: the frame lays it out and reports its height; `layout()` lays the frame out once |
| under it | `InfoBar`, the room card; resizable right and bottom edges (`DockGrip`); Autoresize grows it to the log's top |
| right of the Avatar and Room Info | `GroupFrames`, up to the minimap's left |
| top right | `TopStrip`, one strip at the window's top and right edge (FEAT.775, FEAT.781), at window heights of 1080 and more no wider than the default minimap. Left to right, with a thin line between the groups: the sound button; the auto-examine and consent eye (`CollectorPill`, `MarkButton`, `attach_capture_mark()`, ranked; the state is in the icon and said in the tooltip; it stands for every player and a click opens its menu: Send and Examine switches per kind and the program's page (ADR 0592); while the player shares nothing it opens that page instead, FEAT.865); the FPS field (`FrameStats`: average FPS over the time 99 of 100 frames stay under, both for the last 10 s) with the delays beside it, shown and hidden together (`DelayField`: ↑ key press to sent over ↓ MUME's text to drawn, each the mean of the last 60 s; the card of either gives mean, P50, P95 and P99 of the last 60 s and of the last 512); the ping field (`PingField`: average ping over packet loss, from `LinkQuality`; "no reply" in red once `SILENT_AFTER` pings in a row went unanswered after an earlier answer, which `SessionController.on_silence()` also says above the bars and under System); the link mark (`LinkStatus`: an icon tinted by the one reading of the link, no words, its two rings apart while there is no connection or nothing answers; its tooltip says the reading, the quality and what a click does; a click connects or cancels a waiting connection, and while connected or connecting offers Disconnect; with no link open the reading is what the start window's port look found, and it is hidden while a start window stands, FIX.471), the report flag and the gear (`GearButton`, the game menu) in the corner. These fields are each a `StatField`: one fixed width from the widest text they can hold, so nothing moves as the numbers change; hovering explains them and a click keeps the same words open as a panel until a second click or a click elsewhere. The transcript chip stands to the left of the strip while the full transcript covers the screen. The clock and the moon (`MapClock`) stand in a row of their own right under the minimap, clear of the map (FEAT.826), or under the strip at the right edge when the minimap is off or the large map is open. Hovering the clock gives the time in words; a click opens `ClockCard`: the date and hour, this month's dawn and dusk, the moon's phase and its next rise and set, and the table of months (`data/ui/calendar.json`, from MMapper's clock). What the clock does not know it calls "Not known yet". Nothing stands at the top centre |
| under the minimap | `Hud.map_row`, right-aligned to the minimap's right edge, tops lined up: the offline world's Time, Weather, Ground and pause buttons and the Place button and picture; it takes no room while empty. The room grid and Find (`EdgeMenu`'s buttons) stand in `Hud.map_tools`, in the minimap's upper right corner, Find right below the gear. Both are hidden with the minimap and under the large map. The minimap has a bottom-left resize grip and its preferred size saved per character |
| bottom left | `ConsolePanel`: the Log and command row, `LOG_SHARE` of the width (340–460 px), height dragged from its top edge. **Auto-resize Log** (off) and **Auto-resize Transcript** (on), behind the gear, give that view the height the room info leaves (`Hud.view_auto()`); the Transcript keeps at least half the screen and a longer room text scrolls (`InfoBar.fit_description()`). Dragging an edge turns it off for that view, a double click on the edge turns it on |
| bottom middle | The action block includes followers' orders, the fight line, quick actions and twelve skill and spell cells. The cells split into two rows where needed. |
| bottom right | `StatusCorner` stacks effects and notices over the Stats header (`target:` and `door:`, the names a player types as `$target` and `$door`), combat settings, OB/DB/PB, XP and TP bars, the latest XP gain alongside the purse, and system buttons. A click on the door opens its actions. Stat peek replaces the rows while shown. Its rows may take 28% of the window's width, up to 520 px less the button column (`Hud.corner_room()`), but only what the log and a full-size centred row of twelve action cells leave free; it never gets less than the 22% share. When the fight line and the quick buttons over the cells need more than that leaves, the corner steps back once to the 22% share and stays there until both are gone. |
| free area | `FloatingMessages` over the action block; `TargetMarker` over the opponent; `Crosshair` in first person |
| overlay | the large map (M), centred at `LARGE_MAP_SHARE` (85%) of both dimensions; a frame along its top (`Minimap.frame`, FEAT.437): the room looked at and its zone, Find a room…, Recenter while dragged off the room, Map ▾ (the right-click menu's View and Map sections) and Close |
| windows | every game window (the popups `WindowPlace` places, the group window, Settings, the log's settings, loot, Room Details) moves by its title or free background and resizes from its right, bottom and corner grips, never under 240 x 140 or its content's least; the place is kept per window in the HUD settings (`hud.windows`) for the next start, and a double-click puts it back (`WindowFrame`, ADR 0491). A moved window stays right of Room Info while that shows, and left of the toolbox column while that shows (`Hud.window_right()`, the block of group cards too); with the column hidden it may use the whole width. Communications opens in the lower right corner of the window area (`WindowPlace.set_corner()`, `Hud.corner_region()`); the lookup window (`SkillIntelWindow`) opens in that same corner beside the toolbox column and shifts clear of Communications when both are open (ADR 0593). The block of group cards is kept there too: a card dragged off the cards moves the block, never over Room Info (a moved block reserves no room, so windows may open over it), a card dropped on another takes its place (kept per character in `group_view.order`), a right click ends the drag, and "Reset place and order" in a card's menu or Reset in the Group window puts both back (ADR 0569) |

The band over the cells (`Hud.selected_row`) holds the fight line and the session buttons (`QuickButtons`, `quick_buttons.gd`; FEAT.370 slice 1). `#quick [-for SECONDS] [-pri N] LABEL=COMMAND` puts
one, typed or from an action (`#action ^&1 raises $2 hand=#quick -for 30 Group $1=group $1`); a click runs COMMAND as a
`#button` does; `#unquick LABEL` takes it away and `-for` lets it leave by itself. The same label again replaces the button
and starts its time anew. At most six stand (`QuickButtons.MOST`); they are drawn in the order of their numbers, so a
button keeps its place among the others. Priority (`-pri` 0 to 9, 5 where none) only says which stay: one more pushes out
the lowest priority, the oldest among equals, and a newcomer lower than all six is not shown. Each button has a number, 1 to 6, that it keeps while it stands and gets
back when the same label returns; `#quick N` presses it (Alt+1 to Alt+6 as shipped) and the button shows the key bound
now. A new button of a command that stood before takes that one's number, so "Pull lever" keeps its key from one
lever's room into the next. Any other takes a number that has been free for a second (`TAKEOVER_REST`) where there is one. Else it takes one
just freed, which rests until that second is over, so a key pressed for the old button sends nothing. A button with the
same command as the old one does not rest its key. The mouse rests by place: the row is centred, so a button coming or
going moves the others, and a click on one that has just appeared or moved sends nothing for that second
(`QuickButtons.click_rests()`). A button that takes no click or no key is dimmed. Fixed slots are not used: six of them,
each as wide as the longest label, do not fit the band at 1280x720. A button may have an owner apart from its label
(`put()`'s key): the same owner put again changes label, command and priority and keeps its number. No button takes a
number that a rescue or Escape button left while another number is free; one left by a door's or a `#quick` button may be
taken again once it has rested. The fight line keeps its place. A band too narrow leaves the lowest
priorities undrawn (`QuickButtons.fit()`, asked by `Hud.fit_fight_row()`); nothing wraps. The session buttons are kept in no file and
go when the link drops or the character leaves the game (`SessionController.forget_features()`); the node counts their
time itself, so nothing fires afterwards (`tests/quick_buttons_smoke.gd`).

The bar also offers what the moment calls for (FEAT.798); nothing is sent without the press. Each group member has at
most one rescue button, his own: "Rescue Sam · asked" (priority 9) while his heard call stands and he is here,
"Rescue Sam · hurt" (8) while he is Save's pick, else plain "Rescue Sam" (`PRIORITY_RESCUE`) while he is in the room and
fighting (his own `fighting`, or somebody's naming him), no player outside the group is on the other side of that fight
(`GroupState.against_player`; the PK switch does not see a fight you are not in) and the rescue skill is not known to be
missing. His number stays through those changes, and
every one sends `#rescue` with his own word, following it ("2.sam"); `#rescue worst` is for keys and the fight line's
Save. A same-side player outside the group who asks gets a button too. All who ask and Save's pick are offered, and
plain ones up to three rescue buttons in all, those already standing first. A plain one stands below every `#quick`
button, so it pushes none of them out; asked and hurt may. With the escape skill known, "Escape" (`PRIORITY_ESCAPE`)
stands while the fight pins the character, below the rescues and only in a free place. The PK switch takes rescues and
Escape away (`RescueOffers`, `tests/rescue_call_smoke.gd`). While `DoorRow`'s current door is shut, a closed one gets
"Open gate · e" and a locked one "Unlock gate · e", with "Pick gate · e" beside it where the pick skill is known, and at
a gate or where a guard stands "Call" or "Say open" joins them, by the door row's own rule. They press as the row's
buttons do, take a free place only and stand below every other button (`PRIORITY_SPARE`), so they push none out and
give their place first; a hidden door gets none. A remembered "locked" is dropped by an unlock, pick, bash or break
door command, typed or pressed (`ActionModel.note_door_dealt_with`, `tests/door_row_smoke.gd`).

While the character is thirsty and a drink container is known to be carried or worn, "Drink · WORD" stands on the bar and a
click sends `drink inventory.WORD`, or `drink equipment.WORD` for a worn one; hunger does the same with "Eat · WORD" for carried food (`NeedOffers`, `need_offers.gd`,
MAPEDIT.1792). Both take only a free place below every `#quick` button, send nothing by themselves and leave when the need
ends or nothing carried answers it. In a room whose contents hold a water source (a fixture whose kind has `fill`),
"Fill · WORD" offers the first drink container known to be carried or worn and sends what the thing card's Fill sends,
`pour SOURCE WORD` (`pour SOURCE equipment.WORD` for a worn one; `FixtureVerbs`, MAPEDIT.1806). How full a container is,
is not recorded: once a `pour` into a container was sent here, from any place (`NeedOffers.line_sent()`), it is not offered again
until the character has left the room, and the next carried one is. It follows the room's contents and the carried lists as
they change.

The same bar holds the saved place buttons (FEAT.370). `#quick -room [ID]|-mob WORD|-item WORD [-pri N] LABEL=COMMAND` is a
rule of core.txt (`-char`: the character's file) that stands only while the body is in that room, a mob that answers to WORD
is there (`RoomChars.answering()`, players left out), or a thing on the ground answers to it. `QuickLine` is the one parser
of every `#quick` line; `QuickPlaces` indexes the lines by place and word, reads the room, the occupants and the ground on
their own signals (`HudInputs`) and hands the bar what is present (`QuickButtons.show_present()`). They rank with the
session buttons by the same rules, counted from when they came into presence; one pushed out returns when a place frees. A
room is stored by its lasting key (`mume:`, else `mm:`). `data/config/system/places.txt` ships the few rooms whose own text
shows what the map's note says to work; a player's line of the same room and label wins, and an empty command is off, which
is what `#unquick` writes for a shipped one. A change is written where it takes effect: over a button of the character's
file or of an include it names in that file, else in core.txt. A rule, a timer or a script (`CommandEngine.rule`) changes no saved
button, only the session's, and a saved command that names `$0` to `$9` is refused (`QuickLine.numbered_value()`).
The options of `#quick` and `#unquick` are the words written in the command; a value filled in is a label or one option's
single word, never an option (`CommandEngine._quick_head()`). The quick actions under the minimap (`SmartPanel`, `QuickStrip`) stay apart:
their offers are ranked from the fight's state and can be armed, which no place line says (`tests/quick_places_smoke.gd`).

The fight bar (`TargetBar`, `target_bar.gd`; FEAT.480, FEAT.592) is the MUME fight prompt and nothing else: in a fight it
reads left to right the player's own hit points (a small bar and "66/66", or MUME's word where it gave no figures;
`CharVitals`; MUME counts hit points only when their word changes, so a hit on the player that came with no count makes the last
count old, and the word stands alone until the next one), the target and its condition (Char.Vitals `opponent-hits`, the six-step bar and MUME's word), the tank
(`buffer`, `buffer-hits`): "→ Gandalf wounded", or "→ you" in the `danger` colour, then Rescue (the rescue pill, and Rescue
for a group member close to death), Flee and Look. Look sends one `look` a press, as its key does (`F`, Keypad 9); nothing sends one
by itself (FEAT.759). The opponent's and the tank's health are MUME's words only; no figure is made
up. In a fight the bar's ground has a thin `danger` edge. While a group member in the room fights and the
player does not, the bar stands with "Assist NAME" (also while riding, and with Quick actions off; never against a player,
FEAT.824); the button assists whom it names, the assist key and `#assist` keep to the picked ally or the leader. Hit, labelling and the group's calls are
commands and keys, not buttons: the attack and assist keys, `#target label` and `#target a`, `#calls` (the group's six
calls over the bar), and the mood letters in the mode row (`tests/fight_prompt_smoke.gd`).

Every corner block stands on the HUD's corner grounds (`HudCorners`, `hud_corners.gd`, the first child of the HUD
layer; FEAT.266): the player frame and the room card (top left, 0.85 and 0.78, one profile across so they join without a
seam), the log's written lines (0.55, the Log background setting, saved as `log_ground`; the lines stand on the command
row) and the command row with C·R·S·W (bottom left, 0.85), the figures and mode words (right side, 0.85;
`StatusCorner.figures_rect()`: it eases out above and below, and the system buttons under them stand on their own plates) and the top strip
(top right, 0.85). Each other one is darkest in its screen corner, runs on to the screen's edges there and eases out toward the scene; the
scene's centre stays clear ([style guide](ui-style.md), `tests/hud_corners_smoke.gd`).

Three canvas layers keep the order: the HUD, then the game menu, then the minimap, so neither a menu nor the
reader covers the minimap; popups go on `POPUP_LAYER` above it. Settings › Interface › HUD panels hides the log,
cells, figures and system strip. The palette (`HudPalette`; Westmarch, Imladris and Gondor, files in data/ui/themes, chosen from preview cards in
Settings › Interface and in the guide, [ADR 0489](../adr/0489-three-palettes-with-westmarch-the-default-thin-side-aware-window-ornam.md)) is [HUD v1 §3](../specs/hud-v1.md#3-visual-system); components ask it for semantic tokens.
The command row begins with MUME's room light glyph from `WeatherState` and the clickable `ModeLetters`. The gear at the far right opens a compact popup of Log & Transcript switches. **More settings…** opens the full dialog with the line rules last. Ctrl+L switches between two modes (`Hud.VIEWS`), the compact Log and the
transcript. The transcript is the opened-up reader over the world, or covers the screen with **Full screen transcript**
on in those settings (`Hud.transcript_covers_screen`; the terminal login opens it not full and keeps nothing).
What covers the world under the pointer is asked in one place, `WorldPointer.covered()`: over the transcript, a window
or a menu nothing of the world is named, lit or clicked (FIX.2078). The Log's channel tabs
exist internally but are hidden ([HUD v1 §7](../specs/hud-v1.md#7-log-full-transcript-and-prompt-input)). While the
transcript is open or the lines are read back, a reading bar stands over them (FEAT.437): "Transcript · Main" (the shown
tab), "Live" or "N lines behind", and Return to live (as Escape: the split closes at the newest line); the compact
three lines keep no header. The command row stays at the bottom in both modes.

**The toolbox column (FEAT.832, FEAT.801, FEAT.899, ADR 0595).** `SideColumn` stands on the right edge above the system
buttons with seven window-level buttons in two groups: People (Who, Where, Whois), Journal (Quests, Achievements) and Field
(Track, Locate, Scout, Custom); Comms, Group, News (News, Justice, FAQ, Help, Viewed & Maps) and War (FEAT.918). Inside
`GlobalReaderWindow`, the Maps and Weather sections have quick actions for `map`, `map global`, `map global darkness`,
`weather local`, `weather global` and `weather fog`. The War section has five tabs, Warlords (`view warlords`, the one
War opens), Joint list (`view warshared`), Conquerors, Explorers and War (`view war`), and no list of saved pages; the
window is titled War there. A tab asks MUME when it holds no page and Refresh asks again for the tab shown. Their replies,
typed ones too, are filed under their tab and not under Viewed; a reply to a tab the player has left while it was coming
does not take the window back. The session's reader splits the Warlords page at the headings `Armies of the West` and
`Forces of the Dark Lord` (`WarPage`), and the two stand side by side, West always on the left; a page without both
headings, and any page while Find is open, is shown as sent. The other four are shown as sent. The Log's `viewed:` link
of a war page opens its tab. News pressed while War shows turns to the News board. `#window war` does what the button
does. A typed `map` or `weather` is read into that section too
(`TextReaderState`): as MUME wrote it, with its colours, monospaced and unwrapped. A read ends at the first prompt that
follows some text of the reply; one with no text after 5 seconds (`REPLY_WAIT`) is dropped (emitting `reply_expired` so
"Asking MUME…" clears), so the next button can ask. Closing a reader window during an active pager sends `q` so later
buttons are not blocked. A question to MUME (Who, Where, Whois, Quests, Achievements, Weather) pressed while another
reply is awaited waits its turn (`TextDialogs.WAITS`): the last one pressed is sent when that reply ends, dropped when
its window closes (matching `weather` and its sub-commands alike) or another tab is pressed, and given up with a notice
after 8 seconds. Meanwhile its page says "Asking MUME…" (`SkillIntelState.queued_tab`). Everything else, a cast or a
scout above all, is refused at once and never sent late. Inside the lookup window a pressed tab asks by itself only while
it holds no answer; the window is titled for the open tab and shows the tabs of that tab's group only
(`SkillIntelWindow.TAB_GROUPS`). Whois asks for its name in one box (`CommandRunner.pick_name()`): the name picked, or
typed when no listed name begins with it, waits its turn like the rest.

### Illustrated places

Click **Place** or the picture under the minimap to read about the current place. With the minimap
hidden, type `#place`. Right-click a known entrance or a room on the minimap and choose **Place** to
read without moving. When several places share an approach, the menu distinguishes their directions.

One card can cover a single room, several rooms or an entire instance. Room details still show any
dedicated interior picture. Where there is no place card, the usual room or regional artwork remains.
The regional card is still available from the zoomed-out map.

## Menus and the menu registry

Every window that opens on its own has a name in `WindowRegistry` (`Hud.menu.windows`, FEAT.548): its owner registers the
name, the title and how it opens, closes and reads as open, without building it. Keys, buttons, menu entries, `#window`,
its help and its completion all go through that entry. A window that opens on a thing (a shop, a card, a container) has no name.

In a drop-down the label, the key and the tick each stand in their own column: the key is drawn in the menu's key
column as a switched-off shortcut, so the menu never acts on it (`EdgeMenu.show_key()`). A menu opened at the pointer
(the room's, the group frames', the inventory's) opens through `WindowPlace.menu_at()`: flipped left or up at the
window's edges and kept inside it (FEAT.437).

There is no menu bar. Every entry is registered in one `MenuRegistry` (`hud.menu.registry`) by the feature that owns
it, with a path, an order, an action, and optionally a tick state (`add_check`, `add_radio`), a greying condition
(`.when()`) and the command whose key it shows (the key bound exactly to that command; spec rule 5). The top-level path names where it is shown:

| Path | Shown by |
|---|---|
| `Game` | the corner game-menu button (`EdgeMenu`): Settings…, Client Settings…, Keymap…, Guide…, Log off…, World (offline), Exit Indemma |
| `Settings/Profiles & Data` | Shared data includes Data collection program…, Send performance report… and How map requests work…. The report asks for confirmation every time and leaves the sharing choices unchanged. Under it one check per Send and Examine switch (`ShareSwitches`). |
| `Settings/<tab>` | `SettingsWindow` categories in five rail groups: Look (Interface & HUD, Graphics, Camera & View), Feel (Sound & Alerts, Gameplay & Discovery, the last holding the Comfort rows), Input (Mouse & Controls), Client (Client Settings), Account (Connection & Proxy, Profiles & Data); then, below a line and last, Developer |
| `Settings/Developer` | The last page (`MenuRegistry.DEVELOPER`): the switch "Developer options", then Map overlay (Props in this room…), Sky and weather preview (one list each for time of day, moon, weather, fog and ground) and Tools (Mobs). `MenuRegistry.needs_developer()` leaves out every entry of the page but the switch while the options are off, and Settings then opens on Interface & HUD instead. Switching them off ends the previews chosen on the page (`SkyPreview.end_choices()`); offline the World menu keeps them. A feature adds a group with `add_separator()` and its rows under this path. |
| `Settings › Log & Transcript` | Opens the full dialog directly, sharing values with the command gear popup. |
| `Settings/Log & Transcript` | After Profiles & Data, in order: Full screen transcript, Room descriptions in the transcript, Boards and viewed texts in the transcript, Stat in the transcript, Automatic commands in the Log. The dialog also has "Automatic commands in Transcript". Both shortcuts update the same settings as the dialog. |
| `Minimap/<section>` | the minimap's right-click menu (`RoomMenu.add_minimap_sections()`): View (High view, Third person, First person, Reset view, Nearby view, Whole map, Face north; FEAT.291's view modes), Map (Find a room…, Go through, Discovery mode, Exit lines inside places) |
| `Character` | the system buttons and their "…": Character sheet, Skills and spells, Inventory, Trophies, Shop, Guild, Inn |
| `HUD` | single controls: Play online (link mark), Characters… (Account button; in the game it sends `account` and shows the reply's list read only, FIX.470), Profile… (avatar), Report a map problem… (the report flag left of the gear, FEAT.463: what is wrong, then `#createticket`) |
| `World` | Offline controls for time of day (Dawn, Morning, Noon, Dusk, Night), day length (2 minutes, 10 minutes, As in MUME), weather (Clear, Cloudy, Rain, Storm, Snow, Blizzard), fog (No fog, Light fog, Dense fog), ground (Dry, Wet, Some snow, Deep snow, Frost, Frozen water), The Darkness and Changing weather. The three buttons below the minimap (Time, Weather, Ground, each marked ▾) open those lists on a click; a fourth, small one pauses (noon, clear, dry, nothing changing) and goes on. |

Off the menu by the user's choice (FEAT.386, ADR 0165), each still a command: the rules files (`#rules`, `#import`,
`#export`, `#reload`; also the Keys and aliases footer), Load a map folder (`#loadmap [FOLDER]`, or `--map=FOLDER` at
launch) and Save the mob database (`#savemobs`; the database saves itself, and the mob panel has "Save database"). Settings ›
Profiles & Data holds Capture, Copy session logs path, Picture with map requests and, under Scripts, Player scripts (off as
shipped).

`SettingsWindow` draws a tab from its `Settings/<tab>` entries (a check is a check box, a submenu of choices a
drop-down, a labelled separator a new column; a lone check of a submenu stands beside its drop-down, and a submenu
named after its column's heading drops it: "Labels in third person: Place names" is "Place names" there) or from a page
(`add_page()`: Graphics & Camera, Client Settings, Sound & Alerts, each filling the tab's height). The columns flow: one that
does not fit beside the others goes under them, never sideways (FEAT.367). It fills the free area right of the room card
and every change applies at once. A check box's off mark is an outline (`UiTheme.unticked_mark()`). `EdgeMenu` keeps a drop-down per top-level path
so tests can press any path (`popup_of()`); entries show their key in the label, never as a menu accelerator.
`MenuRegistry.tree()` gives the whole tree; `tests/menu_smoke.gd` holds it to `DEVELOPER_TREE` and `BAR_TREE`.

## Keys, bindings and input contexts

### Every input is a binding to a command

FEAT.365 (docs/tasks/client-language/spec.md; the user, 2026-11-27: "everything may be a binding and a command"). There
is no key table and no `#do`: every key, click, menu entry, cell and `#button` runs a command line. A word without `#`
goes to MUME; a `#command` is the client's and may drive the interface.

`InputBindings` (`src/runtime/hud/input_bindings.gd`, `hud.bindings`) is the one resolver. It turns an input's name
into a key code or a mouse button ("F5", "Ctrl+Keypad 8", "Comma", "Shift+W+E", "Double Left on mob"; keypad digits
by position, so Num Lock does not matter; "Physical NAME", as "Physical QuoteLeft", is the key standing where NAME
stands on a US keyboard, whatever the layout prints there, and in play it waits while a text field has the keyboard;
where a key answers to both its symbol and its place the higher layer takes it, within one layer the symbol; a chord
matches only with exactly its modifiers), lays the layers and
answers `command_for(context, event)`, `pad_command()` (the play keypad keys, read ahead of the GUI), `mouse_binding()`,
`hint(command)` / `chords_of(command)` (the key bound exactly to a command, after trimming and whitespace normalising,
before alias expansion: a key bound to an alias shows on no menu entry) and `entries()` (the keys window's list). It
knows no command; it asks the registry which group a command's first word is in.

The config files (FEAT.575, ADR 0302, 0304, 0305; `ConfigTree`, the one owner of which files a character reads and in
what order, fact `client.config_layers`). Three levels, later wins: **system < core < character**. The same order
answers bindings, aliases, variables, actions and buttons (`CommandEngine.layers()`).

- **System** supplies the bindings in `data/config/system/keys.txt`, the two door aliases `oe` and `ce`
  in `aliases.txt` and the quick buttons of single rooms in `places.txt`. A character always reads these first.
- **A character's file is the root** of what is read for that character: `config/characters/NAME.txt` under the user
  folder (NAME is `ProfileStore.plays_of()`, in small letters). It holds `#include core` and the character's own lines.
  A character with no file yet reads as a file holding `#include core` alone; with no character, `config/core.txt` is
  the root.
- **An included file is laid where its `#include` stands**: the lines after it win over it, the lines before it lose
  to it. `#include core` is `config/core.txt`; any other NAME is the player's `config/include/NAME.txt`; the game ships
  no include files (ADR 0338). A file is
  read once, where first named; a cycle, a missing file or a bad line is a notice (Info tab), never a stop. `#include`
  alone lists the files read, lowest first, and `#help`'s Rules page ends with them.
- **One file holds every kind of line** (`#alias`, `#bind`, `#list`, `#var`, `#button`, `#action`, `#gag`, `#include`),
  in sections under comment headings. When the client writes a line back (a console verb, the Keys and aliases window,
  `#import`), `InputProfile.written_over()` keeps the file's comments, blank lines and order: a changed line is changed
  where it stands, a removed one goes, a new one is appended to a last section `# Added in the editor` (a new
  `#include` with the file's other includes). Only `core.txt` and a character's file are written; an include file and
  the shipped files are read only, and a change to one of their lines goes into the file above.
- **Included files stay in memory** (`ConfigTree`): a changed rule lays the files again without reading them. They are
  read again at a reload, and a file whose `#include` is new is read then.
- **Templates** are copied once (ADR 0359). A fresh `core.txt` teaches group chat with `gt`. Mage and warrior
  templates supply example buttons without overriding any keys. Other classes start with just `#include core`.
  Existing files stay as the player left them. Personal files use the ordinary `#import` and `#import -char` paths.
- **The first setup** is not done while there is no `core.txt`: Create then shows `SetupPage` (the templates' own section
  headings; Use Azazello's, Bring my own, Start empty), and Client Settings › Setup… shows it again (`SetupDialog`). Which
  starter, other character's file or nothing a character has is `RulesChoice`, in the Profiles list, the profile's form
  and Copy / Reset rules; `CharConfigCopy.keep()` keeps each file replaced as `.bak`, an older one as `.bak-N`.
- **No replace without a backup**: a starter, a copy, Start empty, an import and Reset bindings go through
  `CharConfigCopy.keep()` and `replace_all()`, which read each file written back and change nothing where a `.bak` fails.
  They run on the writer (`IoQueue.ask()`), and their buttons are off until the answer comes.
- **A change of a rule is written off the main thread** (`RuleSave`, one a file): `ConfigTree.save()` hands a copy of the
  layer to the writer, saves in a row become one write, and the job reads the file again, joins what changed outside the
  game (`InputProfile.take_outside()`), keeps a `.bak` on a clash or where lines went, and writes. `ConfigTree.saved` brings the answer back.
  A caller that must know hands `save()` a `then`: it gets the answer of the write that holds its change.
  A file that is there and cannot be read (`ConfigTree.whole_text()` gives null) is not saved over or replaced, and the
  player is told; the poll keeps the rules it has. One read again with no rule left has what stood before kept as `.bak`.
  `ConfigTree.finish()` settles what waits before a profile's rules are read; the queue's close does at exit.
- **The import** (`ClientDocsDialog`) takes pasted text, a file or `config/import/`; `ConfigText.cleaned()` turns script
  lines and lines that cannot be read into comments and lists them.
- **The mirror**: `config/system/` and `config/templates/` under the user folder are copies of the shipped files, each
  under a header saying an edit there is lost. `ConfigTree.mirror()` writes them when they differ from the release;
  the game never reads them.
- **The one move** (`ConfigMove`, marker `rules-migrated-feat575`): the flat files of before (`aliases.txt`,
  `bindings.txt`, `vars.txt`, `buttons.txt`, `actions.txt`, their `-<name>` twins, `include/`) are moved once into the
  tree, each original kept as `NAME.bak` (`NAME.moved.bak` where an older `.bak` stands); a retired include
  without an actual player file is omitted. Nothing reads the old places afterwards. `highlights.txt` and `log-rules.json`
  became `#mark` and `#level` lines in core.txt with the line engine (FEAT.456), each file kept as `.bak`.

- `system/keys.txt` ships every key: the keypad by compass (`Keypad 8=north`), the letters by the camera
  (`W=#walk forward`), Alt the ghost (`#ghost`), Ctrl+Shift+keypad `escape <dir>`, keypad 0 `flee`, keypad 5 `#peek exits`,
  `hold:Space=#aim flee` (run on release; held with a left click it escapes towards the room instead and does not run), Tab
  `#target next`, keypad 9 `look`, Ctrl, Alt and Shift+keypad open, close and set `$door` that way, F1–F10 and F12 `#slot N` of the same number, F11 a bug report (Slot 1 defaults to `kill $target`, Slots 5–8 to `open`/`close`/`unlock`/`lock $door`, plain `1–9` left unbound so macOS or other players can bind `#bind 1=#slot 1` in `core.txt`; a key follows what stands on
  the cell), the followers' orders on Ctrl+F keys (`order $follower assist`), the windows (`M=#window map`,
  `I=#window inventory`), the clicks (`Left on mob=#select $mob`), the Prompted bindings (`T=#prompt -pick=tellers tell: tell $0`).
- The keys window, `#bind` and a hand edit write `config/core.txt` or the character's file; a later file takes an input
  from whoever held it (`taken()`, said in the Info tab and under the keys window's list); `#bind X=` unbinds.
- The editor lists command line shortcuts (`#edit`) and camera controls (`#camera`) with every other binding.
  The line context is specific to the command line. In line, text and global contexts, printable keys remain
  available for typing. A camera drag needs a mouse button. Developer commands require the developer options.

Before the move, the player's older flat files are rewritten once (`RulesMigration`, at `CommandRunner.load_rules()`):
`#do ID` by the table in docs/tasks/client-language/feat-365-plan.md, `#close` to `#dismiss`, `#keys` to `#window keys`,
`#examine_dialog` to `#examine`, and a marker file records each pass. After the move none of these passes runs.

`MainMenu.load_key_layers()` lays the bindings for who is played (`CommandRunner.lay_bindings()`); while MMapper names
another character, the keys follow that character's profile.

### Commands, Aliases and Bindings

`CommandEngine` (`src/runtime/hud/command_engine.gd`) is the language, pure and tested alone: `;` separates Commands (`{…}`
protects them), an Alias replaces a Command's first word with `$0` and `$1`… filled, `$name` reads click variables
(`$mob`, `$player`, `$item`, `$door`, `$room`), the player's `#var`s (`$target`, set by `#target`, and `$door`, set by a click on a door or `#var`) and the game's (`$follower`
whom the order bar addresses, `$me`), and `#` starts a Client command never sent to MUME.
Read-only game data has two roots and no free names (FEAT.369, [ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md)):
`$gmcp.<Package>.<field>` is what the game sends, as the client holds it (`GmcpValues`: `$gmcp.Char.Vitals.hp`,
`$gmcp.Room.Info.name`, `$gmcp.MMapper.Map.Position.area`, a list by index `$gmcp.Group.Set.0.name`, a dashed field in
braces `${gmcp.Char.StatusVars.next-level-xp}`; scalars only), and `$map.door.<dir>` is the local map's word for the
door that way (`MapDoorWord` by the Discovery setting; "Place actions and doors" in session-and-protocol.md); bare
`$map.door` is the word alone of the room's first secret door, else `exit` (FEAT.400,
[ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md)). A name in braces may hold variables, filled
first: `${map.door.$1}`. `#var` cannot write either; an unknown one reads empty with a notice and does not stop the line. Its own: `#alias`, `#unalias`,
`#var`, `#unvar`, `#bind`, `#unbind`, `#button`, `#unbutton`, `#action`, `#unaction`, `#gag`, `#ungag`, `#print`,
`#help [GROUP|COMMAND]`. A line that starts with `#` never reaches MUME: an unknown one is a notice, a comment nothing. Expansion is bounded by `MAX_DEPTH`, `MAX_COMMANDS`, `MAX_TEXT`.

**Actions** (FEAT.368, [ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md)): `#action [-char] [>label] PATTERN={COMMANDS}`
in powwow's syntax (the line engine, `LineFates`): `$1`..`$9` one word, `&1`..`&9` the shortest
text that lets the rest match (at the very end, the rest of the line), `^` first for the line's start (else anywhere),
`\x` the character itself; case counts. When a line of MUME's matches, COMMANDS run with `$0` the line and `$1`..`$9`
what the pattern took: `#action >unlocks ^&3 unlocks the $1.=#var tmpdoor=$1`. `>label` is on, `>-label` off;
`#action +label` / `-label` switch one (`#gag`, `#level`, `#mark`, `#reaction` alike, each its own kind; `>-` alone is an unlabelled rule switched off), `#action` lists them, `#unaction LABEL|PATTERN` takes one away, and an
unlabelled `#action PATTERN=` with no commands takes that one away (powwow). Every action that is on and matches
fires, in file order. An action may send to MUME (the player's own; keeping within MUME's rules is the player's call);
a shipped one would only show. Lines are heard from `MMapper.Terminal.Output` of source `mud` or `simulated-output`
(`CommandEngine.hear_output()`: whole lines, the prompt at a go-ahead heard by none, a glued prompt taken off by
`LineFates.clean()`). An action ignores what is said (FEAT.871): in a line the core marks as speech (say, tell, narrate, shout,
yell, song, pray) the quoted words, and the whole of an emote, set none off, so `^&3 unlocks the $1.` is deaf to
`Bob tells you 'Orc unlocks the gate.'`. A rule written for speech has a word of its own outside the quotes
(`^$1 tells you '&2'`) and still fires; so do socials. Without the core's ranges (a separate MMapper) every line is heard as before.
The rule is `PowwowPattern::capturesUnsaid()` in indemma-libs. An action never hears a line that arrives while a command
runs (what that command produced: the loop bound), nor anything while no character is in the game (`CommandEngine.listening`); each run is bounded as an alias's; one firing more than
`FIRE_LIMIT` times in `FIRE_WINDOW_S` is switched off for the session and says so.

**Event rules** (FEAT.541): `#event [-char] [>label] NAME={COMMANDS}` stands in the same rule store as `#action` (layers, labels,
includes, export). `EventNames` (`src/runtime/hud/event_names.gd`) owns the names and the `#help events` page: the client's own, the
packages the decoder knows, and any text in the form of a kind id (the client holds no list of the kinds). `ClientEvents`
(`src/runtime/app/client_events.gd`) hears the owners' signals (`SessionLifecycle.transitioned`, `TargetState.picked`,
`ImportantLog.incoming`, the router's positions and `on_every`, registered after the readers, so `$gmcp` is current) and raises them
to `CommandEngine.hear_event()`, which looks the name up in a dictionary built with the effective rules. The payload is flattened to
`event.FIELD` by `GmcpValues.flat()`. An event heard while a command runs waits for the end of the outermost run; one heard while an
event rule runs, a script it started included, is dropped (the loop bound; after a script's wait the fire limit bounds it).
`target` comes when the target or its word (`TargetState.target_word()`) changed: compared at a pick and, while a rule asks for it,
after the readers of `Char.Vitals` and `Room.Chars`; picks made while a package is handled are raised once, when its readers are done.
`connected`, `disconnected` and `left` run outside play, with everything for MUME refused
(`CommandEngine.withheld`, read by `CommandSink.refusal()`).

**Shipped reactions** (FEAT.547; `docs/current/session-and-protocol.md`): under the rules table's Reactions filter stand the shipped
ones too, From `system`. Edit opens their fields in the table and Save writes a `#reaction` line with only what changed; the On box
writes `#reaction ID off` or takes it back. "Set level" in the Log's right-click menu writes a `#level` line for that line's words.

**Gags, levels and marks** (FEAT.456; `docs/current/session-and-protocol.md`, "Gags and Highlights"): `#gag [-char] [>label] PATTERN` is
Log level 0, `#level PATTERN=N` any level, `#mark PATTERN=COLOUR [bold] [pulse|notice] [{$n}]` a colour; the Transcript keeps every
line and the player's own echoed commands are never gagged. The Log's menu ("Edit Line Fate…") opens the Edit Line Fate dialog
(`LineFateDialog`): the line's pattern, its level, its mark, and which rule the line has now; saving writes `#gag`, `#level` and
`#mark` lines, a new rule into the Core's file, an edited one where it stands (`CommandEngine.change_rules()`): all lines are read before
anything changes, the new rule and the old one's end are one save, and where the file is not written the old rule is put back and the
window says so. An edit keeps the rule's label, its on or off state and a mark's part. The Log & Transcript settings hold the rules table (`LogRulesTable`: All, Gags, Marks, Levels, Reactions; an On switch, Edit, Remove, + New for each). The client-wide `gags.txt`
(FEAT.34) and `highlights.txt` (FEAT.43) were migrated once (`RulesMigration`, markers `rules-migrated-feat368` and
`rules-migrated-feat456-marks`); a rule powwow's syntax cannot say (`re:`, a colour condition) is kept as a comment or listed in the report.

**MMapper commands** (FEAT.738, [ADR 0534](../adr/0534-another-client-may-connect-to-the-running-game-and-mmapper-s-commands.md)):
`MmapperCommands` (`src/runtime/session/mmapper_commands.gd`) turns a line written with its prefix into a line of the client's own;
`CommandEngine` asks it after the aliases, so it works typed, on a key, in an alias and in an action. Off as shipped. Words of
MUME's reach the new line only as a value (`$0`) or a checked name, so they add no command. A door line goes to MUME past the
aliases; its word is `$map.door.DIR`, never a name MMapper sent. A line written with the prefix is never sent as it stands: without
a match it is answered. A line that gets the prefix only from a variable (`$0`) is not turned, and is sent as any other.

**Scripts** (FEAT.580, [ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md) item 16):
`ClientScripts` (`src/runtime/app/client_scripts.gd`) runs `config/scripts/NAME.gd` for `#script NAME ARGS` and one line for
`#gd`; `ClientScript` is what a script extends (send, command, show, value, set_value, gmcp, on_line, on_gmcp, after, every,
wait, tree, stop). Off as shipped; the switch is the setting `player_scripts` (Settings › Profiles & Data › Player scripts) or
`#script on`, taken only from a line typed by hand (`CommandEngine.by_hand`). A rule of an include file, an `#import` or an
imported AI reply that holds `#script` or `#gd` is left out (`InputProfile.refuse_scripts()`). Scripts stop when the link drops,
hear lines and packages only while playing, send lines and commands at most `SENDS_A_SECOND` together, and their errors are shown with file and line
(`ClientScripts.Faults`, a Logger). The file is compiled afresh at each start; the project's strict warnings do not bind it.
`ClientScripts.evaluate(expression)` is the one evaluator: awaited, it returns `{value, faults}` and tells the Log nothing;
`#gd` calls it and shows both. While scripts are off it refuses every caller. Whatever stops a script (the link's end, the
switch, the cap on sends) answers who waits for a value with a fault.
`#inspect WHAT [ARGS]` (`CommandRunner.inspect()`, rows by `InspectCommand`) and a script's `inspect(what, args)` ask
`Inspector.ask()`: reading words only. A script's `on_flow(handler)` hears `Inspector.flowed`; the record runs while anyone
wants it (`Inspector.start_recording(wanted, by)`: the developer options, a connected client that hears the flow, the scripts). `Inspector.unheard(act)` keeps what an answer or
an `on_flow` handler shows out of the record, or the record would tell of itself without end.
While the record runs it also holds MUME's own bytes, both ways and exact but for what is masked (FEAT.744): the core gives them
(`MumeLink.wire_passed`, only with the built-in core), `Inspector.pass_wire()` masks them (`WireBytes`) and `#inspect wire [SECONDS]` spells them out.
Beside them it holds each read of the socket (`MumeLink.wire_read`), for each package what the core made it from (`MumeLink.origin`: the cause and the
places in MUME's bytes) and what the client did with it (`did`: the Log's verdict, matched actions, notices). `#inspect trace WORDS` (`LineTrace`, FEAT.747)
puts these together for one line: from the screen back to the reads, and from the bytes to all they caused.
A script's `on_flow` does not hear them; a connected client asks with `flow mume` or `flow all`.
`#drive WHAT [ARGS]` (`GameHands`, FEAT.737) works the client as hands do: press, click, key, type, a picture, hold and step the
link. Its acting words are taken from a line typed by hand, or while Player scripts are on; `set` and `call` always need Player
scripts. A connected client asks the same words beside its text, as GMCP `Indemma.Do`
([live play](../manual/live-play.md#look-into-the-game-the-player-runs)); Player scripts cannot be switched on while it is connected.

**Conditions, sums and timers** (FEAT.545): `#if (EXPR) COMMAND`, `#else COMMAND` as the next command, and `#var n=(EXPR)`.
`RuleExpression` (`src/runtime/hud/rule_expression.gd`) is the one evaluator: it reads names as tokens through
`CommandEngine.value_of()`, so a value is never parsed, and it uses no engine `Expression`. A `#var` value in brackets that holds a bare
word stays text. `RuleTimers` (`src/runtime/app/rule_timers.gd`) owns `#in` and `#at`: once each, the values kept at setting,
bounds in its constants, run through `run_rule("timer LABEL", …)`, cleared by `SessionController.forget_features()` at link down and when
the character leaves. `SendCap` holds the one cap on what actions, timers and scripts send in a second. While a rule or script runs,
`CommandEngine.rule` names it: `CommandSink` echoes the line with it and does not count it as the player's input for the automatic commands' quiet.

**Output zones** (`OutputZones`): `#print [-to TAB] [COLOUR] [bold] [TEXT]` writes to `log` (the Log, a line of the
client's own) or `comms`, `combat`, `group`, `info` (the console's sorted tabs; their strip is hidden, the transcript
shows them). `#notice` writes beside the player frame (`HighlightNotice`), `#banner` over the fight band
(`GroupCalls.show_banner()`), `#fight` on the smaller line over the fight band (`GroupCalls.show_line()`), `#tells`
in the floating tells area (`FloatingMessages`), and `#status` to the client's status words (`StatusNotice`: failures,
results, data collection and position, never a confirmation of a view or mode; they go to
Communications under System, and show for `ActionNotice.STATUS_SECONDS` in the `ActionNotice` line in the text colour,
also with no game connected). `#gauge` manages lasting player-made pills (`GaugesRow`) stacked above the target/door row inside
`StatusCorner` (cleared when leaving the game or at link down; `NAME=` removes one, `-clear` empties all, bare `#gauge`
lists them). `bubble` (over the speaker) has no place yet. A zone only shows.

`CommandRunner.add(name, about, handler, group, label)` is the one registry of the game's built-ins; help pages
(`#help GROUP`) and the keys window are written from it:

| Group | Commands |
|---|---|
| Things | `#select [X]` (what cards and dialogs show), `#target X\|next\|prev\|ally\|kind\|label\|a\|b\|c\|clear` (whom fight commands hit), `#assist`, `#rescue [worst]`, `#card [X]`, `#label [X]`, `#take`, `#examine [X]` (a figure opens its details dialog, a thing is examined as typed) |
| Moving | `#walk forward\|back\|left\|right\|up\|down` (camera words; compass words never turn), `#ghost DIR`, `#goto ROOM` |
| Camera | `#view next\|prev\|first\|third\|high`, `#turn left\|right` |
| Windows | `#mode log\|transcript`, `#peek NAME`, `#window [NAME [on\|off]]` (alone, the list of names; also `grid` and `line`), `#comms [CHANNEL\|all\|only CHANNEL\|pin\|transparent\|border\|title\|ornament\|times WHEN\|settings]`, `#dismiss`, `#leave`, `#back`, `#roommenu` |
| Text | `#print`, `#notice`, `#banner`, `#status`, `#tells`, `#fight`, `#gauge`, `#prompt`, `#send`, `#socials` |
| Scripts | `#script [NAME [ARGS]\|stop [NAME]\|on\|off]`, `#gd EXPRESSION` |
| Rules | `#alias`, `#action`, `#event`, `#gag`, `#bind`, `#var`, `#button` and their `#un…`, `#import`, `#export`, `#reload`, `#rules`, `#help` |
| Slots | `#slot N` (press cell N), `#slot N SKILL`, `#slot N [-ask] NAME=COMMAND`, `#unslot N`, `#quick N` (press button N), `#quick [-for SECONDS] [-pri N] LABEL=COMMAND`, `#quick [-char] -room [ID]\|-mob WORD\|-item WORD [-pri N] LABEL=COMMAND` (saved), `#unquick LABEL`, `#unquick -room [ID]\|-mob WORD\|-item WORD LABEL` |
| Project | `#createticket TEXT` |
| Developer | `#dev mobs\|collector`, `#collect`, `#scouting`, `#loadmap [FOLDER]`, `#savemobs`, `#inspect WHAT [ARGS]`, `#drive WHAT [ARGS]` |

What a key, a click or a menu entry runs goes through `CommandRunner.run_bound()`: a bare direction is a step
(`Navigator.move_key()`: free travel, ghost, offline), and the action guard is on the outgoing line (spec rule 7): a
line whose first word is `flee`, `escape`, `kill`/`hit` or `bash` asks `ActionModel.press()` first, as its cell does.
A line naming `$target` sends nothing without a target or while `TargetState.aim_held()`. A door line is never refused
(ADR 0164): it goes to MUME, `exit` where no door is known. Typed lines are not guarded. Keys of the fight, the cells and plain
game lines wait while a window shades the world, and a printing key waits while the command line holds text
(`InputController.may_press()`); moving, the camera and the windows always answer.

`InputProfile` is one config file read: one Client command per line, `#action` and `#gag` lines in the order they are
tried; a later file's entries win (an action of the same label, or unlabelled the same pattern, stands in the Core's place). Cells are kept in `profile.json` `"slots"`.

A cell put by a rule (`engine.rule` set) goes through `ActionButtons.exchange()`: held in memory per character over the saved cell, with the
line's values as data, never written; the player's own `put()` on it ends it. `#action !label` is the toggle; `mark_of()` reads a switch
cell's `on`, `off` or `gone` from `CommandEngine.switch_state()` and follows the engine's `changed`.

Settings › Client Settings (`KeysDialog`, FEAT.576/578, Neon's spec 5.2) has six sub-tabs: Bindings, Aliases, Actions,
Log, Gags & Marks, Variables and Slots & Quick. The first five are master-detail: the effective list (filtered by text and
by layer, All / the character / Core; each row names its layer, a labelled action or gag has its ON/OFF tick in the row)
beside or above the editor for one entry: its name, "Save in" Core or the character, the commands one step a line (saved
as one `;`-joined line until the multi-line `{}` blocks of 5.1 land) and a live syntax check (unknown `#` command, braces
not closed) that holds Save. Slots & Quick (`SlotsPage`) shows every cell of the bar with its key; a picked cell holds
Empty, a command (label, command line, asks), an alias or a skill or spell, written through `ActionButtons.put()` and
`put_command()`, the cells' one owner; the quick actions (`#quick`) are listed as text under it. A click on an empty cell
opens it on that slot; the standalone SkillPicker is retired.
The rows of the first five tabs are `RuleRows`': every line of every file with its From; `file_picker` shows one file in
its own order under its headings (`ConfigText.places()`), `sort_picker` sorts all of them by name, by file or in file order,
and **Show overridden** adds the lines a later file replaces, struck through. A kind with no form of its own (`#level`,
`#mark`, `#reaction`, `#list`) is a row edited as its whole line. A renamed line is changed where it stands; a new one goes
to the section picked; a shipped line is saved over in the character's file unless Core is picked. **Copy file path** shows the file's path and copies it.
A Prompted binding opens `PromptField` over the command line, labelled with its label; Enter runs with the text as
`$0`. When a key runs is `KeyPresses`' (FEAT.478): on press, unless a bound combo (`W+E`, any modifiers) names the
key. Such a key runs on release, and only if no other key was pressed while it was down. The combo runs when the first
of its two keys is let go, and the other then gives nothing of its own: hold W and tap E, and each tap runs `W+E`
(FEAT.901). `press:KEY`, `release:KEY` and `hold:KEY` override it; a `hold:` command is told the release through its
`HeldKeys.Hold` (`#aim`, `#peek`, `#pointer`). Every press gets one release: its key up, a modifier of its chord up,
or cut off when the window loses the keyboard, a dialog or text field takes it, or the link goes down.
`#cycle NAME` on a key steps through a `#list NAME = a, b, c` (`KeyCycles`, ADR 0238): a tap toggles the current option
and the last other one chosen; with the modifier held each further tap steps (`CycleStrip` shows the list beside the
setting, the candidate marked) and the modifier's release commits; Escape while the strip shows cancels. A list's
setting owns it and applies the choice with its own command (`view`: `#mode`; `mood`, `cast`, `alert`: `#change`);
Ctrl+L is `#cycle view`, Ctrl+H `#cycle mood`, Ctrl+J `#cycle cast`; the alertness ships with no key (FEAT.670, FEAT.780). `H` and `J` are `#change mood swap` and `#change cast swap` (`ModeBadges.swap_mood()`, and `StatsBar.swap_effort()`, which a click on the effort cell runs too). What a held key shows is `Peeks`' (`#peek NAME`, a row
`{name, show_after, min_show, max_show, spoiled_by_other_key, show, hide}`): Alt's `#peek reveal` silhouettes what can be used in the room after 0.3 s
("Silhouettes and words"), shows the lines' times and the key hints
after Game › Key hints' time, the left Alt only. The keys window marks the keys a combo turns to on-release, on their
rows and at the top of its Combos.

### Selection and target

Two states (`TargetState`): the selection (`shown`, set by `#select`: what the cards, dialogs and the marked row show)
and the target (`selected`, set by `#target`, Tab, the frames and the opponent taken: whom fight commands hit, the
marks and tethers, the fight line). Shipped: `Left on mob=#select $mob`, `Double Left on mob=#label $mob`,
`Right on mob=#target $mob` (same for players), `Left on item=#select $item`, `Double Left on item=#take $item`,
`Tab=#target next`. No click on a figure, in the world or on its room card row, attacks. On a figure `#select` examines it and opens the details dialog; the second press
of a double click keeps the first press's figure and is not taken by the dialog it opened. `#label` sends
`label <target> <word>`, the word drawn from `data/ui/label_words.json`, never the last one drawn, one a figure in
the room answers to, or a label there or pending; it sends nothing while a label is pending or while the figure's words have just changed.
A double click on a room card row labels the figure of its first press, as in the world. The ground shows the selection as a thin dashed blue ring and the target
as a thick solid red one, both when one figure is both; the blue ring stays after the dialog closes, until another figure is
selected or it leaves. The fight line's Label ff sends `label <target> ff` and reads as done while the target carries it.
`Double Left on room=#travel $room` (FEAT.596: the body walks there one step at a time, each sent
once MMapper puts it in the room before, by `KnownRoute.walk()`: the shortest way over rooms entered and ways known, so
Discovery mode never routes through a secret not found, and never into a deathtrap; a fight, any refusal of MUME's but a
queued command, a step by hand, Escape, or arriving anywhere else stops it). `$target` and `$door` are the player's variables: `$target` follows the target (it is refilled
whenever the target changed since it was set, a `#var target=...` of the player's own stands until then, and so does the word of
a `#target WORD` nobody here answers to, which also drops the old target; Y is `#target $0`), `$door` is set
by a click on a door (`CommandRunner.thing_at()` answers `door`, so `Left on door=#var door=$door` binds it), by the
pick keys Ctrl+Alt+keypad DIR (`#var door=$map.door.west west`), by the doors pack's actions or by `#var`; until one is
set it reads as bare `$map.door` (`CommandEngine.value_of()`). The door row's current door (`InputController.door_word()`)
still feeds the door row and the order bar; the Door of the variables line shows the player's `$door` where set, else
that door. There is no `#door` (ADR 0164): the shipped door keys are plain lines over the variables (Ctrl+keypad
`open $map.door.north north`, keypad 5 `open $door`), the door aliases `oe ce` `open ${map.door.$1} $1`, the
doors pack's keys `open $door`, and the door row's buttons send `open <word> <dir>` themselves.

### Circles on the ground

Only these stand on the ground (FEAT.909): the target's thick red ring and the selection's dashed blue one, and a thin,
faint ring under oneself (cyan), a player of the group and a follower (green), and the follower orders go to (gold,
a little wider); one of the group close to death has it in the danger colour, as faint (`BodyMarks.set_bond()`,
`set_peril()`, `EntityView.BOND_ALPHA`). Every other figure, mob or player, has none: friend or foe is told by the name's
colour. The short rings of an event (a social at the player) go by themselves.

### Silhouettes and words

What can be used in the room is told by a silhouette (`hover_rim.gdshader`), not by a standing mark (FEAT.909):
containers, corpses, boards, fountains and other fixtures, loot and doors have none and show no words at rest.
`ThingOutlines` (`WorldHover.outlines`) alone lays both. The thing under the pointer is silhouetted, in every view; the
pill at the cursor says its words, so they are not drawn over it too (without a pill or card they are). While Alt is
held for 0.3 s (the `things` peek of `#peek reveal`, `Hud.THINGS_PEEK_AFTER`) every actionable thing of the room is silhouetted and shows its
words, the hovered one brighter; people and mobs are not. A lit thing also has a light fill
(`ThingOutlines.THING_FILL`), and a lit loot picture grows by `ThingOutlines.PICTURE_LIT` until it is let go: the
pointer on one picture grows that one, Alt grows all. A hovered person or mob has the rim only, and so has a mesh whose
material is cut out (`ThingOutlines.cut_out()`), which the fill would show as a solid card. The things are those a click acts on
(`ContainerView.drawn_things()`, the ground's pile and herbs, the door row's doors), so a hidden door not yet found
stays dark. It is painted again on events (contents, ground, corpses, the facts), nothing runs by the frame, and another
key with Alt (the Alt+W look ahead) takes it away, or keeps it from showing when it comes within the 0.3 s. A
prop's own overlay (ice, wet) is hidden by the silhouette while lit and comes back after; a door leaf rebuilt while
Alt is held is lit at the next change of the room's facts. The words are a corpse's name plate and the names under the ground's
pictures; other things have none over them. Each thing's colour is `WorldHover.color_for()`'s, one material per colour,
strength and fill (`WorldHover.rim()`).

### Input contexts and Escape

Contexts stack, top-most first: dialog, command line, text, global, play (`InputBindings.CONTEXTS`). `InputController._input()`
runs dialog and text bindings, global bindings, the play keypad keys and Tab ahead of the GUI, and every mouse binding
ahead of the view; the other play keys in `_unhandled_key_input()`. The keypad keys work while typing and with a menu
open. Escape is three Commands: `#dismiss` (Close dialog), `#leave` (Leave field; the draft stays) and `#back` (Play
escape: close the large map, free or retake the first-person pointer, then return the map camera and minimap to the
character). Ctrl+Shift+Esc opens the editor by default. The Settings menu and `#window keys` still work if
the player rebinds that shortcut.
FEAT.367 laid it out on the one bindings list: tabs Bindings, Aliases, Variables, Actions, Gags and Buttons, each a table
of what is in effect (`CommandEngine.effective_*()`) with its source (shipped, include:NAME, Core,
Character). Bindings are grouped by context (Play, While typing in a field, In a window, Everywhere); the fields under
the table edit the picked row, and its actions are New, Save, Unbind (an empty binding over what is under it), Press…
(the next key or click is the input) and Reset to built-in (`CommandEngine.reset_binding()`: the Core's and the
Character's own entry for that input taken away); Actions and Gags switch a labelled one on or off. Under the Bindings
table, `KeysFoot` explains how to change the defaults. Settings also offers reset and reload.
With the developer options off no file name, id or internal word shows in the room details, cards, link status ("Connected",
"Watching") or Graphics notes (FIX.454); the room card's Drawn/Missing lines stay. The Log leaves the "(auto: ...)" lines out unless asked;
the Transcript carries them (ADR 0565).

### Reverse search

`ReverseSearch.attach(field, lines, title)` gives any `LineEdit` a search over a list of lines, oldest first (`lines` is
asked at each start). It owns no key: `#edit search` (`text:Ctrl+R`) starts it in the field that has the caret or steps to an
older match, and a field without one ignores it. While it runs the field holds what is searched for, the matches stand over
the field (under it where there is no room), and Enter hands the field's own `text_submitted` the chosen line, so the owner's
code needs no change; with no match Enter does nothing. `take()` puts the line in the field (`taken` tells its index in the
list), and so does Tab in any field (`#complete` asks `ReverseSearch.accept()` first). `cancel()` and leaving the field give
back what was typed; an owner that puts text in the field or changes the list calls it first, as `ConsolePanel.propose()` and
a change of tab do. A hidden (`secret`) or read-only field never searches.
Escape closes it through `DialogStack`. `LineSearch` is the search without the screen: newest first, each line once, letter
case ignored. The command line is its first user, over the tab's 500 lines sent (`ConsolePanel.HISTORY_LINES`); there Up
with something typed starts it too (`start_matching()`: only where a line other than the one typed fits, else Up steps through the lines as on an
empty line). Down past the newest match leaves the search and keeps what is searched for in the field.

### Key hints

Play has no tooltips beyond the stat cards and zone hover. Each control's owner sets a hint (`KeyHints.set_hint()`): the
key bound now, what a click does, or both. Slot cells show their key in the corner and quick action buttons before their
words, so their hints give only the command. `hud.hints` draws the hints as bubbles only while Alt alone is held for
`hold_seconds` (Settings › Interface › Key hints: 1, 3, 5 s, always, never; saved as `hint_hold`).

One layout places every bubble of the HUD (`KeyHints.look_up()`, `KeyHints.Layout`), and runs only while the hints show. It
first collects the rectangles that must stay readable: hinted controls, labels, texts, buttons, tabs, fields, bars and
controls that draw themselves. A bubble that has a place keeps it while its control has not moved and the place is still
free, so what comes and goes in a fight moves only the bubbles it touches; those that keep their place are taken space
before any other is placed. Then, from the top left on, each other bubble takes the nearest free place over, beside or
under its control, or, where that would be further than `FAR`, the nearest free place on the screen. So no bubble can
cover another or a control's words, and one is left out only if no free place is left. A bubble that stands further
off has a thin line to its control.

A control whose words are not its whole rectangle says which are (`kept_clear() -> Array[Rect2]`, global). The log and
the transcript keep their newest three written lines clear, with their times (`PassingText`, `TimeGutter`); bubbles may
cover older lines. The large map and the opponent's marker over its figure (`TargetMarker`, which moves every frame)
give way to the hints. `hold_seconds` 0 (always) walks the HUD's controls five times a second, as no signal tells that
some control moved or changed its words; the layout itself runs again only when one did.

The layout is spread over frames: `lay_out()` does at most `TESTS_A_FRAME` rectangle tests a frame, and a frame that
walks the controls lays nothing out. The time is booked under `hud.key_hints.layout`; the hints do not ask `FrameBudget`
for a share, as a fight online can leave none. The bubbles show together when every one has its place, so none moves after
it is seen; until then the finished layout before it stays. Letting Alt go drops the layout under way, another window
size also hides the old bubbles at once, and a panel that opens is seen at the next walk, which starts again and keeps
the places still free. A layout starts again at most once and then runs to its end, as in a fight nearly every walk can
find a change; the walk after it sees what changed since. The finished layout is kept with what it was made from
(window, rectangles, sizes of the bubbles), and the next hold shows it at once if a walk finds the same. A bubble's size
takes every digit as a 0, so seconds that run change its words in place. A tool that takes a picture calls
`hud.hints.settle()` first.

The icons at the lower right (`SystemButtons`) have their name and the key bound now as their hint, or the name alone
where nothing is bound. (`tests/key_hints_smoke.gd`.)

## Dialogs and the dialog stack

In Give mode, click a carried stack to give it all or Shift-click to choose an amount. The modifier comes
from that click so an earlier movement key cannot change the amount.

`DialogStack` keeps the open dialogs in opening order; a dialog joins once with how it closes (`join(node, close,
is_open)`), and `raise()` moves one shown again to the top. Close dialog closes only the top-most. Joined by
`CommandRunner` (`join_known()` and its window openers): the Prompted field, the room Details window, the thing card,
the details dialog, the Log rule and Gag editors, Settings, the login, account, profile and offline screens, the
Log off dialog, Keys and aliases; by their owners: the inventory window, character sheet, skills list, trade
windows, loot dialog and Zone card. Popups use `Hud.add_popup()`. Dialogs use the bounds from
`Hud.full_dialog_region()` and `Hud.settings_region()` (ADR 0344). They keep the avatar, Room Info, Log,
open left panels, action bar and Stats visible. The minimap may be covered.
A window that narrows itself (`fit_room()`,
FIX.739) is fitted to it (`tests/window_fit_smoke.gd`, `tests/startup_in_game_smoke.gd`). Every window's ground is
`HudStyle.window_ground()`, the palette's `surface_window` (FEAT.232); Godot's base controls are themed in
`UiTheme.write()` (FEAT.233). Every window's head is `HudStyle.window_head()` (title 16, the one "×" in a 24 px
target; the sheet's head is its tab row with the shown page's actions), its buttons `HudStyle.window_button()` and its
foot `HudStyle.window_foot()` ([destructive] … [dismiss] [secondary] [Primary]; FEAT.234, FEAT.239,
docs/current/ui-style.md; `tests/window_frame_smoke.gd`). Pressable controls in play are 24x24 targets at least, room
rows 20 (FIX.452; `tests/hud_targets_smoke.gd`).

## Start screen, login and characters

`StartController` runs the start: phases `idle` (a test, `--profile=`, `--no-profile`), `choose`, `connecting`,
`in`, `offline_list`, `offline`.

1. `StartScreen` offers **Play online** and **Play offline**. The online transport is either the
   built-in core or a separate MMapper. Only the latter needs a local proxy.
   See [playing through a separate MMapper](../../Installing.md#play-through-a-separate-mmapper).
   While the shaders compile, Play online (and every other way to connect) waits: the window and one line in the text
   output say "The connection to MUME waits until the shaders are ready. It is made by itself.", and a text client on
   the client port gets that line once. Cancel, Play online in the menu again, or Play offline gives it up (ADR 0539).
   Where a map is loaded while already connected, a typed line is refused with the reason until the pass is over.
   The connection gate never holds offline play. The start window opens both Play buttons, Play offline too, only once loading
   and compiling are done (FIX.1262), so during a cold start's compile both stay greyed out.
2. `LoginDialog` appears while `MMapper.Session.State` carries `login`: the name, then the pass phrase masked. Each
   answer is sent only on Continue (the name) or Log in (the pass phrase), or Enter, one field at a time in a
   vertical form (FEAT.436), through `SessionController.send_login()` with `secret`, which bypasses the
   transcript, history and capture; the field and its undo history are wiped. There is no "Remember me" for now (the
   user, 2026-12-13, W2.1): the client never sends `MMapper.Session.RememberLogin`, and the pass phrase line says it is
   not shown, kept or logged. The pass phrase step shows the account's name in a badge, with Back (the link closes and
   the start window comes back), Use the terminal and Log in. The pass phrase field is labelled from MUME's prompt:
   "Account pass phrase" or "Character password". Escape or "Use the terminal" leaves it to the command line:
   `MapGate.terminal_login` brings up the transcript expanded with the command line focused, and a "Back to login form"
   chip at the top reopens the window; it ends with the login or once a character is in.
   Before a character is in, the backdrop takes every click (no room menu), and the top right holds only Sound,
   Settings and Quit; the status pills wait for the game. The start window is titled Indemma, with the proxy chosen
   (Separate MMapper or Built-in core) in a pill beside the title. With the Separate MMapper, Address and Port stand under the Proxy picker: the settings of Settings > Connection & Proxy (`update_connection_settings`), applied when the player commits a field, held while connecting, read only under `--mmapper=`; a failed look names the address.
3. `AccountScreen` is MUME's account menu while `game` is `menu`, `rented` or `quit`: rows from `MMapper.Account.Chars`,
   Play (`play <name>`), Info, sorts, Create character; it answers MUME's pager itself. Each row names the stored
   profile for that character; one with none gets a profile made first.
4. **Play offline** lists stored profiles (`OfflineScreen`): the character's name and Discovery, the
   selection's race, class, level and last play on a line under them, Create profile… at the list's head and [Back]
   [Play name] in the foot (FEAT.436); one is played in free travel, nothing sent anywhere.
5. A disconnect after logging in brings the start window back with the reason. Until a character is in the game
   (`game` "playing" or "void") the world is veiled and no HUD shows (`MapGate`), in every online run: a run with no
   start window (`--no-profile`, `--profile=`) that hears MMapper's session counts as logged in. Leaving the game
   clears the floating tells (they stay in the Log).
6. Idle too long, MUME pulls the character into the void (`game` "void", FEAT.195): the world and the HUD stay, the
   figure, the people and the things go, the room panel says "In the void" with "Idle too long. Any command brings
   you back.", the status pill "in the void". It is no free travel: the next command (a step too) goes to MUME and
   brings the character back where MMapper last placed it, until a Room.Info says otherwise; no look is sent. The
   room panel's away card (title and one line) is the one notice for every in-game away state; a link that is down
   has the start window's notice (`AwayWords`).
7. Game › Log off… (also under the system buttons' "…"; `LogOffController`)
   offers Rent at an inn, else Disconnect from MUME or Quit and drop equipment (confirmed twice). A rent that does
   not go through says why, and whether the character is or may still be in the game.

**The logo screen and the newcomer guide** (ADR 0209, FEAT.442). `MapGate`'s veil is the logo screen
(`LogoScreen`): until a character is in, it stands behind the start window, the login and the character select. The
guide (`Guide`, `src/runtime/hud/guide/`) stands on it. Its pages are data, `data/guide/pages.json`, in the order
there; every page has a picture under `assets/guide/` (drawn by `tools/guide_render.py` over the captures of `tools/guide_capture.gd`);
a page with its own lines too shows the picture left and the lines right in the walk, the picture alone in the slide show.
- **First start**: the guide walks every page in the data's order before the start window opens (`StartController`
  holds it until `walk_ended`); Next, Enter and the right arrow go on, Back and the left arrow go back. A page's settings
  (`settings`, a list) are the game's own: each it names registry entries (`choices`: a submenu's radio entries; `check`: one tick shown as two
  words; `tick`: one tick), shows what is chosen and writes through `MenuRegistry.run()`, at once. The data question
  page shows `DataProgramDialog`'s words, the Send and Examine table (`ShareTable`) and two more ticks, with Share nothing, Share everything and Share what I ticked, the same size and role, none focused; Enter, the
  arrows, Next and Back do nothing there; the answer goes through `FindsShare.set_shares()` and is asked once per
  install (an answered install's walk leaves it out). The page reached is kept (Settings section `guide`), so an
  interrupted walk resumes there. No guide opens in a start that restarts for its renderer (`MapExplorer.restarting`),
  nor in a test or tool run.
- **Later starts** (and after the walk): the slide show, in a column from the screen's left edge to the start window's
  (`Guide.beside`, measured each frame), in the HUD's plain face, larger and brighter than the walk's: least seen first, 12 s a
  page with a cross-fade, the arrows flip, the pointer over it pauses it; no settings, a dim "Change it in …" line with
  the registry path instead; never the data question.
- **Game › Guide…** opens the walk's form over the game, every page but the question, the dots clickable, Escape or
  Close leaves it. **Game › Proxy** holds the link choice (Separate MMapper or Built-in core, the words in `LinkChoice.KIND_WORDS`), the start window's Proxy
  line's twin through `StartController.choose_link()`; the guide's MMapper page writes it. **Settings › Interface › New
  characters start in** (High view, Third person, First person; High view as shipped; the user file's `view` section) is
  the view a profile with no view of its own starts in (`ProfilesController.restore_view_prefs()`, fact
  `view.new_character`); a new profile is made without one, so a new character starts there; the views page writes it.

`ProfileScreen` makes or edits a profile: its name, which is the character's name in MUME and the only one it has (fixed once made), sex, side, race and subrace
(`data/races.json`), class, the HUD portrait with the body drawn from it, and the Discovery section. The body stands on a 320x440 stage left of the fields
(160x220 where the room is narrow): a drag turns it, a row of buttons shows it standing, walking, sitting, resting, on
guard, striking and casting, and left alone for 20 s it steps through those poses by itself every 6 s; a new profile
imports its aliases and bindings from the built-in templates or another profile. Editing an existing profile shows its race, sex and side as fixed words, not
pickers; the store's edit (`ProfileStore.EDITABLE_FIELDS`) never changes them (the user, 2026-12-01). The form puts
identity and the body first, then Appearance (the HUD portrait: its arrows or a click choose it, and the body is the
portrait's own, from `assets/ui/avatars/index.json`, the one owner of which bodies a race and sex may wear), then
Discovery and what a new profile imports; Back/Cancel and Save stay in the foot under the scroll. The list keeps a list's width, the form a
workspace's (`fit_room()`). Deleting ("Move aside…") moves the folder to `.deleted/`.

## Room card, thing card and examine dialog

- **Room card** (`InfoBar`, [HUD v1 §4](../specs/hud-v1.md#4-room-information)): the name with symbols for the kind
  of place, the map's room number with copy and Details icons; the description as the name's tooltip, and in the
  flow when Settings › Interface › Room description is ticked; who is here and what lies here (`RoomList`, a row
  each, the name in its side's colour: warm for hostile, gold for a keeper, green for the player's own); exits as
  MUME writes them, doors in brackets while shut; the secret doors' names on their own line only; a keeper's
  verbs. The mark of an instance, a miniature or a legend's home says on hover which place it is by the layout's name,
  its rooms and storeys and how many of them the character has been in; with Discovery on only what was found
  (`DrawnPlace.about()`, MAPEDIT.1807). Ids, place coordinates and raw exit flags appear only in the Details window, and only with the developer
  switch on. A click on a row selects the figure as a click in the scene does (`InputController.select_figure()`); the row marked is the selection.
- **Modern room view** (the card's gear, off by default; `RoomRows`): the same card with MUME's lines read as syntax, in
  MUME's order (classic puts whoever fights you first). The name is bold in its side's colour; "is here", "is standing here"
  and the article go unsaid; then, each where MUME says it, the weapon in brackets, marks such as `glowing`, the mount
  ("on hungry warg"), the posture, `→` and whom it fights, and MUME's other words dim and unchanged. A line that does not
  hold the name stays whole. MUME's sentence is the row's tooltip, and holding Keypad 5 shows the classic lines. The word at the
  row's end is what a command takes ("2.soldier" or a label), left out where the name already says it. Left of the names: `!` for
  whoever fights you, a red dot for the target, a blue ring for the selection; "↓ 2 attacking you" counts those scrolled
  out of sight. Neighbours that read alike fold into one row with "×3"; never a player, a fighter, a rider or mount, a keeper, a
  labelled, selected or targeted one. A click on the fold is a click on its first; a click on the count unfolds. A mount
  ridden by another has its own row. A press within 0.4 s of another figure sliding under the pointer does nothing
  (`RoomList.SETTLE_MSEC`). The row under the pointer rims its figure in the world and lights its opponent's row. Things keep
  MUME's order too, with what a container is known to hold.
- **MUME's sentence and the fight**: `Room.Chars` can change `fighting` without a new `desc`, so `RoomRows.live_sentence()`
  puts the sentence's fight clause right before either view shows it.
- **An exit marked as a death trap** asks before a left click walks it: the second click within 3 s goes (`InfoBar.confirm_way()`).
- **Room details** (`RoomDetailsWindow`, the card's Details icon): the room's name as its title, then the description,
  the exits, who is here and the features and services, the other short fields in columns, the note and saved
  contents; with the developer switch on, the developer's part under its own fold, open to begin with, "Drawn here"
  (Drawn, Missing, Read, not drawn) in it and in the copies. The head: Pin room (Pinned while pinned)
  and one Copy menu (as text; as JSON with the developer switch on).
- **Thing card** (`ThingCard`): a small card beside one figure or thing with the hover card's lines (name and
  condition first), MUME's sentence after them, and its verbs as buttons: the first that may be pressed alone on the
  top row as the primary (`lead_verb()`), the rest in rows under it, the marks last. A left click on a thing, a container or a corpse opens it; a figure has the details
  dialog instead (`#card WORD` still shows a figure's card). It closes on a second click, a click elsewhere, Escape, the camera moving, the subject
  leaving, the room changing or a fight starting. A mount the player leads (a bound `mount` follower of
  `MMapper.Char.Followers`, never the ridden one) has Abandon (`abandon`); a player who follows has "Abandon NAME"
  (`drop name`, from `FollowersState.bond_offers()` only while the name is among `players`); both are asked of the action
  model as `abandon`.
- **Own card** (`OwnCard`): a left click on the player's own figure in the world (not in first person, not with Space
  held, never where another figure or a heap's picture is under the pointer) opens a card with two buttons by the
  present position: standing, Sleep and Rest; resting or sitting, Sleep and Stand; asleep, Wake and Stand (`wake`, then
  `stand`); riding, Dismount. The buttons change while it is up. It closes on a second click, a click elsewhere, Escape,
  the camera moving, the room changing or a fight. The words and commands are `AvatarState.card_choices()` and
  `posture_commands()`, which the avatar's menu at the state word (`UnitFrame`, with Sit besides) reads too.
- **One list of verbs** (`SubjectVerbs`): `figure()`, `thing()`, `container()`, `keeper()`, `mount()` give entries
  shown by the card, the details dialog and the room menu alike. A keeper's role verbs (Trade, Practise, Rent) come
  first; Rent asks the inn's price, then becomes "Rent now" with a 0.4 s guard (`ThingCard.ARM_GUARD`). Role verbs are
  off with the reason while trading is refused (`TradeState.refusal()`).
  Verbs from MUME's help only (docs/references/mume-object-commands-audit.md): what changes the world for good
  (Drag and Bury a corpse, Empty a movable container) is marked `late`, last and on a row of its own; the room menu lists
  at most `SubjectVerbs.MENU_GETS` Gets of a looked-into container.
  A figure offers Nod; a creature that is neither the player's follower nor mount offers Follow (Stop following for the
  one followed) by its target word.
  When someone beckons the player (`MMapper.Room.Social`), the quick actions offer "Follow <name>" while they are in the
  room and not followed (row `calm.beckon` of `data/ui/smart_panel.json`); the beckon is over once followed or once they leave.
- **Props that are things** (`FixtureTies`): a listed fixture (a well, a rack, a lever, a board) whose line drew
  a prop (its evidence names the line, whole or quoted) is that prop: a left click opens its card, the room menu has its verbs.
- **Details dialog** (`ExaminePopup`): a left click on a figure, or on its row of the room card, sends `examine` and opens it beside the room card:
  the name, the condition and its health bar, what is known from `data/mobs/mobs.json`, then the description (not the room's line for the figure,
  which the room card shows), the equipment (list or view-only Equipment doll); the figure's verbs including Consider and Give in
  a column beside (under it where the region is narrow), the marks in a foot row.
- **Hover card** (`HoverCard`) and the item card (`ItemTooltip`) are the only hover texts in play.

## Inventory and equipment doll

`Inventory` (I, Character › Inventory, the Inventory system button) owns the window; `InventoryWindow` draws the
Equipment doll left, the carried items and each container right, and the Room drawer (ground and people) beside
them. Under the carried items the ground takes a third of the height until the player moves the divider; that place is
kept in `user://inventory_ui.cfg`. A drag becomes the MUME command it means: onto a slot `wear`/`wield`/`hold`, off one `remove`, into a
container `put`, out of one `get`, onto the drop area `drop`; a drag of a two-mode weapon onto both Hands is
`wield X 2`. `InventoryModel` keeps the state: `MMapper.Char` listings (`src/runtime/session/char_items.gd`) replace it
whole, and between them a gain stands first, as MUME lists it; what a carried thing is called in a command is
`CharItems.carried_word()`'s answer ([What is carried, and its words](session-and-protocol.md#transcript-filter-and-quiet-reads)). `inventory_operations.gd` serializes moves and advances them only on bridge outcomes. Nothing is forbidden in
advance: MUME's Refusal is shown. The window sends only while this client drives, its own reads wait out a fight
and password entry, and the letters do not walk while it is open (the keypad and the keys bound to `#window` still work). `EquipmentDoll` is the
player's own 3D body turned 25° with a slot per wear place and two Hands (R, L); the same module shows an examined
figure's equipment, view only.

## Smart panel and quick actions

`SmartPanel` ranks the actions offered from `data/ui/smart_panel.json` (`ActionModel.ranked()`), sends at most one
command per press through the very function the matching button calls, and follows that command (below). `QuickStrip`
shows its main action and two alternatives as three cells under the minimap while Settings › Interface › Quick
actions is ticked (off as shipped, `quick_strip` false): its one face. A right click on a cell, the fight line's Flee
and Rescue or the order row's Assist arms an action not possible yet; a second one on the cell takes it back. A
blocked press is said by `ActionNotice` above the action block.
That line, just above the bottom bars, also shows the client's status words (`ui.tell()`, `#status`) for
`ActionNotice.STATUS_SECONDS` in the plain text colour, with or without a game connected; a block's reason shows only in
play.

## A button follows its own command

FEAT.719, [ADR 0520](../adr/0520-one-queue-to-mume-owned-by-the-core-an-answer-is-matched-by-its-words.md). The core's one queue decides what became of a line and says it in `MMapper.Command.State`
([session and protocol](session-and-protocol.md#the-state-of-a-command)); the HUD only reads it. No HUD script keeps a list of what it waits for, nor a clock for
it: `tests/architecture_smoke.gd` counts such lists as `awaited_answers`.

- **The press.** `CommandPress.during(sender)` collects the lines that go out while `sender` runs and holds their states.
  `CommandButton.send(control, sender)` makes the press and joins it to the control; `CommandButton.awaits(control)` asks.
- **While it waits** the pressed button alone is dimmed (`HudStyle.HELD_ALPHA`), with a gold line along its foot, and takes no
  second press. Hit, the skill buttons, the doors, a card's verbs, Look and Flee (`Look.LIGHT`) show the line only, and every
  press goes. Steps, flee and typed lines are never held.
- **How it ended** is one mark (`CommandMark`): a green check in a filled disc, MUME did it; a red cross in a filled disc, MUME
  said no; a grey cross in an open ring, the command never left; a gold question mark in an open ring, it left and no clear
  answer came. On a button it stands at the corner for three seconds; a light press gets one only when it failed. A command
  answered only by its place in the order frees the button without a mark or words.
- **The words** stand beside the action in a window (`ActionReceipt`, the mark before them). A button on a bar has no room for
  words: a refusal and an unclear end are said on the line above the bars and under System. So is any end of a command
  whose window was closed meanwhile.
- **Unclear** is never called failed. A late answer from the core changes it to done or refused, and the button and
  the words follow. After an unclear purchase the shop's Buy reads "Buy again", with "This may buy a second one."; buying more
  than one piece asks once.
- **A window's foot.** `WindowShell.send(button, sender)` is the press of the People, Journal, Field and reader windows:
  Refresh, Track room, the scouts, the locates and the buttons in their rows. Only the button pressed waits; a list the
  window reads of itself holds none. A failed end stands in the foot in place of the window's own words until the next
  press or tab. A question held behind another one (`DialogQueries`) keeps its button waiting; one that never
  leaves ends as "Not sent". Refresh skills follows the reply of its own quiet read, Refresh trophies its request to MMapper.
- **Labels and loot.** No second label goes while the first waits (`TargetState.label_waiting()`). After a take the
  floor is looked at again when the take has ended, not a fixed time after the press.
- **The account menu** is the exception: the core lists none of its lines, so `HudStyle.account_menu_wait()` gives its
  Refresh back after 8 s where the list does not come.
- **Free at once.** A line the core never lists (before the game, while typing is hidden) holds nothing. A link that
  drops ends every wait as unclear.

## Lower right: effects, modes and figures

The effects are split by the place table ([ADR 0191](../adr/0191-effects-split-troubles-in-a-right-edge-column-that-grows-upward-good-e.md)):
the good ones (spells, boons, states of being) stand in the row under the portrait (`CharacterEffects`; a click casts
a good spell again), the troubles in a column up the right edge above the Stats header (`EffectsStrip`): one a row, its
icon at the edge and, for the important ones (the table's `word`, `MessagePlaces`), its word left of it; a new trouble
comes in bright at the column's foot and the rows over it move up; past the room under the minimap the oldest fold
into a "+N" at the top. The minimap's resize limit leaves space for at least one row. The icons are the generated
pictures, an item's picture (`HudIcons.effect_picture()`), or a lettered mark where none exists yet, in the row and the
column alike. An effect whose start was seen also stands as a row over the troubles
([ADR 0609](../adr/0609-effects-with-a-known-start-also-stand-as-timed-rows-in-the-lower-right.md)): icon, and the time since its last start or
renewal against its usual time ("2:10 / 26:00"; only the time where no length is known). A trouble's row has the same
time. The sooner one ends the nearer the foot. Short of room these rows give way first, the one
with most time left before the others. Every icon's hover gives its name and a line of what it is (`data/ui/affects.json`, its `default` for a
name not listed). `EffectBubbles` says which live flag is on: for hunger and thirst MUME's own lines first, then the
player's own group member where it changed later; for the rest the group member, then `Char.Vitals`; last a `stat`
younger than `StatsBar.STALE`. The wounds are MMapper's list alone (`CharAffects`), never the last `stat`'s copy, so an
icon goes when that list drops the wound. Spells that
last are kept in place, struck through when faded; the troubles are ringed, in warm. A ring drains round an icon where a length is known (ADR 0184): this character's own measured lengths as a solid ring, else the community table's cited one dimmed and dashed ("~ community-observed"), none where the sources disagree or only `stat` listed it; MUME's renew line starts it again, and past its time a "!" stands until the line comes. An effect's tooltip and card (`CharAffects.tooltip_of`) say its name, what it does, the community's usual time and this character's own average, how long it has been on in all, when it was last renewed (the row and the ring count from there) ("its start was not seen" where MUME only listed it), and then about how long it has left, from the ring's own clock; both count on while open. A click on a trouble opens its card; a click on a good
spell in the portrait row casts it, asked of the action model first. `EffectNotices` is the change stream, over the
troubles' column (lying over its top rows where the column is full: the column never gives up rows for it), and a
critical moment goes to the alert beside the frame instead
([HUD v1 §8](../specs/hud-v1.md#8-effects-and-notices)). `StatsBar` shows OB, DB, PB from the last `stat`, `info` or
`score`, fading with age; a click sends `stat`; each figure's tooltip is its long name and age ("Offensive bonus ·
from stat, 2 min ago"). `ModeBadges` (bare words) sets mood, spellcasting effort and alertness. A click never flips a
cell: it waits for the end of its own command (below). `SystemButtons` are 16 px line glyphs (`assets/ui/icons/system`) in framed 24 px squares, each with its name and
key as its tooltip, or why it is off ("No shop in this room").

Directly below the variables, the settings row shows alertness only when known and different from normal,
followed by mood and spellcasting effort. The purse stays at the right below the XP and TP bars.

A small gold amount to the left of the purse shows the latest XP gain. Gains arriving within half a second of each
other add up. The number holds for two seconds and fades over three. Its space stays reserved while empty. The
first XP reading on login, reconnect or switching characters sets the baseline. This uses incoming vitals alone.

The stat peek (FEAT.479, `StatPeek`, Peeks' row `stat`): Keypad Enter held (`#peek stat`, also while typing; the main
Enter still sends the line) or the figures held asks `stat` once, through the figures' one sender (quietly where
MMapper has the quiet command, so the answer stays out of the Transcript), and the corner shows MUME's stat text in
place of its rows, each effect line with the effects column's icon at its left. It stays at least 3 s, goes on the
release, and at most after 8 s (also for a typed `#peek stat`, which has no key to let go of). The rows are hidden as
one holder and come back where they stood.

### Spell timers

Hold keypad Enter for the stat text with estimated time left beside each timed effect. Use `#peek timers` for
a local view without a command to MUME. It also shows stored spells, blind targets, elapsed charm time
and sanctuary on group members. A timer starts only on evidence of the effect. A late snapshot can show
an active effect with unknown time. The group's S badge carries an estimate when there is room.

A dashed ring under the avatar bars uses community timing. A solid ring uses the character's own observations.
The final thirty seconds use the warning colour. A dot after that or an overdue estimate means the usual time
has passed. MUME's removal or renewal message decides what happens next. Timers never cast spells.

## Discovery mode

With Discovery mode on, every map draws only what the profile's character has entered (`DiscoveryPolicy`):
`mapped(id)` for rooms entered, `drawn(id)` adds the rooms seen ahead in first person (never saved), `exits()` hides
secret exits not found, `space_drawn()` shows a local space once its way in is known. With it off every answer is
the whole map; knowledge keeps growing either way.

`DiscoveryController.note_visit()` keeps the evidence rules: a visit is `live` only when MMapper puts the body in the
room a GMCP `Room.Info` named while connected; the explorer's own step by a known way is `offline`; relocations,
searches and `_map goto` record nothing. That `Room.Info` is MUME's word about the connection, not the profile: a
profile taken up after it (the character's own, at login) counts the room the body stands in. A secret door is found when MUME shows it open in the body's room or the
character walks through it. A door's word in a command (`$map.door.<dir>`, `$map.door`, the door row, the order row, Tab
completion) follows the option "Door commands use the door's name for" (`door_names`): *Doors I have found* names a secret door once
found, *Never, always 'exit'* puts `exit` for every door; with the mode off the map's name stands, secret doors too.

The switch is the profile's `mode` ("explorer" for on), set in Settings › Gameplay & Discovery, the minimap's Map › Discovery
mode or at creation. Every switch, by a click, the profile dialog or another profile being taken up, shows one notice
(`Hud.mode_notice`, an `UnreadBanner`): on or off, what the map shows, the reason, and one button that restores the
mode from before for the same profile. No switch, no notice; the first profile taken up away from the game is not a
switch.

`DiscoveryOptions` keeps per-profile options under `prefs.discovery`: `deathtraps` (on),
`minimap` (`off`, `discovered`, `everything`), `secrets_early` (off), `signs_early` (off), `door_names` (`found`,
`never`; found). While on, the overlay and
geometry editors' commands stay closed. MMapper's own window and commands still show the whole map. The Zone found
notice is shown in Discovery mode only.

## Profiles and saved settings

`ProfileStore` (`user://profiles/`): `index.json` (`schema`, `last`, `profiles`), per profile `profile.json` (name,
sex, side, race, subrace, class, body, `mode`, the MUME character, what sessions reported, `prefs`, `slots`), `knowledge.json` (`ProfileKnowledge`: rooms visited with `live`/`offline`, secrets, exits used) and,
until migrated, an old `keys.json`. Files are written beside themselves and renamed; a script run never writes the real
profiles (`touches_users_profiles()`).

Settings are kept by one store, `Settings` (`src/runtime/app/settings.gd`, facts row `settings.store`): a registry of
sections, each registered once in `ExplorerRoot.register_settings()` with its scope and its owner's `to`/`from`. Scope
`user` is `user://map-loader.json` (`Settings.USER_FILE`), read once at the start and written whole by `IoQueue` at
every `Settings.save()`; its keys sit flat at the top level, and a key no section names survives a save. Scope
`character` is the played profile's `prefs` (the room's Autoresize, Spiders as ladybirds, the view mode and camera
poses), written through `ProfileStore` when they changed. A new setting goes in its owner's section; no other file
names the user file or writes it (`tests/test_settings_store.py`). The command history is
`user://command-history.json`, without lines typed while MUME had echo off.

## Contracts

1. `InputBindings.refusal()` refuses a binding at lay-out and at `#bind`: a mouse Binding outside the Play context, and
   a camera drag with no mouse button (`tests/client_bindings_smoke.gd`).
2. No key that types a character is bound in the line, text or global context (`InputBindings.refusal()`).
3. A key never acts twice: menus show keys in labels, not accelerators (`EdgeMenu`).
4. Every menu entry is registered in `MenuRegistry` by its owner; `tests/menu_smoke.gd` holds the tree.
5. The developer's keys are dead while the developer switch is off (`InputBindings.developer`, `MenuRegistry.set_developer()`).
6. Escape closes only the top-most dialog (`DialogStack`); Ctrl+Shift+Esc can be rebound (`KeysDialog`).
7. A pass phrase never reaches the transcript, history or capture (`LoginDialog`, `SessionController.send_login()`).
8. A button and its key share one implementation: the key runs a command, and the command calls the control's own
   function (`#slot N` presses the cell, `#assist` the fight bar's `press_assist`).
11. Every input is a binding to a command; no key table, `#do` or `add_action` (`tests/test_no_key_table.py`, ratchet 0).
9. Discovery mode hides every trace of an unentered room (`DiscoveryPolicy`); a door's word in a command follows the
   Discovery setting through `MapDoorWord` alone (`tests/map_doors_smoke.gd`).
10. Nothing is sent without the player's press or the player's own `#action` (ADR 0156: an action of the player's rules
    may send when a line matches; keeping within MUME's rules is the player's call; a shipped action only shows);
    refusals come from MUME, not from client prediction (`Inventory`, `ActionModel` blocks only by its rules and says why).

## How to verify

Fast tier (`tests/tiers.txt`, run by `tools/verifier.sh` and gates): `client_bindings_smoke`,
`key_hints_smoke`, `fight_keys_smoke`, `menu_smoke`, `settings_window_smoke`, `discovery_options_smoke`,
`start_screen_smoke`, `login_dialog_smoke`, `remember_login_smoke`, `offline_start_smoke`, `account_profiles_smoke`,
`account_screen_smoke`, `disconnect_start_smoke`, `log_off_smoke`, `profile_creation_smoke`, `room_card_smoke`,
`thing_card_smoke`, `keeper_card_smoke`, `smart_panel_smoke`, `quick_strip_smoke`, `status_line_smoke`,
`effects_strip_smoke`, `group_frames_smoke`, `unit_frame_smoke`, `hud_round3_smoke`, `hud_resize_smoke`,
`inventory_model_smoke`, `inventory_operations_smoke`, `inventory_visual_smoke`, `inventory_actions_smoke`,
`equipment_doll_smoke`, `client_actions_smoke`, `line_fates_smoke`. Map tier (unlisted): `input_routing_smoke`, `command_engine_smoke`, `key_presses_smoke`,
`alias_buttons_smoke`, `slot_bindings_smoke`, `slot_switch_smoke`, `input_layer_smoke`, `hud_smoke`, `discovery_smoke`, `profiles_smoke`,
`inventory_smoke`. Run one with `tools/quick_gate.sh name_smoke`. Off-screen pictures: `tools/hud_capture.gd`,
`tools/room_card_capture.gd`, `tools/thing_card_capture.gd`, `tools/status_line_capture.gd`,
`tools/login_capture.gd`, `tools/quick_actions_capture.gd`.

## History

`git show docs-archive-d6:docs/<old>.md` for each absorbed doc: ux-design, menu-and-keys,
controls-research, hud-layout-resize, hud-theme-proposal, room-card, start-screen-design, login-dialog,
login-and-wizards, dialogs-handover, inventory, explorer-mode.
