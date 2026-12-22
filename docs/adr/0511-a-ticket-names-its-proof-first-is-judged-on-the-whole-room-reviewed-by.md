# 0511 — A ticket names its proof first, is judged on the whole room, reviewed by a fresh agent and closed on evidence
Status: accepted, revised in part by 0521
Date: merged 2026-12-21; decisions 2026-10-29 to 2026-12-15   Decided by: the user (0370's tooling and 0371's workflow: Codex)
Tags: tickets, verify, acceptance, process, agents   Tickets: FEAT.557, FEAT.621, FIX.791, MAPEDIT.800

## Evidence
> add checking if the fix really works (2026-11-14, 0063)
> Every new ticket, batch related reviews (2026-12-15, 0371)
> perf and sound - land and ask-user (2026-12-08, 0294)
> Just get labels in, no need to look. They were already an improvement. If something i will raise another ticket (2026-10-29, 0029)

## Context
Tickets marked done were broken when the user checked them (0063). One passed on its named line while the rest of the room
was wrong (0064). Pictures cannot judge a stall, a sound or a build (0294, 0370).

## Decision
**Before work** (new tickets)
- Resolve ambiguity before starting. Keep the current user decisions and critical constraints in the topic plan and the ticket.
  Define topic and ticket acceptance separately (from 0371).
- Declare the observable result and suitable checks before implementation (from 0370). A focused regression check is required.
  Add deeper coverage where useful and feasible, or record why it adds little. An intermediate migration test cannot
  replace a required end state (from 0371).

**Pictures**
- After each package, off-screen pictures of the landed tickets are taken (`tools/verify_tickets.py capture`; from 0063); the
  landing sends only visual checks to capture (from 0370). A verifier looks at every picture against the user's words and
  writes a verdict. A pass moves the ticket to the user's acceptance page, a new ticket after its independent review (0371).
  A fail goes back to fixing with the reason and pictures. A map edit is never marked verified from a green
  gate (from 0063).
- Every side, the floor and the look of the room are checked against the user's words, by the worker before staging and by the
  verifier. A ticket closed as a side effect of a code rule stays in fixing until its own picture (from 0064).
- Save a whole-room overview beside the reported view when available. Ask for more views if inconclusive. The saved pose is a
  way to find the original view, never proof in itself (from 0370).

**Independent review**
- A fresh reviewer checks each criterion and existing behaviour before completion, tools-only work included. Related reviews
  may be batched; each ticket keeps its own verdict tied to its landing, reviewer, model, checks and evidence (from 0371).
- Missing capacity leaves the review pending. Another session of the same model may review when no other model is available.
  The reviewer is never Codex (0455).
  Capacity and reset times are used only where reported; an installed CLI proves neither sign-in nor quota (from 0371).

**To the user**
- No ticket reaches the user's acceptance unchecked (from 0063). Stage `user` is reached by a verifier's pass with pictures
  (`tools/verify_tickets.py apply`), by a test proof (`prove`, never a map edit) or by the user's word (from 0294).
- Without pictures a landed ticket at `shots` or `live`, its `landed:` intact, reaches the user only through
  `python3 tools/task_index.py stage ID [ID...] ask-user --why="..." [--question="..."]`. The why quotes the user's decision
  and its day; the verb refuses a missing one. Each further use needs the user's word again, map edits included. The verb
  writes the sealed `asked_user` field; no other tool and no hand writes it, `task_index.py check` rejects a wrong seal, and
  it holds only for the landing it names; a new landing needs a new ask (from 0294).
- The acceptance page shows such a row with its question, its why and "no picture, decided by the user's word DAY". It also
  asks the ticket's own `## Question for the user`. Done and Broken work as for any ticket (from 0294).
- A follow-up to something the user already accepted lands once gated, with one line on what changed visibly and pictures
  only if asked. A first-time visible change still gets an acceptance look, before and after (from 0029).

**The older backlog** (records without the `verification` field; from 0370)
- They keep the old workflow. After bake reshaping: finish the unfinished topics, supply missing textures, drive open bugs and
  map edits to zero in groups by shared cause.
- The user makes the final check. The user also permits closing an older fix with confidence, with a new ticket if the defect
  returns. Record the landed cause, affected tickets, evidence and residual uncertainty, and claim no visual pass or user
  acceptance. No bulk closure by age or by mention in a commit.
- On 2026-12-22 only, for lack of time, the user has tickets closed as widely as possible where the session is sure or has a
  screenshot or similar proof ("todays closing is an alerted situation"). It changes none of the rules above.

## Why
The user's time goes to what only the user can judge. Intermediate tests can pass while the goal is unmet, and a feature can
satisfy its example and still regress a caller (0371).

## Consequences
Stands with ADR 0222 (test-only tickets close on their evidence; with 0371 after review), 0417 (alpha goal and its four
verification steps) and 0437 (third-party review). Procedure: docs/agents/issue-tracker.md, skills indemma-refine,
indemma-review, indemma-verify-tickets, indemma-acceptance.

## Replaces
- 0029, 0064, 0370: carried whole.
- 0371: carried, with 0455 applied (no Codex reviewer).
- 0063: carried, except "a pass moves the ticket to the user's acceptance page": for new tickets a pass goes to independent
  review first (0371). Older tickets still go to the page.
- 0294: carried. Dropped as finished work: the twenty tickets moved on 2026-12-08.

## Sources
ADRs 0029, 0063, 0064, 0294, 0370, 0371, read with 0455.
