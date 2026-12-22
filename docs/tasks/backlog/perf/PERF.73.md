---
id: "PERF.73"
kind: "perf"
status: "superseded"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# PERF.73 — Relayout is queued, never waited for (OverlayDocument.settle and the editor's trial layout)
## Goal and scope

The user, 2026-12-09: "Check for other things possibly pausing the main thread. Check for other things that may be moved off the main thread. I would not like to raise such a limit, i would prefer to solve it in a way, that there is no pausing on the main thread. This is bad."

OverlayDocument.settle() (src/runtime/app/overlay_document.gd) waits for the relayout thread on the main thread (scope
`overlay.wait`, up to the 1.3-2.1 s the relayout takes): a second overlay change on disk while one lays out, adopt, and
DiscoveryController.refresh_discovery_now(full) on a mode or profile change. geometry_ops.gd runs LayoutPipeline.relayout on
the main thread itself (the editor's trial layout). Fix: one queue of relayouts with continuations (the `then` continuation
exists). Low priority: editor-side, the user sends map edits.

Fact and owner: none found

## Acceptance

- No Thread.wait_to_finish on the relayout thread outside leaving the tree; a change during a relayout runs after it.

## Validation

A rule smoke: two overlay changes in a row hold no frame.

## Decisions and evidence

Audit of 2026-12-09 (read only, nothing measured): `mainthread.md` in the storage folder's hunt notes, finding L10, row 6. Branch fix/main-thread-io built the audit's "cheap and certain" list.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing (filed from the audit)
Validation: none
Next action: build as one ticket in its own session
Blockers / unverified: the audit read code only; estimates are not measures

## Closed (2026-12-17)

Superseded by the rip-out in commit 243fc10f1b ("Rip out, cut 10 ... the game's live relayout (GroundDiff, FrameDiff, OverlayRelayout, take_relayout/adopt_layout) deleted"). src/runtime/app/overlay_document.gd holds no relayout thread or wait any more, and src/runtime has no relayout in the app folder. The problem this ticket names no longer exists.
