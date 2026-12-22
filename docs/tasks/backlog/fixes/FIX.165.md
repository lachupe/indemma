---
id: "FIX.165"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.165"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.165 — first_person_smoke red on main: leaks over its allowance (2313 > 1730 ObjectDB instances)
## Goal and scope

`tests/first_person_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache first_person_smoke`), the same failure both times:

```

```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/first_person_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/first_person_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- first_person_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/first_person_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh first_person_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14/15, mume-da/reds-hud, aza desktop, adra.xml md5 879e3bd8...):** first bad `2f5f7bd40` "HUD v1
slice 2: the own-status block and the group across the top" (2026-10-10), by `git bisect run` on the leak count alone
(good <= 1730) from 2eec44c91 to 64dd9ba9b. It is not a creep: the test leaked **0** objects at b7e5aa4ba (its parent)
and at every good step (78c790b27, 0ab0fd9ca, 913b5d11f, 45d746ff1), and 2330 at 2f5f7bd40, 2337 at bd99987ce and
455a823cd, 2345 on 64dd9ba9b. So the allowance's 1730 (measured 2026-10-01, 1570) is out of date the other way: before
slice 2 the test left nothing. Not raised: the jump is not explained, and it is a leak (verdict: regression, 2f5f7bd40).

What is kept (`--verbose` on 64dd9ba9b): no Node; 885 RegEx, 244 GDScript (213 "still in use", map_window.gd and the
whole world's graph, the session scripts, hud_style, hud_palette, minimap -- not hud.gd), 231 ArrayMesh, 223
ShaderMaterial, 156 StandardMaterial3D, 142 Image, 141 CompressedTexture2D (wallkits/dwarven, the Meshy prop packs,
naturekit: NatureKit's static `_cache` and the other static caches), 172 Animation. The kind the leaks.txt header
describes: scripts kept alive at exit with their static caches.

Narrowed at 2f5f7bd40 by reverting files to b7e5aa4ba (each run first_person_smoke alone):
- reverting unit_frame.gd (with profiles_controller.gd, group_frames.gd and hud.gd's hero/across lines, which depend on
  it) -> **0 leaked**; the theme, hud_palette/hud_style's ink(), vital_bar, target_bar and character_effects kept new.
- keeping the new unit_frame.gd -> 2330 with each of these undone, and with all of them at once: the hero layout off
  (frame.hero = false), HudStyle.ink() returning a constant, Portrait.find_avatar() without AvatarArt, both
  NOTIFICATION_THEME_CHANGED handlers emptied; also with the old hud_theme.tres, the old character_effects.gd, the old
  group_frames.gd, the old profiles_controller.gd.
So the new unit_frame.gd triggers it, and not through any of its new runtime paths tried: suspect a load-time effect
(the script graph of UnitFrame and its inner Portrait, which keeps a script cycle alive at exit), not proven.

**Cause and fix (2026-10-15, mume-da/reds-hud, at the coordinator's request after the first handoff).** The narrowing
above did not end in our code. It is the engine's exit. Godot 4.7.2's `GDScriptLanguage::finish()`
(modules/gdscript/gdscript.cpp, read in /home/aza/mume/storage/godot-4.7.2-src) walks `script_list` newest first. It
clears each script (constants, static vars, functions), which breaks the cycles between scripts. It holds the script
it clears while it reads the next one and lets it go at the end of the step. If that frees the script, and with it the
script's base (`extends`), and the base is the next entry (loaded just before it, held only by it), the walk is left on
a removed entry whose next is null, and stops. Every older script then keeps its cycles and its statics.
- Minimal reproduction, no project code. old.gd: `const SELF = preload(itself)` and `static var cache = RegEx...`.
  base.gd: empty. derived.gd: `extends base.gd`, `const SELF = preload(itself)`. Load old, then base, then derived,
  drop the local refs, quit. Result: `3 ObjectDB instances were leaked`, old.gd's RegEx and old.gd itself. Loading
  derived without base first: nothing.
- Why 2f5f7bd40: a hunk bisection of unit_frame.gd (18 hunks) showed no hunk of its own does it. With the old
  unit_frame.gd and hud.gd's new effects layout lines (`frame.effects_rect()`), 2330 leaked; with the old lines, 0.
  That change only moves the order in which scripts are first loaded. So does loading Hud alone (22 left) against
  `[UnitFrame, Hud]` (0) and `[Minimap, Hud]` (344). A cut of the test before it starts the game already leaked 363.
- Fix (commit 30b560c4b): src/runtime/core/script_keeper.gd. tests/test_support.gd's `_finalize()` (outside the shared runner)
  and tests/shared_runner.gd after its last test hold a reference to every loaded project script. Nothing is freed
  during the walk, so it reaches every script. The keeper, the first preload of either, is the oldest script and is
  cleared last; letting its list go frees them all. With it the reproduction leaves nothing.
- After (tests/run_all.sh --no-cache): first_person_smoke, hooks_smoke, hud_smoke, unit_frame_smoke,
  hud_log_clock_smoke, key_hints_smoke and console_lines_smoke 0; hud_lower_right_smoke 4. tests/leaks.txt: those six
  allowances (130 to 1,730) are now 10 each, and the old TODO about scripts kept at exit is replaced by the cause.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: 30b560c4b (the fix); 2307a3929 (the bisect record)
Implemented: src/runtime/core/script_keeper.gd (+ .uid); tests/test_support.gd, tests/shared_runner.gd hold the scripts at the
  end; tests/leaks.txt allowances to 10 with the cause; tests/architecture_allowlist.json the keeper's static var
Validation: first_person_smoke leaked 2345 before, 0 after; the other leak-listed tests above; quick_gate PASSED (13 of 13, 643 s)
Next action: none for the tests. The game's own exit still has the early stop (only in its log at exit); hold the
  scripts from MapExplorer's exit too if that is wanted. Worth an upstream Godot report with the reproduction
Blockers / unverified: the game's exit; Godot versions after 4.7.2

### 2026-10-16 the game's exit leaks (8 objects, 3 resources): not named

Two headless runs of the game itself at nice 19 (`./run.sh --headless --verbose --quit-after 600`, and `--quit-after 1500 --
--map=<adra.xml> --room=1667`, which loads the map and builds the room) exit 0 and print no "ObjectDB instances were
leaked" and no "resources still in use" line, only 10 orphan StringNames. So the 8 objects and 3 resources the user saw
are not there headless; they need a windowed run's exit log (the user's own log, or an off-screen xvfb run with
`--verbose` and a quit, which the rules allow only when asked). Nothing fixed.
