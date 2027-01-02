---
status: current
checked: 2026-12-21
---
# Session and protocol

How the client talks to MUME through the built-in core or a separate MMapper and what it makes of what comes back: the link and its packages, the
Transcript, the Log and the Line rules on it, the fight's events and how the figures play them, the group and the
followers, the client's own reads, the keepers' windows, and the rules that decide what a press may send.

Terms are those of [CONTEXT.md](../../CONTEXT.md) (Transcript, Log, Line rule, Gag, Gag list, Highlight, Stub, Info
sheet, Refusal, Command, Client command). The wire contract is
[the MMapper frontend protocol spec](../specs/mmapper_frontend_protocol_spec.md); this page links its sections and does
not copy them. See ADRs [0213](../adr/0213-one-line-engine-recognise-the-player-s-rules-destinations.md) and [0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md) for line processing and client syntax.

## File map

| Path | Role |
|---|---|
| `src/runtime/session/mume_link.gd`, `protocol.gd` | `MumeLink`: the parse, handshake, dispatch, the signals; `Protocol`: every package name |
| `src/runtime/session/link_transport.gd`, `websocket_transport.gd`, `core_transport.gd`, `link_choice.gd` | The link's two transports (ADR 0170): the WebSocket to a separate MMapper, or MMapper's core in the game (`MumeCoreGodot`, `native/mumecore_godot/`) with its own TLS socket to MUME; `LinkChoice` picks one at start |
| `src/runtime/session/xml_stream.gd`, `mmapper_probe.gd` | `XmlStream`: MUME's markup by category; `MmapperProbe`: does MMapper listen |
| `src/runtime/session/transcript_filter.gd`, `quiet_read.gd`, `known_skills.gd`, `char_level_request.gd` | Descriptions left out of the Transcript; the client's own reads (`prac`, level) |
| `src/runtime/session/important_log.gd`, `auto_commands.gd` | MMapper's ranked Log lines and rules; the Log line for each command the client sends itself |
| `src/runtime/session/line_fates.gd`, `src/runtime/session/gags/` | `LineFates` (the client's side of indemma-libs' `LineEngine`), `HighlightStyle`, `HighlightPulse` |
| `native/mumecore_godot/src/line_engine_node.*` | `LineEngineNode`, the GDExtension class over `mumeproto::LineEngine` (FEAT.456) |
| `src/runtime/session/combat_feed.gd` | `CombatFeed`: `MMapper.Combat.Event` routed to typed signals |
| `src/runtime/world/combat_director.gd` | `CombatDirector`: the fight on the figures; helpers `combat_blows.gd`, `combat_states.gd`, `combat_group.gd`, `combat_targets.gd` (the nameplates' labels), `combat_tethers.gd`, `combat_camera.gd`, `cast_ring.gd`; `TargetState` (`target_state.gd`, `combat.targets`) owns the pick (`selected`, `own_pick`, `lost`), the opponent and the target's words, and is what the HUD binds instead of the director (lint `hud_director`: 0) |
| `src/runtime/session/group_state.gd`, `followers_state.gd`, `src/runtime/hud/order_bar.gd`, `group_calls.gd` | The group from GMCP; followers as one list; their orders (keys: plain `order $follower ...` bindings); the calls |
| `src/runtime/features/collector.gd`, `examine_capture.gd`, `exit_database.gd`, `item_database.gd` | The collector, the shared reply capture, the exit and item stores |
| `src/runtime/session/social_matcher.gd`, `social_feed.gd`, `social_director.gd`, `src/runtime/bodies/social_billboard.gd` | Socials: the package, who and at whom, the stamp |
| `src/runtime/session/trade_state.gd`, `src/hud/trade_window*.gd`, `shop_window.gd`, `guild_window.gd`, `inn_dialog.gd`, `trophies_window.gd`, `skills_window.gd` | Trade requests and MMapper's answers; the keepers' windows |
| `src/runtime/session/action_model.gd`, `action_facts.gd`, `fight_sides.gd`, `door_state.gd`, `place_actions.gd` | The action rules, their facts, who is on which side, the doors' states, place actions |
| `src/runtime/hud/live_capture.gd`, `tools/capture_review.py` | Capture mode and its reader |
| `src/runtime/session/item_stats.gd`, `tools/import_item_stats.py`, `merge_mumedb.py`, `mob_sides.py` | Item numbers for the card and their importers; the mobs' sides |
| `data/ui/action_rules.json`, `smart_panel.json`, `name_sides.json`, `group_calls.json`, `capture_wishlist.json` | Rules, quick-action ranking, words that tell a side, calls, the wishlist |
| `data/place_actions.json`, `data/socials/socials.json`, `data/socials/glyphs.json` | Shipped place actions; MUME's 148 socials; their OpenMoji glyphs |
| `data/world/exits.json`, `data/items/items.json`, `data/items/item_stats.json` | Collector output as reviewed into main (exits, items; read-only to the client, ADR 0175); players' item numbers |
| `user://play/rooms.json` | The rooms whose name, description, area or terrain MUME gives otherwise than the loaded map (`ChangedRooms`, FEAT.867): only what differs, by server id; accents, typographic marks, white space and line breaks are no difference, a room seen without name or description is not compared, and exits are only kept for a room the map lacks. Only with the player's consent; sent as `rooms` updates, reviewed by `tools/finds.py updates` into the map seed |
| `user://play/items.json`, `exits.json`, `mobs.json` | What this install learned in play, over the shipped files; each saved entry goes as an `update` record in the data program (FEAT.417). Of a creature only the examine (its description, and the equipment lines apart; `CreatureWords`), the hand's `model` and, of what was seen, `keeper` are sent, and only when one changes: equipment as first learned, without its wear words, and a description that differs only in line breaks or spacing is no change; names, room lines, rooms and labels stay here, and flags are not recorded |
| `user://unknown_rooms.json` | The rooms MUME named by id that the loaded map did not hold when met in play (id, name, first day); it stays on this machine, is never sent, and is a history: a row stays after a later map gains the room |
| `user://play/players.json` | The race of each player MUME has given one for (a title that is the race or house name, alone or followed by one of MUME's default level words such as `Adventurer` or `Warden`, in the room line, a `who` or an `examine` answer, or the race of a `whois` answer) and which of these said it (`whois` outranks `examine`, which outranks a title), by name, so that the player keeps a body of that race after a restart; it stays on this machine and is never sent |
| `user://play/looks.json` | The avatar each player introduced themselves with (FEAT.866): "Introduce myself" in the Group window sends one group tell, `My pleasure! A dwarf at your service. [dwarf warrior female 01]`, only when the player clicks it; Indemma reads that line from any group member and draws their portrait and body so (`PlayerLooks`), unless the race known of that player cannot have the avatar; what was heard stays on this machine and is never sent |
| `*-state.json`, `place_actions.json`, `action_reports.log`, `captures/` | The player's rules, layers, reports and captures |

## The MUME link

MMapper keeps the MUME connection, telnet, GMCP and parsing; the map is Indemma's own (ADR 0169), and `MumeLink` is
not a MUD client. Each package is
`Package.Name <optional json>`. On open it sends
`Core.Hello` and `Core.Supports.Set` (`MODULES`), and MMapper replays its state, so a late attach waits for nothing.

**The edge (ADR 0223).** Every package, from either transport, passes the link's one decoder (`ProtocolDecoder`, at
`MumeLink.receive_package`) before any reader sees it: its name must be known (a `Protocol` constant, or a package of
MMapper's own table `data/protocol/protocol_vocab.json`, so a package MMapper adds goes through once the table has
it), its body at most `LinkLimits.MAX_MESSAGE_BYTES`, valid JSON, at most `MAX_DEPTH` deep, and of the package's shape
(`ProtocolDecoder.SHAPES`: the top value's type, the types of the fields readers read, a list's entries; a null in such
a field is taken out, so `.get(field, default)` gives the default; a field marked `COLOURLESS` loses its colour codes
here, so no reader strips them: the speaker and words of `MMapper.Comm.Group`, the talker and destination of
`Comm.Channel.Text`, whose text keeps them because Communications shows it in MUME's colours). Anything else is dropped
and counted by kind
(`link.decoder.drops`; unknown names by name too, bounded), with one warning per kind and then at most one every 30 s.
The router and `GmcpValues` keep entries for known names only. Both transports hand the readers at most
`LinkLimits.PACKAGES_PER_FRAME` packages and `BYTES_PER_FRAME` bytes a frame (at least one), the rest in order next
frame: the WebSocket leaves them in Godot's bounded socket buffer (lossless; a full buffer holds MMapper back), the
core in its link thread's queue, reading MUME at most `MUD_BYTES_PER_READ` a read and nothing while more than `QUEUE_LOW` wait;
over `QUEUE_CAP` the oldest packages not in `LinkLimits.ESSENTIAL` (the state packages MMapper replays) are dropped
and counted. Every number lives in `LinkLimits` (src/runtime/session/link_limits.gd), with the reason for each.

### Two transports

One link, two ways to MMapper's packages (ADR 0170; `LinkTransport`). The parse, the handshake, the dispatch, `state`,
`role` and the signals are `MumeLink`'s alone, so the router, the readers and the HUD cannot tell which runs
(tests/link_transports_smoke.gd feeds both the same frames and compares what they tell).

| Transport | What | Started by | Log in connects to |
|---|---|---|---|
| `WebSocketTransport` (`websocket`) | a WebSocket to a separate MMapper (or the standalone `mmapper-core`); the web export's only one | `./run.sh` (the default) | `--mmapper=ws://host:port`, `ws://127.0.0.1:4243` by default; the start window probes that port first |
| `CoreTransport` (`embedded`) | MMapper's core library in process (the `MumeCoreGodot` GDExtension, native/README.md "The MMapper core") with its own StreamPeerTCP/StreamPeerTLS to MUME, both on the link's own thread (`LinkThread`, PERF.90: bytes in, `tick` on a `SessionClock`, bytes out, the close request, the packages queued with their arrival time); the frame only drains that queue | `./run_core.sh`, or `./run.sh -- --link=embedded` | MUME at `--mume-host=` (`mume.org`), `--mume-port=` (4242), TLS unless `--mume-insecure` (MMapper's defaults: TLS required) |

- **Delay** (PERF.64, ADR 0298 decision 7: the client adds at most 33 ms to either path, the aim none). A command is
  handed to MMapper in the call that sends it: `CoreTransport.send()` hands it to the link thread, which writes the
  core's bytes to MUME's socket within a millisecond whatever the frame does, the WebSocket sends its frame at once, and both sockets run without
  Nagle's delay, as MMapper's own socket to MUME does. Output is drained once a frame as the frame begins
  (`SceneTree.process_frame`, before any node runs; `link.heartbeat`, ADR 0313), and its readers set the Log, the room and the
  bars in that call. When the player's position came with it, the frame is drawn twice: `EarlyPicture`
  (`src/runtime/app/early_picture.gd`, PERF.307), the first node of the frame, draws the text and the room at once
  (`RenderingServer.force_draw`), and the world then does the step's work for the picture at the frame's end: `Navigator.take_room` changes the
  body's room, the room card and the minimap in the call that reads the position, and leaves `step_in_world` (the rooms, the light, the land,
  the walking figure) as the first job of `LateWork` (ADR 0611). Without a
  position the text is drawn with its frame, and not twice either while the world is loading or the window is not drawn. What the room's people look like is late (`LateWork`,
  `link.late_drawing`, PERF.307): `RoomChars` changes at once and its `occupant_*` signals with it, for whoever keeps state;
  its `late_*` signals, the people's places and the things on the floor run right after the early picture, or at the start of the next frame where there was none, in MUME's order,
  for whoever draws. A room left again before that is never drawn. Reading `RoomOccupants.views` earlier, as a blow or a
  click does, brings the queue up to date first (`LateWork.forced` counts it), except in the rest of the frame that showed
  the text. Outside the frame's own drain (offline moves, `OfflineLink.feed`) everything runs at once. The minute line's `heartbeat_gap_worst_ms` is
  the longest gap between two drains. `DelayMeter`
  (`src/runtime/core/delay_meter.gd`, held by the shared `FrameBudget`) times both ends inside the user's machine. **Button to wire**: from the last time the game
  looked for input before the press (Godot gives a press no time stamp, so this is the most it can have been) to the command's bytes
  written to MUME's socket, stamped by the link's thread (`Told.SENT`); the WebSocket ends it as `CommandSink`'s send returns.
  The game looks for input up to three times a frame (`KeyLook`, `src/runtime/core/key_look.gd`, PERF.307): the engine as the frame begins,
  again right after the early picture and as the last node's work ends, so a key pressed during a long frame's world work leaves before
  that frame is drawn. A key found there runs its action in that call, as one found by the engine does. Only on X11 (XWayland too)
  does the game look again; elsewhere `DisplayServer.process_events()` can hold the frame (Godot 4.7.2). On native Wayland, where the
  engine imitates VSync itself (VSync on, and Compatibility or a desktop without the fifo protocol), it waits up to 1 s for the
  compositor's next frame, which cannot come before this one is drawn. On Windows and macOS it keeps control while the window is dragged
  or resized, and the engine draws during that only outside its own iteration.
  **MUME's bytes to screen**: from the link thread's read of the socket, before the core parses (the package's hand-in, on the
  WebSocket), to `RenderingServer.frame_post_draw`, for anything read, the first text and the first position apart (`show_*`,
  `text_*`, `room_*`). The last 512 samples' median, 95th and worst go into the minute line of `user://logs/frames.jsonl` and
  the perf tour's line; a 95th over 33 ms, or a send that left a frame after its input, prints a `WARNING` line and fails
  nothing. Not in the figures: the display's own refresh after the draw, up to a millisecond before the link's thread looks at
  the socket, and what a separate MMapper holds inside itself.
- **Choosing** (`LinkChoice`, once at start): the user argument `--link=embedded|websocket` (after `--`), else the
  setting `"link"` in `user://map-loader.json` (kept as written, never set by the flag), else `websocket`. The web
  export always takes the WebSocket. One start-log line says which and why, e.g.
  `link: embedded, to the embedded MMapper core, MUME at mume.org:4242 (TLS) (--link=embedded)`.
- **Library missing**: an embedded link asked for stays embedded and never falls back; the start-log line adds
  `it cannot connect: the embedded core is not there: ...`, the start window says "MMapper core missing", and Log in
  leaves the link disconnected with the reason. `run_core.sh` refuses to start without `native/bin/libmumecore_godot.so`.
- **The embedded link's life**: Log in makes the core (once a process), subscribes (link "connected") and connects to
  MUME; MMapper.Session.State's `upstream` tells MUME's connection as on the WebSocket. MUME closing or failing is told
  to the core (`disconnected()` / `connection_failed()`), its last packages are delivered, and the link goes
  "disconnected" with the reason; the start window comes back and Log in (or Game > Play online) opens it again on the
  same core, which connects afresh. The core's close request (`take_close_request()`) ends the stream the same way.
- **What the client keeps now that MMapper keeps nothing** (MMapper's CORE-BACKEND.md, "What Indemma has to take over"):
  the player's Log rules are the client's own now (`#level`, `#gag`, `#mark`, `#reaction` in the layer files, the line
  engine; `MMapper.Log.{SetRule,DeleteRule,Explain}` are not sent, and Rules, Explained and RuleSaved are read and dropped);
  `user://log-rules.json` was moved once into `#level` lines in the Core file (`RulesMigration.migrate_log_rules`, marker
  `rules-migrated-feat456-levels`, the file kept as `.bak`, a report beside it of the rules a level cannot say: a condition, the
  screen route, a regular expression, a switched off shipped rule). A separate MMapper keeps its own Log rules for its own
  GUI. The remembered login stays MMapper's: a separate MMapper saves it as its auto-login (its
  settings and the system keychain); the embedded core keeps it in memory while it runs: the embedded core lives as
  long as the game, so a reconnect in one run logs in by itself and the next start asks again; the client writes no
  pass phrase anywhere.

- `package_received` carries every package. Typed signals: `terminal_output(text, source, go_ahead)` (a chunk;
  `go_ahead` marks a prompt), `position_changed` (`MMapper.Map.Position`, never inferred from typed moves),
  `session_state_changed`, `protocol_error`, `channel_text`, `rooms_known`. Nothing connects to them but the link's
  `PackageRouter` (`PackageRouter.of(link)`); a reader registers there for the packages it reads, or for one of the
  typed signals, and is called synchronously in registration order (lint: architecture_smoke "link_subscribe").
- `role` is MMapper's: `driving` may send (`send_command()`: `MMapper.Input.Command {text}`), `observing` may not.
- **Room identity is MUME's `serverId` alone** (ADR 0169). `MapMatch.resolve_room()` (`SessionReaders.map_match`) gives
  the loaded map's room with that id, else "". MMapper's session `id`, `externalId`, `fingerprint`, `layout` and its map
  identity in `MMapper.Session.State` (`mapLoaded`, `mapName`, `mapRooms`, `mapGeneration`) are not read; the core
  backend (MMapper `exp/core-backend`) no longer sends them, and architecture_smoke "mmapper_map_identity" forbids the
  names in src/ and tools/. A position without `serverId` (958 of the 30,035 rooms of the store's 2026-11-25 export have none) places no
  body: it stays unconfirmed, with a line in Main, until MUME names a room again. `MumeLink.room_token()` still tells
  two such positions apart (`place:` and a hash of name, area, terrain and exits) for the step and window bookkeeping;
  it names no map room. `RoomContents.is_for_room()` matches objects by `serverId` too; objects without one belong to
  a room without one.
- `Protocol` names every package; `tests/architecture_smoke.gd` ("protocol") counts literals elsewhere. Planned
  packages with client Stubs: `MMapper.Examine.Reply`
  ([spec §14](../specs/mmapper_frontend_protocol_spec.md#14-proposed-initial-package-set)).
- **The MMapper probe** (`MmapperProbe.probe(url)`): a bare TCP connect for the start window, closed once answered
  (`TIMEOUT_S` 1.5); no handshake, no session. Only Log in connects; the client never starts MMapper. The embedded
  transport has no port to probe: the start window says whether its library loads.

## The XML stream

`XmlStream` reads `MMapper.Xml.Element`, one closed element with its children, just after its line's terminal output.
Signals: `combat_event`, `entity_seen`, `speech_heard`, `movement_seen`, `magic_seen`, `achievement_earned`. Read:
speech, blows and achievements copied to the transcript's tabs; `object` fills the ground pile (`GroundItems`);
`move_in`/`move_out` say which way figures walk. The `room` element's people fill what `Room.Chars` leaves out (`ShownPeople`). The fight never uses these blow elements. Unknown tags: `unknown`.

## Transcript filter and quiet reads

**What is left out.** The room's description paragraph is left out of the Transcript unless Settings › Log and
Transcript › "Room descriptions in the transcript" is ticked (`TranscriptFilter.shown`, off as shipped, saved as
`transcript_descriptions`; missing means left out). Boards and viewed texts are left out the same way unless "Boards and
viewed texts in the transcript" is ticked (`show_boards`, off as shipped, `transcript_boards`; the reader has them, FEAT.491).
A typed `stat` reply stays unless "Stat in the transcript" is unticked (`show_stat`, on as shipped, `transcript_stat`;
the character sheet and the stat peek have it, FEAT.679).
All three are kept with the played profile (Settings scope `character`) and are menu entries (`view.transcript_descriptions`,
`view.transcript_boards`, `view.transcript_stat`). The room card keeps the text; nothing is said about the cut.
With `hidden` >= 1 in `MMapper.Session.State` the client sends `MMapper.Terminal.Filter {"roomDescriptions": true}`
once per connection and on a change, and MMapper cuts; with `hidden` >= 2 the same filter carries `"stat"` (true when
the box is unticked). An MMapper with `hidden` 1 ignores the key, so there the client does not send it and, with the box
unticked, writes one line in Info a connection (`stat: stays in the transcript (this MMapper cannot leave it out)`)
([spec §9.3](../specs/mmapper_frontend_protocol_spec.md#93-sparing-a-frontend-parts-of-the-stream-and-saying-what-was-hidden));
`MMapper.Terminal.Hidden` is read by nobody. The client keeps no cut of its own (ARCH.8: `TranscriptFilter.cut()` is gone);
an MMapper without `hidden` is below the minimum (see "The minimum MMapper").

**The information window (FEAT.526).** The reply to a command of `data/ui/info_commands.json` (track, pursue, scout,
where, who, whois, a cast of locate or locate life; the table is read by `InfoCommands` alone) goes to the Who, where,
track & scout window (`SkillIntelWindow`, `#window intel`), not the Log. `SkillIntelState.note_command()` starts the reply and opens the
window on its tab (not in a fight; hunting one quarry keeps to the track pill); the prompt ends it. While the window is
shown, a Log line of the reply that MMapper claimed for nothing else (tag `text` alone) is routed `info` by
`ImportantLog.add_line()` (`SkillIntelState.holds()`): kept among the Log's entries, never drawn in the Log; a tell or any
other claimed line still reaches it. The Transcript keeps the whole reply. With the window closed the reply stays in the
Log. The replies to who and where are read into people by `PlayerList` alone and listed one a row (`PeoplePage`): Tell opens
the tell prompt on that name, Whois asks for it and its answer stands under the list (FEAT.801).
A whois answered by `MMapper.Char.Whois` is shown as a card, there and on the Whois tab: name and title, level and race,
last seen, age, build, fellowship, resets, then every other line as written (`WhoisCard.read()`, drawn by
`PeoplePage.whois_text()`). Without that package (an older library, a reply it did not understand) the plain lines stand
there. MMapper sends no Log line for the reply of a whois it reads, so it stays out of the Log with the window closed too.
The window is a background window: in the Log's canvas layer, under every pop-up (tells, the group tell, tickets),
closed by Escape like the other windows (the user, 2026-12-27; before that it was none of Escape's) and never taking the
keyboard; it opens in the lower-right corner beside the toolbox column (`Hud.corner_region()`, like Communications), shifts
clear of Communications when both are open (ADR 0593), and hides while the Transcript covers the screen. Watching
from a watch tower has no row: no capture shows its reply.

**Quiet reads.** `QuietRead.ask()` sends the client's read-only requests, including the figure dialog's
`examine`, `KnownSkills`'s `prac` and `CharLevelRequest`'s `info MMXP %l %x %X %t %T`. With `quiet` >= 1 it goes as `MMapper.Input.Quiet {id,
text}`; MMapper sends it at once when MUME is idle (else refuses it as `not idle`; from `quiet` 3 on it queues the read until MUME is idle), answers the pager, hides the reply and ends with `MMapper.Input.Reply`
([spec §36](../specs/mmapper_frontend_protocol_spec.md#36-quiet-commands)). One out, four waiting, duplicates dropped,
given up after 60 s while playing, driving and no trade runs. MMapper is idle only 500 ms after the last line sent, so
the next read goes half a second after a reply (`SETTLE_SECONDS`, looked at in `tick()`), and one that waited its turn
and is still refused as `not idle` (the player typed meanwhile) or `fight` (`QuietRead.PASSING_REFUSALS`) is tried once more, an automatic one only while the gate is open (FIX.1477). A read the player asks
for takes over the same automatic one waiting for the gate or its turn: "Refresh skills" sends the login's held `prac` at once. Skills and level use `MMapper.Char.Skills` and
`MMapper.Char.Level`. The details dialog uses the matched reply's lines and `MMapper.Char.Equipment` to fill its
prose, condition and gear. A refused, failed or cut-short read writes one warning line
in Info (`TranscriptFilter.on_read_ended()`) and is not resent but for that one retry. `prac` goes once a session after the first room and
on "Refresh skills"; the level read on entering the game, on a level-up, and at most every 45 s after experience
changes, in a fight only as one of the short reads below. `TeleportLook` sends one quiet `look` a second after an
`Event.Moved` with no `dir` that no `Room.Info` followed (MUME moved the character without showing the room); a
`Room.Info` or another move withdraws one still waiting (`QuietRead.withdraw()`).

**What `QuietRead.ask()` promises.** It sends one read-only command quietly. `on_reply` is called once, when the read is
over, however it ended. `Way.NONE` means nothing went and nothing will; `Way.HELD` means an automatic read of
`HELD_SOURCES` waits for the gate. `source` names the automation that asks, empty for the player's own command;
`said` is the words of its Log line; `by_player` says the player pressed a button for it.

**The carried lists (MAPEDIT.1776, ADR 0606).** `CharStatRequest` asks `equipment` and `inventory` once each after the
login's first room, owed until the gate opens like the login's `stat` (source `carried lists`), quiet and out of the
Log. A list already known, or already asked, is not asked; a reconnect that kept the lists asks nothing. A core without
quiet commands (`quiet` 0) asks nothing. Opening the inventory is the player's own command: equipment, inventory and
ground are queued at the press, in that order, ahead of queued automatic reads and outside the four waiting places.
The core runs one quiet command at a time: `equipment` is sent in the frame of the press, `inventory` and the ground
each on the reply before it, without the settle from `quiet` 3 on; with a background read out, `equipment` goes right
after that read's reply. While a window operation is active or an item command of the player is unanswered, the reads
go in the frame it ends; a drag, an open item menu or dialog and echo off still hold them. A held login read is
taken over by the pressed one, never sent twice. A pressed read refused as `not idle`, `fight` or `busy`
(`QuietRead.PRESSED_REFUSALS`) stays at the front of the queue and goes again after the settle until it is answered,
fails otherwise, the window closes or a question opens, and automatic reads wait behind it; a look into a container is
not sent again this way. Contents the window already knows stay
shown while they are read again. Each opening writes one line to the client's log file: what was known and how old, the
gate's reason at the press, and each read's queued, sent and replied times; no item names.

**Dialog boundaries (FEAT.868).** With `quiet` 5, `bracket: true` also covers quiet `examine <target>`,
`show <number>`, `prac`, `stat` and `score`. Use `container: true` on a bounded examination to require a
complete container listing for that exact target. On trade requests the read actions are `shop.list`,
`shop.pieces`, `shop.value`, `guild.list`, `inn.offer` and `char.trophies`. Each pair has a five-second
deadline and costs two of three instant slots per five seconds. Count stat itself as a third slot.
The verified closing marker confirms processing (`processed`). Only a recognized whole answer confirms
success (`complete`). A failed or interrupted read never authorizes replaying a transfer or purchase.
Use ordinary reads on older connections and when the pair cannot safely start. A requested bounded
container read can be refused before sending if the core is busy or its marker allowance is exhausted.

**Inventory boundaries (FEAT.841).** With `quiet` 4 the client can request `auto: true, bracket: true` for
`inventory` or `equipment`. Two distinct marked `info` replies delimit one listing. Both markers share the
three-in-five-seconds instant read allowance. Inventory takes priority when both lists are due. Ordinary polls,
older connections and reads without two free slots use the ordinary request. The core allows five seconds for
the whole sequence. Only a verified closing marker after the opening marker and command gives `processed: true`.
That ends the wait immediately. A missing or incomplete listing still leaves the items unconfirmed. Chat,
combat output and other intervening lines do not count as a listing.

**Container checks (FIX.2135, FIX.2136).** A cut listing cannot establish a count or authorize transfers.
Identical containers can trade positions across snapshots, so their previous rows lose their association.
After an uncertain move, refresh the carried state and examine the affected endpoints one at a time, starting
with the visible endpoint. A failed look leaves a warning. The client never repeats the transfer.

**Coin looting (FEAT.840).** `#coinloot on` enables this for the session. Use `#coinloot status` or
`#coinloot off` to check or disable it. The client waits for XP, a matching NPC disappearance from the room
and a death event. Once the automatic command gate opens, it asks for a fresh room view before attempting a
single pickup. Disappearing undead leave loose coins. An ambiguous target cancels the attempt.

**No automatic command in a fight but three short reads (FIX.714, FEAT.838).** The user, 2026-11-29: "In fight, even with mobs, every command in the
queue matters. You should not interfere." One gate, `SessionGate.auto_wait()`, decides every command the client sends
by itself; the two ways out ask it: `CommandSink.send_auto()` / `send_auto_by()` and `QuietRead.ask()`
(`tests/test_auto_gate_contract.py` forbids any other). It is shut while anyone in the room fights (but for the short reads below); in the game until
the character's vitals and the room's people are known; until MUME has answered the player's last command; and for
`SessionGate.QUIET_SECONDS` (5 s, never below 4) after the latest of the player's last command, its prompt, the fight's
end, a room change and a delayed action or bash ending. A command the player typed or pressed a button for is never held
(`QuietRead.ask(..., by_player)`). Nothing automatic holds the reads of an inventory window the player just opened
(`pressed`, MAPEDIT.1776, ADR 0606): this rule is for the commands the client sends by itself. Owed reads wait for it (`QuietRead.HELD_SOURCES`: the login's `stat` and `prac`, the
level check, the character sheet's `info`), and wait again when MMapper refuses them as `not idle` or `fight`, or stops one it had
queued because a fight began (FIX.2121: MMapper may know of a fight before the client does; nothing was sent, and Info says nothing of it).
The open sheet asks again by its own schedule; a refusal because of a fight does not count towards the two failures that
pause it. With `quiet` >= 3 the short reads `info`, `stat` and the level request (`QuietRead.instant_read()`) may go
in a fight: three in five seconds at most, and five seconds after the player's last command. A trade window's
opening request (the shop's `list`, the guild's practice table, the trophies) is owed the same way in `TradeState`
(FIX.1645, `TradeState.HELD_SOURCES`): `request()` with one of those sources keeps it in `owed`, status `waiting` ("The practice table: waiting
for a quiet moment to ask…"), while another trade runs, a quiet read is out or the gate is shut, and `send_owed()` sends
it each frame the session is free; closing the window cancels it. Before, it was refused once and never asked again
(Info, then Guild at once: "The practice table: refused — busy" for good). A press is the player's own and is
not held by the quiet (ADR 0606): the innkeeper card's click asks `inn.offer` as the player's own; the character
sheet's opening `info` is a pressed read (held as the client's own only under an open question or where nothing can be
sent), while the open sheet's later reads wait; a press on a people tab whose list is no longer fresh
(`DialogQueries.FRESHNESS_S`) asks without waiting for the quiet, but waits for the end of a fight. The log off
dialog asks once and says why when it may not. Any other automatic command is dropped and
asked again by its window's own schedule. While a quiet read is out (`QuietRead.reading()`),
`auto_wait()` also says `command unanswered` (FIX.1644): MMapper's item command tracker calls a reply ambiguous when two
commands wait for one prompt, so an automatic `equipment` sent behind the login's `prac` took the practice table as its
reply. `QuietRead` asks `read_wait()`, the same gate without its own read, so the reads behind it keep their queue.

**Automatic commands.** An automatic sender writes one muted line through `AutoCommands.note()`
("· examining the hardened ranger (auto: collector)"), repeats counted. The Transcript and the Log each hide it, with
the answer in the Transcript, until the player switches those lines on (`AutoFilter`; ADR 0565). Each quiet read that
went has an answer there: MUME's lines, the named figures of a marked sheet read, or `not read: <reason>`. Dialog-button
queries sent through `CommandSink.send_dialog()` (`TextDialogs._try_send()`) are likewise held out of the Log
(`SkillIntelState.holds()` and `TextReaderState.holds()`, even if the window closes mid-reply) and tagged
`AutoCommands.TAG` in the Transcript while preserving ANSI colours, the prompt that ends the answer with them unless the Transcript ends at an event or a typed command, so they
follow `AutoFilter.transcript_shown()` (ADR 0595); commands typed by the player always stay in the Transcript. When unread News
tracking cannot be resolved locally (a post read by number before listing, an unparsed `news next`, `reset`, or partial
`catchup`), `TextReaderState.unread_sync_needed` queues a gated `send_auto(section, AutoCommands.SOURCE_NEWS)` check
that never auto-opens `GlobalReaderWindow`. A typed look still uses the public reply stream. FIX.1064 routes the figure menu and card's Examine replies through the quiet request back to
the details dialog.

**What is carried, and its words (FIX.1512).** MUME counts namesakes by their place in its own list ("2.helm") and puts
every gain first, so each change can move a number. `CharItems` (`src/runtime/session/char_items.gd`) owns the carried
list and its doubt, and `CharItems.carried_word()` is the one way a command names a carried thing. A get, wear, remove,
drop, put, give, receive, light, eat or shop deal changes the list at once and puts it in doubt; then a thing keeps its
word only while nothing else carried answers to it, or only its equals among potions and scrolls by those words, food and herbs ("sword",
three red potions, never "2.helm", two flasks or two letters), and everything else has none: its command is not sent, and the window says "Reading your inventory again…". While a get is under way nothing has a word. Any prompt ends a
command for MMapper, in a fight often before its answer; a get without its line is waited for until the line comes, at most
8 s (the slowest recorded answer took 5.5 s). A quaff is answered "Ok." and names no potion, so the list is read again; a draw says "You remove X." of what was in hand, which is carried from then on (FIX.1520). MUME names what a get brings but for a dozen gems and cranks pulled out of a
wall in 364 logs (FIX.1512), so without a line nothing came; the doubt stays until the listing. `carried_doubt_changed` tells the windows when such a
command starts and ends, since they keep the word of a drawn row; MMapper ends an unanswered command after 15 seconds. A scroll goes from the list when
the `cast` event says it dissolved. A deal without a clear answer, and butcher, scalp, cook and empty, whose finds MUME does not name, leave nothing with a word. Only a whole `MMapper.Char.Inventory`
ends the doubt; the answer to a read asked before the latest change, quiet or a plain `inventory`, is passed over, and the read goes again. `CharItems.ask_carried()` is the one asker, with or
without an open window: 3 s after the change, once the gate for automatic commands is open, as a quiet read (`quiet` >= 1)
or a plain `inventory`; after two listings cut short it stops, and the window says to type `inventory`.

**What a container holds and what is worn, and their words (FIX.1518).** `examine` lists a container's newest thing first
(44 of 45 puts in 1,088 recorded logs) and keeps the order of the rest; `look in` groups and sorts, so there a word several
things answer to is never sent. A worn thing takes the first free place of its slot, right hand before left, and which place
is free the list does not say. So `InventoryModel` keeps the names whose place is not known (`unplaced`, `unplaced_worn`) from
the put, wear, wield, hold or light until that container's or the equipment's next list; a get or remove of one of several things of
one name counts too where the copies stand apart (a room's container keeps the same in `RoomContents.looked`). A bag that moves takes what its namesakes' tabs held with it. `ItemClassifier.sure_in()` then gives a word only where none of those names answers to it, or the one thing
that does is the one moved; every other thing keeps its number. The window lists again by itself what has a thing without a word.

## Gags and Highlights

The Log is MMapper's ranked feed (`ImportantLog`, `MMapper.Log.Line`, [spec §37](../specs/mmapper_frontend_protocol_spec.md#37-the-prioritised-log-mmapperlog));
without `log` >= 1 the Log shows the full stream. Client Line rules apply on top of it, never to the Transcript.

- **One engine** (FEAT.456, ADRs 0302 to 0304): indemma-libs' `mumeproto::LineEngine` answers for each line its Log level (0
  keeps it out of the Log), zone, sound, mark and the actions that fire; `LineFates` is the client's wrapper, `CommandEngine`
  builds its rows from the effective rules (system, core, character; file order) at each change. `ImportantLog.fate` is
  `CommandEngine.fate_of_entry()`: MMapper's ranking (priority, rule id) goes in as the recognition, the player's rules
  come on top, and the entry keeps `priority` (the answer), `ranked` (MMapper's), `fate` and `highlight` (the mark's style).
  The Transcript keeps every line. The player's own echoed commands and the client's own lines are never gagged.
- **Rules** (the Core's or the character's config file; powwow's pattern syntax, `$n` a word, `&n` a span, `^` the line's start,
  `\x` a literal): `#gag [>label] PATTERN` (level 0), `#level [>label] PATTERN=N` or `KIND=N`, `#mark [>label]
  PATTERN=COLOUR [bold] [pulse|notice] [{$n}]`, `#reaction ID [level=N] [zone=ZONE] [colour=C] [sound=ID|off]`
  (`#reaction ID off` shows and sounds it nowhere), `#action`. The later row wins a field, a later layer
  beats an earlier one; every matching `#action` fires. `#gag`, `#level`, `#mark`, `#reaction` list them with their hits and
  `#unlevel`, `#unmark`, `#unreaction`, `#ungag` take one away; a `>label` is a switch.
- **Shipped reactions** (FEAT.547, fact `client.reactions`). What the client does by itself on an event is a line of
  `data/config/system/reactions.txt`: an id, its zone and its sound. `Reactions` (`src/runtime/session/reactions.gd`)
  lays the player's lines of the same id over it, field by field (a later file wins, then the longer id), and answers
  `answer(id)` once per change of the rules. It reads no file: `ReactionRules` (`src/runtime/hud/reaction_rules.gd`) makes
  the tables, and one from `ReactionRules.shipped()` is read at its first question. An owner of an event asks it and
  hands the words to `ReactionPlaces.show()`
  when they belong elsewhere than in its own place, or calls `ReactionPlaces.tell(words, id)`, which does both. Kinds of
  line keep the line engine's exact match; one with no shipped line has its place in the Log and leaves it when moved
  (`ImportantLog.moved`). `link.lost` is never without a place: `off` leaves its Transcript line. The zone
  `system` is the client's own log file (`user://logs/play.log`, `IoQueue.log_line()`) and no window: what the mob database
  records by itself (`creature.seen`, `updated`, `saved`, `examined`) stands there (FIX.2077); `creature.model`, a body the
  player chose, stays in the Transcript.
- **Reaction sounds** (FIX.1160). Use `#reaction comm.tell sound=ui.alert` to replace the direct tell ping,
  `#reaction comm.gtell sound=off` to silence group tells, or `#unreaction comm.tell` to restore the default.
  Other kinds such as `comm.narrate` have no default reaction sound. Use a one-shot catalogue ID. These
  alerts play on Notifications, including when the recording normally belongs to Effects. The tell setting
  still applies to direct and group tells. Explicit `#audio` actions keep their own routing.
  A live ranked line uses the native sound decision before Log filtering. A structured tell that arrives
  first uses the same engine's kind decision without counting an extra rule hit. LastTeller pairs matching
  copies from different sources by channel, sender and message for two seconds, up to 64 recent messages.
  `LastTeller.is_group_tell` alone says which line is a group tell (FIX.1440): it plays the group's sound only,
  whichever way it arrives, and leaves `$tell`, `$tellers` and the reply key as they were.
  A tell, private or to the group, floats over the world from its markup (`FloatingMessages.speech`); its Log line,
  routed to the screen or not, does not float again.
  Distinct messages may sound together within the voice limits. Redrawing the Log and evaluating an
  existing entry in the rule editor never trigger playback.
- **Line start**: a prompt glued to the front of a line (`![ CW HP:Hurt>No way! ...`) is removed before the rules read
  it (`LineEngineNode.clean_line`); the Transcript keeps the line as it came.
- **Marks** replace the Highlights: `user://highlights.txt` was moved once into `#mark` lines (`RulesMigration.migrate_highlights`,
  marker `rules-migrated-feat456-marks`, the file kept as `.bak` with a report of what a mark cannot say, such as a colour
  condition or a regular expression, in `highlights-migration-report.txt`); the order was reversed because the last mark wins
  now. Level 2 pulses (`HighlightPulse`), level 3 also shows a notice by the player's frame.

## The combat feed

`CombatFeed` reads `MMapper.Combat.Event` ([spec §14](../specs/mmapper_frontend_protocol_spec.md#14-proposed-initial-package-set)),
MMapper's reading of the fight's prose (`CombatLines.cpp`); the client matches no fight text. Names are as MUME wrote
them; `CombatDirector` finds the figures. Kinds and their signals: `blow` (`ranged_ready` for an `attempt` with
`aim|nock|load`), `flee` (`disengaged`), `refused` (`attack_refused` for `ATTACK_REFUSALS`, `disengage_refused`,
else `move_refused`, and `refused` for the engaged one), `bash` (`bash_dodged`, `bash_recovered`), `backstab`
(`backstab_setup`), `rescue`, `assist`, `condition` (`afflicted` for `HARMS`), `death` (`you_died`), `cast`
(`own_cast`, `cast_refused`), `affect`, `self`. An unknown kind, phase or reason is counted in `unrouted`. A quiet
feed is not a quiet fight: MUME's text varies with the player's settings, and one log is not a spec.

**Combat messages.** A death cry and the "is dead! R.I.P." right after it are one death (`CombatFeed`). Facts come from GMCP (`Char.Vitals`, `Room.Chars`, `Group`); only events come from text,
through MMapper. **Glued prefixes**: a prompt with no go-ahead
before a message is stripped for the Line rules (`LineFates`); a player's blow whose name still resolves to nobody
plays at the opponent. **Spell lines**: a blow whose `detail` is in `CombatDirector.SPELLS` is released from the
hands, not swung; `call lightning` flashes the sky (`CombatBlows.call_lightning()`); garbled spell words float as
MUME gave them.

**Delayed skills** (ADR 0528). `skill` goes to `SkillActs` (`CombatDirector.acts`), which holds the pose, walks the figure to its corpse or
door and plays a rite's stages from `data/skills/acts.json`; a new skill is a parser line and a row there. `backstab` and
`backstab_setup` go there too: the way round the victim, the thrust from behind, the turn after it. `Char.Vitals`' sneak and
hidden set `EntityView.sneaking` and `hiding`; `RoomEventFeed.stealth` does it for others. Both set `EntityView.veiled`: `BodyFade.veil()` draws the figure 30 %
see-through with `MaterialLibrary.see_through()` twins of its materials (at `SeeThroughOrder.FIGURE_COLOUR`, its depth laid first, so no far part shows through; a cut-out card without), beside
the fade at a door, its nameplate whole. Not the meshes' `transparency`: only Forward+ draws that. A veiled
figure casts no shadow, and a tint, shell or rim on it shows weaker; silhouette creatures (a shader material) and the capsule stay solid. MUME marks others standing in hiding only in the room's text ("(hidden)"), which is not read. Sounds: `skill.use.<name>` and, where
`data/config/system/reactions.txt` has a row, `skill.use.<name>.<stage>` (`SkillSounds.told_event()`).

**Special attacks** (FEAT.551). A creature's own attack told in one line (a spider's web start and web, a wraith's wind and shriek, a lion's roar, a wolf's howl, the howl heard from another room with its `direction`, the Balrog's whip, a tail) is MMapper's `special` and goes out on `CombatFeed.special(detail, actor, target, direction, event)`; a tail slap that knocks somebody down is a `bash` with detail `tail` on the wire, never a `special`: CombatFeed derives the `special` and sends it on `bash` too, and `SkillSounds` skips the bash sound for it while `mob.special.tail` has a sound, so a slap is one sound. Only `FightSounds.on_special()` reads it: `mob.special.<web|wind|shriek|roar|howl|howl_far|whip|tail>` at the creature's figure, a web start and its web one sound (keyed on the creature and its target, so two spiders of one name webbing one victim are still one), a missed arrow (`blow.miss.missile`) 1.5 m beyond the target at the landing strike's delay from `blow_timed` (a miss never reaches `blow_contact`), the far howl 24 m off towards its direction, a sound only where reactions.txt has a line for it.

**Riding, climbing, deep water, arrow on mail** (FEAT.550, FEAT.584). Getting on or off a mount is MMapper's `ride` (`mount`, `dismount`, `unseated`) and goes out on `CombatFeed.ride(detail, actor, mount, event)`; a `dismount` of you straight after the `refused` `thrown` is sent as `unseated`. `StepSounds.on_ride()` plays `step.mount` or `step.dismount` (a reactions line each) at once: yours with no place, another's at its figure, quieter and dropped when busy; `unseated` is silent. `StepSounds.tick()` plays `step.climb` when a figure's shown pose turns to `climb` or `climb_down` (the walker's climb) and `step.splash` when `EntityView.swims()` turns true for a figure whose body was seen out of the water (`water` empty) on the tick before (a figure with no body yet, or one already in the water, is never a splash), the climb for a figure seen on the tick before; no text is read for either. An arrow that hits you (`blow.land.missile`) is `blow.land.missile.mail` (`fight.arrow.mail`) when the event's `part` is worn in a slot (body, arms, legs, hands, feet, head) whose item name has `mail` in your equipment (`CharItems.worn_in`); another's arrow is never mail, and nothing known is the plain landing.

## The fight on the figures

`CombatDirector` turns events into what figures do. Fight state is GMCP's; only events are text's. Blows play one
exchange at a time (MUME has no rounds). The player's opponent is joined by a red tether on the floor; everyone
fighting the player wears no ring of their own, only the target and the selection do; `CombatCamera` closes in on a fight and gives way to the player's
own zoom or pan: while the lines stand it frames everybody in them with their nameplates (`extents()`, `framed()`), about
two thirds of the picture's shorter side (`FILL`) and inside the part the panels leave free, and it follows only a change
large enough to see (`FURTHER_BY`, `CLOSER_BY`).
**Who fights whom** (`CombatTethers`): pairs read from `Room.Chars` `fighting` alone; one fighting the player gets
the warm tether, the player's target and its foe an amber one, other pairs a faint ochre one; they fade in
`PAIR_FADE` 0.25 s. **Who is who** (`blow_pair()`): look-alikes are resolved by the `fighting` links, the player's
blow goes to the opponent, and a line naming one figure twice takes the next look-alike.

### The blow's timing

The attacker turns and swings, stepping in up to `EntityView.STEP_IN` 0.6 where the defender stands beyond `REACH`
1.1. The defender's answer and the words come at the swing's impact (`impact_seconds()`); a parry or dodge
`PARRY_LEAD` 0.1 s before. A miss is the attacker's alone. A figure in a blow is held `REACT_BEAT` 0.2 s past the
impact before its next blow; several blows on one defender answer `REACT_SPACING` 0.25 s apart; no blow waits more
than `LAG_CAP` 0.9 s (`OWN_LAG_CAP` 0.5 for the player's). A death line lands blows still waiting on that figure.
Weight from MUME's words (`CombatBlows.WEIGHT_WORDS`, `PLAIN_WEIGHT` 0.4) picks the reaction: under 0.2 a flinch,
from 0.65 a stagger, from 0.95 a reel. A hard hit on or by the player jolts the view (`JOLT` 0.3); an earthquake
shakes it (`QUAKE` 1, felt from nearby 0.3).

### The swing

Shaped clips (`EntityView.SHAPED`) play in phases: wind-up, strike to contact, follow-through, with contact shares
per clip in `EntityView.STRIKES` (e.g. Sword_Regular_A 0.39/0.54). Pace follows power: `HEFT_SHARE` 0.55 of the
weapon's `HEFT` plus 0.45 of the blow's weight. At contact both stop briefly; the defender recoils by weight; the body
leans into the blow and drives in, never into the defender (`STRIKE_TRAVEL`). A parry stops the blade, springs it
back and throws sparks. A combo's `_Rec` half recovers the stance.

### From the saddle

A rider fights from its mount, which stands quartering: the foe `MOUNT_BEARING` (60 degrees) to the right of its
heading, `SADDLE_REACH` 1.3 from the saddle, two riders `SADDLES_APART` 1.65. `RoomOccupantsFight.fight_places()` places
the mount (`SADDLE_ROW` 1.5 round a mounted player). The rider turns in the saddle (`SaddleLock.aim`, at most
`AIM_MOST`, held `AIM_HOLD` 3 s); leans go to the trunk, the drive is the mount's surge, a struck rider gives half the
recoil (`RIDER_RECOIL`) and the mount shies from weight `SHY_FROM` 0.65. One on foot keeps `MOUNT_FLANK` 0.45 off.
Timing is the on-foot plan. `tests/rider_combat_smoke.gd` (map) holds it.

### States on the figures

Poses come from `Char.Vitals` for the player and `Room.Chars` for others, with text events on top: sleeping,
resting, sitting, stunned or incapacitated (down, dazed), bashed (held down until a structured word gets it up;
the player's after `BASH_HOLD_SECONDS` 4 at the latest), dead (the player's until the death hall, at most 30 s),
running away (`HURRY_SECONDS` 3), riding (`RoomChars.mount_pairs()`, the one answer to who rides what: MUME
says it in the room line `desc`, "A pack horse is standing here, ridden by you." / "*an Orc* is here, riding a
hungry warg.", never a `riding` field seen live, FIX.831), casting. Refused moves balk; affects and
harms tint (`CombatStates.AFFECT_COLOURS`; entangled holds still).

### Delayed actions and interruption

`CastRing`, one per caster, from `cast` events: a 14 px ring beside the name (30 px round the crosshair from the
eyes). The player's `step` events (MUME's spinner, about every 0.25 s) each close a fixed part of the gap, three
quarters full after the median nine steps, never above 96%; without steps it fills by the clock on the same curve.
It completes with a flash (0.4 s) on `done`, the spell's hit or `Char.Vitals.waiting` ending; breaks into red
shards (0.6 s) on `broken`; fades (0.25 s) on the 8 s timeout (`CAST_TIMEOUT`), a refusal, the victim gone or death.

### Spell and fight effects (FEAT.520)

`FxPlayer` (child of `CombatDirector`, facts row `fx.event_look`) is the one player of event effects; it listens to
nothing. CombatDirector and its helpers call `play_fx(cue, {caster, who, target, target_name, lands_at, point, spell})` with the figures
they resolved and the impact time they computed: `on_cast()` the gather glow in the hands (neutral for everybody, gone
with the ring: `end_ring()`), the fizzle and the backfire; `CombatBlows.release()` the finish burst, once per cast
(`RELEASE_WINDOW`); `CombatBlows.strike()` a spell's carrier, arriving at the answer's impact time; `on_affect()` the
heal; `clang()` a parry's sparks. `data/fx/effects.json` maps each cue to a look (a `tint` for a cue that names no
spell); a spell's school (its colour) and level (which alone gives the scale) come from the spell table
`data/spells/spells.json`, read through `Spells` (facts row `spell.identity`, FEAT.536).

Each played cue is also a record (`FxCue`), drawn or not: `FxPlayer.sounded(cue, phase, source, at, facts)` gives its
moments, gather, release, fizzle, backfire, carrier, impact, kill and ended, before the look-up, the Spell effects
setting and the budget. The cue records `caster_is_player` and `target_is_player` independently where known.
The cue's `carried` flag links its impact to its flight. Each moment's `positioned` says whether the relevant figure or an explicit point supplies a position.
An unseen caster stays centred even when the target supplies fallback coordinates. A carrier and a release are silent: a spell lands with one sound at its impact (centred when it lands on the player).
The impact is the carrier's or the affect line's where there is one, the `refresh` of a good effect included (a `resisted` affect line sounds nothing). Any other
cast whose spell is not in `CombatDirector.SPELLS` plays `cast/land` once: your own at the `done`, which MMapper sends after
the prompt (`SpellLandings.owe()`, unless an affect line since the prompt before last told it, `tell()`; the cure spells count
as `heal`), another's at the prompt that follows its `done` (`CombatDirector.on_element()`, `take()`). `done` names no target, so `cast/land` is placed at the caster. Visual priority stays separate. Other facts include `spell`, `school`, `level`, `group`, `class`, `voice`, `strained`,
`lands_at` and `serial` (gather and its ended share one, as do a carrier's moments; `to` at the carrier). A caster with no figure still sounds (`source` null,
`at` the target, else the caster, else the listener); `CombatDirector.on_unseen_cast()` keeps such casts by name with
the ring's timeout. Blows and the parry's sparks never sound through it: they are CombatBlows' own. The sound engine
listens through `ctx.ui.combat.fx.sounded` (FEAT.532).

The facts for the sound (FEAT.542; indemma-knowledge `readings/spell-sides-2026-12-06/design-fable.md`, approved by the
user 2026-12-06: "I love fables list!"). The sound engine never looks at figures, races or game text: it reads only these.

- `group`: what the spell is, one of `Spells.GROUPS` (light, shadow, fire, lightning, frost, earth, force, bane, mind,
  ward, mend, sight, travel, make), from the spell table (`Spells.group_of()`); `other` for a cue that names no spell.
  Only light and shadow are sided; a spell has no side.
- `class`: the spell's guild from the help page (cleric, mage, shaman, all), `""` where no spell is named. The table
  also has `shaman`, the level an orc shaman learns the spell at (`Spells.shaman_level_of()`, -1 where shamans are not
  taught it); it is not a sounded fact.
- `voice`: whose voice the cast is in, one of elven, west, orc, black, fell, plain; never empty. Its one owner is
  `CasterVoice` (`src/runtime/world/caster_voice.gd`, facts row `cast.voice`), its table `data/spells/voices.json`;
  `CombatDirector.play_fx()` asks it for every cue and FxPlayer only carries the answer. The first that answers wins:
  1. The player (the caster is the player's figure or "you"): Char.StatusVars `race`, then `subrace`, through the race
     table (`ProfileRaces.standing()`, the reading NotableMobs shares), else the profile's race and side.
  2. Another player: a race word in the name the fight line gives ("*Kråka the Orc*", "*an Elf*", "*a Black
     Númenórean*"), else Room.Chars `type`: `ally` the player's own side's default, `enemy` the other side's
     (free → west, shadow → black), `neutral` or none plain. The Room.Chars `name` is not read for the race word: no
     capture has shown an enemy's GMCP name, only the text lines.
  3. A mob: MobDatabase `race` and `side`: orc → orc; elf, half-elf → elven; undead, spirit → fell; man, dwarf,
     hobbit → their side's default (no side: plain); anything else plain.
  4. A caster with no figure: the name rule of 2, else plain.
- `strained`: true on the player's own cast begun by "Struggling against the Yellow Face, you try to concentrate..."
  (gather and release) and on its break by "The cruel light of the sun made you lose your concentration!" (the
  fizzle). It is read from the `cast` event's `quality` `sun` (`CombatFeed.strained()`), which MMapper does not send
  yet: FEAT.543 marks those two lines, and until then `strained` is always false. No line text is read in fx or
  combat code.

A blow's own sounds hang off three signals of the director,
emitted at the blow's times and never for a spell: `blow_swung(event, attacker, defender, lands, catching_up)` as the
swing starts (`lands` seconds before the impact), `blow_timed(event, attacker, defender, wait, catching_up)`
once it is known how long the contact waits (longer than `lands` where the one struck is still answering an earlier blow;
an arrow's strike starts from it) and `blow_contact(event, attacker, defender, catching_up)` at the
impact for a hit or a dodge and at the clang for a parry; a miss has no contact. `catching_up` is true while
`CombatBlows.flush()` plays stale blows in one frame. Only `FightSounds` (`src/runtime/audio/fight_sounds.gd`, fact
`sound.world_source`) listens; each event's sound is its line in `data/config/system/reactions.txt`
(`blow.swing`, `blow.fly.missile`, `blow.hit.<class>`, `blow.land.missile`, `blow.hard[.shatter]`, `blow.parry[.block]`, `blow.dodge`, `you.hurt`, `you.deathtrap`, `comm.tell`, `comm.gtell`), found by
`SoundCatalogue.heard_on()`, the nearest named prefix. To hear a fight without the character:
`./run.sh --script tools/sound_replay.gd -- --map=data/map --sound [--rounds=N] [--room=ID] [--tell]`.

A spell's sounds hang off `FxPlayer.sounded` alone: only `SpellSounds` (`src/runtime/audio/spell_sounds.gd`, fact
`sound.world_source`) listens. Its events, found by `SoundCatalogue.heard_on()`: `cast.gather.<voice>.<class>` (a
murmur, ended at the cast's next moment), `cast.fizzle.<voice>`, `cast.backfire.<voice>`, `spell.named.<spell>` first where a spell has its own row,
else `spell.group.<group>.<voice>`, else `spell.land` (`spell.land.struck`), played once where the spell lands. A lost armour, shield or
sanctuary rings through its `effect.spell.lost.*` reaction, and strength and shroud end with the armour's and the shield's. Files come from `tools/sound_spells.py` (landings, none longer than 2.5 s) and the
`CASTS` and older `SPELLS` tables of `tools/sound_loops.py` (casts, 1.5 s).

The echo of the world sounds is `RoomAcoustics` (`src/runtime/audio/room_acoustics.gd`, fact `sound.acoustics`): the
class of the listener's room picks a row of `data/audio/acoustics.json`, and one reverb on the World bus glides to it.

Which file a sound id plays is `SoundCatalogue.resolve()` (fact `sound.file`, FEAT.544): at each step of the
fallback chain the player's file in `user://sounds/` named after the id (`ogg`, `mp3` or `wav`, `PlayerSounds`) comes
before the game's takes; bus, placement, reach and budgets stay the catalogue's. A file whose name the catalogue lacks
is a new id on the bus chosen in Settings › Sound & Alerts › New sounds, with the command sounds' caps. Player files
are read off the main thread by `SoundEngine.read_audio()`; one that will not read is warned once and the game's file
plays until `#audio {reload}` reads the folder again. Music: with "Mine first", `user://sounds/music.zone/<zone
key>.<kind>` replaces that zone's track and `music.default` fills zones with none; "None" fades the music out without
muting the bus. Only an engine whose settings are kept reads the folder, so tests use a made one.

Each effect is one pooled `FxShow` (a glow, a ring, three strips, four flames, sparks,
puffs) in three shaders of the project's (`fx_glow`, `fx_ring`, `fx_beam`), the fires' flame and their particle
materials; a show's dots live no longer than the show and stop with it; at most 12 live on
Forward+, 6 on Mobile or an Intel adapter, 3 on Compatibility, the player's own kept longest. Settings › Comfort ›
Spell effects: full, reduced or off.

## Group fight

Whose a figure is: `GroupState.figures()` (by label, name, or place), never one of an `ambiguous` match.

- **Tinted blows** (`blow_colour()`): defence light blue, on the player red, by the player gold, on a member or
  follower `FRIEND_TAKES`, by one `FRIEND_DEALS`, strangers grey; the one struck washes briefly, at most every 0.4 s.
- **Close to death** (`GroupState.danger_rank()`: bad 1, awful 2, dying 3): an edge on the frame or line, the
  figure's ring in the danger colour (`mark_group()`, five times a second).
- **Rescue** (`TargetBar`, key `save`, Shift+F9): names `GroupState.endangered()`'s first (members and followers at
  bad or worse whom someone fights; worst first, players before followers), held a second; one `rescue` per press.
- **Where a member went**: `move_out` plus a flee attempt or a fight says "fled east", else "left east" (half a
  second late, not after the player moved); shown six seconds, with an arrow at that way out. With no line, the
  map's neighbour of the member's new `mapid`; a way is never guessed.
- **Calls** (`GroupCalls`, `data/ui/group_calls.json`): six calls sent through `via` (`emote says : {text}`), no
  default keys. Heard from speech markup and `Comm.Channel.Text`, from members only; the leader's as a banner.
- **Leader, Follow and Protect**: `GroupState.leader_id()` (the followers package's `groupLeader`, MUME's group
  sentences, first: nobody after a leave or disband, which counts as not known; else its `leader`, else GMCP's `leader`;
  FEAT.681); frames say leads, following, protected. While nobody is known to lead, nothing guesses one from the list's
  order: Assist with nobody picked names nobody (`GroupState.leader_member()` is empty) and sends nothing. `FollowersState.bond_offers()` offers `follow <name>`,
  `follow self`, `protect <name>` (a switch), never on a creature or one fighting the player; each waits for the
  end of its own command.
- **Group commands** (FEAT.482, `GroupState.group_offers()`): a member's frame menu offers Remove from group
  (`group <word> remove`) and Make leader (`group <word> transfer`) while the player leads or nobody is known to;
  the player's own frame offers Leave group (`group me`) unless the player leads, and Disband group
  (`group <own word>`, asked first) while the player leads or nobody is known to. `<word>` is the name's first run
  of letters (`GroupState.command_word()`, MMapper's rule for a raised hand's keyword: "Brego" for "-Brego the
  Rider-"); MUME takes a name by the start of a word, so where that word also begins a word of another member's name
  ("Sam" beside "Samwise", members only, creatures included) the entry is not offered rather than guessed. Each entry
  carries its member's id and kind;
  the choice, and the dialog's Disband, is checked again against the group as it stands (`GroupState.fresh_offer()`)
  and sends nothing where the leader, the members or the target changed meanwhile (the dialog closes when they do).
  Each waits for the end of its own command. Every `group ...` command is built by `GroupState`; a forbid on
  the `group.commands` row keeps any other file from writing one.
- **Group ask** (FEAT.42, `GroupAsks`). The user, 2026-10-15, reviewing their Powwow setup: "We need a button for
  group tell in Indemma", and instead of Powwow's auto-grouping "Add a button 'group' when someone raises his hand in
  a room? Right next to him." The group tell button went (FIX.2060: "remove gtell from under group member avatar";
  `#prompt gtell: tell group $0` stays a command). One small muted button, no tooltip, nothing grouping anybody by itself:
  - "group", beside a player in the room who raised a hand (`MMapper.Room.HandRaised`: MUME's `raise` social, "Tipp
    raises his hand.") or who started following the player (the followers package's `players`, FEAT.482). The
    command is `GroupState.add_command()`: `group <word>`, the first run of letters of the player's name, and no
    button where that word also begins a word of a member's or another follower's name ("Thor" beside a following
    "Thorin"). The click works the command out again against the group and followers as they stand and sends nothing
    where it no longer holds; the button goes on the click, so there is no five-second wait. It also goes when they
    are grouped, leave the room's figures, stop following (the follower's button), or after `HAND_SECONDS`.
  - The Group verb on a figure and the order bar's grouping of a creature follower send `group <room keyword>`, the
    room's own target word for that figure, through `GroupState.room_add_command()`.

## One source: the group in hard sync

GMCP `Group` is the one authority on who is in the group and how they are (`GroupState`). `Group.Set` is a hard
replace (`apply_set()`, `reconcile()`): members become exactly the list, and what changed is said through
`member_left`, `member_joined`, `member_updated`, then `group_reset`; the same Set again says nothing. `Add`,
`Update`, `Remove` change one member. MUME has no snapshot request; MMapper replays its own fold of `Group.Set` to a
late or re-subscribing client (`snapshots`, `snapshot_at` count them). Text adds only overlays with an origin and a
time: departures (`settle_overlays()`, `SETTLE_SECONDS` 1.5, `DEPARTURE_SECONDS` 6). Who fights a member is
`Room.Chars` and `Char.Vitals.buffer`, never `Group`. The Group tab gets a line for joins, leaves and changes a
player would want (a pool's word, room, position, affects), never for raw pool figures.

## Charmies

Followers (charmed, tamed, summoned, a led mount) are `FollowersState`'s one list: `Group` members of type `npc`,
merged with `MMapper.Char.Followers` where MMapper sends it; paired by label, then name. States: `following`,
`refusing` (6 s; a count kept 5 min), `lost` (out of the room 1.5 s), `left`, `dead` (fading 3 s); an order's `reply`
(ok, failed, none-here, syntax, asleep) is said on the order row and ends no wait.

- **Order bar** (`OrderBar`): Assist, Hit, Kill, Bash, Rescue me, Stand, Rest, Sleep, Wake, Flee, Open/Close at a
  door; `order followers <cmd>`, or `order <label> <cmd>` to the one picked ("Label it" and "Group it" where it lacks
  a label or a group). A button waits for the end of its own command, which says
  that MUME took the order, not what a follower did; nothing goes to followers all elsewhere.
- **Keys** (Bindings in `data/config/system/keys.txt`): Ctrl+F1 assist, Ctrl+F2 hit, Ctrl+F3 kill, Ctrl+F4 bash, Ctrl+F9 rescue me, Ctrl+F12 stand;
  rest, sleep, wake and flee have none. Followers stand beside the player (`RoomOccupants` `PARTY_*`)
  in a thin, faint green bond ring, gold for the one orders go to (the circle rules: hud-and-input.md, "Circles on the
  ground").

## The collector

`Collector` examines what the stores have no description of, one queue rebuilt on every change: creatures
(`examine <target>`, players never), then the room's objects (`examine <keyword>`), then carried and worn items once
the room is done. It never looks along an exit (ADR 0592); a `look <direction>` the player types is filed.

- **Mode and switches** (FEAT.462, ADR 0592; owned by `Collector`, saved as `collect` {mode, last, kinds}): one switch each
  for items, creatures (`mobs`) and objects, all off as shipped. While one is on the mode is Careful (from the first sign of
  a fight, `fighting()`, it is Shunned and asks nothing until no fight has been seen for `SHUN_SECONDS` 90 s) or Developer
  (goes on as soon as the fight is over); with none on it is Disabled. `collect on` brings the kinds chosen last back and never adds one.
  A saved choice from before the split (no `objects` in `kinds`) reads as off: its switches were on as shipped, not chosen.
- **Consent** (FEAT.865, FEAT.880, ADR 0584, ADR 0592): `FindsShare.shares` holds one Send switch per part (`PARTS`), each off
  until ticked: `rooms`, `exits`, `items`, `mobs`, `objects`, `tickets`, `look` (the avatar). `part_of(store, key)` names a
  record's part: the items store holds items by name and objects as `line:…`. `consent_changed` tells every reader. A kind not
  sent is not examined either (`Collector.set_allowed()`), and Send taken back clears its Examine; the room comparison follows `rooms`. The capture, never sent, is
  allowed while anything is shared. A switch taken back deletes what waits of its kind (`drop_unshared()`), and only shared
  kinds are sent (`may_go()`). Send and Examine stand in three places over the same owners: the program's page and the guide
  (`ShareTable`), Settings › Profiles & Data (`ShareSwitches`), and the menu of the eye in the top strip (`CollectorPill`).
  While nothing is shared, a switch or the eye opens the page. `FindsShare.TERMS` is the version of the page's words: who agreed to an older one is asked again.
- **What a thing's description is** (`ThingWords`, FIX.2224): a player's, a corpse's, a board's or a living creature's reply is not
  kept as an object's, and of a container only the words before its contents.
- **Looks on the server** (FEAT.872): while the avatar is shared `LookExchange` fetches the list of all given avatars when the character is
  in the game and every hour after (`GET /v1/looks`), and gives the played character's own only when it differs from what this
  installation last gave for that name (`looks_given` in `install.cfg`), never because the list names another: an answer to
  somebody else's claim would show who is playing. A name travels only as `PlayerLooks.scrambled()`. The list lives in memory. The newer of a tell and the server's
  word is drawn; the player's own character never follows either. Unticking it sends `DELETE /v1/looks`, retried after a
  restart until the server took it. A server without the route is asked again after half an
  hour. `FindsShare` does the sending; a headless or scripted run never asks.

- **When it speaks**: only while driving, echo on, not asleep, nobody fighting (a fight empties the queue), no enemy player in the room, the room
  quiet `settle_ms` 1.5 s, the player silent `player_quiet_ms` 2 s, MUME's pager closed, one look at a time
  `interval_ms` 1.5 s apart, each target at most once a session. A room change drops the queue.
- **Keywords**: at most `NOUNS_PER_LINE` 3 guesses per target, none a creature or another kind answers to; "You do
  not see that here." moves to the next word. `Collector.means` checks the capture reads a look as that target.
- **The capture** (`ExamineCapture`): every look, typed or not, goes through it. It counts prompts so a reply is
  only what answers that command, and stops at a `Room.Info`. A block that starts with an empty line is text nobody
  asked for (ADR 0520): it closes no look and its prompt is not counted. In an answer's own block, the lines the shared
  library names as something else are left out: `MMapper.Combat.Event` (not a refusal, nor somebody else's condition or
  affect) and `MMapper.Xml.Element` of speech, movement, magic, combat, progress and weather. A block of only such lines
  files nothing; a prompt alone is filed as `nothing` (FIX.2086). Parsing these replies
  is a client-side Stub for the planned `MMapper.Examine.Reply`.
- **Files** (`JsonStore`): `data/world/exits.json` by `mume:<server id>` and direction (`description`, `nothing`,
  `door`, `closed`, `none`, `with`, `at`); `data/items/items.json` by `line:<reduced line>` for objects and by name
  for items (`description`, `keywords`, `rooms`, `names`, `slots`). Re-read before each write; written 3 s after a
  change and at exit; `user://` copies where the project's cannot be written.

## Socials

A social line raises a stamp over the actor that flies to the target. `SocialFeed.social_seen` comes from
`MMapper.Room.Social` alone (ARCH.8 slice 5; the markup and the transcript are not read); `SocialMatcher` holds the table
(`data/socials/socials.json`, 148 socials) for categories and colours.
`SocialDirector` requires the actor to be a figure in the room (`RoomOccupants.id_named()`) and picks the race's picture, else `assets/ui/socials/_default/`, else a lettered disc. In a fight:
smaller, faster, never over a figure mid-blow (waits `WAIT_SECONDS` 1), one stamp per actor every 2 s, a queue of 3.
`socials on|quiet|off`, saved as `socials`. Packages naming a social the table lacks count in `SocialFeed.unknown`.

## MUME's questions

MMapper (the embedded core) reads a question with listed choices and publishes the state `MMapper.Question.State`
(spec section 39); the client reads no MUME text for it. `TextDialogs` routes it to `QuestionCard`
(`hud/question_card.gd`), a card over all windows with one button for each choice. A press sends the choice as written,
once, through the command path; if the line cannot be sent the card stays. `open: false`, another `id` or a lost
connection (to MMapper or MUME) closes it; leaving or entering the game does not. Escape hides it and sends nothing. An
open question ends the reader's wait for a sign, document or list. Without the package there is no card. A read asked by a
window also lets a go-ahead chunk of one line that is no prompt through to the Transcript instead of taking it as the
reply (`TextReaderState.is_lone_line()`).

While a question is open nothing leaves that the player did not type or press. `SessionGate` holds the state (shut until
`open: false` or a lost connection, whether or not the card is hidden) and answers `question open` to `auto_wait()` and
`read_wait()`, so every automatic command and read waits. `CommandSink.send()` refuses a line of the player's rules,
timers and scripts and says so. `question_asked` drops what an earlier press had still to send: later steps and queued
moves of the inventory, a waiting window command, Load all, a queued quiet read and a #travel walk.

## The state of a command

`MMapper.Command.State` ([spec §38](../specs/mmapper_frontend_protocol_spec.md)) says what the core's one queue made of
each line: `waiting`, `sent`, then `done`, `refused`, `dropped` or `unclear`, with its `ground` (`words`, `state` or `order`).

- `CommandSink` gives every line it sends an id, and says who sent it (`sender`) and from where (`source`).
- `CommandStates.of(link)` is the one reader: it hands each state to the `CommandPress` that sent the line, and `ended` tells of
  each press that is over. A trade request's lines are found by `operation.id` (`follow_request()`).
- It has no clock. A line is free from the start where the core lists none: no `commandState` in `Session.State`, no character in the game,
  hidden typing, an empty line. A line the core has not named is free when it names a later one, or when the session turns to such a
  state. A dropped link ends what is open as `unclear`.
- After `unclear` the core may still say `done` or `refused`; after any other end nothing changes.
- A quiet read (`QuietRead`) has its own reply; `CommandPress.of_read()` shows it the same way.

## Shops and guilds

### The protocol

Talking to MUME is MMapper's ([spec §34](../specs/mmapper_frontend_protocol_spec.md#34-trade-guilds-and-viewed-texts)).
`TradeState.request()` sends `MMapper.Trade.Request {id, action, ...}`, `cancel()` `MMapper.Trade.Cancel {id}`; one
request out at a time, none while observing, the link down, or `gate` says no (a pass phrase, a fight). MMapper
answers with `MMapper.Trade.Operation` (running, done, refused, stopped, failed, cancelled) and the readers'
packages: `Shop.List`, `Shop.Deal`, `Guild.Teacher`, `Guild.Practised`, `Inn.Offer`, `Char.Skills`,
`Char.Trophies`. MUME's viewer (`View.Text`, spec 34.5) is not TradeState's: ViewedTexts
(`src/runtime/session/viewed_texts.gd`, FIX.847) writes each viewed text whole into the Transcript under its title. Nothing is asked until `MMapper.Session.State` says `trade`; an
action refused `unsupported` disables its button. The client has no limit of its own: MMapper ends a step 5 s after its command
left (ADR 0520), and the request's lines are followed by `MMapper.Command.State` (`operation.id`), so a late answer corrects an
unclear end (`TradeState.correct()`).
**No clear answer**: `TradeState.may_have_gone_through()` alone says whether a buy, sale, mend, resize, practice, rent
or retirement that ended may still have gone through (spec 34.4, `unanswered`); the windows show
`TradeState.unclear_words()`. Only the button pressed stays locked while the request runs; another says what is waited for. After an unclear purchase the shop's Buy
reads "Buy again" for that piece until a clear answer comes or the room is left (`TradeState.buy_unclear()`), also after the window was closed and opened again; nothing is sent by itself.
**The window** (`TradeWindow`): the sheet's panel, the keeper's last words, a status line with Cancel; a window never
sends a MUME command or answers a pager itself.

### The shop window

Chips and search are MUME's `list` filters (one `shop.list` per choice, never while typing); a local search narrows
what is listed. Rows keep MUME's number, singular name, count, condition, age and price ceiling; unaffordable rows
are dimmed. Multi-piece rows open on `shop.pieces`. Buy (`shop.buy`, 1-20), Show (`shop.show`). Yours lists carried
items the shop may buy; Offer sends `value <item>` as a quiet read; Sell is one `shop.sell`. A row without a word of its
own (`CharItems.carried_word()`) is held in Yours and Mend until the inventory is read again. The closed line
disables Buy, Sell and Mend. The purse is `CharSheet`'s, marked stale after a deal.

### The guild window

`prac` beside a teacher, as `MMapper.Guild.Teacher`: one compact row per skill or spell (name, knowledge word and
the teacher's %, sessions, difficulty, advice). Under the rows, the sessions left and the chosen row's
used of most come first, then Practise once and Practise [N], N set to what is left of the chosen row (FEAT.435); narrow,
difficulty and advice fold into a details line. Practise asks `guild.practise` with that `times`; each
`Guild.Practised` updates its row. Done rows have no button; several teachers become tabs. Train on/off is not built.
**The skills window** shows the general `prac` table (`KnownSkills`) in any room: knowledge word with its band or a
teacher's exact figure, mana and casting time, difficulty, class; tooltips from `data/ui/skill_help.json`. A copy kept
per character shows until MUME's comes and never makes a skill known for the action rules.

### The inn dialog and the trophies window

The inn: Offer (`inn.offer`), Rent (asks first), Retire (explained from help's thirty days of rent; `rent retire`
twice), Quit now (the inn closes and the log off dialog stands at the first of its two quit confirmations; nothing is sent
before the second). The trophies: `char.trophies` as one table, sortable and searchable, players marked.

## Item stats

`tools/import_item_stats.py` writes `data/items/item_stats.json` from Faine's lists (`data/items/faine/`) and the
MUME wiki, and calls `tools/merge_mumedb.py` (`data/imports/mumedb`), whose identify numbers lead where they exist;
other sources' differing values sit under `other`. A weapon's `basis` (`max_enchanted`, `as_found`, `enchanted`,
`as_identified`) is shown under the numbers as written. `ItemStats.find()` takes a result only when exactly one item answers the name, an alias,
or the same words reordered. Weight is in Faine's units (10 g).

## Action rules

`ActionModel` says whether an action is available, useless or blocked, in which words, by which rule. It has no
sender: a control asks `ActionModel.press(action, target)`, then sends its own command.

- **Data** (`data/ui/action_rules.json`): `rules` (in order; the first whose `when` holds decides), `states`, `facts`,
  `aliases`, `always`, `model`.
- **What a press does**: only a verified block that is not held stops a press; the same press within
  `override_seconds` 1 s sends anyway. Held blocks (bashed, a delayed command) are sent for MUME to keep; useless and
  unverified answers are sent with a word; `move` and `flee` always send (`always_send`). `ActionNotice` shows why.
- **The facts** (`ActionFacts.gather()`): position, mood, fighting, bashed, riding, wimpy, modes, pinned, group and
  followers, affects, the place and its exits (`ridable` of the body's room and of the room behind each exit, from Indemma's own map:
  `SessionController.riding_here()`, `ActionFacts.take_riding()`), doors, skills. A
  fact not said never matches (`UNSAID`), so the model never blocks on a guess.
- **Refusals**: `MMapper.Char.Refused {action, reason, text, target, dir}` is learnt by action and reason
  (`refused_event()`): `already` useless, `queued` nothing, others a block in MUME's words until a fact changes or
  `refusal_seconds` 30. Without the package the Transcript's line within `answer_seconds` 3 of a press is matched
  (`heard()`, `learn()`); both within 1.5 s count once (`count_once()`). A right click on the reason reports a wrong
  block to `user://action_reports.log`.
- **Noride**: riding beside an exit into a noride room, quick actions offer `lead`; a step that way is sent and
  warned of (`line_sent()`). MUME's refusal teaches the way for the session. Nothing dismounts by itself.

### The room's people as MUME states them

`RoomChars` takes a `Room.Chars.Set` as another room's (`occupants_reset`: everyone is drawn anew) or as the same room
restated (`apply_restated()`). It is another room's when a `Room.Info` since the last Set had another `id`, or none,
when that id is 0, when it is the first Set, or after the link was lost; names and people do not count, so a like room is still another. In every
other case, a `look` included, whoever is no longer listed leaves, whoever is new arrives, whoever changed is updated,
and nobody else moves or is rebuilt; `order` becomes the Set's and `occupants_restated` closes it.
MUME leaves some creatures out of `Room.Chars` until they fight (roots that snare the player). `RoomChars` takes those from the
room display's `character` names (`ShownPeople`, an id from `FIRST_ID` up): whoever no listed line or name accounts for. They go with
their leave, flee or death line (one line, one creature: a line for someone MUME just removed takes nobody else), the next display without them, or the next room; once MUME lists them they keep their figure.
A corpse is one of the room's things from the death on: `RoomCorpses.left` has `ContainerView` write it at the head of
`RoomContents.objects` (`leave_corpse()`), where MUME's next room display finds it, and card, menu and tabs follow their thing's row by `place_of()`.
Only a room display replaces a list the client has changed: contents with `entered` false then bring container states and
new rows, and a `Room.Container` index is translated to the client's row.
The dead stay: `RoomCorpses` keeps each fallen figure as its own corpse until a room display leaves it out, and lays the
same body again on a return; a corpse nobody saw die gets the body of the living one its line names. A body at rest no longer processes; `RoomCorpses.hold_resting()` alone sizes it far off (`ReadableSize`), listed or not, and only when the view or the dial changed. `people_changed` is said once after each Set, arrival, change or
departure, when all of it is known, and also where only the order changed: a reader that shows or counts the whole room
hears that one alone. `mount_pairs()` is worked out once per change of who is there, their names, their order or their mount words.

### Sides and exact targets

An attack goes at the first press, whoever is picked; nothing is held back or warned of for whom it hits (ADR 0612).
`FightSides.whose()` only says whose side somebody is on, for the battle line, the room list's colours and help spells:
the group, followers and own mount are ours; players by MUME's `type`; NPCs by `data/mobs/mobs.json` `side`, then by the
words of the name (`data/ui/name_sides.json`). Tab (`TargetState.cycle()`) reaches everyone. The pick is a figure; `target_word()` types its label, an unshared keyword, or
`N.keyword` in `Room.Chars` order. For `RoomChars.SETTLE_SECONDS` 0.5 after the room changed under a pick, presses send
nothing. A lost pick is not silently retargeted.

### Quick actions and armed actions

`SmartPanel` ranks `data/ui/smart_panel.json` rows (`ActionModel.ranked()`, `choose()`): one large offer and two
alternatives, drawn by the strip under the minimap (`QuickStrip`, Quick actions). A press calls the band's own
function: one command, one wait. Armed actions (`ActionModel.arm()`) are plain data and a highlight: lit when their
row holds, never sent, at most three, 60 s, never against players. Keys `smart.*` are unbound.

## Place actions and doors

**The door's word** (FEAT.369, [ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md)).
One rule, `MapDoorWord`, gives the word the client puts for a door of the body's room: Discovery off, the map's name,
secret doors included; Discovery on with Settings › Discovery › "Door commands use the door's name for" on *Doors I have found*, the
map's name of a door that is not hidden and of a secret door once found (a secret not found is no door); on *Never,
always 'exit'*, `exit` always. A way with no door, or a door the map names none, is `exit`. A name the player typed
this session (`DoorState.note_typed()`) or MUME printed (`MMapper.Room.Door` `name`) wins over the map's
(`SessionController.door_word()`). It replaces the earlier rule (the July 2006 news read as "never the map's name for a
hidden door"): the user, 2026-11-27, chose a setting instead. `$map.door.<dir>`, the door row, the order row,
the keys and Tab completion all read it.

- **Door lines** (FEAT.400, [ADR 0481](../adr/0481-every-input-runs-a-command-line-in-powwow-s-form-and-one-line-engine-d.md)): there is no
  `#door`; a door key or alias is a plain line over the variables (`cast quick 'break door' ${map.door.$1} $1`,
  `open $map.door.north north`, `bash $door`). Bare `$map.door` is the word alone of the room's first secret door the
  setting offers, else `exit` (`SessionController.secret_door_word()`, `MapDoorWord.first_secret_way()`); `$door` reads
  it until the player sets one (Ctrl+Alt+keypad DIR: `#var door=$map.door.DIR DIR`). The client never refuses a door
  line: it goes to MUME, since a key may be pressed before the step before it is processed.
- **Door states** (`DoorState`): open and closed from `Room.Info`/`Room.UpdateExits`; locked, iced, blocked,
  broken, molten from `MMapper.Room.Door {room, doors: [{dir, name, state, since}]}` or a learnt refusal; dropped on
  leaving the room. A state is a flag of its exit for the rules.
- **The door row** (`DoorRow`): the current door, Open, Close, Unlock, Lock, the known door skills (bash, break
  door, pick, block door), Knock and the place actions that apply; `door.*` keys unbound. Its buttons send
  `<verb> <name|exit> <direction>`, the name from the same rule.
- **Place actions** (`PlaceActions`): `data/place_actions.json`, overlaid by `user://place_actions.json` by `id`
  (`disabled` removes one). An entry has `where` (`room` or `any_room`, `exit`, `door` with `door_from`
  user-logs|user|mume, else the name is dropped), `label`, ONE `command` (`$door`, `$dir`, `$spell`, `$container`),
  `requires` (spell, skill, item, mana, moves, position, not, race, level, class; each yes, no or unknown via
  `ActionFacts.meets()`), `alternatives`, `when`/`until` (door states), `unknown` (`ask` or `hide`), `source`,
  `verified`. Shipped: the two Unqalome ice doors ("Melt the ice") and the blocked-door rock.

## Capture mode and the wishlist

`LiveCapture` (Settings › Profiles & Data › "Capture everything MUME sends"; only with the player's
consent, then on unless the profile says no) writes
every MUME line, command and package with its time to `user://captures/live/all-<date>-<time>.log` (50 MB a file,
1 GB in all; a pass phrase as `> [not recorded]`), and windows of lines round the triggers of
`data/ui/capture_wishlist.json` (`need`, `do`, `trigger`, `known`, `before`/`after`, `package`, `status`) to
`<date>.jsonl`, dropping a window that holds a `known` outcome. It sends nothing. `tools/capture_review.py` groups the records, proposes patterns and, with `--all`, summarises an
all-log. Live checks against MUME go through these captures and the `live` tier (`session_live_smoke`).

## The minimum MMapper

`SessionState.MINIMUM` (`quiet` 1, `hidden` 1) is the least `MMapper.Session.State` this client works with, the integration
branch's own; `SessionState.missing()` names what is short, and `SessionController` says it once per connection in Main (a
state without `upstream`, as a test's or a demo's, says nothing). Below it the text fallbacks that once covered an older
MMapper are gone (ARCH.8): `TranscriptFilter`'s own description cut, and `CharAffects`' rules over the player's `affect` and
`condition` events and each `Char.Stat`'s list, so the effects are `MMapper.Char.Affects` alone (MMapper publishes the whole
list after every change and after the first `stat`, even empty, and replays it to a late client). `tests/protocol_frames_smoke.gd`
shows the golden `Session.State` offering the minimum and `ProtocolFrames.char_affects()` reaching `CharAffects`;
`tests/affects_feed.gd` is what a test uses to say "a spell took hold" as MMapper's tracker would.

`MMapper.Session.State`'s `packages` lists what that MMapper sends of the packages the client stops parsing text for
(`Account.Reply.prompt`, `Char.Affects`, `Char.Consider`, `Char.Needs`, `Char.Refused`, `Comm.Group`, `Room.Social`,
`Xml.Element.verb`); `SessionState.packages` holds it and `SessionState.mapper_sends(name)` asks. Nothing in `src/` asks: the
client keeps no text reading for an older MMapper (the user runs one MMapper build everywhere, 2026-11-03), so each of those
packages is the only source of what it carries. The architecture
smoke's `package_gate` count (allowlist 0) keeps a gate from coming back. `tests/protocol_frames_smoke.gd` checks the golden
list through `ProtocolFrames.session_state()`.

## Interim text parsers

The client reads MUME's text in these places only, each until the named package arrives from MMapper. The architecture
smoke counts them (`mume_text`: a terminal-text handler or a function of its file it calls, using `contains(`, `begins_with(`,
`ends_with(`, `match(` or `RegEx.`); the allowlist is today's, may only shrink, and names the retiring package or ticket per file
under "reasons". A new reader goes to MMapper first; the list below must change with the allowlist. ARCH.8 slice 1 is done: refusals (`MMapper.Char.Refused`, including follow/protect) and the movers' verb (`move_in`/`move_out` `verb`) come as packages and the client's own readers are deleted. ARCH.8 is closed: the account prompt (`Account.Reply` kind `prompt`, listed as `Account.Reply.prompt`; the login state was MMapper's already), the group channel (`MMapper.Comm.Group`, read by GroupCalls), the needs, the verdict on `consider`, the socials and the effects all come as packages, and the fallbacks for an older MMapper are deleted.

| File | Reads | Retires with |
|---|---|---|
| `session/action_model.gd` | timed states' begin/end lines (`heard()`) | a state package |
| `session/examine_capture.gd` | an examine reply's end, a figure leaving (6.4) | `Char.Consider` / an examine package (FEAT.58) |
| `hud/group_calls.gd`, `hud/account_screen.gd` | a speech line's `group:` (other channels); the `info` reply's text up to the prompt MMapper names | `Comm.Channel.Text` carrying the channel (FEAT.34 follow-up); the reply as a package |
| `hud/live_capture.gd` | a package name in the capture filter (not MUME text) | stays |

Also still text and not yet counted by name: `QuietRead`'s typed path (`quiet` < 1; the minimum makes it dead code, ARCH.8
part 2), `ExaminePopup`'s own `_gear` store.

## Contracts and invariants

1. MUME text is parsed in MMapper and named by `Protocol` constants (`tests/architecture_smoke.gd`, "protocol");
   client-side text readers are the "Interim text parsers" below, counted by the `mume_text` kind of the architecture smoke.
2. Nothing is sent without a press, and one press sends one command (`SmartPanel.press()`; `PlaceActions` refuses a
   `commands` list), except the documented reads: `QuietRead` (`prac`, level), the collector's looks, the
   inventory's and shop's reads, each with an `AutoCommands` line. `ActionModel`, `FollowersState`, `PlaceActions`
   and `DoorState` have no sender.
3. A door's word in a command comes from one rule, `MapDoorWord` by the Discovery setting, under a name typed or
   printed this session (`SessionController.door_word()`); `tests/map_doors_smoke.gd`. `PlaceActions`
   `door_from` keeps its own source.
4. GMCP `Group` is the authority on the group; text gives only timed overlays (`GroupState.settle_overlays()`).
5. Gags, levels and marks touch the Log only; the Transcript keeps every line (`CommandEngine.fate_of_entry()`).
6. A pass phrase is never written to the Transcript, Log or captures (`LiveCapture`, `ExamineCapture.login_noted`).
7. The action model never blocks on an unsaid fact, and only a verified, not held block stops a first press
   (`ActionModel.may_send()`); walking and flee always send.

## How to verify

Fast tier (`tests/tiers.txt`; `tools/verifier.sh` and gates): `protocol_smoke`, `xml_stream_smoke`,
`transcript_filter_smoke`, `char_affects_smoke`, `quiet_read_smoke`, `important_log_smoke`, `line_fates_smoke`, `client_actions_smoke`,
`log_settings_smoke`, `collector_smoke`, `mob_gatherer_smoke`, `socials_smoke`,
`friends_fight_smoke`, `first_press_smoke`, `fight_sides_smoke`, `exact_target_smoke`, `fight_tethers_smoke`,
`follow_protect_smoke`, `group_sync_smoke`, `group_minimap_smoke`, `followers_state_smoke`, `order_bar_smoke`,
`trade_windows_smoke`, `shop_window_smoke`, `item_stats_smoke`, `action_rules_smoke`, `action_model_smoke`,
`action_cutover_smoke`, `smart_panel_smoke`, `armed_actions_smoke`, `door_row_smoke`, `place_actions_smoke`,
`refused_events_smoke`, `noride_warning_smoke`, `live_capture_smoke`. Map tier: `combat_smoke`, `rider_combat_smoke`,
`highlight_smoke`. Nightly: `combat_timing_smoke`, `collector_perf_smoke`. Live: `session_live_smoke`. Python:
`python3 -m unittest tests.test_capture_review tests.test_import_item_stats tests.test_merge_mumedb
tests.test_mob_sides`. Pictures: `tools/transcript_filter_capture.gd`. Run one with `tools/quick_gate.sh name_smoke`.

## History

`git show docs-archive-d6:docs/<old>.md` for action-rules, combat, combat-messages, group-fight, charmies,
collector, socials, shops-and-guilds, transcript-filter, item-stats, capture-wishlist and live-checklist.
