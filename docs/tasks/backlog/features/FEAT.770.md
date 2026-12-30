---
id: "FEAT.770"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "MUME Cockpit"
verification: {"test": "wave4_text_core_smoke and menu_smoke: client messages stand under System in order, not in the Log; grey dot for them alone, yellow for people"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke"
deep_check: "menu_smoke, log_hookup_smoke, wave4_dialogs_smoke in quick_gate"
stage: "in-progress"
branch: "feat/770-system-tab-1230"
worktree: "mume3d-system-tab-1230"
stage_note: "user 2026-12-30: start with this already"
assignment: {"session": "f50c2f20-4afb-5db1-b857-cac41e9b5c54", "name": "MUME Cockpit", "machine": "archalpha", "worktree": "mume3d-system-tab-1230", "branch": "feat/770-system-tab-1230", "started": "2026-12-30T10:34:59Z"}
implementers: ["MUME Cockpit", "f50c2f20-4afb-5db1-b857-cac41e9b5c54"]
review: {"reviewer": "independent reviewer (fresh context)", "day": "2026-12-30", "sha": "05413e2d12f6", "verdict": "land", "check": ["wave4_text_core_smoke", "log_hookup_smoke", "link_quality_smoke", "top_strip_smoke", "mumecore_godot_smoke"], "source": "reviews-770/review.md in storage", "topic": {}, "recorded_by": "f50c2f20-4afb-5db1-b857-cac41e9b5c54"}
---

# FEAT.770 — A System tab in the Communications window keeps the client's own messages with their times
## Goal and scope

Request: the user, 2026-12-24 (below) and 2026-12-30: "And start with this already." / "Same dot place. No new messages at all - no dot" /
"new messages - yellow dot" / "Only system message - gray dot." / "move all system messages from the log to this stream." /
"Lost connection - on the screen, in the ping up right panel and in the connectivity icon up right panel. And add info to this new chat log"
Outcome: a System channel in Communications holds the words of `ui.tell()` with their time; they leave the Log; the line above the bars stays.
Constraints: ADR 0608. No bake: client code only.

Fact and owner: the client's own messages; owner `CommsFeed.on_system()`, fed by `StatusNotice.told`.

## Acceptance

- A client message shows on the line above the bars and in Communications under System with its time, and not in the Log.
- No dot with nothing new; yellow with anything said; grey with client messages alone; opening the window clears it.
- A channel set kept before this shows System; switched off it stays off and gives no dot.
- With one speech channel and System shown, a quick reply still goes to that channel.
- The answer to a typed `#` command stays in the Log.
- Three pings in a row without a reply while MUME is connected: red "no reply" in the ping field, a broken red link mark, one red line above the bars and under System; the return is said.
- A closed connection stands once under System with its reason, beside the start window's notice.

## Validation

`wave4_text_core_smoke` (channel, order, dot, kept switch, reply), `menu_smoke` (told failure under System and not in the Log),
`log_hookup_smoke` (lost connection under System), `mumecore_godot_smoke` (the true reason, through the built-in core), `link_quality_smoke` and `top_strip_smoke` (ping field and link mark), `wave4_dialogs_smoke`, then `tools/quick_gate.sh --landing`. A look by the user in the game.

## Decisions and evidence

ADR 0608.

## Request

The user, 2026-12-24: "But also probably we need some sort of system log? May be as an extra view? In communications dialog?" and "Yes" to filing this: a System tab in the Communications window that keeps the client's own messages (the ui.tell words of FIX.1643: failures, results, data collection, position) with their times. The line above the bottom bars is there "just for now": whether it goes once the tab exists is open. Filed only; not to be built until the user says so.

## Independent review 2026-12-30 · b939d82ef30d · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- day: 2026-12-30
- sha: b939d82ef30d
- verdict: land
- check: wave4_text_core_smoke, log_hookup_smoke, link_quality_smoke, top_strip_smoke, mumecore_godot_smoke
- source: reviews-770/review.md in storage
- recorded_by: f50c2f20-4afb-5db1-b857-cac41e9b5c54

## Independent review 2026-12-30 · 05413e2d12f6 · independent reviewer (fresh context)

- reviewer: independent reviewer (fresh context)
- day: 2026-12-30
- sha: 05413e2d12f6
- verdict: land
- check: wave4_text_core_smoke, log_hookup_smoke, link_quality_smoke, top_strip_smoke, mumecore_godot_smoke
- source: reviews-770/review.md in storage
- recorded_by: f50c2f20-4afb-5db1-b857-cac41e9b5c54
