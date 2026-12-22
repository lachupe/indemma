---
id: "FEAT.22"
kind: "feature"
status: "superseded"
priority: "P2"
area: "interface"
legacy_id: "FEAT.22"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1306-1308"
closed: "2026-10-17"
---

# FEAT.22 Room header actions beside the name

## Current triage

Newest user request: Copy icon/Details beside room name; outstanding.

Evidence: ["TODO.md:1306 (live snapshot 2026-10-12)"]

## Closing evidence

Closed 2026-10-17 as superseded by FEAT.26 (details icon) and FEAT.27 (number and copy icon).
- `src/runtime/hud/info_bar.gd`: `details_button` ("RoomDetails") and `copy_id` ("CopyRoomId") are both children of `name_line` (~230, ~248); the `controls` row under the exits holds only `place_verbs`, so no separate action line is left. Not verified visually.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1306–1308

- **FEAT.22 Room header actions beside the name** *user requested*. Put a copy **icon** button and the
  details button beside the room name; remove the extra line currently used for these actions.
