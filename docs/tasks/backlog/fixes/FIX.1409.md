---
id: "FIX.1409"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Game UX/UI"
verification: {"test": "log_off_smoke: refused, failed, cancelled and stopped rents each leave the Renting step"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/log_off_smoke.gd"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI", "UX review"]
stage: "handed-over"
branch: "fix/logoff-rent-1222@8916d5a818"
worktree: "mume3d-logoff1222"
stage_note: "Second look by the C++ libraries session: LAND. Handed over by it with the core half 516bdb82 as one package after the 26.12 update. place_trade_smoke still waits for a slot; red is reported at once."
assignment: {"session": "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "name": "Game UX/UI", "machine": "archalpha", "worktree": "mume3d-logoff1222", "branch": "fix/logoff-rent-1222@8916d5a818", "started": "2026-12-22T02:34:31Z"}
---

# FIX.1409 — Log off shows how the rent ended and never stays on Renting
## Goal and scope

Request: found on 2026-12-22 in the UI reading for FEAT.715 (one owner for the channel to MUME), not reported by the user.
Outcome: after "Rent and log off" the dialog always shows how the rent ended. Today `LogOffController.rent()`
(src/runtime/app/log_off_controller.gd:119) asks `inn.rent` and keeps no id, and `on_operation()` (:108) returns while no
id is kept. A rent that is refused, fails, is stopped or gets no answer never reaches the dialog: it stays on "Renting…"
with only Cancel, and the character may still stand in the game.
Constraints: only the client's dialog. How an unanswered command is judged belongs to FEAT.715 and FIX.1331 (a second trade
click can buy twice); the words here must not claim that nothing was sent.

## Acceptance

- A rent that ends refused, failed, cancelled or stopped leaves the "Renting…" step and shows the reason given.
- Without a clear answer the dialog says that the character may still be in the game.
- An answer to another operation, or to the offer asked before, does not change the dialog.
- A rent that works still logs off as today.

## Validation

- Test: tests/log_off_smoke.gd, one case for each ending above; each fails on the code before the fix.

## Decisions and evidence

- Read in the code only; not tried in the game. Finding 5 in <storage>/topics/feat-715/ui.md.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing yet
Next action: build it in its own worktree

## Built 2026-12-22

On fix/logoff-rent-1222 @ eb39ffddc6, on top of the client half of FIX.1331 (a second trade click can buy twice), whose TradeState.may_have_gone_through() it asks. Fresh review 2026-12-22: ready to land after FIX.1331; its two open points (the asking step could stand after the room was left; 'still in the game' where it is not sure) are fixed after it. Game tests queued, not run yet.
