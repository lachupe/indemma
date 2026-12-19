---
id: "FEAT.675"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "inventory and contact sheets of each animation slot on three new Tripo bodies reviewed with keep/fix/replace verdicts and user decision on UAL1/UAL2"}
topic_plan: "self"
fast_check: "head_ties_smoke, cast_stance_smoke"
deep_check: "off-screen capture sheets of each animation slot on three new Tripo bodies"
implementers: ["agy-ea3b"]
stage: "fixing"
---

# FEAT.675 — Review the animations: clip sources, how they look on the new Tripo bodies, what to replace
## Goal and scope

Request: the user, 2026-12-19: "Add a ticket to review animations", about data/release/animations.txt: "`quaternius/UAL1.glb` and `quaternius/UAL2.glb` (animation clip donors, not a visual look; kept per `FEAT.399`)". Same day, after a pose test of a new Tripo body in Blender: "The motions you tested with cmp.png - they look bad :(".
Outcome: a reviewed animation set. Every clip the game plays on a humanoid (UAL1/UAL2 donors, Kevin Iglesias packs, KayKit weapon clips, the grip clips) is listed with its source, the body slots it drives and how it looks on the new player bodies (FEAT.661, Mixamo-convention 65-bone rig with 40 finger bones), and the bad ones are marked for replacement with a named source.
Depends on: FEAT.661 (the new bodies), FEAT.399 (keeps UAL1/UAL2 until the user says otherwise), FIX.917 (cast twisted the dwarf face; head_ties_smoke guards it), docs/current/animation-lab.md.
Constraints: judge clips as the game plays them (the retarget the game uses, off-screen captures on the test machine), never by turning single bones by hand: the 2026-12-19 Blender pose test turned bones to arbitrary angles and looked bad for that reason. Fingers: the new bodies have finger bones, so hand poses (open, fist, grip) are part of the review. Tripo's text-to-motion and retarget (Tripo Studio MCP) are one candidate source for replacements; price first.

Fact and owner: which clip a body slot plays (look it up with `tools/facts.py who animation` before changing code).

## Acceptance

- An inventory of every clip file in data/release/animations.txt and data/animations/: source pack, licence note, clips, the slots (idle, walk, run, attack, cast, hurt, death, sit, emotes) they drive, whether the game plays them now.
- Off-screen captures (Light jobs) of each slot's clip on three new bodies (human, hobbit or dwarf, orc or troll), one sheet a slot, with fingers and face in view.
- A verdict per clip (keep, fix, replace) with the reason; replacements named with their source and price.
- UAL1/UAL2: keep or retire, decided by the user from that sheet (FEAT.399 keeps them until then).

## Validation

The sheets; head_ties_smoke and cast_stance_smoke still green on the new bodies; the user's look at the sheet.

## Decisions and evidence

- Full clip inventory (1,701 indexed clips across release and lab packs, licences, slot mappings): `<storage>/topics/feat-675/inventory.md`.
- 11 off-screen contact sheets on 3 newly landed FEAT.661 Tripo bodies (`Man_Cleric_Male_Tripo`, `Dwarf_Warrior_Male_2_Tripo`, `Orc_Thief_Male_Tripo`): `<storage>/topics/feat-675/sheets/sheet_{idle,walk,run,attack_sword,attack_unarmed,cast,hurt,death,sit,emotes,grip}.jpg`.
- Smokes green (`head_ties_smoke` 305 bodies / 631 checks, `cast_stance_smoke` 310 bodies / 1257 checks, `animation_people_smoke` 150 checks).
- Findings & recommendation (2026-12-19, agy-ea3b):
  - **Zero face twists** and **zero inverted limbs/wrists** on all 3 new Tripo bodies.
  - **KEEP**: `attack_sword`, `grip` (2H hilt clean on all 3 builds), `cast`, `hurt` hit-react, `death`, `emotes`/`fidget`.
  - **FIX (code, $0)**: `idle`, `walk`, `run`, `sit` have splayed open "jazz-hands" fingers because the new Tripo bodies rest in an open-hand A-pose and those clips have `fingers: false`. One default relaxed finger curl in `RetargetedBody`/`HandSettle` (and `PoseLibrary.sit_cross_legged()`) fixes all four at once.
  - **REPLACE / ADD ($0, already baked CC0 Mesh2Motion)**: `attack_unarmed` (`Punch_Cross` open-finger punch -> `m2m_human_addon` jab or closed-fist overlay); wire `Idle Hurt`, `Death_A/B/C`, and social emotes in FEAT.99.
  - **UAL1/UAL2 recommendation**: **KEEP** both for now (CC0-1.0, master target skeleton, drives ~80% of live humanoid slots cleanly once default finger curl is added; no Tripo motion credits needed).

## Handoff / resume

Updated: 2026-12-19 CET (agy-ea3b)
Commit: read-only review (no code changed; findings in `<storage>/topics/feat-675/`)
Implemented: complete clip inventory (`inventory.md`), smoke verification (`head_ties_smoke`, `cast_stance_smoke`, `animation_people_smoke` 3/3 pass), and 11 off-screen contact sheets across 3 new Tripo bodies with per-slot keep/fix/replace verdicts.
Validation: 3/3 animation smokes green; 11 contact sheets visually inspected.
Next action: user decision on UAL1/UAL2 (recommended: KEEP) and go-ahead to implement the $0 default relaxed finger curl in `RetargetedBody`/`HandSettle` + closed-fist unarmed punch.
Blockers / unverified: awaits user look at `<storage>/topics/feat-675/sheets/` and decision on UAL1/UAL2.
