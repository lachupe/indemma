---
id: "FIX.2491"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The side has no hewn piece and stays shut from both rooms"}
topic_plan: "self"
fast_check: "tests/test_rock_sides.py with a built room that has no wall facts"
deep_check: "lines of sight at the side on the baked pieces and shell"
landed: "f2d975bcf74c 2027-01-01"
landed_work: "e1cbc28de3df"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "e1cbc28de3", "verdict": "land", "check": ["test_way_sides_carried.py", "test_cave_shell.py"], "remaining": "Review 397: views from both rooms and of the second changed side are owed after the bake.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "f2d975bcf74c 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2491 — Certain Death 109782 has no wall of its own: its north side to Slanting Burrow 109790 still stands as a hewn wall panel

## Goal and scope

Request: found while FIX.2246 was built (branch fix/2246-mixed-sides-0101): the one side left with a hewn wall panel before a cave's own rock.
Outcome: the closed side 109782 north / 109790 south is drawn without the hewn kit panel, and stays shut from both rooms.
Constraints: no room without walls. The panel goes only once the room has a wall of its own or its rock closes the side.

The words of 109782, Certain Death (terrain INDOORS): "Black, surprisingly fresh air rushes past your face as you plunge downwards, deep, deep down towards the
unfathomable depths of this broad crack in the bedrock of the mountain. Were you not preoccupied with falling to your death, you would notice that the rock walls
appear to be of natural origin, with basalt columns interspersed with clear mountain crystals and tourmalines."

The words of 109790, Slanting Burrow (terrain TUNNEL): "A concave trail runs through the centre of the burrow, the hard black rock underfoot worn down by time and use."

Cause: 109782 has no wall facts in the edge table (`kit_b` is empty), and the cave shell does not draw it. The panel of 109790's kit `cut_rock` is the side's only wall,
so the rule of FIX.2246 (fact side.rock_side), which needs a wall on the built room's face, leaves it.
Open question for the one who takes it: its words tell of natural rock, so a rock wall (or the cave shell drawing the room) fits them better than a built one.

## Acceptance

- The side 109782 north / 109790 south has no piece of a hewn kit, and no line of sight passes it from either room.
- Every other side of 109782 is closed as before; its way south to 109779 stays open.

## Independent review 2027-01-01 · e1cbc28de3 · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: e1cbc28de3
- verdict: land
- check: test_way_sides_carried.py, test_cave_shell.py
- remaining: Review 397: views from both rooms and of the second changed side are owed after the bake.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
