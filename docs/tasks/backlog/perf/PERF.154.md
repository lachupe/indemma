---
id: "PERF.154"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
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
