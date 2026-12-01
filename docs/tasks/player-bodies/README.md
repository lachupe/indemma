# Player bodies from the picked portraits (FEAT.110)

The user, 2026-10-24: every player body is remade in Tripo Studio (the subscription, about 150 models, by hand) from
a T-pose picture drawn from a picked HUD portrait. The 35 picks are `data/players/body-plan.json`, one body each,
code `pb01`..`pb35`. Schu (`Dwarf_Warrior_Female_Schu`) and the Meshy orc warrior (`Orc_Warrior_Male_Meshy`, avatar
`orc--warrior--male--03`) stay as they are and complete the set. The other 161 portraits are parked in
`keep/avatars/parked-2026-10-24/` (their `prompts.json` entries say `parked`).

`tools/player_bodies.py status` shows each body's step.

## 1. Codex draws the T-pose pictures

For each body in `data/players/body-plan.json` that `status` lists as `picture wanted`:

1. Look at `reference`, the portrait (a repository path), and read `description`: the individual it shows.
2. Draw one picture from `tpose.prompt`, size `tpose.size` (square 1024x1024 for a figure, landscape for the bear). The arms full length: `tools/player_bodies.py proportions` measures each picture's fingertip span over its height; under 0.92 it is redrawn (the first 33, on a tall 1024x1536 canvas, came back with the arms shortened to fit, 0.68-0.87, and Tripo modelled them so).
   The portrait shows only the head and shoulders, so the rest of the body is new. Draw it in the same race, class,
   clothing, colours and materials as the portrait, so it reads as the same person from head to feet. The prompt's
   pose and hand rules come first: arms straight out, hands open and flat with the fingers apart, nothing in the
   hands, the legs visible, a plain light grey background.
3. File it under its picture id, together with the prompt:

       python3 tools/images/img.py import PICTURE.png players/tpose/<code>-<name> --provider chatgpt \
           --model "codex image_gen" --how edit --subject "<avatar> as a T-pose body" --prompt "<tpose.prompt>"

   Use `tpose.picture` from the plan as the id. The reference portrait is named in the plan, so it is not passed here.
4. When the batch is done, run `python3 tools/images/img.py index`, then `tools/store.sh push --only=images` so the
   laptop gets the pictures, and commit `data/images/library.json` and `data/store.json` on the branch.

A redraw replaces the picture under the same id (img.py keeps the old one in its history). Never edit the plan's
prompts by hand: change `tools/player_bodies.py` and run `plan` again.

## 2. The user makes the model in Tripo Studio (desktop or laptop)

1. `tools/store.sh pull`, then `python3 tools/player_bodies.py status`: the bodies marked `picture ready`.
   `python3 tools/images/img.py path players/tpose/<code>-<name>` prints the picture's file.
2. In Tripo Studio: image to model from that picture. A figure gets a humanoid rig, v3 with finger bones; the bear
   gets a quadruped rig. Use 4K textures (FEAT.102 keeps the 4K master in `keep/`).
3. Download the zip and save it in the downloads folder (`tools/store_paths.py downloads`, `manual_downloads/` beside
   the checkouts). Its name must contain the body's code, e.g. `pb07-numenorean-mage-scout-v2.zip`. Anything else
   in the name is free.

## 3. Intake and install

`python3 tools/player_bodies.py intake` moves each zip with a code in its name into
`keep/tripo-studio/player-bodies/<code>/` and records it in the plan. A zip without a code is left where it is and
listed. Run it on the machine the zips are on. On the laptop, sync `keep/` to the desktop by hand afterwards (as for
all of `keep/`).

