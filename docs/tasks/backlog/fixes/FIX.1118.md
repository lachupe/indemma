---
id: "FIX.1118"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "57d8f55b0ab0 2026-12-16"
requests: ["f2dded3b89f871b9ab10bfd2308448f4"]
verification: {"visual": "113543 west shows no flat grey blocks"}
topic_plan: "self"
fast_check: "a rule test at the builder"
deep_check: "capture 113543"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1118 — A cave crystal formation stands on open ground at Rocky Hills (113543); flat untextured stone blocks to its west
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The builder or model of the flat grey blocks west of 113543 and of the dark angular pieces beside the player is named.
- 113543 shows no flat untextured blocks and no cave crystals on open ground, by a rule for every such place; the places changed are counted.

## Validation

- A rule test at the builder, red without the fix.

Capture rooms: 113543

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| f2dded3b89f871b9ab10bfd2308448f4 | 113543 Rocky Hills | "crystals?? and the stone west also look not so good" | `<keep>/finds/request-pictures/f2dded3b89f871b9ab10bfd2308448f4.webp` |

Arrived 2026-12-12T10:34:31Z, install 10947ad3, client 0.2.0. Picture: on open rocky ground a pale blue crystal cluster on a grey disc (a cave formation model) right of the body; to the west three flat-topped olive blocks with no texture, like untextured standing stones.

## Branch review 2026-12-16

Branch origin/fix/codex-1123 (reviewed 2026-12-16): keep as the design source for FIX.1118 and FIX.1123. It holds Baker.placement_allowed (owns prop.sky / prop.water, one roof answer for trees and crystals), hanging vs floor formations in the registry and rr7, landmark designation, new tests (test_props_sky_layer, test_props_bake) and a regenerated props layer; it contains fix/crystals-1118 (the first half) and the stage_note "HOLD rework passed Python checks". It cannot merge: it is based on tools/props_bake.py and data/overlays/props.json.gz, which FEAT.606 (1f0702db21) moved into bake/props/ pieces. Left (medium, needs a bake batch): port Baker.under_its_sky / placement_allowed and the two tests into bake/props/decide.py and the pieces, drop the props.json.gz and rules.json merges, regenerate. The FIX.1123 source-correction table (sky requests for rooms 17155 and 99390) goes to the found-layer owner. The v0.2.2 tag does not contain it; branch land/v022 is only a scratch merge of it.

## Slice 2026-12-16 (fix/1118-crystals-1216)

Ported from fix/codex-1123 into main's bake/props/: `Baker.placement_allowed` (bake/props/decide.py) owns `prop.sky` and
`prop.water` with one roof answer per room (recorded sky or a hand layer's roof). Small crystals under an open sky, trees and
boats afloat under cover, land growth and boats afloat under water are refused on every path (reading props, rows, exits, word
rules, flag sets, contents) before they can merge. Flag sets take indoor or outdoor by that roof answer, not by terrain. The tree
word rules lost `indoor: false`. Tests: tests/test_props_bake.py (UnderItsSky, PlacementAtEveryPath); drawn check
tests/test_props_sky_layer.py, red on the current release with exactly 113543 Rocky Hills and 5679 Rocky Plains, green after
the bake. Needs a bake. The stones west: FEAT.399 item 4.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at 113543 the flat untextured blocks are still there. 113543-side-west shows plain dark grey trapezoid blocks at the west and more on the right; 113543-close shows dark angular crystal-like pieces still standing on the open rocky ground beside the player

Look at: room 113543, west side, eye height

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.1118/113543-play-west.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1118/113543-side-west.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1118/113543-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1118/113543-close.png

## Refresh 2026-12-22

The gate for crystals is done (57d8f55b0a). Left by the verdict of 2026-12-19: the flat grey blocks west of 113543 and the dark angular pieces beside the player. Next: name the model or builder of both.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-16. Judged SHA: 642b961903. It contains the landed commit 57d8f55b0a. Verdict: LAND-WITH-NOTES. The picture check of 2026-12-19 failed after it. Original: <storage>/branch-review-1216/review-928-517-1118.md.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests f2dded3b89f871b9ab10bfd2308448f4)

## Finding 2026-12-24 (Bugfixing)

The flat grey blocks on the south side of 113543 are the code-made stones of the bake's low stone wall (16 of 83,190 'block' pieces, bake/side_pieces/side_stones.py, drawn by SideDraw.block()). FIX.1632 (Graphics) replaces all dry-stone and ruined walls by a textured wall model, fix/tharbad-walls-1632-1224, for the bake after tonight's: nothing to build here for them. FEAT.399 item 4 is not the cause. The dark angular pieces: rock variant 1 (m1121_rock_angular) or crystals from before the gate 57d8f55b0a; a picture decides. Next: picture of 113543 west and south after the bake that carries FIX.1632. Findings: storage/topics/bugfixing-1224b/1118-findings.md

## Pictures of main 220527f020, 2026-12-25

r113543-west.png, -south.png and -orbit.png in storage/rented/results/tmp-shots-bugfix-main-1224-1224-235450-3940171/pics: no crystals left beside the player. Smooth brown-grey angular blocks with hardly any texture still stand west and right of the player; their model is not named yet.

## Bugfixing 12-25: by placement data, no picture yet

Read from the baked side pieces and the code, not proven by a picture or a dump: the edge 113543 south holds nine rock pieces (three m1121_rock_slab, one m1121_rock_angular, five m1121_boulder). The code path keeps the model's own texture; that texture is low in contrast (standard deviation about 10 of 255), so the plain look seems to come from the model itself. The three pictures runs gave nothing. Next: one view of 113543 with a dump after the 13:00 bake, to name the blocks. Only if they are these models: replacing them is a look decision for the user (about 36,000 pieces of each on the map); candidates single_rock_formation and single_rock_stack_cracked, triangles and sizes not compared.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: look at the grey blocks after a bake with FIX.1632. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
