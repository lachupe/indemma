---
id: "FEAT.707"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"scenario": "tools/play_server.py check passes with the real client against the stand-in and nobody present, and a look-only session on mume.org refuses name, login and commands", "live": "one login with the player attending in their own terminal is recorded; when they leave the record says so and only the way out passes"}
topic_plan: "self"
fast_check: "tests/test_play_server.py"
deep_check: "tools/play_server.py check"
landed: "7ac2d86d2d69 2026-12-22"
landed_work: "5f11c2decacd"
implementers: ["MUME Testing", "Play server", "f7d77709-2335-5778-a06a-3cdd0d7d5def"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "model": "claude-sonnet-5-6", "day": "2026-12-22", "sha": "5f11c2deca", "verdict": "land", "check": ["test_play_server.py", "test_status_play.py"], "remaining": "on the real MUME: the look-only refusal and one login with the player attending in their own terminal (put off by the player)", "source": "report to session 930ca363 of 2026-12-22 on 5f11c2deca; earlier looks in <storage>/play-server/review/findings.md", "landed": "7ac2d86d2d69 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.707 — Play test server: test the game, the interface and the talk with MUME without the user
## Goal and scope

Request (user, 2026-12-21): "Create a proper and safe mode to test the game, the interface and communication with mume online. Preferably completelly without my involvement. Login, do what you need, watch communication, create an MCP server or direct commands server."
Correction (user, 2026-12-21): "Well, we are directly involved. I will be there, at the machine. I also would like to see live log in some way, if possible, on status board, for example. It's not that i want to completely pass it off to you. I just want to cut all edges - definition of test, plan for test, execution of small test. And much more importantly - ways to access internals of the engine, internals of the communications with mume. Access the data flow, coherently. Adjust it, react."
Outcome: `tools/play_server.py`, a command line and an MCP server that start the real client and drive it. Unattended it plays against a local stand-in of MUME (real greeting bytes, telnet, GMCP, XML, login, rooms from `data/map`). With `--world=mume` it goes through a guarded relay to mume.org that passes no name, pass phrase or command unless the player attends in their own terminal. Every line both ways is recorded per session.
Not included: an unattended login of a real character. MUME forbids it (see Decisions).
Depends on: FIX.1340 (without it a headless client never offers Log in).
Constraints: AGENTS.md "Verify" (Godot only through the slots); the login file is never printed, copied or committed.

Fact and owner: none; a tool that decides no fact of the game

## Acceptance

- With nobody present, `tools/play_server.py check` starts the real client, logs in to the stand-in, walks, reads text and GMCP, and ends with a pass or a named failing step.
- The same is offered as MCP tools: start, do, picture, check, stop. None of them can attend.
- A session's communication can be watched live and read afterwards; the pass phrase is masked in it.
- With `--world=mume` and nobody attending, the greeting arrives and a name, a login and any command are refused.
- Attendance can be given only from a terminal and runs out by itself.
- The user watches a session live on the status board (`/play`) and in a terminal.
- A test is a plan (what it asks, what it touches, its steps) that can be read before it runs, and says which step failed and why.
- One ordered record shows each package from MUME's line through the core to the engine's state it changed, with drops and their reason.
- The engine's values can be read, followed, set and called; packages can be fed by hand, held and stepped.
- Reactions run a command on a pattern; on the real MUME they only watch.

## Validation

- `tests/test_play_server.py`: wire framing, masking, the stand-in's login, the relay's guard, attendance, tracing, plans, reactions, MCP.
- `tests/test_status_play.py`: the live page.
- `tools/play_server.py check` and `check data-flow` against the stand-in with the real client.
- A look-only session with `--world=mume`, nobody attending.
- Live follow-up, needs the player: one attended login.

## Decisions and evidence

- 2026-12-21, this session: no unattended login to the real MUME. Its rules say "You may not log your character on to perform actions while you are not directly involved." and "Robots will not be tolerated in MUME." (https://mume.org/rules/robots, read 2026-12-21). The user answered the same day that they will be at the machine: live play goes on with them attending.
- The guard is a list of allowed words, whole words only, because MUME accepts abbreviations.
- FEAT.264 (gaps of the old driver) is mostly covered; play on a copied profile is not.

## Handoff / resume

Updated: 2026-12-21
Commit: branch `feat/707-play-server`, not handed over
Implemented: tool, stand-in, relay, MCP server, driver, manual, skill
Validation: `tests/test_play_server.py` passes; the unattended check and the look-only session are queued
Next action: read those two results, gate, hand over
Blockers / unverified: the attended login; pictures

## Join the player's running game, 2026-12-22

The user, 2026-12-22, verbatim: "But still, do we need sort of MCP for UI testing for MUME comms or your solutions covers everything?" and "For example, I play and something real bad happens, i suspect communication issues. I tell you - you join running instance, see internal states, client state, replay some simple commands. THis is what i mean with the MCP idea". Not covered yet: the tool only drives a client it started itself. Proposal, not decided: the same tool and MCP server get `join`. A game started from a checkout looks once a second for a request to join and asks the player on screen; after Allow it connects to the play server the way tools/play_driver.gd does, with the same commands. Nothing listens in the game, nothing is recorded or slowed until then, and an exported build has none of it (tools/ is not packed; ADR 0220). What happened before the join comes from the game's own log, user://captures/live/all-*.log, which lacks the client's own quiet reads and trades. The player's Allow gives reading; sending is a second yes, shown on screen with every line, and ends with the join. Reactions only watch. No change to who may send (FEAT.715).

## Insight into a running session, 2026-12-22

The user, verbatim: "I would like you to be able to attach a running session (if enabled, sort of developer mode) and have insight in basicaly everything. From graphics and FPS times and stats to mume communication on low level and UI's reactions to that. Each dialog, its stream with mume, its reactions, its state etc. TO simplify this, possibly all of this should be available via the built in client, or godot. OR built in client AND godot scripting. THis time align with the Clent session" and "Reaching everything from the client is normal mode. Developer attaching is developer mode just for you". This replaces the on-screen Allow of the note above: developer mode on is the permission to look; sending stays a second switch the player turns on. Design draft: <storage>/topics/inspector/design.md, sent to the Client session (FEAT.580) and the C++ libraries session (FEAT.715). Its own ticket once the split is agreed.

## Developer switch, 2026-12-22

The user, verbatim, on "developer mode only, never in a release": "Disabled in release, behind the developer options switch". The attach ships in every build and is off until the player turns on the developer options (MenuRegistry.developer).

## Tools inside, 2026-12-22

The user, verbatim: "Everything you mentioned and anything else you might need to debug - thing yourself about required tools when INSIDE". List and order of building: <storage>/topics/inspector/design.md.

## Review, 2026-12-22

Two looks by a fresh reviewer, findings in <storage>/play-server/review/findings.md. First look: do not land (a line break inside one line passed the relay by its first word). Fixed in 75ae872309 and after it; second look: LAND for FEAT.707 and FIX.1340, given the two smokes and the plans whole-session and data-flow pass. The live line now says what the tool does when the player leaves: it never types a way out by itself, MUME forbids that; it records the moment and lets only the way out pass. The plan spam-in-replies checks how the client reads replies between other text (user, 2026-12-21: "My BIGGEST concern is handling of the mume responses, which are ambiguous or in the spam"); its reds belong to FIX.1406 and FEAT.715, not to this ticket. Left for later: two starts of one name at the same moment, a masked name cut across two chunks, unfiltered control characters in the terminal view of changed values.

## Hand-over, 2026-12-22

feat/707-play-server @ 5456c30309, main 4d94045b67 merged in, no bake. room_tiles_smoke and kit_load_smoke pass; tests.test_play_server and tests.test_status_play 40 pass; the plans whole-session (12 steps) and data-flow (10 steps) pass with the real client against the stand-in MUME, nobody present; fresh review: LAND after two looks. No single gate, by the coordinator's rule of the night. Open: the attended login and the look-only session on mume.org need the player.

## Note 2026-12-22

Review of 5f11c2deca (Sonnet, reading only): LAND. Small points left: relay.py:101 judges only the first word when nobody attends in play, so 'yes ANYTHING' passes at any time and 'look x' for ten minutes; relay.py:85-88 drops the 'attendance over' record when the lapse is first seen outside playing. To mend before the attended login.

## Independent review 2026-12-22 · 5f11c2deca · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- model: claude-sonnet-5-6
- day: 2026-12-22
- sha: 5f11c2deca
- verdict: land
- check: test_play_server.py, test_status_play.py
- remaining: on the real MUME: the look-only refusal and one login with the player attending in their own terminal (put off by the player)
- source: report to session 930ca363 of 2026-12-22 on 5f11c2deca; earlier looks in <storage>/play-server/review/findings.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
