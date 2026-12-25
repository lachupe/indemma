---
id: "FEAT.178"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.178 — Models wanted: one list of buildings and icons the map needs but has no model for
## Goal and scope

The user, 2026-11-01: keep one list of the buildings and portal icons the map needs but has no model for, so models can
be made (Meshy or a kit) in one go. When a mapedit has to stand in with another icon, the place goes on this list.
An icon is one of MapLayout.ICONS (src/shared/map/map_layout.gd); a new icon needs its model and its entry there.

## The list

**New requests go to [docs/model-requests.md](../../../model-requests.md) (the one file: thing id, place, ticket and session, importance, status, prompt, triangle class); this ticket keeps the history and the specs below.**

| Wanted | Where it is needed | Stand-in now |
|---|---|---|
| chapel (small stone chapel, also a portal icon `chapel`) | 4668 The Broken Hills: the Dark Chapel's way in on the room's southern rim (space:the-dark-hall; the request is in docs/tasks/mapedit-batch-2026-11-01/README.md) | done 2026-11-05: icon `chapel`, model Dark_Chapel (Meshy N1 trial below) |
| village entrance (icon `village` at a room's side) | 110537 Flattened Grasses (FEAT.177) | gate in the room's middle |
| better models for the procedurally made exits and openings (the openings work) | everywhere doors, arches and openings are generated | procedural pieces: itemised in "Room edges" below |
| more dwarven and elven architecture (buildings, arches, halls) | dwarven and elven towns and halls | town kit, generic pieces |
| ruins: ruined dwarven and elven buildings and pieces | ruins across the map | few ruin pieces |
| Amon Sul ruins (Weathertop): a wide ring of ancient Dunedain stone-work, the fortress's outer wall, crumbled or grassed over, round the crown; scant stumps of the tower inside; Numenorean craft, grey stone, Third Age, broken in the wars with Angmar (FEAT.137 T2) | 4951 The Crown of Weathertop ('the scant remains of the Tower of Amon Sul ... a wide ring of ancient stone-work stands, crumbled by the centuries or covered with age-long grass') | bare hilltop, no piece |
| small cairn on the crown: a hemispherical chamber of thick pale limestone blocks with lichens, a narrow stair up into it, no markings (FEAT.137 T2) | 79970, entered down from 4960 | done 2026-11-05: Cairn_Chamber stood on 4960 by its slab (Meshy N1 trial below) |
| ruined pass fortress of the Weather Hills: Dunedain walls under ivy, a gaping hole where the west gate stood, a great breach in the east wall, yellow-flowered bushes before the walls (FEAT.137 T2) | 17757, 17758 in the pass | none |
| roofless watchtower: stone walls with ivy, no roof, no wooden stairs, the floor open to the sun; abandoned, not captured (FEAT.137 T2) | 17759 on its crag | done 2026-11-05: Roofless_Watchtower in 17759's north half (Meshy N1 trial below) |
| long ruined ridge wall: dry-stone wall along the ridge and over the hilltops, fallen in many places into grassy piles, with gaps (a wall-run kit piece more than a model) (FEAT.137 T2) | 4706, 4707, 4732, 5382; 17764, 4734 | none |
| Dunland settlement set: round house, longhouse, raised granary, cattle byre, chief's hall (building, 6,000 goal) and a rough log palisade gate (the user, 2026-11-06: "houses are all different. Dunland uses the same houses as bree?"); poor hill-folk, wattle and daub, thatch and turf, not Mannish, not hobbit | #12998 palisaded village, rooms 13964-13969, and other Dunland villages | Bree-style village houses and the Mannish palisade gate; pictures prompted in docs/image-batches/2026-11-06-dunland.md (things `building:dunland-*`, `module:dunland-palisade-gate`), no model yet |

The user, 2026-11-01: "This is actually very important. We need a bunch of icons, possibly geometry and architecture
models, but no one listed them all." First job: a census. Go through MapLayout.ICONS and the stand-ins, the
procedural openings, and the places by culture (dwarven, elven, ruins) and list every model missing, each row with
where it is needed and what stands in now.

## Room edges: blockers and openings (the user, 2026-11-03)

The user, 2026-11-03: list every border and opening piece the edge work (FEAT.67, design in storage
`borders-design-2026-11-03/DESIGN.md`) stands in for with procedural shapes (`src/runtime/rooms/stand_ins.gd`,
`stand_in_openings.gd`), with specs. The stand-ins stay until a model replaces them; the user picks which go first after phase 1's
look (D12).

Common to every row: metres, authored at scale 1; origin at the bottom centre, standing on y 0; a run piece runs along +X, an
opening's passage runs along +X and it faces +Z (the stand-ins' `axis` and `facing`); `family.json` class and its triangle budget
(prop 800, wall_module 1200), `--texture 1024`; a reduced `_Far` copy as a level of detail, as the bushes have; at least 3 variants
per row unless it says otherwise, so a run never repeats; undersides shaped to sink into a slope (a skirt about 0.2 below the
base), never a flat plate that shows its edge.

