---
id: "FEAT.471"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "architecture_smoke: net_edge forbid holds at 0 on main"}
topic_plan: "self"
fast_check: "tests/architecture_smoke.gd"
deep_check: "tests/architecture_smoke.gd"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "b6d2fd0b237a", "verdict": "land", "check": ["architecture_smoke", "launcher_install_smoke"], "source": "storage/small-fixes-1225/review-471.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/471-net-edge-1225@b6d2fd0b237ab60e8c5aadc5d0628b4e05b6c6a0"
worktree: "mume3d-net-edge-471"
stage_note: "reviewed LAND, quick_gate --landing PASSED (5/5 + 18 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-net-edge-471", "branch": "feat/471-net-edge-1225@b6d2fd0b237ab60e8c5aadc5d0628b4e05b6c6a0", "started": "2026-12-25T22:26:13Z"}
---

# FEAT.471 — ADR 0223 slice 6: the net_edge contract rule (no network parsing outside the decoders)
## Goal and scope

The user, 2026-12-03 (exact words): "Network has to run flawlessly. No unknown kind of message should be able to shake and break the engine, the game and the renderer" (ADR 0223). Audit: <storage>/net-robust-1203/AUDIT.md.

The net_edge contract rule: no JSON.parse_string, bytes decoding or package reading on network data outside the
decoders (the transports' decoder, FindsShare's reader of FIX.822, the launcher's manifest reader); an architecture
forbid at 0 with the decoders allowed.

## Acceptance

- The forbid holds at 0 on main.

## Validation

architecture_smoke.

## Decisions and evidence

- Children (2026-12-03): FIX.838 (invalid UTF-8 on the WebSocket, audit A3), FIX.839 (every field a reader reads typed
  in the decoder's shape table, raw casts ratcheted, audit A8), FIX.840 (finds-upload and link-probe answers behind a
  decoder, audit C/E4).
- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after FIX.825 and FIX.822
Blockers / unverified: none

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.

## Independent review 2026-12-25 · b6d2fd0b237a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: b6d2fd0b237a
- verdict: land
- check: architecture_smoke, launcher_install_smoke
- source: storage/small-fixes-1225/review-471.md
- recorded_by: unregistered
