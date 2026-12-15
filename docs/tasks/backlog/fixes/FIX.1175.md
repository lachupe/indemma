---
id: "FIX.1175"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Only requested tips wait and live slots reflect scheduler locks"}
topic_plan: "self"
fast_check: "Run status board and page tests"
deep_check: "Compare live operations with actionable board requests and scheduler locks"
implementers: ["01a27bd1-c990-7730-b2b5-88691f389d0b"]
stage: "gate"
branch: "fix/board-landing-waits"
assignment: {"session": "01a27bd1-c990-7730-b2b5-88691f389d0b", "machine": "archalpha", "started": "2026-12-15T23:25:32Z"}
---

# FIX.1175 — Show actionable landing requests and current Godot slot use on the board
## Goal and scope

On 2026-12-16 the user clarified “Waiting should be handed over for landing.” They also saw six open slots during a bake. Use actionable coordinator requests (ADR 0368) and the existing Godot scheduler. A successful handover check alone cannot establish intent to land.

## Acceptance

- List a pending landing request for the current unmerged remote tip, including documentation. Remove it when blocked, superseded, resolved, replaced, queued or taken. Acknowledgement alone does not remove it. Use the same rule for overdue landings.
- Read local Godot locks on live refresh, distinguish exclusive reservations from jobs, and show recent completed runs so short jobs between samples are visible. Do not charge a Python bake step for Godot slots.

## Validation

Run tests/test_status_board.py and tests/test_status_page.py. Compare the live board with open coordinator requests and a real scheduler slot.

## Decisions and evidence

The old PERF.36 prototype had a successful check but no actionable landing request. The final placement branch landed separately. The bake log recorded three concurrent room producers and also long periods outside Godot.

With the same remote refs and board events, the only active handover was PERF.117 for side tile preparation. The held prototype disappeared. A scheduler probe registered alongside a capture. An exclusive import held twelve historical lock files for six configured slots. The display counts the configured capacity for that reservation. The focused board, page, provider and service suites passed 89 tests.
