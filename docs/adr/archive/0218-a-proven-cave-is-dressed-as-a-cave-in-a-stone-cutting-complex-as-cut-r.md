# 0218 — A proven cave is dressed as a cave, in a stone-cutting complex as cut rock; no share limit
Status: superseded by 0490
Date: 2026-12-02   Decided by: the user (via the coordinator)
Tags: kits, walls, caves, blue-mountains, tests   Tickets: FIX.803, FIX.804, FIX.537

## The user's words
> There should be no such strange limits. If the rooms are read and peoven to be caves - dress them as caves, though in BM likely hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that

## Context
FIX.537 (ADR 0104) held a complex to one dressing and capped the share of its rooms not in the complex's dressing
(tests/dressing_ratchet.json, the Blue Mountains at 0.105). The share rose to 0.1304 on main, almost all of it rooms a hand
stated natural, and the map tier went red on a number, not on a wrong room. The room's masonry was decided four times in
MapOverlay.resolve() and recomputed by a test.

## Decision
- A room of a complex whose own words or type prove it a cave (ComplexRule.verdict() NATURAL) is dressed as a cave, never in
  the people's built kit. Where the complex's people cut their stone (its masonry is worked: the dwarves of the Blue Mountains)
  the cave is their cut rock: `hewn`, straight walls, the cut ceiling, nothing grown on the floor.
- A hand's `masonry: natural` keeps such a room the mountain's own rock; a stated `hewn` keeps a complex room cut rock.
- No share or count of a complex's rooms is limited: a test holds every room to its rule (tests/dressing_rule_smoke.gd), never a
  ceiling on how many.
- A room's masonry has one owner, MasonryRule.of() (registry row `room.masonry`).

## Why
The user: a limit on how many rooms are caves is not a rule about any room; the words decide, and a hand corrects.

## Consequences
Refines [0104](0104-one-wall-dressing-per-complex.md): its "deviate only on strong evidence" stands; how a deviating cave is
dressed, and the absence of a share limit, are decided here. The other share and count ratchets are to be replaced by their
rules (FIX.804).

## Sources
FIX.803, FIX.804; the coordinator's message relaying the user's words, 2026-12-02; storage census of main fa085d1eb.
