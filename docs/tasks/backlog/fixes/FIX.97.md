---
id: "FIX.97"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.97"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1457-1459"
closed: "2026-11-02"
---

# FIX.97 world_capture draws a black frame when its first view is inside an instance

## Current triage

world_capture black initial instance frame remains tool reliability issue.

Evidence: ["TODO.md:1457 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1457–1459

- **FIX.97 world_capture draws a black frame when its first view is inside an instance** (F S · U S · I S · C S) *met
  2026-10-08; not chased*. `--view=h:5620:orbit:0:0.8:21` alone gives a black picture ("primitives 385"); after a
  view in the world it draws. Lead: the first room requested at the capture's start being a room of a portal space.

## Findings 2026-10-15 (night-hud-session)

Already addressed in the code, not verified: 10a54bd74 (2026-10-08, "world_capture waits for a steady build before a
view") changed `tools/world_capture.gd` place() (now :286-300). Before it a view waited only for
`MapWindow.drawn_whole()`, which answers true before the window has taken up a frame nothing has built yet, so the
first view of a run inside an instance (a ship's deck after its layout changed) was the bare backdrop: black, 385
primitives. Since then it waits until `drawn_whole()`, `not window.surround.building` and `window.view_of(room) != null`
hold for a second on end (90 s at most). The commit says itself that the black view was not reproduced before or
after; its proof was the two Havens views retaken as the first views of their run.

Nothing else to fix found tonight. Verification needs a rendered capture (world_capture draws; headless gives no
picture), which is a capture-tier/user-requested run, not a worker's:

    tools/godot_slot.sh ./run.sh --script tools/world_capture.gd -- --map=/home/db/mume/adra.xml --view=h:5620:orbit:0:0.8:21

Pass: the printed line for `h` shows far more than 385 primitives and the picture is not black. If it is still
black, the next lead is `MapWindow.view_of()` answering for a hidden cached view (FrameCache) before it is shown.

## Handoff / resume

Updated: 2026-10-15 (night-hud-session)
Commit: night/hud-session (record only)
Implemented: nothing new (10a54bd74 is the fix)
Validation: none run (needs a rendered capture)
Next action: the integrator or the capture tier runs the command above once
Blockers / unverified: the black first view has never been reproduced on purpose
Proposed TODO / changelog text: FIX.97 world_capture's first view inside an instance is drawn (fixed 2026-10-08, verified <date>).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
