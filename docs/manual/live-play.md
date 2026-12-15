---
status: current
checked: 2026-11-12
---
# Live play tests: the user's character in the real game

**For**: checking a client change, or taking UI pictures, online in MUME with the user's own character (Idwar), through
an MMapper sandbox and `tools/live_play_driver.gd`. Nothing plays by itself: a session writes one command, reads the
result, writes the next. Worked through on 2026-11-12 (the UI/UX review captures).

Paths: `<storage>` is the `storage/` folder beside the checkouts (scratch); `<host>` is machine.conf `TEST_HOST`
(`tools/machine.sh --show`), where Godot runs. Run the steps below on `<host>` (over ssh from a laptop) unless said.

## Before: ask, then tell

1. The user's yes in your own session, for this test: it plays their character and their money (rent). A yes passed on
   by another session is not enough; ask the user directly.
2. Tell the user when the character goes online and again when it is rented and offline.
   Only the user's own test character (Idwar), in the safe parts of Bree first. Never attack men, elves, dwarves,
   hobbits or other free-folk NPCs; fight only a clearly hostile creature when the test needs it, and say so first.
   Allowed trades (2026-11-02): buying and selling the cheapest shop items and selling his shield; list every trade made.
3. The driver runs off-screen (xvfb), so SCREEN `ask` is not touched; it is still a capture (CAPTURES), so asked anyway.

## 1. A play worktree (never the shared checkout)

The client no longer writes what it observes into the checkout (FEAT.417, ADR 0175: it keeps it in
`user://play/` and sends it as reviewed updates), but the run still builds caches and logs beside it. Use a detached worktree of `origin/main` (or of the branch under test):

```
git -C <indemma> fetch -q origin
git -C <indemma> worktree add --detach <storage>/play-test/wt-ui origin/main
cd <storage>/play-test/wt-ui && nice tools/worktree_setup.sh      # store files, .godot cache, native libraries
```

**See**: `sync_checkout: import not needed` and the two `native: ... is there` lines. At the end, switch back to the
checkout you are keeping and run `python3 -B tools/worktree_remove.py PATH` with the play worktree's path.

## 2. The MMapper sandbox

A separate MMapper with its own settings folder, so the user's own MMapper and its config are never touched. The
sandbox config is `<storage>/play-test/xdg/MUME/MMapper2.conf`: frontend protocol on, port 4253; MUME at mume.org:4242;
the sandbox mapper uses an XML export. Indemma reads its own [map seed](../current/map-seed.md). Use the release build of the MMapper `mume3d` branch; rebuild it first when
`git -C <MMapper> log -1 --format=%ci mume3d` is newer than the binary.

```
cd <storage>/play-test
XDG_CONFIG_HOME=$PWD/xdg XDG_DATA_HOME=$PWD/xdg-data setsid nohup xvfb-run -a <MMapper>/build-release/src/mmapper \
    > mmapper-live.log 2>&1 < /dev/null &
ss -ltn | grep -E ':4253|:4352'          # both listen: ready
```

**Trap**: port 4253 already taken means another sandbox or the user's MMapper is up; do not start a second one, ask.

## 3. The driver

```
cd <storage>/play-test && mkdir -p inbox out          # move an old out/ aside first (out-<date>), never mix sessions
cd wt-ui
XDG_DATA_HOME=<storage>/play-test/xdg-godot setsid nohup xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY \
    INDEMMA_TIMEOUT=0 ./run.sh --script tools/live_play_driver.gd -- --map=<store>/maps/<current map> --mmapper=ws://127.0.0.1:4253 \
    --no-profile --inbox=<storage>/play-test/inbox --out=<storage>/play-test/out \
    --login-file=<storage>/play-test/login.env > ../driver-live.log 2>&1 < /dev/null &
```

**Trap: the 15-minute limit.** `run.sh` wraps every script run in `timeout` (`INDEMMA_TIMEOUT`, 900 s by default): the
driver is killed after 15 minutes and the character is left linkless in the game (pulled into the void, then dropped,
FEAT.195). For live play start it with `INDEMMA_TIMEOUT=0` (no limit) in front of `./run.sh`, inside the `env` above.

**Trap: `--no-profile` plays no profile.** The character's own aliases, bindings, variables and buttons (the Character
profile's `aliases-<name>.txt` and its twins) are not loaded, so a typed alias reaches MUME raw. To play with them
(not tried yet, FEAT.264): copy the character's profile (`profiles/`) and its rules files from the user's client data
into the sandbox's `user://` (under `<storage>/play-test/xdg-godot`), and start with `--profile=<name>` instead of
`--no-profile`; never point `XDG_DATA_HOME` at the user's own folder.

`XDG_DATA_HOME` keeps the client's `user://` (settings, profiles) in the sandbox, not the user's. For 1920x1080 pictures
start a second run with `-screen 0 1920x1080x24`. **See** in `out/events.log`: `ready: link connected, role driving`.
`login.env` holds `account=`, `character=`, `password=` lines; never print, copy or commit it. Though started with
`--no-profile`, the run counts as logged in once MMapper speaks: no world or HUD until the character is in, and the
start window after MUME closes the connection (FEAT.237), as a player sees it.

## 4. Commands

From any machine with the checkout: `tools/live_play_cmd.sh "cmd" "cmd" ...` (one argument a command; it waits until
the driver took each and prints the new events). The command list is the driver's header (`tools/live_play_driver.gd`).

```
tools/live_play_cmd.sh "login" "wait 8"              # MUME stops at the account menu ("Account>")
tools/live_play_cmd.sh "send play Idwar" "wait 10" "where"
tools/live_play_cmd.sh "shot 05-hud" "ui_buttons " "windows"
tools/live_play_cmd.sh "press Inventory" "wait 3" "shot 11-inventory" "key Escape"
tools/live_play_cmd.sh "find Armoury" "walkto 3887" "press Trading" "wait 5" "shot 12-shop"
```

- `login` answers the account prompts only; the character is entered with `send play <name>`.
- `press` matches a button's text or tooltip (`ui_buttons ""` lists them with positions); popup-menu entries are not
  buttons: `click X Y` on them (find the place on a shot first).
- Settings tabs, the map key (`key m`) and Escape work; a confirm dialog is closed with `press Cancel`.
- The account menu lists every character with host names: keep events.log on `<host>`, quote nothing from it.
- Pictures land in `out/shots/`; copy them where the work needs them (a review: beside the review file).

**The driver's gaps** (2026-11-12 live checks; FEAT.264 tracks them): `key` sends the keys one after another without
modifier flags, so a chord such as Ctrl+Shift+Esc never reaches the game as one; there is no right click (Consider,
the room menu); GMCP packages are not written to events.log (whether Room.Chars came cannot be read); and events.log
records the lines typed, not the lines the client sent after aliases. Test those by hand or wait for FEAT.264.

## 5. After: rent, stop, tell

1. Walk back to an inn and `send rent` (the Crown of Arnor Inn, #3926, in Fornost is Idwar's), wait for "Rented".
   A character left linkless is pulled into the void and dropped (FEAT.195).
2. `tools/live_play_cmd.sh "stop"`; then stop the sandbox: the pid listening on 4253 (`ss -ltnp | grep :4253`), `kill`.
3. Remove the play worktree; keep `out/` as the session's evidence (scratch: copy what must last into the ticket's or
   review's folder).
4. Tell the user the character is rented and offline, and write in the hand-over what was done in game, where.
