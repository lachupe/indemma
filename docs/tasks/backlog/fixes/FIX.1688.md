---
id: "FIX.1688"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit"
verification: {"scenario": "Eyes-up views of elven, Men, hobbit, orc, cave and dwarven rooms show a ceiling of their place"}
topic_plan: "self"
fast_check: "tests/ceilings_smoke.gd by culture"
deep_check: "eyes-up shots in 14 rooms"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "Ceilings of their place", "House kit"]
landed: "6990f335873f 2026-12-25"
landed_work: "fa64f4b74e86"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1688 — Ceilings follow their place: elven, Men, hobbit, orc and cave rooms no longer share the dwarven stone-block vault
## Goal and scope

Request: the user, 2026-12-25: "Many screenshots still show this dwarven stone tiles ceiling. Watch out, it should be something else in most places".
Outcome: the ceiling follows the place. Elven rooms pale boards on pale carved beams, hobbit holes wood panels, orc and troll places rough rock, towers and keeps of Men boards on beams, cellars, sewers, tunnels, passages and underground rooms of Men plain masonry of their own walls. Dwarven halls and dwarven-made places, rooms whose words or reading say a stone or vaulted ceiling, halls and painted ceilings, castle crowns, temples, crypts and tombs keep the block vault. No new models, textures or shaders.
Constraints: ADR 0186 and 0190 stay. Reverses the "keeps" rule of docs/current/house-parts.md (FEAT.633 session rule of 2026-12-22, not an ADR).

Fact and owner: ceiling.room_form, src/runtime/rooms/room_ceiling.gd:plan_for; the words and looks are data/house_kit/ceilings.json.

## Acceptance

The user, 2026-12-25, exactly: "Many screenshots still show this dwarven stone tiles ceiling. Watch out, it should be something else in most places".
Met when, eyes up, no room that is not dwarven-made shows the dwarven stone tiles (2 m blocks with wide joints between heavy ribs), and the ceiling is of its place:

- Elven and silvan: pale boards with carved beams. Hobbit: wood panels. Orc and troll: logs (roofed) or rough rock. Natural caves and lakes, whatever their people: rough rock from their own words.
- Houses, inns, shops, towers and keeps of Men: boards and beams, unless the words say vault. A cellar under a house: boards on joists. A ceiling of wood, read or said, wins underground too.
- Passages, sewers, tunnels, prisons and cellars of Men, and every stone vault of any people not dwarven-made: a small-stone picture of the house atlas (dressed `stone`, or `rubble`), unjointed, no modelled blocks; a vault kept by the room's own words keeps its shape and ribs.
- Dwarven halls and dwarven-made places (the dwarven people, or a dwarven kit when no people is stated) keep the vault of blocks and ribs. A hall or lake never changes its ceiling in the middle (ADR 0190).
- Looks and words are data in `ceilings.json`; no room lists. No new model, texture or draw call; one shader, `ceiling_boards`, in stone mode.
- Census before and after (storage/topics/feat-633/review-43/claude-1221/ceilings-1225.md); eyes-up pictures of the examples; game code and data only, no bake.

Rules changed in this ticket that touch a check: the cave check of `ceilings_smoke` (a room of cave terrain may have a built ceiling only if its own reading says worked masonry, or a ceiling of wood is said) because a walkway of cave terrain with worked walls (118675) is built; the map-wide `blocks` check skips rooms in a hall, because a hall takes one look for all its rooms (ADR 0190). The `append(CUT)` allowance is removed: no look gives a cut ceiling now.

## Validation

ceilings_smoke, ceiling_halls_smoke, dome_ceiling_smoke, lost_ceiling_smoke, architecture_smoke, warm_kinds_smoke; per-culture rule checks in ceilings_smoke; one rented eyes-up run.

## Decisions and evidence

The block look is geometry: build_vault lays 2 m blocks and ribs for every vault and hewn room whatever its people; the kit only tints it. Elven, hobbit and orc rooms reached it through `keeps`, towers and keeps through stone_over and strongholds, every worked underground room through kind_of. Proposals are the user's; the rule is Fable's design under them.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

Elven plaster tone (25 Dec, second look). Cause: the vertex colour is white, so the brown was the layer's mottling (the coat only half flattened it, AO from the layer's alpha and normals darkened the stains) times the atlas tint times the region's kit tint (room 108331: 0.69, 0.67, 0.60). Final albedo for 108331 before: (0.669, 0.656, 0.614); the wall under it (the wall kit's own colour): (0.840, 0.865, 0.884). After: the plaster is flat (coat lifts the picture to white, AO off) and its tint is the wall's own colour, so the ceiling is (0.834, 0.859, 0.877). Room 1832: before (0.679, 0.666, 0.623), wall (0.770, 0.765, 0.749), after (0.765, 0.760, 0.744). The smoke checks the ceiling against its wall within a tenth for eight elven rooms and that 91 elven and silvan stone rooms all have the plaster layer.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
