---
id: "FIX.1200"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "110713 shows a ladder beside the pier, no stair well under it into the water"}
topic_plan: "self"
fast_check: "tests/test_ground_ways.py PierWays"
deep_check: "a picture of 110713 after the bake"
implementers: ["2691da9c-74d4-4681-98fd-2d00a39d7eb3", "fix-1008-wtf-pack"]
landed: "25a9a192a484 2026-12-20"
requests: ["MAPEDIT.1409"]
dropped_requests: ["FIX.1192"]
visual_proof: {"landed": "25a9a192a484 2026-12-20", "scope": "2315907c9d79288b7ce1a2fe94ebf125518395bce6c9faee13b416ed35cf66e4", "cameras": ["110713|421.75:8.39:815:232.5:8"], "pictures": ["<keep>/finds/after-pictures/FIX.1200/31c1ac7705947b58787c3c2197944c557b876e053ae76cbd0bc81d8effa589d5-2026-12-24-110713-player.png", "<keep>/finds/after-pictures/FIX.1200/4c639c7aa2c7d679fce8ce17fc7232c02596ddc76e592e4f5d75e4de5874c180-2026-12-24-110713-down.png", "<keep>/finds/after-pictures/FIX.1200/d1eee9108cb766589aaf94dc0a08161b98c4e31dab20b7d6372284bd65c89339-2026-12-24-110713-overview.png"], "condition": "110713 shows a ladder beside the pier, no stair well under it into the water", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: 110713 shows a ladder beside the pier going down into the water and no stair well or concrete square block under or through the deck (110713-player, 110713-down, 110713-overview)"}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
---

# FIX.1200 — A pier's way down is the ladder its words name beside the deck, never a stair well hanging under it into the water
## Goal and scope

Request: the user, about the pier 110713 (MAPEDIT.1409): "this concrete squarew block as exit down is strange here. ladder would be better".
Found by FIX.1192's refinement (<storage>/ticket-analysis-1216/way-1192.md): the "square block" is the throat of a stair well (the Well mesh, 4.70 x 3.71 x 1.80) hanging under the deck into the water. The bake turned the ladder the room's words name into stairs through the deck ("no support"); ADR 0228 asks for a ladder beside the deck.
Outcome: a way down from a pier or deck over water is the ladder its words name, standing beside the deck; never a stair well through the deck.
Depends on: FEAT.272 (ways drawn from words), FIX.1192.
Constraints: ADR 0228; ADR 0212; bake only, needs a bake.

Fact and owner: the way's kind (ways drawn from words): look up with tools/facts.py who when work starts.

## Acceptance

- A rule test: a way down from a deck over water (a bridge or a waterfront deck) is a ladder beside the deck, never a stair or well through it. (Narrowed 2026-12-17 after review: whether any ladder named in the words may still become stairs, a slope, a hole or a trapdoor under ADR 0228's free-standing fallback is the user's question in FIX.1207.)
- 110713 shows a ladder beside the pier.

## Validation

Unit test on a synthetic pier; a picture of 110713 after the bake.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from FIX.1192's refinement. Duplicate check: task_index.py find "pier ladder", "ladder beside the deck", "stair well under deck", "110713": no open hit (FEAT.272 is the broad feature).

## Handoff / resume

Updated: 2026-12-17 CET
Commit: see branch fix/1200-pier-ladder-1217
Implemented: a deck is a bridge or a waterfront deck over its water, told by one rule (bake/ways/deck_ends.py deck_of(); the
bridge-only way_columns.deck_pair() deleted, forbidden in facts way.vertical). A deck pair is never a column (placed_ways: over only
without a deck); ground_reach.applies() and ground_plan.plan() take the deck from the caller, so a pier's way down goes the deck's way:
deck_ends.deck_ladder() hangs a bridge's ladder over its side near the bank, a waterfront deck's (end_ladder()) past the end it runs
out to (run_out(): the water side facing its land end, or the water side nearest a hand's bare point), foot on the water or ground.
Record: ground way, branch "deck ladder", support kind "deck", beside_deck. ADR 0228 note added. Kept world: 1 way changes visibly (110713 down,
stairs -> ladder beside the deck); 13452 down and 13448 up (Wooden Landing over the Glanduin, already ground ways side by side) change record bytes only (beside_deck false, beneath true in their place); <storage>/ticket-analysis-1216/ladder-1200.md.
Validation: tests/test_ground_ways.py PierWays (synthetic pier: deck_of, applies, ladder past the pier's end on the water, the placed
end a deck ladder, never stairs/slope/hole/trapdoor); way tests and tests/test_fact_owners.py green; quick_gate on the branch.
Next action: the coordinator's bake; a picture of 110713 (a ladder beside the pier, no well under it).
Blockers / unverified: no bake (workers do not bake). Open (question for the user): the general rule "a ladder-named way is never
stairs" contradicts ADR 0228's stand_free ("with none in the room the way takes a kind that stands free: stairs where worked, a slope
else"). In the kept world 34 words-named ladders are freed that way (22 stairs, 7 slope, 2 hole, 3 trapdoor) plus 87 climbs; left
as ADR 0228 says until the user decides. The found tool's GDScript twin (tools/found_gd/ways/way_rules.gd) still carries the old
bridge-only deck_pair().

## Reconciled 2026-12-18 (Stabilize)

To the screenshot list (stage shots). Landed cca743251a and 06e12cd548 (a deck's way down is the ladder beside it), inside
the release bake of bake1218b (b8e0ca24d7, 2026-12-18 11:53). Review: <storage>/ticket-analysis-1216/ladder-1200-review.md (HOLD on the acceptance wording only, answered by 06e12cd548).
Look at: 110713, a ladder beside the pier, no stair well under it into the water.
Capture rooms: 110713

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the way down at pier 110713 (110713-down, 110713-close, 110713-play-north) is still a grey stone stair block, now standing at the deck's north-west edge over the water, not the ladder the words name; the user called this 'concrete square block' and asked for a ladder

Look at: room 110713, the way down at the deck's edge, eye height

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.1200/110713-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1200/110713-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1200/110713-down.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1200/110713-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.1200/110713-close.png

## Round 2, 2026-12-20 (FIX.1008 pack): the shore's words chose the way it does not have

Cause of the 2026-12-19 failure: the 12-19 world's record of 110713 down is a ground way with `beside_deck: true`, `border: 0`,
`way_kind: ladder` and `way: stairs`, no `deck ladder` branch: the deck and its west run-out were found, but deck_mode() returned
"flight". It reads both ends' ways; Shallow Shoreline (110704) has no exit up, yet derive() gathered its words for "up" and took
"The land rises up out of the waters in a very gentle slope" as a slope named in the words (origin words, a run kind).
Fix (branch claude/fix-1008-wtf-pack-439b8f @ 25a9a192a4): derive() gathers a room's own words only for a direction it has an exit
in (bake/ways/kinds.py; the found tool's twin tools/found_gd/ways/room_ways.gd the same). pair_words() and the ground plan's
pair kind read derive() too, so those words no longer reach them either.
Validation: tests/test_ground_ways.py PierWays test_the_water_rooms_words_choose_no_way_it_has_no_exit_for (red before, green
after); way tests (test_way_kinds, test_way_placement, test_land_ways, test_way_encode, test_way_columns, test_way_supports,
test_vertical_ways_census, test_fact_owners, test_cut_off_ways, test_story_storey_ways: 132 OK); quick_gate on the branch.
Not measured: how many other one-way vertical pairs change; the landing bake's way diff shows it.
Needs the landing package's bake. Then 110713: the ladder past the pier's west end, no stairs.

## Request link 2026-12-22

the user's report about this pier is the ticket's request (requests MAPEDIT.1409)

## Request link 2026-12-22

FIX.1192 is only the refinement that split this ticket off (requests MAPEDIT.1409. dropped FIX.1192, which held camera in room 117087 at 3533:1.69:1216:8.4:-0.3; camera in room 5615 at 4832.44:13.88:499.13:7.6:34.3; camera in room 3029 at 2534.28:27.7:729.55:14.7:42.1; camera in room 6859 at 5347.01:16.34:99.39:354:37; camera in room 110713 at 421.75:8.39:815:232.5:8; camera in room 106590 at 8000:6.15:909:112.3:-0.5; camera in room 5617 at 4864:1.14:483:297.7:-7.1; camera in room 104838 at 7664.85:1.55:846.77:44.1:21.9; camera in room 6859 at 5342.7:20.16:99.3:6:43.3; camera in room 102652 at 2544.98:6.3:716.04:342.1:25.2)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1200/31c1ac7705947b58787c3c2197944c557b876e053ae76cbd0bc81d8effa589d5-2026-12-24-110713-player.png
- <keep>/finds/after-pictures/FIX.1200/4c639c7aa2c7d679fce8ce17fc7232c02596ddc76e592e4f5d75e4de5874c180-2026-12-24-110713-down.png
- <keep>/finds/after-pictures/FIX.1200/d1eee9108cb766589aaf94dc0a08161b98c4e31dab20b7d6372284bd65c89339-2026-12-24-110713-overview.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
