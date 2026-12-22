---
id: "FIX.63"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.63"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2051-2059"
closed: "2026-11-02"
---

# FIX.63 The Narrow Stone Bridge (110559) belongs outside the Grey Havens instance, over the river one cell east

## Current triage

Bridge hand move implemented and seen off-screen; confirm current found/bake inputs against later one-bake before retaining old refresh obligation.

Evidence: ["TODO.md:2051 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2051–2059

- **FIX.63 The Narrow Stone Bridge (110559) belongs outside the Grey Havens instance, over the river one cell east**
  (F H · U H · I M · C S) *the user, screenshot 2026-10-04*. It is drawn inside the instance ("In Cobblestone Street",
  Type Instance) as a paved square at the town's edge with no river under it; its exits are west to Cobblestone Street
  (110560) and east to Field above a River (110558). The user: it should stand outside the instance, across the river,
  one cell east. A hand entry: take it out of the instance (`remove` on patch:mume:10231973 or its sub-space) and
  place it as a bridge over the river between the street and the field; check headless that both exits meet.
Done 2026-10-08 (branch havens; tools/place_by_hand/lhun_village_bridge.json), seen off screen: the Narrow Stone Bridge stands over the river one cell east, river troughs no longer dip under the sea; history in docs/history/todo-done-2026-10.md
  Waits: found.json's refresh (3 entries: the instance's fit with eight rooms, the river found and placed under the
  bridge) and, at the next bake, bake-input's new river under a bridge.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
