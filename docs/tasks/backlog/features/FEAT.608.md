---
id: "FEAT.608"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "7a24580ef1ed 2026-12-13"
prove_by: "test_status_messages.py,test_status_store.py,test_status_wake.py"
asked_user: "2026-12-16 7a24580ef1ed 4e4dafe3abb5ea59 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.608 — Board messages wake idle sessions: a waiter, a blocking Stop hook, checked receivers, quiet broadcasts
## Goal and scope

The user, 2026-12-13: "find out why sessions stop responding to board messages all the time", then "write a document
for the feature first, then implement this".

A message on the status board reaches the session it names within about a minute, whether that session is working,
waiting at its prompt, or ending a turn. Owned paths: `tools/status.py`, `tools/status_messages.py`,
`tools/status_store.py`, `tests/test_status_*.py`, `docs/manual/status-board.md`, skill `indemma-start-session`.

Fact and owner: new: `status.receivers` (who a message reaches), owner `tools/status_messages.py:answers_to`.

### What was found (2026-12-13, the board's last two days, 567 directed messages)

| Finding | Measure |
|---|---|
| Acknowledged within | median 1 min, 90th percentile 30 min, worst 8.6 h |
| Never acknowledged | 141, most to `neon` (56) and `Bake reshaping` (26) |
| Sent to a name no session holds | 31 (old tab titles, `agy-perf-discuss`, `ux-track4`, `archalpha`) |
| Broadcasts a hook re-prints each turn | up to 19 of 20 lines, a day old |

1. **Nothing wakes an idle session.** Messages reach a Claude session only through its hooks (`SessionStart`,
   `UserPromptSubmit`, `Stop`), and those run only when the session takes a turn. A session at its prompt takes none
   until the user types or one of its own background jobs ends.
2. **The `Stop` hook's output reaches no one.** Claude Code shows a Stop hook's plain output only in the transcript; the
   model sees it only when the hook blocks the stop (`{"decision": "block", "reason": ...}`).
3. **Sessions without hooks** (Neon/agy, Codex) read the board only when they run `inbox` themselves.
4. **Unknown receivers are accepted.** `say --to=NAME` writes any name; a session's name is its tab title, which changes.
5. **Broadcasts drown directed messages.** The hook prints every unacknowledged broadcast of seven days on every turn.

## Design

### 1. The waiter: `tools/status.py wait`

    tools/status.py wait [--minutes=110]

Blocks until this session has an unread message or open question addressed to it by name, role, machine or session id
(not `all`), prints them as `inbox` does and exits 0; after `--minutes` with none it prints `status: no message; run
the waiter again` and exits 0 too. Every Claude session keeps one running as a background command
(`run_in_background`, timeout 7200000 ms); its end is a task notification, which starts a turn, and that turn's hooks
print the inbox. So an idle session wakes within a minute of a message.

- It checks every 20 seconds and pulls the state store at most once a minute per machine (a stamp file in the store's
  `.git`, under the store lock), so ten waiters on one machine make one pull a minute.
- It records itself in `<store>/.git/waiters/<session>` (its PID and start time); the hooks read that file to know
  whether this session has a live waiter. A second waiter for the same session replaces the first (the first exits).
- Messages already unread when it starts do not end it (the Stop hook reminds about those), so a session that starts
  it again without acknowledging never loops.
- Outside a session (no session id), it refuses: a waiter belongs to one session.
- Sessions without background commands (Neon/agy, Codex) run `tools/status.py wait --minutes=5` between steps and
  never sleep longer than 5 minutes in one command. The user, 2026-12-13: "Neon also seems to get stuck i na timer and
  ignores my messages": a long foreground sleep keeps the user's own typing out as well as the board.

### 2. The Stop hook blocks, once

When a turn ends, `beat` (called by the Stop hook, which tells it so through the hook's input `hook_event_name`)
blocks the stop with a reason when:

- this session has an unread directed message or an open question addressed to it: the reason lists them and says
  "answer or reply, then `tools/status.py ack ID`"; or
- this session has no live waiter: the reason says "start `tools/status.py wait` as a background command".

It never blocks when the hook's input says `stop_hook_active` (Claude Code is already continuing because of a Stop
hook), so a session that cannot act ends its turn after one reminder. Broadcasts never block.

### 3. Receivers are checked

`say` and `ask` refuse a receiver that no session holds now and list the names that do: each session's latest name,
its latest `hello` role, its session id (full or 8 characters), each machine, `all` and `user`, counting sessions with
a sign of life in the last 36 hours (`status_board.OFFLINE_HOURS`). `reply` and `answer` need no check (they go to the
entry's author). The page's send form already offers only the known names.

### 4. Quieter turn-start output

The hooks print directed messages and open questions in full, then broadcasts of the last 6 hours in full, and older
unread broadcasts as one line: `status: N older broadcast(s): tools/status.py inbox`. `inbox` itself still lists all.
When no waiter runs for the session, the turn-start output ends with the line that starts one.

## Acceptance

- An idle Claude session with a waiter running wakes within about a minute of a message addressed to it.
- A turn cannot end silently with an unread directed message or without a waiter: the Stop hook blocks once.
- `say --to=NOBODY` exits non-zero and lists the receivers that exist.
- The turn-start output shows a directed message above any broadcast and collapses broadcasts older than 6 hours.
- Ten waiters on one machine pull the store at most once a minute.

## Validation

Run `test_status_messages.py`, `test_status_store.py` and `test_status_wake.py` (the waiter shipped in the wake module).
`tools/quick_gate.sh`; one live check: a message to this session from another shell while the session waits.

## Decisions and evidence

- Wake on directed messages only: a broadcast to every session would wake all of them for each "LANDED" line.
- One waiter per session, recorded in the store's `.git`, so the hooks can see it without listing processes.

## Handoff / resume

Updated: 2026-12-13 (UTC)
Commit: feat/board-wake (see the hand-over)
Implemented: `tools/status_wake.py` (wait, waiter record, turn-start lines, Stop reason, pull at most once a minute),
`tools/status.py` (`wait`, `beat` reads the hook's input and blocks a Stop; `say`/`ask` check the receiver),
`tools/status_messages.py:held_names`; manual "Waking a session", ADR 0353, skill indemma-start-session, facts rows
`status.receivers` and `status.waiter`.
Validation: the status tests (151, with the new tests/test_status_wake.py) pass; live on the test machine a waiter
in a Claude session ended 25 s after a message to that session and woke it.
Next action: after landing, tell the running sessions (a broadcast with the two lines of the skill).
Blockers / unverified: none