Installing (desktop, Claude): `python3 tools/player_bodies.py install CODE NAME [--park OLD.glb]` does the steps below
in one go, up to and including data/races.json; then `./run.sh --headless --import`, the gate and the store push. By hand,
as done for pb31-pb35 on 2026-10-24: unpack the zip beside it in `keep/`, turn the FBX
into a GLB (`tools/blender/fbx_to_glb.py`), finish it at full size (`tools/blender/meshy_finish.py --smooth --texture
4096`; the FBX route needs no turn), and install the 1K body and its 2K/4K tiers with `tools/meshy/character_tiers.py
install --canonical --class player` as `assets/creatures/tripo/players/<Name>_Tripo.glb` (`/players/` keeps it out of the
mobs' pools). Put it first in its race's `bodies`/`female_bodies` in `data/races.json`, give its portrait a `body`
in `assets/ui/avatars/prompts.json` and `index.json` (the profile then picks that portrait with the body), push the
`creatures` and `texture_variants` packs (`tools/store.sh push --only=creatures,texture_variants`), and commit
`data/store.json`. The body it replaces moves to the race's `parked_bodies`, its files kept for NPCs; the other
earlier bodies stay until theirs come. The animation lab lists every rigged body under `assets/creatures` by itself.

Download the zip with the FBX, not the GLB. Tripo Studio's GLB has the same mesh, rig and texture, but after finishing
it the mesh sits half a metre forward and the bones point differently (pb31, 2026-10-24). A download without a rig
(0 bones, as pb35's first 6k) cannot be animated: download it again with the rig.

## Lessons from the first intake (pb01-pb35, 2026-10-24/25)

- **Never trust a file name.** Batch exports come back as `tripo_convert_<uuid>.zip` or under a wrong code. Before
  installing, render the model's front (Blender workbench, with its texture) next to its T-pose picture and match it by
  eye. Two installs went to the wrong body this way (pb26 was pb30's model, pb28 was pb27's); both were redone.
- **Check the rig before anything else.** `fbx_to_glb.py` prints `FBX {...}` with `bones`. 0 bones = no rig: `install`
  refuses it and `status` says "no rig: download it again". A download named `pbNN.fbx` / `pbNN_basecolor.jpg` is
  usually unrigged, but not always, and a `tripo_convert_` name is no guarantee of a rig either (pb02, pb23).
- **Two rigs come out of Tripo.** v3 has 61 bones (`root`, `pelvis`, `spine_01`..., fingers). Some downloads carry a
  Mixamo rig (65 bones, `mixamorig:` names: pb02, pb12, pb13, pb19, pb23). Both animate: `RetargetedBody.MIXAMO_BONES`
  reads the Mixamo names. Look at those five first if an animation looks wrong.
- **FBX, not GLB** (see above).
- **The bear is a quadruped:** `tools/blender/tripo_quadruped_retarget.py --source
  assets/creatures/quaternius/animals/Wolf.gltf --height 1.30 --forward=-Y --texture 4096` gives 17 bones and the wolf's
  12 clips. One bear body (pb21) serves both bear portraits; pb22 is `{"shared": "pb21"}` in the plan, and
  `AvatarCatalogue.for_body(path, profile)` picks the portrait matching the profile's sex.
- **Zips land in more than one place.** Look in `tools/store_paths.py downloads` (`manual_downloads/` or
  `manual-downloads/`) and in `~/Downloads`. When a body is redone, make sure intake took the new zip (`install` uses the
  newest zip in `keep/.../<code>/`; a name clash gets a timestamp).
- **A zip with no code may still be wanted.** Match it to a portrait by render. Of the two uncoded orc zips, one was
  the `orc--warrior--male--03` portrait's body (`Orc_Warrior_Male_Tripo`). The other matched no portrait and became
  the orkish chieftain's model (`Dunland_Chieftain_Tripo`, pinned in `data/mobs/mobs.json`). Both are outside
  `players/`.
- **Park by type, not all at once.** A new body goes first in its race's list; the old body of the same class type
  (`_Warrior_`, `_Caster_`, `_Scout_` in the name) moves to `parked_bodies`. That way each class still gets a body of
  its own type while the rest of the race is not remade yet. No race is ever left without a body.
- **Keep the machine usable.** Godot imports and the gate are heavy, and other sessions share the desktop. Install a
  batch, import once, and run the gate with `--max-files`. Never stop another session's processes. If a suite is killed
  for memory, rerun only the affected tests.
- **Checking that the imports are complete** (done 2026-10-24 for all 35):
  1. Every path in `data/races.json` (including parked bodies and `form_bear`), `data/character_texture_tiers.json`,
     the chieftain pin and the avatar index exists, with its `.import` file and `.godot/imported` cache.
  2. Each source's md5 matches the one in its import record.
  3. Load each body GLB in headless Godot: one skinned mesh, and 61, 65 or 17 bones.
  4. `tools/store.sh check` is clean for `creatures` and `texture_variants`.
  5. `player_bodies.py status` shows every body as installed.

## State now

2026-10-30, read from the record: FEAT.110 is open; the plan is `data/players/body-plan.json` (35 picks) and the bodies are made by
hand in Tripo Studio, so progress is counted in `data/players/` and `keep/`, not here.

## Next action

Take it from FEAT.110 (`tools/task_index.py show FEAT.110`).
