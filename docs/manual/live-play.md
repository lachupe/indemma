---
status: current
checked: 2026-12-22
---
# Play tests: the game, its interface and its talk with MUME

**For**: seeing a client change work in a whole session, off screen. One tool, `tools/play_server.py`, starts the real
client (`tools/play_driver.gd`, MMapper's core built in) and puts itself between the client and MUME. It records what both
sides say and takes commands from the command line or as an MCP server.

| World | Other end | Needs the player |
|---|---|---|
| `stand-in` (the default) | a MUME of our own on this machine, on the rooms of `data/map` | no, never |
| `mume` | the real mume.org | to look at the greeting: no. To log in or play: yes, at the keyboard the whole time |

## Why nobody logs in alone

MUME's rules ([robots](https://mume.org/rules/robots), read 2026-12-21): "You may not log your character on to perform
actions while you are not directly involved." An [account](https://mume.org/rules/accounts) has one owner and user. A test
that plays the user's character while they are away risks the account, so the relay sends nothing typed to mume.org unless
the player attends. Use the stand-in for everything that can be shown there. **An agent never runs `attend`, never
imitates a terminal to get past it and never writes the attendance file.**

## Without the player

```
tools/play_server.py plans                 # the test plans; `plan NAME` prints the steps of one
tools/play_server.py check                 # the plan whole-session; `check data-flow` runs another, `--name=play` in a running session
tools/play_server.py start                 # or a session to drive by hand; add --pictures for shots
tools/play_server.py do "ready" "login" "enter" "expect Exits:" "send east" "state"
tools/play_server.py do "world person a grey wolf" "state" "buttons" "press Inventory" "windows"
tools/play_server.py do "watch from=mume holds=Room.Info limit=5" "stop"
```

- `click X Y` and the places `buttons` tells are pixels of the picture `shot` saves. `press` and `buttons` reach popup windows.
- `key Ctrl+L` presses the modifiers, then the key, and lets them go, as a keyboard does.
- A test session uploads nothing: its `INDEMMA_FINDS_URL` is a dead local address unless the caller sets one.
- `do` runs its commands in order and stops at the first that fails (exit 1). `tools/play_server.py --help` lists them.
- A session waits for a Godot slot like any other run; `status` shows the wait and `ready` waits it out. While the machine
  is held for a package until it lands (`tools/machine_lease.py show`) its client ends at once with 75. A session ends by itself
  after 30 minutes without a command, and its client after 15 minutes from `ready` (slot wait and world load do not count against it).
- `expect PATTERN` hears what MUME sent since the last command that did something; `expect from=core PATTERN` hears the core.
- `is`, `isnt`, `has` and `above` check a value of the state (`is 5s room.id 3926`) and wait for it as long as told.
- `connect` opens the link again where it was closed: MUME hangs up on a login that waits, after half a minute to five minutes.
- `send` is a line as the client sends it; `typed` is one as the player types it, aliases and client commands included.
- `world ...` makes the stand-in do what a test needs: a line, a GMCP package, a person, another room, raw bytes, a lost
  link, or MUME's side of an earlier recording (`world replay FILE [speed=N] [cap=S]`, for `wire.jsonl` or timed powwow `.mov`
  logs with `speed=0|instant` or `cap=0` for no delay; `world replay-stop` cancels a running replay).
- Spam, as MUME sends it: `world before|ahead|behind COMMAND LINE` puts a line around the next answer to COMMAND, `before` with a
  prompt of its own, `ahead` and `behind` inside the answer's block.
- Where words land: `placed` lists MUME's lines with the tabs they reached, `lands [2s] TAB WORDS` and `lands nowhere WORDS` check it;
  `read [WINDOW]` gives an open window's words, `reads [5s] WINDOW WORDS` waits for them.
- The stand-in knows moving, doors, looking, a few items, positions, rent and quit. It is no proof of what MUME itself says:
  copy a new line from a recording before teaching it one.
- `--pictures` draws on the GPU and counts as a capture (CAPTURES). With `check NAME --pictures`, a shot (`<NN>-<step>.png` in
  `shots/`) is saved after each passing step that does not already run `shot`.

## A small test: define, plan, run

A test is one file in `tools/play_tests/`. It says what it `asks:`, which `world:` it plays in (`stand-in`, `mume`, `either`) and
what it `touches:`; then each step is a line of words with its commands indented below. `check NAME` runs it, stops at the
first step that fails and says why; the steps also go into the log. With `failure: goes on` in its head the steps are separate
cases: a failed one does not stop the rest, only a failed first step does. Try the commands with `do` first, then write them down.

