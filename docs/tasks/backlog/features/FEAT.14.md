---
id: "FEAT.14"
kind: "feature"
status: "done"
priority: "P2"
area: "FEAT items (features found behind map requests)"
legacy_id: "FEAT.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1167-1174"
closed: "2026-11-02"
---

# FEAT.14 A way called "up" along the ground should feel like a climb

## Current triage

Ground-level ways called up should feel like climbing; feature remains scoped design work.

Evidence: ["TODO.md:1167 (live snapshot 2026-10-12)"]

## The user, 2026-10-17

- "feat 14 i think is done." To confirm on the map (the user's look); no new work unless it says otherwise.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1167–1174

- **FEAT.14 A way called "up" along the ground should feel like a climb** (F M · U M · I M · C M) *the user,
  2026-10-07*: "Sometimes we have huge upwards movements for 'west' and sometimes its just a few meters going up and
  its 'up'"; a full storey (4.6) is welcome "only if the rest works out" ("probably too harsh" as a rule). Where the
  room cannot be raised: "make the slope steeper. Make the right side of the room go slightly up and the almost
  straight down into a slight depression and then back to the normal room level. We just need the justification
  feeling, that there is an actual climb". The lip and the depression are new drawing work. Related fault read in
  code (the mountain path, 99114): when "west" and "up" lead to the same room the pair counts as `joined`
  (MapElevation border_ways()) and the ground eases over the whole cell, a low wedge.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
