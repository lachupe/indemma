---
id: "FIX.491"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.491 — The Last Bridge (5549) and Durin's Bridge (34275) drawn twice: the three-arch stone bridge model and a flat grey deck under it; class: a bridge model and the generic deck never both
## Goal and scope

The user, 2026-11-13 ~22:10: "Last bridge is added twice." 5549 The Last Bridge (over the Mitheithel, before Tharbad): the stone bridge of three great arches (read from the words, drawn as a model) stands over the river, and a second, flat grey deck slab is drawn through/under it along the same crossing. Panel: Drawn "stone bridge of three arches" and "bridge with three great arches" (two lines for one bridge); Missing "river under the arches down".

Possibly a regression from today's ridges landing (4cdc28f26: "the Stone Bridge and other deck ends meet their banks") or FIX.481 deck work; check git log first.

## Acceptance

- One bridge per crossing: where a bridge model/landmark is drawn for a room, the generic deck piece is not, and vice versa (one owner, as gates: a city draws its own gates).
- The words' one bridge yields one Drawn line (no duplicate reading lines for the same thing).
- Count of rooms with both a bridge model and a generic deck: before -> 0; a test for any map.

## Validation

quick_gate; the count on a preview world; capture of 5549 only when the user asks.

## Decisions and evidence

User screenshot 2026-11-13 evening. Related: FEAT.255 (causeway landmark model), FIX.477 (3989 double arch: the same "drawn twice" class).

- Second case (user, "durins bridge too"): 34275 Durin's Bridge (Moria): a dark arched stone bridge plus a wide flat pale deck along the same crossing. Its words also say "extremely slender ... narrow stone bridge arcs over the abyss ... no guardrails": the one bridge left must be narrow, single span, no rails.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/491-495-bridges (ThinkPad fix worker)
Implemented: one owner per bridge, decided by Fable, 2026-11-14 (option A): the deck owns every bridge and a model is one of its looks. data/props/bridges.json names the model for a room (`model`: 5549 opening_last_bridge, 34275 opening_durins_bridge); PropLooks.catalogue_look() gives the deck "model:<piece>" and MapProps.place() stands BridgeModel (src/runtime/rooms/bridge_model.gd) in the deck's holder, its roadway at the walk, its own width walked (Durin's 1.75); BridgeAbutment and BridgeArch leave a model's bridge alone. The two hand lines (5774, 34275) and the rule/registry kinds opening_last_bridge / opening_durins_bridge are deleted. tests/test_bridge_one_owner.py forbids a bridge model as a rule kind or a hand line (rooms drawn by both: 2 -> 0). Room notes: the bridge's rows say it once (tools/room_notes.py is_bridge()), a room under a bridge counts the deck over it as drawn (room_record_checks.bridge_drawn()).
Probe (tools/bridge_ends_probe.gd, arch): 5549 the model's top 3.65 over the deck before (drawn on 5774 beside a flat deck), after one model, roadway at the walk; 34275 one slender span, no slab.
Next action: integrator refreshes data/world/room_notes.json.gz (tools/room_record.py build + notes; the committed file is stale on 2,767 rooms beyond this ticket); a capture of 5549 / 34275 only when the user asks.
Blockers / unverified: the model's look in place not seen (no capture).

## Acceptance 2026-11-14: done

The user's words (tools/accept.py, 2026-11-14-1809.json):

> Durins bridge is ok,
