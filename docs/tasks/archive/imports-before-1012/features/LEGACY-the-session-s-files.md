---
id: "LEGACY-the-session-s-files"
kind: "feature"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "LEGACY-the-session-s-files"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2788-2793"
---

# The session's files

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2788–2793

- **The session's files** (FIX.23-27, 11.9): the capture of everything MUME sent and the game's log are copied to
  archive: tasks/live-test-2026-10-03/ (git tag docs-archive-2026-10-21) (all-2026-10-03-110500.log, godot.log, capture-review.md, README.md with the
  findings; the pass phrase is not recorded); read them with `python3 tools/capture_review.py --all <file>`. The game's own copies
  are in user://captures/live/ (`~/.local/share/godot/app_userdata/MUME · Room Playground/captures/live/`). Collected
  exits, mobs and items reach the repo by `./run.sh --headless --script tools/merge_store.gd -- --kind=exits|mobs|items
  --other=<the user:// file>` and a commit of data/world/exits.json, data/mobs/mobs.json, data/items/items.json.

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; landed bundle / screen-check note; items re-filed where live
