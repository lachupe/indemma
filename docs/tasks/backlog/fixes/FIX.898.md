---
id: "FIX.898"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/898-hidden-present"
---

# FIX.898 — A hidden or covered game window must not block on present (1 fps for 24 min, 12-04)
## Goal and scope

While the game window is hidden or covered (another workspace), the game must not block on present, so the link keeps up (MUME's text,
telnet answers and sent lines are handled every frame, not once a second). While unseen: low-processor mode or skip the draw when the
window is not visible (e.g. no blocking present while hidden: vsync off plus a sleep). Owned: the window/main loop's visibility handling
in src/ (find the owner with `tools/facts.py who`).

Evidence (checked): on arch, user://logs/frames*.jsonl, 2026-12-04 11:08-11:32: 1445 consecutive frames of ~1002 ms, all in `draw`,
waiting on the present/GPU fence (`drm_syncobj_array_wait_timeout`), then normal ~30 ms frames. Inference: the window was not visible
and the compositor held each present for its 1 s timeout, so the game ran at 1 fps for 24 minutes. Source:
<storage>/coordinator/FABLE-input-first.md section 1e (:61-66, :161); leftovers item B2.

Fact and owner: new if a rule is added; else none.

## Acceptance

- With the window hidden or covered the frame loop does not wait on present for a second per frame; text and sent lines are served at
  the normal rate (a smoke or a probe with the window not shown, counting frames per second).
- Shown again, drawing resumes at once with no visible hitch or resize artefact.

## Validation

A probe that hides the window (or runs it unmapped) and counts frames over 10 s; quick gate. Live check by the user: switch workspace
for a minute while the game receives text.

## Decisions and evidence

Proposed priority P1 (Fable: cheap, and it is exactly "stuck in the draw cycles"). After the link thread (B1) it would only delay a
picture nobody sees, but is still worth the fix.

## Handoff / resume

Updated: 2026-12-04 (branch fix/898-hidden-present)
Commit: see the branch
Implemented: UnseenWindow (src/runtime/render/unseen_window.gd, fact window.unseen_draw): without the keyboard, 3 frames in a
row whose drawing waited 0.5 s or more stop the drawing (render_loop_enabled off) and put the loop in low-processor mode at
the frame cap; drawing again at once on the keyboard, the pointer, a key, or a probe every 10 s whose 3 frames go through.
Vsync and the swapchain are not touched. Added by MapExplorer.
Validation: tests/unseen_window_smoke.gd (rules with fed-in present times; ~146 frames a second while stopped, 30 at a cap
of 30), on the laptop. Live: tools/unseen_window_probe.gd on arch (Hyprland, hyprctl moves the window away and back).
Next action: the probe on arch; the user's live check (switch workspace for a minute while text arrives).
Blockers / unverified: whether XWayland/Hyprland drops the keyboard on a workspace switch (else nothing stops: the focused
window is never stopped); whether the first frame after showing again is clean on NVIDIA.
