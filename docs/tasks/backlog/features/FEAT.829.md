---
id: "FEAT.829"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "1cb99d09-4418-5005-b37b-87790bdf2f35"
verification: {"test": "tests/keys_capture_smoke.gd: a shipped key is saved at once over the built-in command and marked built-in, the player's own key still asks, Reset brings the built-in command back"}
topic_plan: "self"
fast_check: "tests/keys_capture_smoke.gd"
deep_check: "landing gate"
implementers: ["1cb99d09-4418-5005-b37b-87790bdf2f35"]
stage: "in-progress"
branch: "feat/keys-over-builtin-1227"
worktree: "mume3d-keys-over"
assignment: {"session": "1cb99d09-4418-5005-b37b-87790bdf2f35", "name": "1cb99d09-4418-5005-b37b-87790bdf2f35", "machine": "archalpha", "worktree": "mume3d-keys-over", "branch": "feat/keys-over-builtin-1227", "started": "2026-12-27T13:35:10Z"}
---

# FEAT.829 — Keys window: your key goes on top of a built-in one at once, and built-in keys are marked
## Goal and scope

Request: the user, 2026-12-27: "Why do we not allow user to rebind main built-in keys? Just add a binding on top, put a marker, that it is core or builtin"
Now: a player's line for a shipped key already wins (system < core < character), and `config/system` is never written. But the keys window treats a shipped key as a conflict: "X is taken: ... (system)", and it wants a second press on "Move it here" before it saves. A shipped line's source reads "system", which names nothing to a player.
Outcome: taking a shipped key is no conflict. The window saves the player's line on top at once, says which built-in command it covers, and marks every shipped key as built-in. "Taken" stays for a key that a line of the player's own holds.
Constraints: ADR 0483 point 5 (every key can be rebound), FIX.1397 (the window's own rules on taken keys). No new way to store a binding.

Fact and owner: src/runtime/hud/keys_dialog.gd (`owner_of`, `take`, `show_conflict`, `source_words`); the effective binding stays `CommandEngine.effective_bindings`

## Acceptance

- Press a shipped key for a command, for example T: it is saved at once in the chosen profile, and the note says it now stands over the built-in command.
- A shipped row carries the marker "built-in" where it said "system"; a player's row that covers one says so, for example "yours, over built-in: COMMAND".
- "Reset to shipped" on such a row brings the built-in command back.
- A key held by the player's own line still asks before it is replaced.
- Keys the client reads outside the bindings are listed in this ticket with their place (Escape, Enter and the arrows inside some windows); none is changed here.

## Validation

- check: tests/keys_capture_smoke.gd (keys_capture_smoke), extended

## Decisions and evidence

- none yet

## Handoff / resume

Next action: Sonnet worker, own worktree, tests on the rented machine only while the gate freeze stands.