## The data flow, from MUME to the engine

Everything is one ordered record. Each line says who it is `from`:

| from | what |
|---|---|
| `mume`, `client` | what passed on the wire, made readable: text, GMCP or telnet options. The bytes themselves are beside it, below |
| `core` | one package of MMapper's core as it reaches the client's gate: kept, or dropped and why, and in `changed` the state its readers changed, old and new value. `wire` is the number of MUME's line it came from; `after` the last line before it, where the core made it from text |
| `engine` | state the client changed without a package (its clock, a finished walk) |
| `guard`, `server`, `test`, `note`, `reaction` | what the relay refused, the session itself, the plan's steps, remarks, reactions |

- See it: **Play tests** on the status board (`/play`) or `tools/play_server.py log` in a terminal. Both tell it as a short story
  (`tools/play_story.py`): MUME's words, what was sent, what changed in the game, what was dropped or blocked, the test's steps.
  `log --raw`, the page's "Everything" box and `watch` show every line as recorded.
- Read inside: `state`, `look PATH`, `engine` (frames, nodes, memory, waiting packages). A PATH starts at `MapExplorer`:
  `look readers.vitals`. `follow PATH` adds any value to the state, so its changes appear in the flow.
- Change it: `set PATH VALUE`, `call PATH [ARGUMENTS]`, `feed PACKAGE JSON` (read as if the core had made it, marked `by_hand`).
  These reach the client alone; what the client then sends to MUME still passes the relay.
- Stop it: `hold` keeps the packages before the readers, `step [N]` lets N frames' worth through, `go` runs on.
- MUME's own bytes: `bytes.jsonl` in the session's folder holds what the play server heard and sent, `bytes-game.jsonl` what the game's core did,
  one piece a line in the same form: `from` (`mume` came from MUME, `sent` went to it), `at` (the piece's place in that direction since the connection or
  since listening began, so a missing piece shows), `t`, `bytes` (base64). They are exact, with telnet, GMCP, XML and broken letters as they came. MUME's compression is
  undone in the game's own; the relay to mume.org refuses it, the stand-in uses it. A piece that held the pass phrase or the account's name is `masked`
  and says its true `size`; the start of either at the end of a piece waits for the bytes after it, and
  is dropped when listening stops. As in `wire.jsonl`, the relay masks the account's
  name only until the character is in the game, the pass phrase always. `wire [SECONDS]` spells the game's bytes out; `exact` compares the last connection in both files byte for byte
  (stand-in only) and says how much it could not compare because both sides masked it.
- Trace one line: `trace WORDS` finds the newest text on the screen that holds the words (or `trace #N` an entry, `trace byte N` a byte of
  MUME's) and tells its whole way in `way`, a time on every step: each read of the socket it came in with its part of the line, the joint, the original
  with its colour codes and line ending, every package the core made from those bytes, what the Log's rules and the actions did with it, and each
  place it reached (terminal tab and line number, notice, banner, floating message, sound). The same in fields: `reads`, `line`, `made`. A read is what the game took from
  the socket at once, about every millisecond; two network packets that came closer together are one read, and TLS hides where they were cut.
  `told WORDS` checks in a plan that the last trace says something. What a timer or the client itself caused says so instead of naming bytes. It needs the built-in core and only knows what the record still holds.
  A saved moment is traced without the game: `./run.sh --headless --script tools/trace_moment.gd -- --record=FOLDER/wire.jsonl "--find=WORDS"`.
- React: `react NAME from=core /PATTERN/ do COMMAND`, at most once a second and 50 times. On the real MUME a reaction only
  watches (note, state, look, picture, hold): a character that answers by itself is a robot.

## Look into the game the player runs

For "something is wrong right now": a session connects to the player's own running game like any other text client (FEAT.737,
[ADR 0534](../adr/0534-another-client-may-connect-to-the-running-game-and-mmapper-s-commands.md)).

1. The player switches on Settings › Connection & Proxy › Let another client connect (off as shipped). With the developer options on
   as well the game already holds the last ten minutes when the session comes; without them the record begins then.
2. `tools/play_server.py join` (`--port=N` where the setting has another number), then `do --name=joined COMMAND ...`. `stop`
   leaves; the game plays on. One client at a time: the player's own text client leaves first.

