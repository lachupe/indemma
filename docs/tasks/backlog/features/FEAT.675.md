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

None yet.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the first FEAT.661 batch installs, inventory the clips and capture each slot on the new bodies
Blockers / unverified: none
