---
id: "FIX.76"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.76"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1738-1748"
closed: "2026-11-02"
---

# FIX.76 The Dwarven Guard Tower by End of the Worn Trail (87): up is up, the tower east, the Stables squeezed, the Blue Mountains as a city

## Current triage

Tower/stables original request overlaps MAPEDIT.18; hand/model work there partially completes it. Keep remaining terrain/foot/model acceptance linked, avoid repeating old placement work.

Evidence: ["TODO.md:1738", "MAPEDIT.18"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1738–1748

- **FIX.76 The Dwarven Guard Tower by End of the Worn Trail (87): up is up, the tower east, the Stables squeezed, the
  Blue Mountains as a city** (F H · U H · I M · C S) *the user, screenshots 2026-10-04*:
  - Inside the tower, Top of the Tower (759, "the flat roof of the high Dwarven tower") stands beside the Dwarven Guard
    Tower (758) on one level, though 758's way up leads to it: "Why is exit up not UP in the instance? Nothing bothers
    us here, just move it really up." Stack 759 over 758 (and the hall below, 17806 down, under it).
  - Swap: the tower (entered east from 87: "an ornate archway to the east leads inside") takes the cell east of 87
    (34,-45), where The Stables (760) stand today; the Stables (north of 87) become a small room squeezed into 87's cell
    on its north side.
  - The Blue Mountains' city two cells west of 87 (down the Marble Staircase 86 / An Inlaid Stone Walkway 85) gets a
    city icon instead of the gate.
  Hand data (the tower is the rule space tower:mume:5213486 anchored at 87); both ways: say which rule laid 759 beside.

## Handoff

### 2026-10-15 night-places (branch night/places): the three asks are in the shipped layers; checked

All three are built (tools/place_by_hand/lhun_tower.json, data/overlays/spaces.json) and hold today:
- Top of the Tower (759) one storey straight over the Dwarven Guard Tower (758) in tower:mume:5213486, the Stone
  Hallway (17806) a storey under it (place_by_hand.py check: 759 at [31,-41,1], 758 [31,-41,0], 17806 [31,-41,-1]).
  758's north/south door to 759 "does not meet" in the check: MUME gives the pair both north and up; up wins.
- The tower takes the cell east of 87 (portal, `stands` anchor), the Stables (760) the north half of 87's cell.
- The Blue Mountains' halls west of 87 (patch:mume:9349375, anchored at the Marble Staircase 86) show the `town`
  icon, by hand.
New check: tests/farm_house_smoke.gd holds 759 over 758 (ok). The rule that laid 759 beside: S-5's tower
(found.json tower:mume:5213486, "3 storeys, at most 1 room a storey"), whose fit drew it flat; the hand line sets it.

What remains is MAPEDIT.18's (the tower's foot as land, a bake), not this record's. Look at: End of the Worn Trail
(87), the tower east, 759 over 758 inside it.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
