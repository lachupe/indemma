---
id: "FEAT.299"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.299 — Distance dial: figures, mobs and loot keep a readable size; labels by importance

Type: task (small; refine after FEAT.291 and FEAT.294)
Area: bodies/labels
Depends on: FEAT.294
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

The user, 2026-11-16: "Char adapts, tries to keep sensible size and still make sense and stay visible. The same for critical
items - players, mobs, loot, corpses." On labels: "smart sizing, plus importance, same as we did when zooming out very far in
area view." And: fountains and chests "are special ... may be draw them as token on a keypress or something" (later, not now);
"we might think of leaving fading out figures later for playability, but not now".

Spec: [distance-dial/spec.md](../../distance-dial/spec.md); [inventory.md](../../distance-dial/inventory.md) section E.

1. CRITICAL things (the figure, other players, mobs, loot, corpses) are true size near. When the view is far (zoomed out,
   or the landscape view looking at rooms further off) they do not shrink below a readable size on screen: a floor in
   pixels, then hold. So at far zoom a figure may stand taller than the small trees round it: accepted.
2. Things in rooms the figure is not in: mobs and loot there are mostly not known to the game anyway; what IS drawn
   (other players, group members, marked mobs) follows the same floor.
3. Labels and name plates are pixel-sized already (`nameplate.gd`, `steady_label.gd`): add importance, so that when many
   would overlap the important ones stay (the rule used in the far area view; find it and reuse it, do not write a
   second one).
4. The ring under the figure and selection marks follow the figure's drawn size.

Out of scope: tokens for fountains and chests on a key press; fading figures; indoors.

## Acceptance

- Rule: at any zoom and distance a CRITICAL thing's height on screen is at least the floor (one number, in the dial's
  data file).
- Rule: near (play view, same room) every CRITICAL thing is exactly its true size.
- Rule: two labels never overlap; the more important one stays.
- By eye: at the travel zoom and in the nearby view the figure can be found at a glance.

## Validation

- The rule tests (screen height from camera and size; label overlap on generated cases).
- Pictures at the play view, travel zoom and nearby view with a few mobs (`--theory-mobs` of `tools/world_capture.gd`).
- `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- `EntityView.HEIGHT` 1.7 is the figure's ruler; the combat camera and mounts assume it: change the DRAWN size only.

- Decided by the worker, 2026-11-19, coordinator to confirm (branch feat/readable-figures-299):
  - **One rule, through the dial**: `DistanceDial.held(dial, t, pixels)`, numbers `hold` in data/render/distance_dial.json
    (pixels 26, ramp 0.15, most 12). The factor is 1 at t = 0 (near is exactly true size: the play and landscape views in the
    figure's room, whose t_zoom is 0 up to size 40), rises over 0.15 of t to the factor that holds a figure at 26 px on screen,
    never under 1, at most 12. t is the dial's own (distance from the figure, zoom). DialFollow binds the rule for each frame
    (`held_rule()`, sent through `LabelKinds.dial_frame()`, since bodies/ may not call rooms/); `ReadableSize.factor()` is
    what every CRITICAL thing asks.
  - **The floor is on a figure's ruler** (EntityView.HEIGHT): every thing at one point takes the factor a man-sized figure
    needs there, so proportions hold (a rat stays a rat beside a man, a loot pile a pile, not a hut). The acceptance's "a
    CRITICAL thing's height is at least the floor" holds for figure-sized things; smaller ones keep their share of it (loot
    already has its pixel-sized pictures over it).
  - **Only the drawn size**: BodyHold (EntityView.sizing, a body part like BodyMarks) scales the figure's children (body, rings at its feet, the selection ring, the plate's
    place over the head) about its feet; the figure's own scale (its room's size, read by Walker, the camera, the occupants),
    figure_height(), its gaits and HEIGHT are untouched. The plate keeps its pixels. So point 4 (rings follow) comes for free.
    A child's own size is what its owner last gave it, axis by axis (a new body, a ring made, place_model()'s offsets, the body
    lowered into water), so no owner needed changing.
  - **What is held**: EntityView (the figure, players, mobs, mounts), GroundItemsView's two markers (the pictures over them
    were pixel-sized already and rise with them), ContainerView's own stand-ins (corpses, chests no prop draws; the words over a
    corpse keep their pixels). Room props that stand for a container are scenery and stay.
  - **Off**: in the eyes, and where the figure's room is off the dial (indoors, miniatures, instances: DialRanks.on_dial()).
  - **Labels**: FEAT.316 already gave each kind on/off, size and the reach. What remained was the overlap: `LabelKinds.declutter()`
    each frame (MapExplorer), third person only as FEAT.316: every SteadyLabel and Nameplate (group `label_words`) gives its
    box on screen; `LabelKinds.kept()` keeps them greedily by importance with the far area view's own rule
    (`PlaceLabels.box_free()`, now shared by `PlaceLabels.choose()`); a covered word eases out over 0.2 s and comes back once
    clear. A word under 4 px tall on screen (a way arrow far off at its least size) or past its visibility range takes no
    room. Importance: walking letters (they are the keys), then names of figures, then things (loot, corpse words), exit
    words, place names; within a kind the one nearer the figure. The ground items' name rows are not in it (pictures with
    names, depth-tested low). Known limit: a depth-tested word hidden behind land still takes its room.
- Pictures 2026-11-19 (storage/fig299/before = main 29b10be4f, after; --theory-mobs --third-person; views play 0.7:21,
  low 0.22:36, today 0.7:46, far 0.35:140, nearby 0.5:300 at 3373 Before the Gates of Fornost and 120727, plus 117098 low,
  far, nearby; side by sides cmp-*.jpg): play and low views identical round the figure; overlapping names round the gate are
  thinned to readable ones (the "Dunadan gateguard" name gives way to the W letter where they meet; at 120727's low view a
  pile of six names on the right becomes two); at far and nearby the mobs
  and the figure stay visible as clear figures (taller than the small trees round them: accepted by the spec) where before they
  were specks or gone. Loot and corpses are not in the capture tool's world (they need MUME's room contents): not pictured.

## Handoff / resume

Updated: 2026-11-19 CET
Branch: feat/readable-figures-299
Implemented: the held size (DistanceDial.held, ReadableSize, BodyHold, markers and stand-ins), the words' crowding rule
(LabelKinds.declutter/kept, PlaceLabels.box_free), rule test tests/readable_size_smoke.gd (fast)
Validation: see the hand-over report (quick_gate, handover_check)
Next action: coordinator judges the pictures and the decisions above
Blockers / unverified: loot and corpse pictures (live session only); the walk sequence; the ground items' name rows are not in
the crowding