| Wanted | Size (m) | Variants and states | Class / budget | Stand-in now |
|---|---|---|---|---|
| boulder set | small 0.3-1, mid 1-3 | 6 per size; rounded and split, lichen | prop 800 | `rock` |
| outcrop / tor | 3-8 high, 4-10 across | 4; layered crag fin, rounded tor, leaning slab | prop 800 (wall_module 1200 for the largest) | `rock` scaled |
| scree fan and cliff spalls | fan 6-12 long; spalls 0.5-2 | 3 fans, 6 spalls; grey and red rock | prop 800 | none |
| fallen trunk with root plate | 4-10 long, 0.4-1.2 thick; root plate 2-3.5 across | 4; broadleaf, conifer, rotten and mossy, snapped stump | prop 800 | `log` |
| deadfall heap | 3-6 across, 1-2 high | 3; crossed trunks and branches | prop 800 | none |
| dry-stone wall run kit | module 2 and 4 long, 0.6-2 high, 0.6 thick | straight, end, corner, step down a slope, gap, collapsed into a grassy pile, overgrown | wall_module 1200 | `wall` |
| post-and-rail fence kit | module 2.5, 1.2 high | straight, end, post alone, broken rail | prop 800 | `fence_post_rail` |
| split-rail (zigzag) fence kit | module 3, 1.2 high | straight, end, corner | prop 800 | `fence_split_rail` |
| wattle fence kit | panel 2, 1-1.6 high | straight, end, sagging | prop 800 | `fence_wattle` |
| palisade kit | module 2, 1.5-3 high, pointed stakes | straight, end, corner, rotten gap | wall_module 1200 | `fence_palisade` |
| field gate | leaf 1.2-3 wide, 1-2 high, fits the fence kits | wooden bar, five-bar, wattle; states closed, ajar, open (hinge at one end) | prop 800 | `fence_gate` |
| bramble / thicket mound | 1-3 across, 0.6-2.5 high | 4; bramble, hawthorn hedge chunk, thorn tangle (keep today's liked thicket look) | prop 800 | `mound` |
| reed clump | 1.5-2.5 high, 1-2 across | 4; with cattails, bent by wind | prop 800 | `reed` |
| snow drift | 1.5-4 high, 4-10 long | 4; wind-shaped with one steep lee face, cornice lip on the tall ones | prop 800 | `snow` |
| ice blocks | 0.5-2.5 | 4; clear and snowy, cracked | prop 800 | `ice` |
| stone arch | passage 2-3 wide x 2.5-3.5 high, piers 0.6-1 | 3 cultures (Mannish, Dwarven, Elven), plus a ruined arch | wall_module 1200 | `arch_built` |
| natural rock arch | passage 2-4 wide x 2.5-4 high | 3 | wall_module 1200 | `arch_natural` |
| grown arch (two trunks leaning together) | passage 2-3 wide x 2.5-3.5 high | 3; living, dead, with hanging moss | prop 800 | `arch_grown` (reads as a table today) |
| gate frame | passage 3 wide x 2.5 high | timber, stone posts, palisade gate tower | wall_module 1200 | `gate_frame` |
| stile | 1.2 wide, step 0.4, posts 1.2 | wooden steps, stone slab steps | prop 800 | `stile` |
| door leaves | 1.2 x 2.2 for a door, fits any frame's passage (`fit_leaf`) | planks, stone slab, iron bars, hide curtain; states closed, ajar, open (hinge at one edge, `hinge_point`), plus locked (a lock plate) | prop 800 | `door_leaf_*` |
| tunnel mouth frame | passage 2.5 x 2.5 | timber props and lintel, dressed stone, Dwarven carved | wall_module 1200 | `tunnel_mouth` |
| cave mouth rim | duck 1.2 high, fissure 1 wide x 3 high, overhang 4 wide x 2.5 high | rock rim per verb, with a dark recess | wall_module 1200 | `cave_mouth` |
| portal front (a door drawn on a wall or a face) | passage 1.2 x 2.2, frame 2 x 3, recess 0.4 deep | house front, rock face, Dwarven door with inlay outline (hidden until found) | wall_module 1200 | `portal_front` |
| ford stones | stones 0.5-0.9 across, flat tops, a set 4-8 long | 3 | prop 800 | `ford_stones` |
| ornaments | lantern post 2.2, carved post 1.8, cairn 1.2 | per culture | prop 800 | `ornament_*` |
| ruined wall run kit (a side's blocker where the words say ruin) | module 2 and 4 long, 0.8-3 high, broken top | Numenorean (first: the great dressed-stone works of Arnor and Gondor), Mannish/Dunedain grey stone, Dwarven, Elven; straight, end, corner, breach closed by a rubble heap, overgrown with ivy and grass | wall_module 1200 | `wall` (needs a ruin_wall stand-in) |
| rubble heap | 1.5-4 across, 0.6-1.8 high | 4; dressed blocks, rough stone, grassed over | prop 800 | none |
| column and tower stumps | column 0.5-0.8 thick, 0.5-3 high; tower stump 4-8 across, 1-5 high | 3 each per culture | prop 800 / wall_module 1200 | none |
| fallen arch and lintel | 3-5 long | 3 per culture | prop 800 | none |
| Numenorean ruin kit (the style we lack entirely; Arnor's and Gondor's ancient works: Amon Sul, Fornost, the Weather Hills forts, Cardolan, Tharbad's bridge and gates, Osgiliath-like stone) | wall modules 4 long, 2-8 high, 1.5-2.5 thick; tower and column stumps; stair flights; a gate arch with a passage 4 x 5 | huge close-fitted grey-white ashlar, no mortar showing, plain strong mouldings, rounded arches, star and tree motifs sparingly; states: whole, weathered, broken, fallen and grassed over | wall_module 1200 (building 3000 for gate arch and tower) | town kit pieces, `wall` |
| village palisade ring kit (a settlement's enclosure, a coarse body round a village or village instance) | module 2, 2.5-3.5 high, stakes 0.2-0.3 thick | straight, end, corner, curved, on a slope (stakes plumb, base stepped), walkway behind optional | wall_module 1200 | `fence_palisade` |
| palisade gate and gate tower | passage 3-4 wide x 3 high; tower 3x3, 5-7 high | double leaf (closed, ajar, open), with or without a tower, a simple roof | wall_module 1200 | `gate_frame` + `door_leaf_planks` |
| town wall kit (stone) | module 4, 4-8 high, 2 thick | straight, end, corner, tower, gatehouse with a passage 3-4 x 4, per culture | building 3000 for the gatehouse, wall_module 1200 for the rest | town kit pieces |

## TODO: landmark architecture (the user, 2026-11-02)

The user, 2026-11-02, on Weathertop: "we got to put some numenor ruins here, right? Add this to the models missing
ticket, with todo." The Weathertop rows above are the first. TODO: go through the FEAT.137 landmark study
(indemma-knowledge/proposals/landmarks-2026-10-28/tickets-2.md, T1-T10 and the M-items' prop/model lines) and add a row
for every landmark building or ruin the words name and the map lacks: the Numenorean and Dunedain ruins of Arnor,
Cardolan and Rhudaur first (Cardolan citadel 4574, the Old Watchtower 4655, the Broken Hills tower, the castle south of
the Hedge 5045-5100, the Rhudaur fortress 5554-5644, Fornost's walls and towers, Ost-in-Edhil's ruins), each with its
rooms, the quoted words, culture, age and state, and what stands in now, so one Meshy run (after the renewal, with the
user's yes on list and price) or a ruin kit can make them.

## TODO: a Numenorean culture in the house style

The user, 2026-11-03: "And Numenor! We completely miss Numenor." tools/meshy/family.json has `dunedain` and
`black-numenorean` but no Numenorean culture, so no prompt can ask for Arnor's or Gondor's high stone-work. Add
`numenorean` and `numenorean-ruined` to family.json's cultures (makers, materials: pale grey and white dressed stone,
marble in Gondor; colours; motifs: the White Tree, the seven stars, plain heavy mouldings; ages: Second Age to the
Third Age's fall of Arnor), and use it for the ruin rows above and the landmark ruins in the TODO before this one.

## Meshy N1 trial (2026-11-05)

The user (2026-11-05, through the coordinator): try Meshy N1 texturing and meshy-t2.5 on three rows of this list, with
results we can apply; budget 150 credits. Spent 138, each step exactly as Meshy's pricing page says.

**What the API offers** (docs.meshy.ai, read 2026-11-05): N1 is in the REST API as `ai_model: "meshy-n1"` on
`/v1/retexture` (10 credits, as every retexture at 2K) and as `texture_model: "meshy-n1"` on image-to-3D (no extra cost:
t2.5 + N1 15, meshy-7.1 + N1 30). It paints from pictures only (`image_style_url` or 1-4 `multiview_image_urls`): no
text prompt, no PBR, 2K only, one base colour map. The Meshy MCP's `meshy_retexture` does not list it;
`tools/meshy/meshy.py retexture JOB --image-id ID` now sends it (`--model meshy-n1` the default).

**Runs** (jobs in keep/meshy, rejects in keep/meshy/rejected; stills and captures in storage
`n1trial-2026-11-05/`: `*-sheet.jpg` picture and four views per variant, `compare.jpg` before/after in the game,
`final.jpg` the installed placements):

| Candidate | Variant | Credits | Time | Triangles (finished) | Verdict |
|---|---|---|---|---|---|
| all three | picture, nano-banana-2 (`prompt.py`, family.json; new cultures `numenorean`, `numenorean-ruined`) | 6 each | ~1 min | | used |
| chapel | meshy-t2.5, Meshy 7 paint (texture prompt) | 15 | ~1 min | 2849 | good, a little lumpy; rejected |
| chapel | the same mesh, N1 retexture | 10 | ~30 s | 2849 | paler, stone smeared; rejected |
| chapel | meshy-7.1 control (remeshed 3000) | 30 | ~1.5 min | 2951 | crispest, darkest; **installed** (icon `chapel`) |
| watchtower | meshy-t2.5, Meshy 7 paint | 15 | ~1 min | 2693 | read as an intact keep (crisp battlements, almost no ivy); rejected |
| watchtower | the same mesh, N1 retexture | 10 | ~30 s | 2691 | paler, the open top a flat smear; rejected |
| watchtower | second brief (ruin pushed hard), ChatGPT picture (bulk, free), meshy-t2.5 | 15 | ~2 min | 2771 (uncut) | **installed** |
| cairn | meshy-t2.5, Meshy 7 paint | 15 | ~1 min | 3158 (uncut) | **installed** |
| cairn | the same mesh, N1 retexture | 10 | ~30 s | 3000 | closest N1 came, softer blocks; rejected |

Findings: no seams showed in any variant at 1024 px (smooth finish), Meshy 7 or N1. N1 is fast (about 20-30 s of work
against 1-2 minutes) and clean, but its colours drift lighter and flatter than the picture, which our muted palette does
not want, and fine block detail goes soft. t2.5 meshes come in under the building budget with clean topology at half
the price of meshy-7.1; 7.1 is a notch crisper on hard architecture.

Recommendation: N1 no, as the default (keep it for a quick repaint of a mesh we already like). For buildings, meshy-t2.5
with Meshy 7 paint as the default (15 credits); meshy-7.1 (30) where a building's hard detail carries it, as the chapel.

In the game: the chapel stands on 4668's southern rim as the portal of space:the-dark-hall (its paint averaged 56 of 255,
near black in the game; `lift 2.0` in the finish step brings it to 98, still the darkest stone about); the watchtower in the north half of 17759's paved floor, its door south;
the cairn north-west of 4960's slab, its doorway towards it. The chapel needs a found refresh (the hand's icon changed).

The first watchtower lost its ivy to the building house look: family.json's building class closed every picture with
"no plants growing on it" and put ivy in the negative. A ruined building (age, or culture default, `ruined`) now closes
with `picture_close_ruined` and keeps ivy out of the negative; plants come only where the brief asks. Pictures go
through ChatGPT bulk batches (`tools/images/bulk_images.py`) while we have it, Meshy's picture step (6) the fallback.

The user, 2026-11-05, on the triangle counts: never cut a generated model (no local decimation, no Meshy remesh: "both
proved to produce really mediocre results"); aim the generator at about 3,000 and accept up to 4,000 as it comes, else
regenerate with another goal. The cairn went back in uncut (3,158). The chapel's meshy-7.1 model is Meshy-remeshed to
3,000 (meshy.py image3d asks every non-t2 model for a remesh); the uncut alternative is the t2.5 chapel (2,849, in
keep/meshy/rejected). A check that day: tools/meshy_kit/install.py's default budget (a quarter of each split item,
1,500-6,000) cut 423 of the 563 installed kit pieces, 335 of them to under 30% (55 were 4,000 or under before the cut);
not a part of this trial: for the user to ticket.

## Urgent batch (2026-11-06): 12 models made, not yet in the game

Pictures by ChatGPT (batch `urgent`, prompts in docs/image-batches/2026-11-06-urgent.md, 26 prompts), 12 of them modelled with
meshy-t2.5 (15 credits each, 180; balance 14), not cut, not finished, not viewed in 3D. Things records are `modelled`,
verdict `candidate`; models in keep/meshy/urgent-<slug>/ (ThinkPad). Hand-over note: the coordinator's notes folder,
urgent-batch-models-2026-11-06.md.

| Row (wanted column) | Piece made (thing id, triangles) | State |
|---|---|---|
| "village entrance" / "palisade kit", "village palisade ring kit" (the run) | `module:palisade-run-village` 3,056 | made, to try in place |
| "town wall kit (stone)", gatehouse part | `building:town-gatehouse-mannish` 2,828 | made (wall module, corner tower: pictures only) |
| "ruined wall run kit" (Dunedain grey, one piece) | `module:ruin-wall-run-mannish` 2,903 | made; rubble, column: pictures only |
| "cave mouth rim" (overhang) | `module:cave-mouth-overhang-rock` 3,089 | made; the picture opens right through the back: check |
| hill entrance in a bank (P1.7 section 2b0) | `module:hill-entrance-timber-stone` 3,114 | made, new row |
| ridge lips (sides look round 3) | `module:crest-overhang-crag` 2,913, `module:bank-cut-face-strip` 3,176 | made |
| scree fan (cliff foot) | `prop:scree-talus-skirt` 3,161 | made |
| bramble / thicket mound (dark forest edge) | `prop:forest-edge-thicket-dark` 2,721 | made |
| P1.8: a way cut into a stand; tiling trail step | `module:bank-notched-lip` 3,042, `prop:trail-step-module` 3,162 | made |
| FEAT.116 house sized for our rooms | `building:village-house-timber-mannish` 2,531 | made; thatched house, Bree row house: pictures only |

Pictures only (in the picture library via the urgent inbox, not modelled): Dwarven tunnel portal, Mannish and Elven arches,
wall with a door, aqueduct bridge (dry channel), landing slab, large stepping stones, field wall run, rubble heap, column
stump, stone wall module, corner tower, thatched house, Bree row house. Next: view the 12 in a Godot slot, finish, install,
provenance; then the sessions place them (P1.8, sides, FEAT.200).

**Budget raised for buildings and towers (the user, 2026-11-06):** complex architecture (houses, gatehouses, towers, halls)
aims at about 6,000 triangles and accepts up to 8,000, as generated, still never cut or remeshed; `tools/meshy/family.json`
building class `polycount` is 6000. Props and wall modules stay at about 3,000 (4,000 cap). To try: regenerate the gatehouse (2,828)
and the village house (2,531) at 6,000 when credits allow (30 credits; 14 left today). In the rows above, "building 3000" reads "building 6000".

## Acceptance

- Each row has a model in the game and its places use it; the stand-in is gone.

## Validation

Not started; filed from the 2026-11-01 mapedit batch.

## Decisions and evidence

Source: the user, 2026-11-01 ("add chapel icon to the list of required models"); FEAT.177.

## Handoff / resume

2026-11-05: chapel, cairn and roofless watchtower done on branch feat/meshy-n1-trial (Meshy N1 trial above).

Updated: 2026-11-01, Europe/Berlin
Next action: add rows as mapedits need stand-ins; make the models when the list is worth a run.

## Merged in 2026-11-17: the Portal placeholders MAPEDIT.93-104 (famous places' ways in)

The twelve placeholder tickets "its ways in as Portals; a special entrance model later" (filed 2026-10-24 from the FEAT.105 cleanup; owner of each was already `track: portals/ways-in models FEAT.178`) are closed as superseded by this ticket, the track that makes the special place models. Related tickets that stay separate: FEAT.108 (generated door leaves for Portals), FEAT.143 (special archways), FEAT.229 (late phase of the instances), FEAT.96 (remodel of the Meshy entrances that look bad). The user's decision: "We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing." and "we will generate special models for such places later". The user, 2026-11-17: "combine existing tickets, no need to create new ones. May be merge the descriptions." and, on the proposal to close the outdated ones, "Yes, do both".

## Merged in 2026-11-17: MAPEDIT.93 (Moria: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:moria (portal; 1366 rooms; 3 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 14967 east | Under a Grey Stone Cliff (14967) | Inside Durin's Gate (34357) | model | front |
| 17903 west | The Great Gates (17903) | Hall of the Eastern Gate (34061) | model |  |
| 38004 down | Durin's Tower (38004) |  | stairwell |  |

See MAPEDIT.84 (Great Gates 16350, 17903) for the south face of the Great Gates. Moria's other doors lie inside its 1366 rooms (not Portals of the outer space).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.94 (Moria's East Gate (Great Gates): its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:the-east-gate-of-moria (miniature; 2 rooms; 2 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 16292 west | A Rocky Path (16292) | Threshold of Moria (16350) | window | front |
| 34061 east | Hall of the Eastern Gate (34061) |  | door |  |

See MAPEDIT.84 (Great Gates: the south face looks box-like). Moria's main space is MAPEDIT.93 (its 17903 west Portal is the Great Gates side).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.95 (Fornost Erain: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:fornost-erain (portal; 128 rooms; 14 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 3373 north | Before the Gates of Fornost (3373) | Under the Wall, between the Gates (3855) | model | front |
| 102530 west | A Long Hallway (102530) |  | model |  |
| 102596 south | A Nice Garden (102596) |  | model |  |
| 102627 south | Entrance Hall (102627) |  | door |  |
| 104211 east | The Great Hall (104211) |  | door |  |
| 110156 south | The Bottom Floor of the Tower (110156) |  | door |  |
| 116492 west | Well-kept Stable (116492) |  | door |  |
| 119734 south | Miriath's Stable (119734) |  | door |  |
| 18849 south | The Foyer (18849) |  | model |  |
| 18852 north | Ticar's Home (18852) |  | model |  |
| 3933 east | West of the Wooden Gate (3933) | Gate in the Palisade (3902) | model |  |
| 3947 down | In the Ruined House (3947) | Entrance to the Black Dagger Guild (3946) | stairwell |  |
| 3965 down | Inside the Fallen Walls (3965) | The Empty Basement (3982) | stairwell |  |
| 4017 down | In the Quick Stream of Water (4017) |  | stairwell |  |

No existing record. Related spaces: space:minas-brethil (nested in Fornost Erain), space:a-space-in-fornost-1 (miniature).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.96 (Rivendell: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:rivendell-2 (portal; 103 rooms; 10 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 104152 up | High above the Bruinen (104152) |  | stairwell |  |
| 105219 west | White Platform with a Pavilion (105219) |  | door |  |
| 105225 east | Northern Entrance of the Last Homely Home (105225) |  | door |  |
| 109998 south | Oropher's Study (109998) |  | door |  |
| 110065 east | Sarion's Study (110065) |  | door |  |
| 110728 down | Faehran's Refurbished Beehive (110728) |  | stairwell |  |
| 115199 north | Old Hive (115199) |  | door |  |
| 115659 south | Rova's Legendarium (115659) |  | door |  |
| 119764 east | The Chamber of Secrets (119764) | Bridge Overlook (104131) | door |  |
| 8058 down | Observatory (8058) |  | stairwell |  |

See MAPEDIT.33 (Rivendell: arrows, jumps and strange layouts). Nested: space:the-path-over-the-bruinen (6 Portals, 24 rooms).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.97 (Bree: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:bree (portal; 140 rooms; 2 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 117063 west | Old East Road (117063) | Old East Road (117064) | model | front |
| 117097 east | Old East Road (117097) | West Gate of Bree (117094) | model |  |

No existing record. West Gate of Bree is 117094; the East Gate is not a Portal of this space today.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.98 (Lorien: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:lorien (portal; 79 rooms; 2 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 21821 north | End of a Forest Road (21821) | Arched Bridge (21954) | model | front |
| 22016 down | On the Wooden Stairs (22016) |  | stairwell |  |

No existing record. Caras Galadhon itself is not named in the data; related: space:the-lorien-surroundings (3 Portals), the-lorien-surroundings-2.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.99 (The Grey Havens: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:the-grey-havens (portal; 152 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 1122 west | Harlond East Gate (1122) | Inside the Grey Havens (1607) | model | front |
| 119497 south | The Fishnet Inn (119497) |  | model |  |
| 146 south | Before the North Gate of Forlond (146) | Forlond's North Gate (1752) | model |  |
| 1711 unknown | Aboard the Ferry (at the quay in Forlond) (1711) |  | none |  |

No existing record. Related: space:the-grey-havens-2 (hidden, 1 room), space:the-road-to-grey-havens.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.100 (Tharbad: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:tharbad (portal; 86 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 11213 south | On the Road to Tharbad (11213) | Approaching the North Gate of Tharbad (11214) | model | front |
| 11262 east | The Greyflood (11262) | Outside the West Gate of Tharbad (11599) | door |  |
| 11602 north | Outside the South Gate of Tharbad (11602) | Inside the South Gate of Tharbad (11507) | model |  |
| 11846 west | On a River Drawing Close to Tharbad (11846) | Outside the East Gate of Tharbad (11591) | door |  |

No existing record. Related: space:the-dungeons-of-tharbad (miniature, 114 rooms, 3 Portals), space:the-old-tower-street (miniature).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.101 (Dol Guldur: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:dol-guldur (portal; 255 rooms; parent space:narrow-passage; 3 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 116618 south | Massive Pile of Rubble (116618) |  | model | front |
| 115152 down | Terrace of Treacherous Rock (115152) |  | stairwell |  |
| 115989 down | Eroded Tunnel (115989) |  | stairwell |  |

No existing record. Nested in space:narrow-passage; related hidden spaces dol-guldur-2/-3/-4.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.102 (Goblin-town: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:goblin-town (portal; 280 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 8345 west | At the Wolf Gate (8345) | The Wolf's Gate (9362) | model | front |
| 101262 down | A Slag Pit (101262) | Drafty Tunnel (101281) | stairwell |  |
| 8437 north | Trail at a Cave (8437) | Dark Dry Cave (8438) | model |  |
| 8475 down | Shady Place (8475) | Hidden Cave (9214) | stairwell |  |

No existing record (the Wolf Gate is the main way; the cave mouths and slag pit are side ways).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.103 (Weathertop: its ways in as Portals; a special entrance model later)

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:weathertop-2 (portal; 80 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 4981 down | Eastern Flank of Weathertop (4981) | Watery Cave (116347) | stairwell | front |
| 4960 down | Western Flank of Weathertop (4960) | Inside the Cairn (79970) | stairwell |  |
| 4979 west | The Source of the Nen-i-Sul (4979) | The Watery Chute (4978) | model |  |
| 5100 down | The Throne-Hall (5100) | A Secret Chamber (5139) | stairwell |  |

No existing record. Every Portal but one is a way down (stairwell look).
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Merged in 2026-11-17: MAPEDIT.104 (The Dwarven Halls of the Blue Mountains: its ways in as Portals; a special entrance model )

Request: filed 2026-10-24 from the FEAT.105 cleanup. Goal and scope: this famous place has several ways in; every way in is a Portal (MapLayout.portals_of()), none is dropped. Special model planned later; its door leaves too (FEAT.108).
Rooms / stable keys: 
space:the-dwarven-halls-of-the-blue-mountains (portal; 121 rooms; 4 Portals)

| Portal key | outside room | inside room | look | front |
|---|---|---|---|---|
| 86 west | Marble Staircase (86) | An Inlaid Stone Walkway (85) | model | front |
| 102654 south | Curving Passageway (102654) | Curving Passageway (102653) | model |  |
| 17647 up | Mine Shaft (17647) |  | stairwell |  |
| 84 west | A Big Pond (84) | A Small Park (17652) | model |  |

No existing record.
Expected result: the user picks the main way in and the look of each way; until then all ways stay placed as Portals.

Edit / owned layer entries: none yet. Decisions and evidence: 2026-10-24, FEAT.105 cleanup: the user: 'We switch to spaces, Portals; if in doubt with multiple entrances - place them. We will sort it out later, when I do major zones reshaping or fixing.' and 'we will generate special models for such places later'; every way in is a Portal (MapLayout.portals_of()).

The user, 2026-10-25: "12 portals will be done after 6th of november, when meshy subscription renews". Waits for the Meshy credits (about 2026-11-06).

Triage 2026-11-07 (map-edit coordinator): another track's: portals/ways-in models FEAT.178.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
