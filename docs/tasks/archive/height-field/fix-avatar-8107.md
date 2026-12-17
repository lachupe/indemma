# Three fixes on height/step4: the avatar, 8107's back door, review 23 (2026-10-17)

Branch `height/fix-avatar-8107` (from `height/step4` 580dcb690), worktree `.claude/worktrees/fix-avatar`. No bake and no found refresh here.

## 1. The avatar shows only the silhouette

- **Not the merge's code.** After the merge 8d910f0d3 every avatar source (`avatar_portrait.gd`, `avatar_picker.gd`, `unit_frame.gd`, `avatar_catalogue.gd`, `profile_store.gd`,
  `profiles_controller.gd`) is byte-identical to origin/main and to both parents. The 196 avatar pictures are imported in height-step4.
- **The stored profile has no choice.** The user's only profile (`user://profiles/woland/profile.json`, "MUME · Room Playground") has no `avatar_id` (nor does any profile on this machine).
  `UnitFrame.set_profile()` shows the catalogue picture only for a saved `avatar_id`; without one the silhouette stays by design (`hud_top_band_smoke`). So the frame shows the
  silhouette whatever the merge did. Where the choice was lost is not found: no code path in the tree writes a profile without it (`update_identity`, `create`, `save_profile`, every
  holder of the profile dictionary shares the one object); the loss predates 13:41 today, when the game last touched the profile. **To restore: click the avatar, Edit, pick a picture, Save.**
