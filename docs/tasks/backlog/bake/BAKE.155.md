---
id: "BAKE.155"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"test": "map.var holds no hash; an unchanged seed takes the file, an edited one the text"}
topic_plan: "docs/plan/bake-track.md"
fast_check: "test_map_table and room_table_parts_smoke: an edited seed is read from its text"
deep_check: "room_table_smoke with the placed file after its bake"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "4e084c3ac590", "verdict": "land", "check": ["test_map_table.py", "room_table_parts_smoke"], "remaining": "bake 8g 8m 8t 9", "source": "storage/topics/bugfixing-1224b/review-independent-1727.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.155 — map.var of 8m holds the hash of the map: compare with the map's sum in manifest.json instead

## Goal and scope

Source: the review of PERF.168 (`<storage>/perf/world-store-1221/perf168/review-bake1300.md`, M5), decided 2026-12-22 by the session that leads the bake (board a2d3057ac6d9): the hash stays for the bake of 2026-12-22 22:00, this ticket ends it.

`map.var` (step 8m, `bake/rooms/map_table.py`) holds the sha256 of the map in its head. Rule 2.5 of `docs/contracts/bake-rules.md` forbids a hash of the map in a result. The hash has a real job: a checkout whose seed was edited must read the text, not the table of the old seed.

Outcome: `map.var` holds no hash. The game compares the seed it reads with the map's sum in `data/world/manifest.json` (`inputs`, `arg:map`), by one formula on both sides. Today they differ: `arg:map` is `key(tree_sums(folder))` in `bake/bake_inputs.py`, the game's is `MapCatalogue.seed_hash`.
Depends on: PERF.168 on main.
Constraints: bake-rules 2.5 and 4.3 (no number raised by hand); an edited seed is seen at the next start, before any bake.
Fact and owner: map.room_table, `src/shared/map/room_table.gd`.

## Acceptance

- The head of `map.var` holds no hash of the map or of another input.
- With an unchanged seed the game takes `map.var`; with one edited room it reads the seed's text; with a missing or damaged manifest it reads the text and says so.
- One formula, or a parity fixture that holds the Python and GDScript sides equal.
- The line `2.5` for `8m` in part 10 of `docs/contracts/bake-rules.md` is gone.

## Validation

Fast: test_map_table.py, room_table_parts_smoke. Deep: room_table_smoke with the placed file, after the bake that carries it.

## Handoff / resume

Updated: 2026-12-22
Next action: none before PERF.168 is on main
Blockers / unverified: to check: every way a world reaches a player's machine (store push, release) brings `manifest.json` together with `map.var`

## Independent review 2026-12-25 · 4e084c3ac590 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4e084c3ac590
- verdict: land
- check: test_map_table.py, room_table_parts_smoke
- remaining: bake 8g 8m 8t 9
- source: storage/topics/bugfixing-1224b/review-independent-1727.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
