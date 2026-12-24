---
id: "FEAT.774"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "5ecc9e93-87be-5f95-9c96-cd78e101d8e7"
verification: {"test": "With MMapper chosen the start window shows the saved address and port, a change is kept in the settings and looked for at once, and a failed look names the address; hidden with the built-in core"}
worker_size: "small"
topic_plan: "self"
fast_check: "start_screen_smoke"
deep_check: "menu_smoke"
stage: "handed-over"
branch: "feat/774-mmapper-address-1225"
worktree: "mume3d-mmapper-address"
assignment: {"session": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "name": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "machine": "archalpha", "worktree": "mume3d-mmapper-address", "branch": "feat/774-mmapper-address-1225", "started": "2026-12-24T23:27:59Z"}
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent, Opus)", "day": "2026-12-25", "sha": "1dc03c379203", "verdict": "land", "check": ["start_screen_smoke"], "source": "storage/small-fixes-1225/review.md", "topic": {}, "recorded_by": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7"}
---

# FEAT.774 — The start window shows and sets the separate MMapper's address and port
## Goal and scope

Request: the user's words below (2026-12-25); the bracketed proposal is the assistant's, accepted with "And yes, add host and port".
Outcome: the start window shows and sets the separate MMapper's address and port.
Unchanged: the saved keys `mmapper_host` and `mmapper_port`, their defaults, `--mmapper=` overriding them for a run, the web export.
Fact and owner: none new; the explorer's connection settings own the values (`connection_settings()`, `update_connection_settings()`).

## Acceptance

- With MMapper chosen, Address and Port stand under the Proxy picker with the saved values (127.0.0.1 and 4243 as shipped); with the built-in core they are hidden.
- A change there is the same setting as in Settings > Connection & Proxy: kept, shown there too, and looked for at once. A change in Settings shows here.
- Play online and Enter use what stands in the fields. While connecting they are held.
- A failed look names the address tried and says to start MMapper or check the address and port.
- With `--mmapper=` the fields show the address really used and cannot be edited, with a word why.
- One name for each choice in the picker, the pill, the menu and Settings: "Separate MMapper" and "Built-in core".

## Validation

- check: start_screen_smoke
- check: start_pick_smoke
- check: menu_smoke
- check: start_service_window_fit_smoke

## Decisions and evidence

The user accepted the address and port. The assistant decided (reversible): the names, and read-only fields under `--mmapper=`.

## Handoff / resume

Next action: the worker builds it, then one independent review.

## The user's words 2026-12-25

When you first start the game and select mmapper option - how do you say where the mmapper is and which port it runs on? [Proposed: address and port under the picker, filled from the settings, the failed look names the address, one name everywhere.] And yes, add host and port. Pick the values from the setting, I think we have mmapper setting, right?

## Independent review 2026-12-25 · 1dc03c379203 · indemma-reviewer (fresh read-only agent, Opus)

- reviewer: indemma-reviewer (fresh read-only agent, Opus)
- day: 2026-12-25
- sha: 1dc03c379203
- verdict: land
- check: start_screen_smoke
- source: storage/small-fixes-1225/review.md
- recorded_by: 5ecc9e93-87be-5f95-9c96-cd78e101d8e7
