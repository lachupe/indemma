# 0515 — Sessions code, one coordinator bakes and lands in batches, bakes run at 13:00 and 22:00
Status: accepted, revised in part by 0524
Date: merged 2026-12-21; decisions 2026-10-25 to 2026-12-17   Decided by: the user
Tags: process, landing, bake   Tickets: FIX.943, FIX.950

## Evidence
> optimize the use of baking, merge commits and work, use batches, work in solo warrior kind (2026-11-26, 0140)
> ONE gate, ONE bake, tests (some). (2026-11-20/21, 0080)
> And the bake should be nearly manual - if it fails, instantly fix and continue. No throwing away, no re-baking (2026-12-17, 0421)

## Context
Bakes per session, per slice or per look cost hours. On 2026-12-17 eight packages of one or two branches queued about ten
hours of bakes. A bake costs almost the same however many branches it carries (0421).

## Decision
**Sessions**
- Sessions only write code and tests and hand over a branch and its SHA. They do not bake or preview-bake (from 0140).
  The gate before hand-over is ADR 0513.
- Write all the code and delete the old paths of a package first, then run one check round, fix the tests and hand over.
  No preview or gate per small step (from 0049).
- An assigned trial look: `tools/preview_bake.sh` on only the needed steps with `--then=capture`, never `--verify` and no
  gate. Repeat until the pictures are right, then run the checks once and hand over (from 0070). Only with the coordinator's
  explicit scope (AGENTS.md, Verify), since workers do not preview-bake (from 0140).

**The coordinator**
- The coordinator merges the branches and runs every bake: one package per batch (`tools/land_package.sh`), one bake per
  package. One topic at a time. Small items share a package; no string of small baked packages (from 0140).
- Two bake windows a day, cut-offs 13:00 and 22:00, the test machine's local time. At each cut-off ONE package takes every
  gated branch that needs a bake and was handed over before it, with one full release bake, run nearly by hand. The
  verifier's pictures of the evening window run overnight (from 0421).
- A branch handed over after a cut-off waits for the next window. No branch gets a bake of its own. The coordinator tells
  workers which window takes their branch (from 0421).
- Between windows land only branches that need no bake: text, tools, tests, client code with no bake stamp (from 0421).
- Landing-tool branches land alone, between packages, with their own proof (checklist R3, docs/COORDINATOR.md; from 0421). Bake-pipeline branches did
  too until 2026-12-22; reviewed ones now ride in the next normal package (0524).

**Order inside a package**
- The gate runs on the code before the bake, then the one bake, then only the tests that read the baked world (from 0080).
- The coordinator fixes a red at any step at once, on the branch or by hand in the package, and the same package continues from that step
  (`tools/land_package.sh --resume NAME`). Nothing is thrown away or baked again from the start. A branch is dropped only
  when it cannot be fixed at once, and the package still resumes (from 0421).
- A test, ticket or docs fix needs no rebake. A data fix restarts at its earliest stale step (from 0080).
- Pictures come after the landing. A look before landing only when the user wants to see a change first (from 0080).

**Text, and after a landing**
- A branch whose diff is only text (`*.md`, docs/) lands with `tools/land.sh --no-tests`, without a gate. Anything touching
  code or data keeps the gate (from 0057). Ticket records, ADRs, plans and the decisions summary are never landed: they are
  published on the records branch (0400, now ADR 0519).
- After anything lands on main, the user's own checkout is updated (pull, store pull, native rebuild when `native/` changed,
  import) and the user is told it is there. Its branch and dirty files are never touched. `tools/land.sh` does it; after any
  other landing run `tools/sync_checkout.sh` (from 0027).

**Machines**
- The edit machine is for thinking: reading, deciding, writing tickets, docs and code, talking to the user. The test machine
  is for calculating: every test, bake, Godot run and capture, as detached jobs (from 0143). The machine settings
  say where each runs (`tools/machine.sh --show`; ADR 0200, which also says where the coordinator runs).

## Why
The overhead of each landing, not the work, sets the pace. One wide package a window gives the same tickets in a fraction of
the machine time and leaves the machine free for gates (0421).

## Consequences
Stands with ADR 0051 (batching), 0200 (one coordinator, either machine), 0204 (studies land as text) and 0025 (now
ADR 0513). Package mechanics are ADR 0517. Procedure: docs/COORDINATOR.md, docs/manual/landing.md, skill indemma-run-batch.

## Replaces
- 0027: carried whole.
- 0049: carried, except "one preview bake (only if a bake reads the change)": replaced by 0140 (workers do not preview-bake).
- 0057: carried, except "ticket-record branches": records no longer land (0400).
- 0070: carried for an assigned trial. As a step every worker takes it was replaced by 0140.
- 0080: carried, except "one owner takes one ticket from worktree to landing, and the world bakes once" when nobody else uses
  the test machine: replaced by 0421, "No branch gets a bake of its own".
- 0140: carried, except that sessions stop at the plain `tools/quick_gate.sh`: replaced by 0409 (ADR 0513).
- 0143: the split of work carried. The desktop as controller of bakes and landings, and "the desktop coordinator carries the
  queue" when the laptop is off, were replaced by 0200.
- 0421: carried whole. Dropped as history: the count of queued packages and folding that day's queue.

## Sources
ADRs 0027, 0049, 0057, 0070, 0080, 0140, 0143, 0421.
