---
id: "FIX.1938"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["FEAT.776"]
verification: {"scenario": "A hidden way up or down in a cave room shows no opened rock before it is found; once found its rock, ceiling or floor is open"}
topic_plan: "self"
fast_check: "test_cave_shell_ways.py"
deep_check: "count over every hidden way of the map; pictures of 123225 after the bake"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
landed: "e45814be9c12 2026-12-29"
landed_work: "93302c085ef0"
review: {"reviewer": "fresh Opus subagent", "model": "claude-opus", "day": "2026-12-28", "sha": "93302c085ef0", "verdict": "land", "check": ["test_cave_shell_ways.py", "test_cave_brows.py", "cave_secret_patches_smoke"], "remaining": "pictures after the bake", "source": "storage/bugfix-1226/1938-review-2.md", "topic": {}, "recorded_by": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "landed": "e45814be9c12 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1938 — Rock round a hidden way up or down in a cave passage opens only once the way is found
## Goal and scope

Request: split from FIX.1909 (123225 up); the user, 2026-12-28: "Yes, start it", under the wish "Cave exits that leave outdoor should show outdoor."
Outcome: the rock, floor and ceiling round every hidden way up or down of a cave shell room are closed until the way is found and open once it is.
Depends on: FIX.1909 (branch fix/1909-cave-ends-1228: the opening onto the sky)
Constraints: ADR 0504 (an unfound way shows nothing), ADR 0011. Built rooms and the room window are FIX.2147, FIX.2148 and FIX.2159, not here.

Fact and owner: cave.hidden_way_rock, owner bake/cave_shell/secrets.py (the patch shown on discovery)

## Acceptance

- Before it is found, no hidden way up or down opens any rock, floor or ceiling, in every cave shell room of the map (count: 0).
- Once it is found, or with Discovery off, the hollow reaches its spot and its hole is cut; 123225 up shows the sky.
- Hidden level ways and shown ways beside it keep working, and no seam stands round a patch.

## Validation

test_cave_shell_ways.py, test_cave_way_widths.py, test_cave_shell.py, test_cave_shell_census.py, test_cave_shell_split.py; a count over every hidden way of the map; pictures of 123225 after the bake.

## Where it stands

ADR 0504: a hidden way shows nothing until it is found. Of 155 hidden ways up or down in cave passages on the map, 41 now open no rock (bake/cave_shell/ways.py stands_open()); 38 do not stand in their passage without opened rock and 76 have a fixed spot (stays), so the passage still bulges there before the way is found. Their opening belongs in a patch drawn on discovery, as hidden side ways have (bake/cave_shell/secrets.py). Then kept_seats() and approaches() skip every hidden way of a passage.

## Started 2026-12-28

The user said yes to starting it (12-28), after 123225 up stayed closed in FIX.1909. Built on fix/1909-cave-ends-1228; needs a later bake. Built rooms and the room window are FIX.2147, FIX.2148 and FIX.2159 (Bugfixing), not here.

## Acceptance

- Before it is found, a hidden way up or down in a cave shell room leaves the passage's rock, floor and ceiling as they would be without the way, in every such room of the map (count: 0 opened). - Once it is found (or with Discovery off) the rock is open round it: the hollow reaches its spot, and its hole in the floor or ceiling is cut, 123225 up showing the sky. - Found ways beside it and hidden level ways keep working; no seam round the patch.

## Decisions and evidence

From Bugfixing (arch), work on the same fault as FIX.2154, count and cause only, no code: Counted on data/world at fix/2148-hidden-way-up-1228 (cave shell rooms: rooms of data/world/cave_shell.bin's frames with shell set; ways up: the vertical edges of those rooms). ### Count: 854 ways up in shell rooms | way | found or open later | opening baked | how many | |---|---|---|---| | never hidden, climb (ladder, stairs, slope, ...) | open | yes (record shell_cut) | 308 | | never hidden, side passage | open | rock opened along the passage | 18 | | never hidden, other ground way (77008) | open | not checked | 1 | | never hidden, no way record | - | not assessed | 38 | | hidden, climb | found | no: ceiling whole | 278 | | hidden, side passage (13415, 109560) | found | no: rock left, steps outside the shell | 2 | | hidden, no way record | - | not assessed | 12 | So: never hidden, ceiling closed 0 by the records; hidden, closed after the find 280. It is one fault of hidden ways only. vertical_ways_census: no arrow of a shell room's way up is buried (0). ### Cause The shell's tiles keep the rock whole over a hidden way (bake/cave_shell/ways.py up_boxes() skips anchor "hidden"; bake/ways/way_records.py shell_passages() "A hidden way's is left rock"), rightly (ADR 0504). A flat hidden way then has a patch (bake/cave_shell/secrets.py) the game shows once it is known; a way up has none, so nothing ever opens. Since: B10c, 2026-11-30 (c482634d0e, ADR 0185), when ways up got their ceiling openings. ### Plan (needs a shell bake) Bake a secret patch for each hidden way up, as for flat hidden ways: the storey's field with that one way's ceiling opening and lining (ways.opened()), and for the 2 side passages the hollow along the passage; row "room:up" in the frame's "secrets"; the game's CaveSecretDraw shows it when CaveSecretFaces.known() says so. 280 more patches. To settle in the work: whether a hidden way's seat stands inside the hollow (stands_open(); else the patch opens the hollow too, as a collar does), and the patch over a ceiling rather than a side (rect round the opening). Without a bake (not preferred): a shader cut in the rock over a found way plus a dark well drawn at run time, as floor_holes does for floors; it cannot make the side passages' hollow, and draws a second kind of opening beside the baked one. ### Not checked Only 13415 is pictured; whether each of the 278 climbs stands wholly inside the hollow; the 38 + 12 ways without a record; 77008.

## Decisions and evidence

Cause: no hidden way up or down had a patch, chambers included: 295 of them on the map, about 200 to land under the open sky (the ticket's 155 counted passages only). Cure on the branch: the tiles open for no hidden way; each has a patch shown once found, side passages (13415, 109560) too; a room's ways whose patches overlap have a joint one. 111384 up: the dark ceiling sheet is not cut by a patch, but its opening ends in the same dark, so nothing is seen of it; left.

## Decisions and evidence

First review: FIX FIRST, all five findings answered. A hidden end's record now says shell_cut, so the game draws no second well, floor cut or stand-in hatch in the patch's opening. Brows are chosen alike in tiles and patch. An open way stays open while the joint patch loads. A patch cuts only its own storey. Kept on purpose, against the acceptance's word 'floor': the ground lies level where the way will stand, found or not (FIX.725, as at hidden doors), since the game reads its floor heights from the tiles; no rock, floor or ceiling opens there.

## Decisions and evidence

Checked over all 458 patches of the map (370 hidden ways up and down): no rock left at a way's foot, over its opening or on its walk, no patch over another. 33 of 510 low mouths lose the rock edge between their two roofs, found or not, because a hidden way opens the rock that edge stands on. Ways at the side of their room have a joint patch with the neighbour's, in which a way back not found stays shut. Left: three seams under 0.8 (101156, 10335, 118907 up) and one shared edge without a hole (9445 up). Second review: FIX FIRST twice, both answered, then LAND. After the bake, pictures of 123225 up found and unfound, and of 119485 south.

## Independent review 2026-12-28 · 93302c085ef0 · fresh Opus subagent

- reviewer: fresh Opus subagent
- model: claude-opus
- day: 2026-12-28
- sha: 93302c085ef0
- verdict: land
- check: test_cave_shell_ways.py, test_cave_brows.py, cave_secret_patches_smoke
- remaining: pictures after the bake
- source: storage/bugfix-1226/1938-review-2.md
- recorded_by: 9a7686a1-03f3-4834-8fb2-e72fd2753a33

## Note 2026-12-28

After the bake, pictures at 13h, clear: 123225 up found and unfound (it has a boulder lid of its own: look past it), 119485 south; then close. Bugfixing laptop ends 2026-12-28; notes: storage/bugfix-1226 on arch (HANDOVER-2026-12-28.md).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
