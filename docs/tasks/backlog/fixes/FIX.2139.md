---
id: "FIX.2139"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The barn takes no material from the hut; cellars of the same house still borrow"}
topic_plan: "self"
fast_check: "the new regression test"
deep_check: "landing gate"
landed: "ee7c211e0d29 2026-12-29"
implementers: ["Bugfixing", "Bugfixing Ten 1227", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2139 — A building's walls and floor are borrowed through a trapdoor from another building: the barn 1958/1959 takes the stone of the hut 1962 and the stairs 116627
## Goal and scope

Request: found 2026-12-28 in the study of FEAT.842; no words of the user.
Outcome: a room without words about its walls or floor borrows only from its own building, never through a way down into an underground passage
and up into another building.
Seen: 1959 Storage Chamber (a barn) has walls dressed_stone "as Abandoned Hut, 3 steps away" and floor flagstones "as Stairs, 2 steps away";
1958 has the same floor. The way is 1959 down, 1960, 116627, up to 1962.
Fact and owner: tools/readings_materials.py `building_walk`: a way down is skipped only when the target's name says cellar.
FEAT.842 cures these two rooms by hand rows; this ticket is the rule. The file is also changed on integration/rivendell-valley-1228.

## Acceptance

- The walk does not pass from a building through an underground passage into another building; cellars of the same house keep their rule.
- The rooms whose materials change are counted and listed before and after, and a sample is read against their words.

## Validation

Checks: tests.test_readings_materials.

## Independent review 2026-12-28 · ee7c211e0d29 · independent Opus reviewer (fresh, read only)

- reviewer: independent Opus reviewer (fresh, read only)
- model: opus
- day: 2026-12-28
- sha: ee7c211e0d29
- verdict: land
- check: test_readings_materials.py
- remaining: after the bake: 1958, 1959 without stone walls or flagstones; 120750 whole room
- source: storage/bugfixing-ten-1227/review-2139.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Verification 2026-12-29: failed

The landing 00cbffb4b0b4 names it in a `Fixes:` trailer, but its rooms (116627 1958 1962) printed the same before and after the package (tools/room_changes.py show FIX.2139): an unchanged room cannot pass, so it is open again.

## Decisions and evidence

2026-12-29, Bugfixing: the rule of ee7c211e0d works. The regenerated layer on main 00cbffb4b0 no longer borrows stone walls or flagstones for 1958 and 1959. The rooms named in the ticket printed the same before and after the package because FEAT.842's hand rows already set their walls and floor, and 116627 and 1962 are not among the ten rooms the rule changes. Evidence: storage/topics/bugfixing-1224b/2151-findings.md.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