- **Test added** (`tests/offline_avatar_smoke.gd`, world scene, offline, a store in memory): a profile with an `avatar_id` played via Play offline shows that catalogue picture in the player
  frame (visible, 84 px, the catalogue's texture), keeps it through `apply_appearance()`; a profile with no choice shows the silhouette; Edit, a click on a picture and Save write it to the
  store and show it at once. Green.
- **Hardening** (`avatar_catalogue.gd`): a picture whose import exists but will not load (a stale cache after a merge that touched the images) fell back to the silhouette; the raw file now
  stands in, as in an unimported worktree.
- **Decision for the coordinator (taken 2026-10-17: DONE, see 1c)**: if the user wants a picture without choosing one, `find_avatar()` (group frames use it) could give the hero frame the first catalogue match for its race, sex
  and class when the profile names none. That reverses the documented "no choice keeps the silhouette"; not done.

## 2. MAPEDIT.61: 8107's north door, Goblin-town's cave-door portal

- 8107 Deep Valley north (DOOR, not hidden on the map) leads to 8130 Backdoor, the first of the 17 rooms (8115-8131) of the found cave `cave:mume:3585901` "Inner Caves", nested in the Steep
  Slope miniature (`patch:mume:12274872`, MAPEDIT.50) and entered there by the way down from 8176 into 8131. A way-entered portal reads no `outsides`, so the cave is re-anchored.
- Hand entry (`tools/place_by_hand/mapedit61_goblin_back_door.json`, applied to `data/overlays/spaces.json`, ticket MAPEDIT.61): `cave:mume:3585901` `display: portal`, `icon: cave`, `anchor`
  8107 north to 8130 (kind stays cave, the way has a DOOR, so `EntranceModels.cave_door()` picks the cave-door model, `entrance_cave_door`, Cave_Door_Lantern_Gate.glb); room `mume:4235360`
  `boundaries: {north: rock}` (the model stands in the room against a side that would be the forest's hedge; the notch is rock). The Steep Slope keeps its 22 rooms and stays a miniature; the
  way down from 8176 is a way door into the portal.
- Seen headless (geo query, `rules_build_smoke` `check_back_door`): the cave is a portal at 8107 north, entrance 8130, 8130 and 8115 are its rooms (scale 1, own frame), chain no longer
  includes the patch, `cave_door` true, the model `entrance_cave_door`. NOT seen on screen. The old assertion "8107's north is rock by door_looks" now reads the portal case (rock side).
- Undo: drop the space line tagged `mapedit61-goblin-back-door` and the room line `mume:4235360` `{boundaries: {north: rock}}` (a fields-only line has no tag).

## 3. Review 23: the chimney miniature

- Cause found: the chimney (`house:hand:tower-hills-chimney`, 113725 + 113726) was already given the rock cap (one cavern room of two under rock), not a lid; drawn smaller than the land its cap had no
  massif, so a lone cell's steep knoll read as a pyramid over a cell-shaped block. The "raised square plate" is the footprint's land (the surface, A's / MAPEDIT.27), not touched.
- `src/runtime/world/natural_space.gd` (`NaturalSpace.of()`): a house/hut/cave miniature of at most 4 rooms, every room of rock by land (CAVERN, TUNNEL, HILLS, MOUNTAINS), none a building by name or land,
  the space's or a room's name saying chimney/cleft/ledge/hollow/cave/den/... or every room under rock. `LocalSpaceRoot`: such a miniature has no lid (`add_lid_for`), no vacated masses, always
  the rock cap, as a crag with a massif of up to 3 cells of its own frame behind and beside its mouth (`natural_massif()`) where it is drawn smaller than the land.
- Counts (850 miniatures, probe over the shipped layers, `rules_build: ...`): 63 natural miniatures, all rock with no roof and no house; before, 62 of them were already rock caps by `under_rock()`
  and 1 (perch:mume:13468320, Low Hillside) had a house lid; miniatures outside settlements with a roof or house look: 210 before, 210 after (the 210 are huts, barns, cabins, shelters... that are
  buildings; the chimney itself was already rock). The Steep Slope and a farmhouse are checked not natural. NOT seen on screen: whether the crag with its massif reads as "a rock chimney in the
  hillside" is for the user's eye; a bolder form (a cleft model) would be a new piece.

## What needs the next refresh / bake

- **Found refresh and bake needed** for 2 (the hand layer changed: the cave leaves the Steep Slope frame and becomes a portal at 8107's north; `found.json` `layout_inputs` no longer match
  the shipped layers). Not done here: the designated writer in height-step4.
- 3 needs no bake (runtime drawing); its look on the land (the plate) is the surface's.
- 1 needs nothing but the user re-choosing the picture.

## 1b. Who wrote the profile at 13:41 (second pass, 2026-10-17)

- **Writer found: `ProfileStore.touch()`** (game start, `ProfilesController.apply_profile`): it sets `last_used` = 1792237284 (= 13:41:24 today, exactly the file's mtime) and `index["last"]`, then
  `save_profile()`, which writes a copy of the whole dictionary, so every key it holds survives (re-checked: `update_identity`, `on_profile_edited`, `create`, xp/friends/group holders all write the same
  object). It dropped nothing: the file has `created` 1790721087 (2026-09-29), eleven days before the avatar picker existed (2026-10-10, d7ee0fc1c), and no `avatar_id` ever reached it.
  The index.json and the profiles/ folder mtime are the same write; knowledge.json 13:45 is the game's own save.
- **Not tests.** `run.sh` gives every test script its own `XDG_DATA_HOME` (`~/.local/share/mume3d-tests`); that user:// holds no `profiles/` at all. `profiles_smoke` and `avatar_profiles_smoke` use temp roots; the
  tests that start the app set `persist_settings = false`.
- **What the user saw before**: before d7ee0fc1c the hero frame knew no catalogue picture either (`set_profile(race, name)`: silhouette); since it, only a saved `avatar_id` shows. No backup, `.bak` or fixture
  of the profile holds an `avatar_id` (the ThinkPad captures in handover-files predate the picker), so nothing is restored: the user re-picks (click the avatar, Edit, pick, Save). If the picture was seen
  from a group frame (`find_avatar`: first catalogue match by race, sex and class), that path still exists for group members only; the coordinator's decision on giving the hero the same fallback stands (section 1).
- **Guard added**: `ProfileStore.touches_users_profiles()`: a `--script` run (test, probe, capture) whose store would write the machine's real `user://profiles` gets `persist = false` and a push_error
  (so a test run with a stray `XDG_DATA_HOME` pointing at the real one fails loudly instead of rewriting the user's profile). The game is not a script run and is unchanged.
- **Test added** (`tests/profiles_smoke.gd`, `again_probe`): unknown keys (`avatar_id`, `future_key`) survive save_profile, touch and update_identity through a fresh store.

## 1c. Fallback done (coordinator decision, the user 2026-10-17: a picture is expected, it showed before)

`AvatarPortrait.set_profile()`: a saved `avatar_id` that fits always wins; otherwise `find_avatar(sex, class)` (the catalogue's first match for race, sex and class, as the group frames); the silhouette only where the
catalogue has no match. This reverses "no choice keeps the silhouette" (unit_frame.gd comment, hud_top_band_smoke, offline_avatar_smoke now assert the first match).
