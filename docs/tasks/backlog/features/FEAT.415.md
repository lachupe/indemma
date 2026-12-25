---
id: "FEAT.415"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.415 — Login screen: choose the MMapper link, a separate patched MMapper or the built-in core
## Goal and scope

The user (2026-11-29): "Add mmapper selection to the login screen - connect to existing (patched) or builtin. Only in
case of builtin the new sync is used."

Today the link is chosen by `--link=embedded|websocket`, `run_core.sh`, or the `link` key in `user://map-loader.json`
(ADR 0172, src/runtime/session/link_choice.gd). Add the choice to the login/start screen: **a separate patched MMapper**
(WebSocket, its address, today's default) or **the built-in core**. The choice is kept as the `link` setting; a flag still
wins for one run. Only the built-in core uses mumesync (FEAT.414); the separate MMapper keeps its own path machine and
its server ids.

## Acceptance

- The start/login screen offers both, shows which is chosen, and remembers it.
- Built-in without the library: the option is shown disabled with the reason.
- The HUD link line names the side ("MMapper connected" vs the built-in core).

## Validation

start_screen_smoke / login_dialog_smoke extended; tools/quick_gate.sh.

## Decisions and evidence

ADR 0172 (one link, two transports). The user's words above.

## Handoff / resume

Updated: 2026-11-29 Europe/Berlin
Commit: none (ticket only)
Implemented: nothing yet.
Validation: none.
Next action: the laptop's sub-session, with FEAT.414.
Blockers / unverified: none.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: ba572cfc1 (2026-11-29) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Refresh 2026-12-22

On main since 2026-11-29: ba572cfc1 (old history, came over with the import aed458f614 of 2026-12-01). "Implemented: nothing yet" in the handoff is wrong: the start screen offers the link, src/runtime/app/start_controller.gd holds its words. Open: an independent review and the named check (tests/start_screen_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
