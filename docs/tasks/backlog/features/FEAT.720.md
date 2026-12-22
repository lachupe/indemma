---
id: "FEAT.720"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "C++ libraries and sync: finish and land"
verification: {"scenario": "A client that is already running, developer options on, is joined by tools/play_server.py join; about, errors, look, find, story, frames, moment and save answer; with the options off the join gets no answer"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd"
deep_check: "tools/play_server.py join against a second running client"
stage: "handed-over"
branch: "feat/720-inspector@c2aa76af5abd6ecb1fd1d84147b2d2a14f77b0aa"
worktree: "cpp-libs-sync-67c3e0"
stage_note: "Review LAND on this SHA; five smokes, join and cost green on 18d5702a1d (code identical), text checks clean. No bake. After FEAT.707."
assignment: {"session": "930ca363-2328-486c-9f19-35345df82498", "name": "C++ libraries and sync: finish and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "cpp-libs-sync-67c3e0", "branch": "feat/720-inspector@c2aa76af5abd6ecb1fd1d84147b2d2a14f77b0aa", "started": "2026-12-22T10:18:47Z"}
implementers: ["930ca363-2328-486c-9f19-35345df82498", "C++ libraries and sync: finish and land", "Play server", "f7d77709-2335-5778-a06a-3cdd0d7d5def"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "c2aa76af5abd", "verdict": "land", "check": ["inspector_smoke"], "source": "<storage>/play-server/review/findings-720-third.md", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
---

# FEAT.720 — Inspector: look into the running game, from the built-in client and for an attached session
## Goal and scope

Request (user, 2026-12-22): "I would like you to be able to attach a running session (if enabled, sort of developer mode) and have insight in basicaly everything. From graphics and FPS times and stats to mume communication on low level and UI's reactions to that. Each dialog, its stream with mume, its reactions, its state etc. TO simplify this, possibly all of this should be available via the built in client, or godot. OR built in client AND godot scripting."
Corrections (user, 2026-12-22): "Reaching everything from the client is normal mode. Developer attaching is developer mode just for you"; "Disabled in release, behind the developer options switch"; "Everything you mentioned and anything else you might need to debug - thing yourself about required tools when INSIDE"; "Focus on debugging tooling".
Outcome: one inspector in the game; an agent on the same machine joins the player's running game through it (`tools/play_server.py join`, MCP `play_join`).
Not included: the player's `#inspect` command and script API (Client session, its own ticket after FEAT.580); sender and answer of each line (ADR 0520).
Design and the full list of tools: `<storage>/topics/inspector/design.md`
Depends on: FEAT.707 (same branch base)
Constraints: ADR 0520, ADR 0121; developer options are the existing switch (MenuRegistry.developer)

Fact and owner: new: client.inspector, `src/runtime/app/inspector.gd`; the branch adds the row

## Acceptance

- With the developer options off, a running game does not answer a join, records nothing and keeps no file.
- With them on, `join` gives version, link, renderer and window of the running game, and a sign on the screen says a session is attached.
- `errors`, `look`, `find`, `frames`, `dialogs`, `story`, `state` answer; `moment` and `save` keep the last ten minutes.
- A visitor may send, press, set and call; each is shown to the player in the terminal. Typed code needs Player scripts, which a visit cannot switch on.
- The pass phrase and the account name appear in no answer, record or saved file.
- After the visit ends, or the developer options go off, nothing is held and the sign is gone.
- The record's cost per frame in developer mode is measured and named here.

## Validation

- `tests/inspector_smoke.gd`, `tests/test_play_server.py`, `tests/protocol_decoder_smoke.gd`, `tests/architecture_smoke.gd`
- `tools/play_server.py check data-flow` (the test tool now runs through the same inspector)

## Decisions and evidence

- The test tool's own reader and recorder (tools/play_inside.gd, tools/play_flow.gd) moved into the game; no second copy stays.
- Agreed with the Client session, 2026-12-22: one entry `ask(word, args)` returning copies, one signal `flowed`; reading words only for `#inspect`; one evaluator, theirs.
- No tick of its own for acting: the user, 2026-12-22 (below).
- The refusals (Player scripts, the inspector itself, pass phrase fields) keep an attached session honest; they are no wall against a program of the same user, which could change the settings file itself. The wall is the developer switch, localhost and the two words in the call file.

## Handoff / resume

Updated: 2026-12-22
Commit: branch `feat/720-inspector`, FEAT.707 merged in
Implemented: inspector, attach, join; the fresh review of 2026-12-22 (<storage>/play-server/review/findings-720.md) answered
Validation: Python tests pass; the smoke test has not run to its end yet
Next action: read job play707-inspector, then join a second running client
Blockers / unverified: all of it

## The user's decisions, 2026-12-22

In this session, verbatim, asked whether the "Attached session may act" tick goes so that commands can be sent as the character with the developer options alone: "Yes, you can send commands, execute scripts etc". Through the Client session the same day: "Attached session is allowed to drive whatever is needed. Player scripts needs to be on too, agreed. Allow connections only from localhost per default. From one IP only. Default localhost." and "Yes! Attached can do anything". So: no second tick; each action of a visitor is shown in the terminal; the acceptance line about the tick is void. Typed code (gd, theirs) needs Player scripts on; calling a function of the game (call) does not. Another address than localhost: later, with encryption.

## Settings page, 2026-12-22

The user, 2026-12-22, relayed by the Game UX/UI session (FEAT.725): "Add developer menu in settings. Place developer menu as first. Consider, what else belongs. Tell MUME Testing session that his option belongs here. Remove developer menu from the usial settings drop down, place everything in this tab, everything that survives and is still needed." The inspector adds no row of its own today: it follows MenuRegistry.developer, the first row of that page. A later "Allowed address" row goes to Settings > Developer, group "Inspector" (SettingsWindow.PATH + "/" + SettingsWindow.DEVELOPER), registered in src/runtime/app/inspector_attach.gd.

## Before hand-over: tooltip, 2026-12-22

Agreed with the Game UX/UI session (FEAT.725): once the Developer page is ready they send its SHA; rebase on it and add to the tooltip of the row "Developer options" that it also lets a session on this computer attach and act. Not before, both branches would change the same row.

## State, 2026-12-22 09:35, handed to the laptop session

The user, 2026-12-22: "Can we join your session with the C++ session for a wrapup and handover it to the laptop?" Handover: <storage>/play-server/HANDOVER.md. FEAT.707 and its spam plan are merged in. Two review looks (<storage>/play-server/review/findings-720.md): the safety points are closed in the code. The game has never run with it; the first run is queued as job play707-inspector on arch. Open: that run, the record's cost per frame, joining a second running client, the tooltip of the Developer options (FEAT.725). Never run it on the edit machine (user, 2026-12-22: "I guess we should not test on a laptop much. THis might trigger security concerns.").

## First runs in the game, 2026-12-22

Branch @ 80224d2bd2. Found and fixed: with the developer options off the record ran all the same, since Godot turns _process on for a node as it becomes ready (acceptance line 1); Inspector held MapExplorer, now Contexts and peers from ExplorerRoot.wire_controllers(); pictures through GpuReadback.screen(); a saved moment is written on the writer thread; no compiled pattern holds a name. inspector_smoke: 54 checks green on 75b9bd83f2, with client_scripts, protocol_decoder and quiet_read; the architecture rules are being run on 80224d2bd2. A second running game joined on arch in its own data folder (`<storage>/play-server/20261222-100303-join`): about, state, errors, frames, dialogs, story, find, windows answer; changing the inspector, login and a picture outside its folder are refused; stop, then a second visit answers. Open: the cost on a busy session (job play707-cost), one fresh review of the changes since b1fce1b520, the tooltip (whichever of this and feat/developer-page-1222 lands second).

## Third review and its fixes, 2026-12-22

Fresh review of 80224d2bd2: FIX FIRST (`<storage>/play-server/review/findings-720-third.md`). Fixed on 468d3da0a0, not run yet (job play707-chain: import, five smokes, join, cost): the save did not compile; a line sent while MUME hides what is typed is kept as a phrase, whoever sends it; a saved moment is masked again as it is written; a name after a colour code is masked. Known and meant: the account name stays in memory for the run, options off too, so that older terminal lines can be masked when the options go on; it is never written or answered. An account named like a JSON word (true, null) makes answers fail closed.

## Green, and the cost, 2026-12-22

On 18d5702a1d, job play707-chain2 on the test machine: the import has no parse error; inspector_smoke, client_scripts_smoke, protocol_decoder_smoke, quiet_read_smoke and architecture_smoke pass; a second running game was joined, refused what it must, and was joined again. The record`s cost with the developer options on, headless on the stand-in, about four lines and packages of a fight a second for a minute and a half, machine loaded: 0.376 ms a frame, worst 10.99 ms (1341 frames, 2171 entries, 1.76 million letters kept). Nearly idle: 0.065 to 0.114 ms a frame. With the options off it does not run.

## Independent review 2026-12-22 · c2aa76af5abd · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: c2aa76af5abd
- verdict: land
- check: inspector_smoke
- source: <storage>/play-server/review/findings-720-third.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Independent review 2026-12-22 · c2aa76af5abd · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- model: claude-opus-5-6
- day: 2026-12-22
- sha: c2aa76af5abd
- verdict: land
- check: inspector_smoke
- source: <storage>/play-server/review/findings-720-third.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
