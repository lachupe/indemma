---
id: "FEAT.23"
kind: "feature"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FEAT.23"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.23 — File mapedit requests in the client and process compatible edits in batches
## Goal and scope

The user wants frequent tiny map edits to be cheap to file and handled together.
Add `mrequest DESCRIPTION` to the client's local command input, capturing selected
rooms or the viewed/current room without modifying geometry. Preserve the request
in a durable inbox and import it once into the existing mapedit queue. Compatible
small tickets share setup, checks and landing, keeping separate provenance/undo
and visual acceptance.

Implementation and use: [client filing/intake](../../../mapedit-requests.md),
[batch policy](../../../agent-workflow.md#small-map-edits-in-batches).

## Acceptance

- Preserve description and stable room/map identity, authored/display frame and
  geometry, selection and overlay context. Refuse empty/unloaded/undisclosed inputs.
- Queue saves through the existing I/O writer; announce success only after a
  completed atomic write. Retain user-directory fallback and actionable errors.
- Import selected batches into canonical tickets, retain raw inputs and skip
  already recorded request identities. Reject malformed/conflicting batches before
  creating tickets; interrupted index writing can be retried.
- Filing needs no design/test ceremony. Apply compatible requests as bounded
  batches with deduplicated checks, one final gate/landing and per-ticket outcomes.

## Validation

Development: `python3 -m unittest discover -s tests -p test_mapedit_inbox.py`:
12 tests passed on synthetic input (2026-10-12).

Final gate passed: `tools/quick_gate.sh --base=main mapedit_request_smoke geometry_ops_smoke`.
Godot: request smoke (22 checks), geometry operations, architecture, overlay sources
and full script compilation passed in the development/first gate runs. After a
template-field regression was fixed, the final gate reused all five unchanged
Godot results and passed six Python modules (89 tests) in 139 s. Logs:
`/tmp/mume3d-gate-2512126` (earlier runtime logs: `/tmp/mume3d-gate-2453856/tests`).
Expected directory errors deliberately test unwritable primary/fallback storage;
no SCRIPT ERROR or resource leak remained in the passing request smoke.
The new smoke uses three synthetic rooms and isolated userdata; no full-world map,
live game inbox, network or GUI is needed. Live command UX has not been exercised
in the user's running client. No geometry was authored by this feature.

## Decisions and evidence

Use a runtime JSON inbox instead of making the game read/rewrite hundreds of
Markdown tickets or run Git/Python. The processor imports from the integration
checkout, where numeric task IDs are allocated. Random request identities keep
files distinct across sessions/releases; frontmatter retains identity for retry.
Keep complete original context in the ticket as JSON rather than interpreting
description text as ticket metadata. An imported P1 priority is reviewable.

## Handoff / resume

Updated: 2026-10-12, Europe/Berlin
Branch/worktree: `codex/project-setup-review`, `.claude/worktrees/project-setup-review`
Implemented: command/service, intake tool, synthetic tests and batch policy.
Next action: after restarting the client, confirm `mrequest`'s saved notice in normal
play. Implementation and automated checks are complete; this optional live UX
confirmation keeps the record at needs-verification.
Unverified: running-client UX; no screenshot/full-world/GUI claim. No found refresh
is needed because this feature changes no authored layer or bake input.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; intake (mapedit_inbox.py) exists
