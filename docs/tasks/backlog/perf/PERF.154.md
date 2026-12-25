---
id: "PERF.154"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "1ee489c18f28 2026-12-19"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.154 — Blank-screen stalls at login and when leaving the Blue Mountains instance for the real world
## Goal and scope

Request: the user, 2026-12-18 (laptop), the ticket's title, then on what it looks like: "shadowy look on the screen,
minimap without a map i think and avatar image drawn etc. But not main map". At login and when leaving the Blue
Mountains instance for the real world.
Outcome: arriving at a place (login, relocation, leaving an instance) shows the place within about a second; while
anything is still built the screen says so with progress, never an unexplained dark screen.
Depends on: FEAT.664 (rooms prepared in Loading, kept in RAM), FEAT.655 (lands first); PERF.137, PERF.95 (arrival ring).
Constraints: PERF.148's arrival hold (fact view.arrival_hold, MapWindow.note_building: the view held through a camera
of cull mask 0, sky only) stays the one hold owner; ADR 0404 (prepare at Loading).

Fact and owner: view.arrival_hold -> src/runtime/world/map_window.gd:note_building


Decision, the user, 2026-12-18 (on the arrival hold of PERF.148): "Well, hold it in the loading screen instead. I mean
we do not know where the char will end up being? It does not help much really. Offline chars start in BM. Online chars
have their zone specified in account menu. Do not log a char BEFORE ready to show his place. keep loading progress.
Right now it looks broken". So: (1) a hold shows the loading screen with its progress, never the sky-only view; (2) the
start place is known before login (offline: the Blue Mountains; online: the zone the account menu names) and is built
during Loading; (3) the character is logged in only when its place can be shown.

## Acceptance

- Login and the Blue Mountains exit on the laptop (balanced profile): the held time under 1 s, from the "Built the land:
  N rooms in T ms" line.
- While a hold lasts, a visible line with the rooms built of N (the loading panel's line), not only the log.

## Validation

The perf tour's arrival legs (held time per arrival) on the test machine and the laptop; the user's login.

## Decisions and evidence

2026-12-18 laptop runs (perf/main-thread-pcores-1218 @ 4fd80bbcb1, main 1d87574a6b): every login "Building the land:
112 rooms, the view held until they are built"; "Built the land: 112 rooms in 4861 / 5265 / 5269 / 8624 ms over 55-92
frames, 0 of them with the view shown". Held frames (44 sampled): 59 ms each, main thread busy 53 ms, GPU 3.3 ms (sky
only): all building work for the new place: fill.ladder 5.8, land 3.8, grass.settle 3.7, cover.settle 3.3,
dress.lay.mesh 2.5, props.nodes 2.1, minimap 1.7, side_draw.near 1.7 ms a frame; owners body_room, fill.ahead,
exit_lines.prepare. So the dark screen is about 5 s of single-threaded building of 112 rooms (about 45 ms a room) on
arrival. Fix 1 (the cause): rooms ready before arrival (FEAT.664). Fix 2 (until then): the hold's progress on screen.
Evidence: ~/mume/storage/perf/pcores-1218/run*-stdout.log on the edit machine; the user's frames.jsonl.

## Handoff / resume

Updated: 2026-12-18 (Europe; laptop performance session)
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: fix 2 (hold progress on screen) on a branch; fix 1 with FEAT.664 after FEAT.655 lands.
Blockers / unverified: the Blue Mountains exit not measured yet (only logins).

### 2026-12-18 what an arrival rebuilds and what it costs (laptop, 44 held frames of one login, 2.3 s main-thread work)

The user: "What are we rebuilding? Full rooms? Can we find out what costs most for rebuilding and prebuild full map in
loading screen before logging in?" Each arrival builds the window (112 rooms) on the main thread. Share of the work
(each frame's top six named costs, about 80 % of it): scattered things 33 % (grass.settle 7.0, cover.settle 6.2,
dress.lay.mesh + dress.gather 7.9, props.nodes + props.slot 5.7, side_draw.near + learn 5.2), draw 11.5, fill.ladder
10.9, land 7.1, minimap 3.3, room.shell 2.3, room.ground 2.1. Walls and floor are cheap; what is placed in and round
the rooms is the cost.
Full map before login: not possible at runtime. 30,057 rooms; a built room takes about 1.1 MB of the rooms cache
(5.6 GB holds about 5,213), so about 33 GB (the laptop has 30 GB), and about 20 min at 45 ms a room. Possible: the
start place (112-200 rooms, about 5 s) in Loading before login; and the scattered things moved into the bake
(FEAT.655 side pieces, FEAT.664 rooms; grass, cover, dressing and props next) so an arrival only uploads.

### 2026-12-18 step 2 (the start place built in Loading) — WIP, on hold (the user: "I guss put this one on hold")

Branch perf/start-place-loading-1218 @ 2526593197 (pushed; contains perf/arrival-no-hold-1218 @ 234346f70b, step 1).
Implemented, never run: StartPlace.in_area (account row's area -> the character's last live room in that zone, else the
zone's first RENT room, else its first room); StartupMonitor stage rooms renamed "Building the start place" and
start_again(id) (a run of its own, other steps skipped, settle line marked only); StartupWatch.enter_at(room, entry)
(relocate, run the step again, enter when it settles; offline uses loaded_room, room 1 in the Blue Mountains);
AccountScreen.play_now waits through StartController.enter_online, offline play through enter_offline; fact start.place;
world-streaming doc; tests/start_place_smoke.gd (map tier).
Next action: on the test machine tools/worktree_setup.sh (the .uid of start_place.gd and the smoke), run start_place_smoke,
start_screen_smoke, arrival_hold_smoke, offline_start_smoke, account_screen_smoke; write the ADR (the user's words of
2026-12-18); quick_gate --landing, handover_check, PLEASE LAND; report the start place's time from the smoke's line.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
