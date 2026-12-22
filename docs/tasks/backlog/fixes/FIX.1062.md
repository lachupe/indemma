---
id: "FIX.1062"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-11"
---

# FIX.1062 — A reading's water and ground cover inside a room are never drawn (Damp Tunnel 5593: the puddle, the green moss)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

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

## Findings (2026-12-10)

Covers MAPEDIT.1177 ("water trickles in through narrow fissures") and MAPEDIT.1178 ("green moss is missing"), both at Damp Tunnel 5593 (mume:12691907).
The stored reading (data/world/readings/old-east-road.jsonl.gz) has `["water","kind","puddle","stated","almost a foot of chilly water"]` and `"ground": ["moss","stated",...]`; the props layer gives the room only its torch-holders.

- Water: tools/props_registry.py `ROW_CATEGORIES`/`EXTRA_ROWS` do not include `water`, so tools/props_bake.py never turns a reading's water feature into the `pool` kind (registry `pool`: draw, props builder). Adding the row naively would put pools into every room whose reading names a stream or lake: the row needs the kinds a room's own still water names (puddle, pool, pond) and the pool kind's guard (not in a room the map types water).
- Moss: the registry's `moss` is `decision: none` (a decal, queue textures); an indoor room's ground verdict `moss` reaches no floor drawer. One owner should draw a room's stated ground cover on its floor (mud, moss, puddles), indoors and out.
- Trickling water through the roof: an effect from the words (sounds/effects from text), after the pool.

Changes the props of many rooms: needs a props bake and a look at a sample, not a per-room fix.

## Fixed (2026-12-10, branch mapedit/east-temple-1210)

The user: "How comes? I thought we had moss and water in caves". We had: the cave shell's wet and moss overlays
(bake/cave_shell/tone.py) and the ground-cover patches (src/runtime/world/place_cover.gd, moss, mud, puddles). The gap was
tools/readings_ground.py, which fed the patches only from `["ground","cover",...]` rows. It now also takes, where no
cover row names one, a stated `ground` verdict that lies on the ground (moss, mud, puddle, snow, frost, ash; grass,
stones and earth are the land's) and a room's stated still water (`["water","kind","puddle"]`). About 1,790 more rooms
get a cover (puddle 776, mud 677, moss 301, the rest a few); Damp Tunnel 5593 gets its moss. The props registry needs
no change. Left: the water trickling through the roof (an effect from the words, skill indemma-sounds-effects).
