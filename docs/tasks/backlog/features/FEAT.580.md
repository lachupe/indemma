---
id: "FEAT.580"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Off, nothing runs; on, the manual's scripts run; an include's or import's script rule is left out"}
topic_plan: "self"
fast_check: "tests/client_scripts_smoke.gd"
deep_check: "quick_gate; #script on and the manual's two scripts in a live session"
implementers: ["8cebbf57-8189-506f-ad28-233e17b8a30d", "Client"]
landed: "89e996d09242 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.580 — Scripting: GDScript from the player's own folder, run by a command
## Goal and scope

The user, 2026-12-09: "As a cheat card, we offer gdscript support, somehow wired through command" and then "Scripting
support? Later i guess."

Design section "Scripting (later)": `#gd EXPRESSION` and `#script NAME ARGS` over files in `config/scripts/`, with a small
API (send, print, variables, gmcp, events). Off by default, switched on by the player, never run from an include or an
imported file: a script has the machine's whole access.

Fact and owner: new: client.scripts, one owner; the building branch adds the row

## Acceptance

- With the switch off no script runs; a script in an imported or included file never runs.

## Validation

Rule tests; quick_gate.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: none until the user asks
Blockers / unverified: later, by the user's word

## Built 2026-12-21

The user, 2026-12-21: "Implement builtin command to run godot script". Built on feat/client-script-1221: #script NAME ARGS (config/scripts/NAME.gd), #gd EXPRESSION; ClientScripts the one owner (fact client.scripts), ClientScript the API (send, command, show, value, set_value, gmcp, on_line, on_gmcp, after, every, wait, tree, stop). Decisions: off as shipped, switched only by a line typed by hand or Settings > Profiles & Data > Player scripts; a rule holding #script or #gd is left out of an include, an #import, an AI reply and an imported config; no variable is filled into #gd; at most 20 lines and commands a second for all scripts; they stop with the link and when they fail. Tests: tests/client_scripts_smoke.gd. Unverified: a live session, the exported release.

## The user on the attach, 2026-12-22

Verbatim: "Attached session is allowed to drive whatever is needed. Player scripts needs to be on too, agreed. Allow connections only from localhost per default. From one IP only. Default localhost." So: running code through an attach needs the developer options and Player scripts both on; one allowed address, localhost as shipped. The attach is MUME Testing's (storage/topics/inspector/design.md); #inspect and an evaluator returning {value, faults} are a follow-up here.

## The user on the attach sending to MUME, 2026-12-22

Asked whether driving includes sending commands to MUME as the character, verbatim: "Yes! Attached can do anything". So no separate send switch; the developer options open it. Player scripts stays required for running code.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
