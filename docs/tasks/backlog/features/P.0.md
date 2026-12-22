---
id: "P.0"
kind: "feature"
status: "done"
priority: "P2"
area: "performance"
legacy_id: "P.0"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4716-4722"
closed: "2026-11-02"
---

# P.0 MMapper stops rendering while mume3d is attached

## Current triage

MMapper rendering pause built; integrated-GPU savings and Wayland acceptance pending.

Evidence: ["TODO.md:4716 (live snapshot 2026-10-12)"]

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4716–4722

- **P.0 MMapper stops rendering while mume3d is attached** (F H · U H · I H · C S) *user asked, 2026-10-01*. Done in
  the mapper fork (`db/frontend-protocol-impl` 9942128c, CHANGELOG): no frames, no heartbeat timer and a hidden canvas
  with a "paused" label from the first frontend client to the last; Preferences > Graphics > OpenGL, "Pause map
  rendering while a frontend client is attached", on by default. Left, *other machine*: the GPU time saved on the
  ThinkPad's iGPU (`sudo intel_gpu_top -l -s 1000` for 60 s over the same walk with the setting on, then off: Render/3D
  busy, each client's share, mume3d's frame time); never seen on a real screen; Wayland untested (the desktop runs
  MMapper with `QT_QPA_PLATFORM=xcb`).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