- Look: `about`, `state`, `errors`, `frames`, `dialogs [NAME]`, `story [SECONDS]`, `trace WORDS`, `find WORD`, `look PATH`, `rooms WORDS`, and `watch`
  from the moment of joining. What happened before is in `story`.
- Keep: `moment NAME` holds the ten minutes before now, `save NAME` writes them with the state beside the game's own data.
- Act: `send`, `typed`, `press`, `hold` and the like. The player sees a line in the terminal for every such command, cut after 200
  letters; at a hidden prompt only the command's word. A `hold` ends by itself after ten seconds.
- `set` and `call` change the running client and need Player scripts on, switched on before the session connects: while a client is
  connected nobody can switch them on. The inspector itself and a field for a pass phrase are neither changed nor read. The account's
  name and the pass phrase are masked in every answer, but not in the terminal's own text or a picture, which show what the player
  sees. A phrase is known by being typed or sent while MUME hides it: one under four letters is not masked.
- Every one of these is a command of the client: `#inspect WHAT` reads, `#drive WHAT` acts, typed by hand in the game or in a text
  client (from a key, alias, action or timer only with Player scripts on). A
  tool sends them beside the text, as GMCP `Indemma.Do {"id", "word", "rest"}`, and gets `Indemma.Answer` with the same id, so it also
  asks while MUME hides what is typed. `flow on` brings `Indemma.Flow` for each package and what it changed, `flow mume` brings `Indemma.Wire`,
  MUME's bytes in the form above before the client reads them, `flow all` both in order, `flow off` neither. The bytes need MMapper's built-in core: a
  game connected to a separate MMapper says so. `join` asks for both and reads the bytes into the record as `mume` and `client`.
- This is the player's own character on the real MUME, without the relay's guard. Send only while the player is there and asked for it;
  never a loop or a reaction that sends. `login`, `enter` and `world` are refused.

## As an MCP server

The checkout's `.mcp.json` offers it as `indemma-play` to a session started there. From another folder:
`claude mcp add indemma-play -- python3 -B <indemma>/tools/play_server.py mcp`. Tools: `play_start`, `play_join`, `play_do`,
`play_picture`, `play_plans`, `play_check`, `play_stop`. None of them attends.

## With the player there

1. The user says yes to this test in this session (ADR 0201), and stays to watch.
2. The agent: `tools/play_server.py start --world=mume`, then `do "ready" "expect By what name"`.
3. The player, in their own terminal: `tools/play_server.py attend --character=Idwar --minutes=30`. `--allow=cast,kill` lets
   further words through; `leave` ends it early. It opens the session `play` alone; `--name=OTHER` names another.
4. The agent: `check live-first-steps --name=play`, or `do "login" "enter"` and the test. Say when the character goes online.
5. Walk to an inn, `do "send rent" "expect Account>" "stop"`. Say that it is rented and offline, and list what was done.

What the relay holds to, whatever the client or its interface sends:
- only the attended character enters; the account menu passes `list`, `menu`, `quit`;
- in the game only looking, moving, handling single items and leaving pass, by whole word, so an abbreviation of anything
  else is refused. Speech, fighting, trade and `drop all` need `--allow` where they pass at all;
- `change viewer external` passes: the client sends that one line at every login;
- one command in one line: a control character or a `;` inside it is refused, so nothing rides behind an allowed word;
- one answer to each login prompt, at most 20 lines in 10 seconds;
- when the attendance ends the record says so, and only the way out passes: moving for ten minutes from that moment, then `rent` and
  `quit` alone;
- when the client dies in the game the relay keeps the connection: finish with `do "line rent"`. `stop` refuses while the
  character is in the game.
- the first request of the system to end it is only recorded while the character is in the game; a second one, or `stop linkless`, leaves
  the character there without a link. `refused LINE` asks whether the relay would hold a line back and sends nothing;
- trade opens only by the player's own `--allow=buy` or the like. Allowed trades (2026-11-02): buying and selling the cheapest shop
  items and selling his shield; list every trade made.

The login file is `<storage>/play-test/login.env` (`account=`, `password=`); never print, copy or commit it.

## What is kept

`<storage>/play-server/<time>-<name>/`: `wire.jsonl` (both sides, in order; account name and pass phrase replaced), `bytes.jsonl` and `bytes-game.jsonl`,
`client.log`, `server.log`, `shots/`. A live recording holds other players' names and the hosts in the account list: keep it
there, quote nothing of that from it.
