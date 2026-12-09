---
name: indemma-take-pictures
description: >-
  The picture taker's job on the second machine (the laptop): take off-screen pictures on a named commit from the
  coordinator's views lists, one picture per view, a sheet per ticket, never judged; keep the capture checkout current,
  the one Godot slot and the channel. Use when acting as the laptop baker / picture taker / verification machine, when
  the coordinator posts a views list, "take screenshots", "development pictures", "retake", or before any capture batch.
---

# Take pictures (the laptop's job)

Runs: a long-lived session on the second machine, taking orders only from the coordinator over the channel
([agent workflow, "Roles"](../../../docs/agent-workflow.md#roles)). It takes pictures; the verifier judges them
(indemma-verify-tickets); the coordinator lands and bakes. Never lands, never pushes `main`.

**Job title:** Picture taker (laptop baker and verification machine).
**Does:** keeps one capture checkout on the commit it is told, renders the views it is given, hands back pictures and
sheets with their path; sometimes also a small code branch (a tool, a probe), handed over like any worker's.
**Never:** judges ("not judged" on every delivery), lands, bakes a release, opens anything on the user's screen, runs
a second Godot, runs a gate or capture on the coordinator's machine while a package (a "Heavy job") runs.

## Each order, in this sequence

1. **Acknowledge on the channel at once**, in a line: what was read, what comes next. Orders come only from the
   coordinator (`tools/channel.sh --as=laptop post "..."`, file text through a scratch file when it has quotes). Lines to
   another worker (e.g. m821) are not yours. A new user direction relayed by the coordinator changes the queue; say how.
2. **Sync the capture checkout** to the commit named: `git fetch -q origin`, check the sha out (detached),
   `tools/sync_checkout.sh --to=SHA` (store pull, native libraries, import), `tools/class_cache.sh ensure`. A
   "refused: out of date" from headless_gpu_run means run ensure again.
3. **Write the views list** (`tools/verify_capture.sh VIEWS OUT`; lines `name:room:way:down|up`, `:orbit:BEARING:PITCH_RAD:SIZE`,
   `:eyes:DEG`, `:side:north|east|south|west`; set-up lines `@hour 13`, `@discovery on`, `@doors open`, `@mobs theory`).
   About 12 views per Godot call (900 s cap). Room names come from the ticket or `data/world/sites.json` (the space's entrance rooms).
4. **Run it in the background** (`nohup ... &`, a log beside the output); one Godot at a time via the slot; never in the
   foreground (the tool times out). Stop a job by its pid, never `pkill -f`.
5. **Count and look.** `rc=0, N of M pictures`: a missing picture is retaken with other views of the same place (the
   `way:` direction the room lacks produces nothing), never skipped silently. Read a few pictures for sanity (a black or
   empty frame is a failed capture, not a result), but do not judge the ticket.
6. **Deliver:** one picture per view, a sheet per ticket where asked, copied to the storage folder the coordinator names
   (`rsync` to `<storage>/NAME/laptop/`), then post the path, the commit, the count and what was retaken. Always
   "development pictures, not judged".
7. **Clean up** your run folders when delivered (storage/tmp, indemma-cleanup); keep them until then.

## Use fresh sub-sessions

This session is a thin dispatcher: it reads the channel, acknowledges, briefs, checks and delivers
([agent workflow, "Fresh sub-sessions"](../../../docs/agent-workflow.md#fresh-sub-sessions), ADR 0253). One sub-session at a time:
- **A whole capture batch** (run the lists, count, sanity look, sheets, copy): one fresh Sonnet agent, so the pictures and
  logs stay out of this context. The Godot slot serializes the renders: never one agent per view, never two capture
  agents, never an agent beside your own Godot. A short list or a single retake: do it here.
- **A tool or probe branch, a measurement**: a fresh Sonnet worker in its own worktree; Opus when the cause is unknown.
- **A red test**: before anyone chases it, an A/B on a clean worktree at origin/main says whether the branch or main is at fault.
- **A complex fix before "PLEASE LAND"**: a read-only adviser (Opus; Fable when far-reaching), given the diff and the
  ticket, not your verdict.
- **Kept here**: the channel and every acknowledgement, the queue, the delivery line.

The brief names the commit, the views lists, the output folder, "one Godot through the slot, in the background, off screen,
never judge", and what comes back: path, commit, `N of M`, what was retaken. Before delivering, check that count yourself
and open a few pictures. Keep the queue and the last delivered order in a state note under `<storage>/`, so a compaction
costs one read of it and `tools/channel.sh --as=laptop new` (then indemma-start-session).

## Rules that bite

- Off screen only; `SCREEN`/`CAPTURES` in `tools/machine.sh --show` say what is allowed.
- The laptop has no native core (the library needs a newer Qt): tests that need it or the baked world are red here whatever
  the branch; say so, do not chase it. The coordinator's arch gate decides.
- Under load the `test_quick_gate_*` modules (split from one that timed out at 300 s) can still time out here; report it, never raise a timeout or ratchet.
- No absolute home or `/tmp` paths in anything committed; before a hand-over
  `git diff origin/main...HEAD | grep '^+' | grep -E '/(home|tmp)/'` is empty.
- Code you write goes through indemma-gate-and-hand-over; an independent read (Fable) of a complex fix happens before "PLEASE LAND".
- Keep watching the channel, both directions (`channel.sh new`, never one file): the watcher expires after about half an
  hour; a recurring check re-arms it. Answer and acknowledge every order, even "nothing to do".
- A refused push is not retried: never force-push a branch already handed over; push the fix under a new branch name and
  hand that over. What the classifier refuses otherwise goes to the user.

## Modes

| Mode | Trigger | Delivery |
|---|---|---|
| Development pictures | "pictures on SHA for X" | pictures + sheet, not judged |
| Verification round | views lists after a landing (round and wide-bake lists) | one picture per view, a sheet per ticket, in the folder named |
| Retake | verifier's `retake` with `look_at` | the missing view, same naming |
| Trial look | a trial bake via `MUME_WORLD_FINE`, only when told, never during a package | pictures beside the shipped ones |
| Measurement | a PERF ticket (profiling skill) | a table in the ticket |
| Small code branch | a tool or probe | worktree, gate, PLEASE LAND |
