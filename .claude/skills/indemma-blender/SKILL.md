---
name: indemma-blender
disable-model-invocation: true
description: >-
  Run Blender headless for Indemma: the path from machine.conf (BLENDER_BIN), how to call the tools/blender scripts and
  what Blender is for here (the few allowed edits on generated models, rigging and clips). Use for "run Blender",
  "which Blender", "-b -P", a tools/blender script, or before any skill that says "$BLENDER".
---

# Blender, headless

Runs: this session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The user, 2026-12-01: "Add it, blender is on both machines." The path is the machine setting BLENDER_BIN (`tools/machine.sh --show`; default `~/opt/blender/blender` under the home folder; set it in the machine's `machine.conf` when Blender lives elsewhere). Never write a machine path in a committed file.

1. Get the path: `BLENDER=$(tools/machine.sh --export | sed -n 's/^BLENDER_BIN=//p')`. Check `"$BLENDER" --version`; the pinned build's checksum is tools/blender/blender-5.2.2.sha256.
2. Run a tool: most take `"$BLENDER" -b --factory-startup -P tools/blender/<tool>.py -- --input IN --output OUT [flags]`; everything after `--` is the script's. Read the script's header before the first run: some take another form (`export.py` opens a .blend: `"$BLENDER" -b FILE.blend -P tools/blender/export.py -- OUT.glb`; `inspect.py` runs on an opened file and takes no arguments). Always give a new OUT, never the input's path. Machine load: wrap long runs in `tools/job.sh` and respect NICE like other heavy work.
3. What it is for (the rules live in those skills, not here):
   - Edits on generated models, only the allowed ones (base plate `drop_plate.py`, leftover parts `cut_box.py`; any other cut, `cut_above.py` included, is the user's call per model; never decimate, remesh or cut a model down): skill indemma-fix-models; making the model: indemma-create-models.
   - Rigging, retargeting, clips, skeleton checks (`chain_rig.py`, `fbx_to_glb.py`, `export.py`; `clip_kit.py` is a module the clip scripts import, not a tool): skill indemma-rig-and-animate.
   - Looking: `render_views.py` for off-screen views (captures only as `tools/machine.sh --show` CAPTURES allows); `inspect.py` prints a file's objects, modifiers, vertex groups and actions.
4. A new Blender script goes in tools/blender/ with a header (usage line, flags, what it prints, "never over its input"); keep the uncut source of a changed model in `keep/` (never delete there).
