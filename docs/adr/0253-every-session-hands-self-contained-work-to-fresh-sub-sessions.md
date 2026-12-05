# 0253 — Every session hands self-contained work to fresh sub-sessions, by a full brief and checked on return
Status: proposed
Date: 2026-12-04   Decided by: the user (the amendments by Fable's review, awaiting the user's yes)
Tags: process, agents, skills   Tickets: none

## The user's words
> all sessions should look for creation of fresh agent subsessions with clean context (fresh initialized), which can work on a
> task for some time and then pass the results back. Workers model should be well selected.

> Let fable review my idea, collect our experience and write the roles.

## Context
ADR 0160 says which job runs in a fresh agent and on which model, but reads as the coordinator's rule. On 2026-12-04 a
long-lived channel-driven session (the picture taker) lost its state to several compactions and rebuilt it from the channel,
missed orders by watching one direction of it, and its watcher expired unnoticed. The same day an independent Fable read of
its fixes before "PLEASE LAND" found blockers its own gate had passed (quotes in a redaction, a test that could not fail,
home paths in fixtures that fail tests/test_store_paths.py), and an A/B on a clean worktree showed a red test was main's own
(a test's hand copy of a loader had drifted), not the branch's. No page listed the roles with what each must never do.

## Decision
The user's rule: every session, of any role and a long-lived one included, looks for self-contained pieces of its work and
hands each to a fresh agent with a clean context, which works for a while and passes its result back; the worker's model is
chosen by the job. The text is [agent workflow, "Roles" and "Fresh sub-sessions"](../agent-workflow.md#roles).

Amendments from the review (proposed; they bind once the user says yes):
1. **Not everything is handed out.** Kept in the session: a lookup; what is bound to the session (channel, the user's
   conversation, the builder's jobs); work the one Godot slot serializes (one agent for a whole batch at most); work whose
   detail is the result (a judge reads the pictures or the diff itself).
2. **The cap of principle 3 counts the project, not the session**: two workers and one adviser in all; a session other than
   the coordinator runs one sub-session at a time.
3. **A brief is self-contained and a result is checked before it is trusted**: the lists under "Fresh sub-sessions".
4. **The model is the job's row of ADR 0160, named in the launch, never the parent's model**; a better brief comes before a
   bigger model.

## Why
AGENTS.md principle 4: each step re-reads the whole context, so a long session pays for its length on every piece; a fresh
agent pays only for the piece. A fresh agent also has no stake in the author's conclusion (the 2026-12-04 review). The
amendments are the other side of the same days: ten parallel workers made the coordinator a merge router (2026-10-17), a
hand-back drops detail, and the Godot slot runs one job whoever asks.

## Consequences
Sharpens ADR 0160 (which stays, with ADR 0206) from "which jobs" to "every session's duty", and adds the roles table with
each role's known failures, the brief's contents and the receiving checks. Supersedes nothing. Skill indemma-take-pictures
is the first long-lived role written this way. Open: the user's yes to amendments 1-4, above all 2; whether the
picture taker stays one long-lived session or becomes a thin dispatcher that starts a fresh agent per order.

## Sources
The picture taker's session and the channel, 2026-12-04; ADR 0160, 0200, 0206; docs/COORDINATOR.md "5. Workers" and "6.";
docs/manual/landing.md "Coordinator rules and lessons".
