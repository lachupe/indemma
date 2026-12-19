---
id: "FIX.1242"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Floors and land display full-detail textures (5615, 5702) without staying washed-out or flat"}
topic_plan: "self"
fast_check: "Focused floor/land texture material smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1242-floor-land-textures-1219@b9b1a8075e61af707ead3e5fa3e9e13d5c52e6a8"
stage_note: "review PASS, quick_gate --landing PASS (5/5 Godot, 242 Python), handover_check OK (no bake needed)"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-19T06:52:30Z"}
---

# FIX.1242 — Floor and land textures never show: a room's floor stays a washed-out blur as if loading and the land is flat colour (5615 On a Landing, 5702 Forested Slope)
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 5615 On a Landing: "I dont like this floor - it's too washed out, looks like it is going to load soon, but it never does" (request 320238a85ceaa446f84804f3d600b319, picture <keep>/finds/request-pictures/320238a85ceaa446f84804f3d600b319.webp: the room's floor a smudgy flat grey-brown with no tile detail, beside a properly tiled neighbouring room); 5702 Forested Slope: "Something happened to the background textures, i mean the land textures - they are just gone" (request 8fd101c9e770c3b83f271262373a474c, picture <keep>/finds/request-pictures/8fd101c9e770c3b83f271262373a474c.webp: the land drawn as flat untextured green and beige colour, no ground textures).
Outcome: Floors and land always show their textures at full detail once drawn; nothing stays in a low-detail or loading look. Root class: find why the texture (or its detail level) never arrives at 5615's floor and on 5702's land: a mip or streaming level that is never raised, a missing texture in the release pack, or a material falling back to its flat colour; fix at that writer. If the two have different causes, split the ticket with the evidence.
Depends on: FIX.717 (compatibility renderer: the land's colour washed out); FIX.575 (the floor shader's cost).
Constraints: ADR 0212.

Fact and owner: to look up (`tools/facts.py who terrain_land`) when work starts.

## Acceptance

- 5615: the floor shows its tile texture, as the neighbouring room does.
- 5702: the land shows its ground textures.
- A check that fails when a floor or land material is drawn with its fallback colour or without its texture in the release pack.

Capture rooms: 5615, 5702

## Validation

The check; pictures of 5615 and 5702 on the user's renderer after the fix (note which renderer the user plays on).

## Decisions and evidence

- 2026-12-19: Fresh independent review PASS (r2) on `fix/1242-floor-land-textures-1219 @ 856af92419` (5615 rock floor + 5702 `!has_near` fallback; waiting on `room_materials_smoke` main-red fix for clean `handover_check` before PLEASE LAND).

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 320238a85ceaa446f84804f3d600b319 (2026-12-17 21:03, the user's install) | 5615 On a Landing | "I dont like this floor - it's too washed out, looks like it is going to load soon, but it never does" | <keep>/finds/request-pictures/320238a85ceaa446f84804f3d600b319.webp | the room's floor a smudgy flat grey-brown with no tile detail, beside a properly tiled neighbouring room |
| 8fd101c9e770c3b83f271262373a474c (2026-12-17 21:08, the user's install) | 5702 Forested Slope | "Something happened to the background textures, i mean the land textures - they are just gone" | <keep>/finds/request-pictures/8fd101c9e770c3b83f271262373a474c.webp | the land drawn as flat untextured green and beige colour, no ground textures |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.
