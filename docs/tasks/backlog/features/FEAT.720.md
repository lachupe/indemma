---
id: "FEAT.720"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Play server"
verification: {"scenario": "A client that is already running, developer options on, is joined by tools/play_server.py join; about, errors, look, find, story, frames, moment and save answer; with the options off the join gets no answer"}
worker_size: "large"
topic_plan: "self"
fast_check: "tests/inspector_smoke.gd"
deep_check: "tools/play_server.py join against a second running client"
implementers: ["Play server", "f7d77709-2335-5778-a06a-3cdd0d7d5def"]
stage: "in-progress"
branch: "feat/720-inspector"
worktree: "mume3d-play707"
assignment: {"session": "f7d77709-2335-5778-a06a-3cdd0d7d5def", "name": "Play server", "machine": "archalpha", "worktree": "mume3d-play707", "branch": "feat/720-inspector", "started": "2026-12-21T23:49:08Z"}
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
- Anything that sends to MUME, presses, sets or calls is refused until the player ticks "Attached session may act"; the tick is off at every start.
- The pass phrase and the account name appear in no answer, record or saved file.
- After the visit ends, or the developer options go off, nothing is held and the sign is gone.
- The record's cost per frame in developer mode is measured and named here.

## Validation

- `tests/inspector_smoke.gd`, `tests/test_play_server.py`, `tests/protocol_decoder_smoke.gd`, `tests/architecture_smoke.gd`
- `tools/play_server.py check data-flow` (the test tool now runs through the same inspector)

## Decisions and evidence

- The test tool's own reader and recorder (tools/play_inside.gd, tools/play_flow.gd) moved into the game; no second copy stays.
- Agreed with the Client session, 2026-12-22: one entry `ask(word, args)` returning copies, one signal `flowed`; reading words only for `#inspect`; one evaluator, theirs.
- Proposal, open: one tick for everything that acts, code included.

## Handoff / resume

Updated: 2026-12-22
Commit: branch `feat/720-inspector`, on `feat/707-play-server`
Implemented: first part written, never compiled or run (the test machine was reserved for the 0.3.0 release)
Validation: none
Next action: compile, smoke test, join a second running client
Blockers / unverified: all of it

## The user's decisions, 2026-12-22

In this session, verbatim, asked whether the "Attached session may act" tick goes so that commands can be sent as the character with the developer options alone: "Yes, you can send commands, execute scripts etc". Through the Client session the same day: "Attached session is allowed to drive whatever is needed. Player scripts needs to be on too, agreed. Allow connections only from localhost per default. From one IP only. Default localhost." and "Yes! Attached can do anything". So: no second tick; each action of a visitor is shown in the terminal; the acceptance line about the tick is void. Typed code (gd, theirs) needs Player scripts on; calling a function of the game (call) does not. Another address than localhost: later, with encryption.

## Settings page, 2026-12-22

The user, 2026-12-22, relayed by the Game UX/UI session (FEAT.725): "Add developer menu in settings. Place developer menu as first. Consider, what else belongs. Tell MUME Testing session that his option belongs here. Remove developer menu from the usial settings drop down, place everything in this tab, everything that survives and is still needed." The inspector adds no row of its own today: it follows MenuRegistry.developer, the first row of that page. A later "Allowed address" row goes to Settings > Developer, group "Inspector" (SettingsWindow.PATH + "/" + SettingsWindow.DEVELOPER), registered in src/runtime/app/inspector_attach.gd.

## Before hand-over: tooltip, 2026-12-22

Agreed with the Game UX/UI session (FEAT.725): once the Developer page is ready they send its SHA; rebase on it and add to the tooltip of the row "Developer options" that it also lets a session on this computer attach and act. Not before, both branches would change the same row.

## State, 2026-12-22 morning

Branch feat/720-inspector @ 2ef8af5233, play server fixes merged in. The parse error "Could not resolve external class member console" was a name clash in console_panel.gd (func tabs beside var tabs), now tab_names. Next: import, inspector_smoke, protocol_decoder_smoke, architecture_smoke, then join a second running client and measure the cost of the record per frame; fresh review; rebase on the Developer page (FEAT.725) for the tooltip. Never on the edit machine (user, 2026-12-22: "I guess we should not test on a laptop much. THis might trigger security concerns.").
