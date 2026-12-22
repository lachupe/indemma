---
id: "FIX.78"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.78"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1696-1718"
closed: "2026-11-02"
---

# FIX.78 A Grey Havens block cut off from the town by the instance's sea

## Current triage

Havens and three other town hand fixes landed; general S7 placement rule unchanged, other deliberate instances/ruins remain, other towns unseen.

Evidence: ["TODO.md:1696", "2.21"]

## Night havens pass (2026-10-15, mume-da/night-havens)

Re-measured headless on origin/main 6a41807b8: the hand fixes of both branches hold.

- The Grey Havens block (fix78-havens-block): Starlight Garden, the Portico, the Hall of Remembrance and its terrace,
  the Courier Service, Deeds and Apportions and the Observation Post stand in the city's frame where the hand puts
  them (havens_block_smoke PLACED, already held).
- The towns (fix78-towns, cb286602a), held now by havens_block_smoke's other_towns_checks(), which no test held before
  (big_places_smoke only counted Fornost's rooms): Seer's Lodging (117687) in Bree's frame at 239,-115 with the Dimly
  Lit Stone Crypt (119391) straight under it; Ashep's Study Room (119721) a storey over Mahadewi's Garden (119366) in
  Bree's frame; The Drowning Pool (13384) straight over Watery End (13378) in Ost-in-Edhil's frame; A Dwarven Hall
  (102618) straight under the Old Ruins (102571) and A Low, Damp Tunnel (4020) straight over the Small Pond under the
  Cliff (3852) in Fornost's frame.
- **The open question (the rules' side), decided:** keep the hand fixes and do not change S-7 here. Why: the census
  found no further case in any town (Rivendell, Lórien and Tharbad none), every case is fixed by hand, and CLAUDE.md
  prefers a hand entry over a new rule for single places; S-7's seating of a lone up-room by a stairwell belongs with
  2.21 ("up is up", its design first), where a rule change can be weighed map-wide. Nothing waits on the user here
  but the look.

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1696–1718

- **FIX.78 A Grey Havens block cut off from the town by the instance's sea** (F H · U H · I M · C S) *MAPEDIT.4*: by
  Starlight Garden's block was drawn across open water. Done 2026-10-08 (branch fix78-havens-block, hand data), seen off screen; history in docs/history/todo-done-2026-10.md
  - Open questions: the rules' side ("both ways") is not changed: S-7 fits a house whose rooms MMapper strung out
    into the one free cell at its door, and below about half scale it becomes a separate instance (the Courier
    Service at a fifth); S-7 seats a lone room up from a street as a keep beside the street (the Observation Post).
    A rule change belongs with 2.21 (up is up, its design first) and the towns pass. The same pattern among the
    rule spaces standing directly in the other town instances: Bree 2 (Seer's Lodging, a house drawn as an instance
    at half scale; Ashep's Study Room seated by a stairwell), Ost-in-Edhil 1 (The Drowning Pool cave, drawn as an
    instance), Fornost Erain 2 (A Dwarven Hall and A Low, Damp Tunnel, caves seated by a
    stairwell); Rivendell, Lorien and Tharbad none. Fix these by hand like the Grey Havens, or wait for the rule?
  - The towns: done by hand on branch fix78-towns, unseen (tools/place_by_hand/bree_city.json, ost_in_edhil_city.json,
    fornost_city.json; five rule spaces rejected, the rules not changed). Bree: Seer's Lodging (117687) in its own cell
    239,-115 between the cemetery and Mason Road, its crypt and resting place a storey under it as MMapper has them;
    Ashep's Study Room (119721) a storey over Mahadewi's Garden in a stack (stack:119366, with the Simple Bedroom).
    Ost-in-Edhil: the Drowning Pool and the Daunting Grotto a storey over Watery End, in the east halves of the Deluged
    Chute's and the Fluvial Aqueduct's cells. Fornost: A Dwarven Hall's nine rooms under the Old Ruins (storeys -1, -2,
    216,-5 and round it); the Low, Damp Tunnel's three a storey over the Small Pond (the instance's own stacking); the
    twelve rooms added to the Fornost instance's hand room list (they had fallen into the world). Every exit meets.
    instance_cache_smoke and reach_preload_smoke now take Fornost and Minas Brethil as their town with an instance
    inside it. The census found nothing more of the kind; left by earlier choices: Fornost's hand instances Minas
    Brethil and Arnor Park (FIX.52) and A Long Hallway's house (patch:mume:1621419, FIX.64), and the old city's ruins
    west of the palisade, which stand in the world.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin, mume-da/night-havens. Test-only (havens_block_smoke other_towns_checks()); nothing
drawn changed tonight. Left needs-verification for the look the 2026-10-05 commit never had: in the game, Seer's
Lodging (117687) and its crypt under Mason Road (Bree), Ashep's Study Room over Mahadewi's Garden (119721, Bree), The
Drowning Pool over Watery End (13384, Ost-in-Edhil), A Dwarven Hall under the Old Ruins (102618, Fornost), A Low,
Damp Tunnel over the Small Pond (4020, Fornost). The S-7 rule question goes with 2.21.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
