---
id: "FIX.1688"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "House kit"
track: "House kit"
verification: {"scenario": "Eyes-up views of elven, Men, hobbit, orc, cave and dwarven rooms show a ceiling of their place"}
topic_plan: "self"
fast_check: "tests/ceilings_smoke.gd by culture"
deep_check: "eyes-up shots in 14 rooms"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "Ceilings of their place", "House kit"]
stage: "handed-over"
branch: "fix/ceilings-of-their-place-1225@d61b4d1366"
worktree: "mume3d-ceilings"
stage_note: "six smokes green on the rented machine; eyes-up shots before and after; waits for the independent review"
assignment: {"session": "1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "name": "House kit", "machine": "archalpha", "worktree": "mume3d-ceilings", "branch": "fix/ceilings-of-their-place-1225@d61b4d1366", "started": "2026-12-25T04:09:00Z"}
---

# FIX.1688 — Ceilings follow their place: elven, Men, hobbit, orc and cave rooms no longer share the dwarven stone-block vault
## Goal and scope

Request: the user, 2026-12-25: "Many screenshots still show this dwarven stone tiles ceiling. Watch out, it should be something else in most places".
Outcome: the ceiling follows the place. Elven rooms pale boards on pale carved beams, hobbit holes wood panels, orc and troll places rough rock, towers and keeps of Men boards on beams, cellars, sewers, tunnels, passages and underground rooms of Men plain masonry of their own walls. Dwarven halls and dwarven-made places, rooms whose words or reading say a stone or vaulted ceiling, halls and painted ceilings, castle crowns, temples, crypts and tombs keep the block vault. No new models, textures or shaders.
Constraints: ADR 0186 and 0190 stay. Reverses the "keeps" rule of docs/current/house-parts.md (FEAT.633 session rule of 2026-12-22, not an ADR).

Fact and owner: ceiling.room_form, src/runtime/rooms/room_ceiling.gd:plan_for; the words and looks are data/house_kit/ceilings.json.

## Acceptance

- Census of every roofed and underground room before and after, per culture and place (storage/topics/feat-633/review-43/claude-1221/ceilings-1225.md).
- Eyes-up pictures in about 14 rooms: the report's examples, two dwarven halls unchanged, one room of each other kind.
- Game code and data only, no bake.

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
