# Step 5: apply

Read when step 5 starts. On the Indemma branch, in this order:

1. Ground, water, route continuity, skyline and the layout fixes the user accepted (skill indemma-map-edits; `tools/place_by_hand.py`; sizes and moves, never by
   editing an `at` alone).
2. The place's model (skill indemma-create-models; a Codex picture from the reading's prompt, then Meshy
   `tools/meshy/meshy.py image3d`, finished by the class's `finish` line in `tools/meshy/family.json`).
3. Proper doors: every way in the text gives a door gets a leaf the model carries (`tools/blender/door_leaves.py`, then
   `tools/model_doors.py`); an open arch stays open; a way in the model draws itself is a portal with `"look": "none"`,
   never a second model.
4. Existing prompts and readings for the rooms (floors, ceilings, lights) where the place has none yet.
5. New pieces from the step 4 pictures: floors, ceilings, columns, murals, special props, each through
   indemma-request-model and placed with its quote (indemma-place-assets).
6. Every open ticket of the area from step 1, each with its `Fixes:` trailer on the commit that delivers it; a drawing
   defect goes on a FIX and is fixed at its cause, a place wish as a hand edit. Verify related reports separately, and
   write the exact missing outcome on a ticket that stays open.
7. Store push for new models (`tools/store.sh push --only props`), commit `data/store.json`, gate, hand over with
   PLEASE LAND. Pictures of the result come from the coordinator's bake.

## Traps

- The model's +Z faces the front way; turn the mesh before cutting doors.
- Any prop may stand anywhere (ADR 0318): a hand row may use a piece the word rules also place; give it a gem block
  `[width, depth]` from the installed model when a row first uses it.
- A place on a hill: its footprint stands on the floor of the room whose hill it shares, named by a non-front Portal
  with `"stands": "room"`, not on its front room's slope (the east priest's temple on Among the Ruins 5705).
- Before a store push after merging main: pull, restore only your own files from the kept set, and check
  `git log` of the store's pack that nobody else pushed in between; a stale checkout can overwrite other pictures.
