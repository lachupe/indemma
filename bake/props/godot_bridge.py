"""TRANSITIONAL_GODOT_BRIDGE: the props pieces as a file, for the Godot steps that have not been ported off Godot yet (owner's ruling,
2026-12-13). The file is the game's props layer (bake/inputs/overlay_layer.py), written only under the calling step's own tmp/ folder
(removed when the step is checked) and named to the step by INDEMMA_PROPS (src/shared/map/bake_folder.gd). It is never written under data/
or under another step's folder, and nothing else reads it. Remove this module, PROPS_ENV in bake/step_folders.py, `props()` in
bake_folder.gd and the layer insert in map_overlay.gd `shipped()` together with the last Godot step that reads `props_room`
(tests/test_props_bridge.py names the readers)."""
from __future__ import annotations

import os

from bake.inputs import overlay_layer
from bake.shared.gzip_io import gzip_writer

FILE = "props.json.gz"
FOLDER = "props"
CODE = ("bake/props/godot_bridge.py", "bake/inputs/overlay_layer.py")


class OutsideTheStep(ValueError):
    pass


def write(rooms, step_tmp):
    """The pieces `rooms` as FILE under `step_tmp`/props (the same bytes for the same pieces); returns its path. `step_tmp` must be a
    step's `tmp` folder (<work>/<tag>/tmp), never data/."""
    tmp = os.path.abspath(step_tmp)
    parts = tmp.split(os.sep)
    if parts[-1] != "tmp" or "data" in parts[-2:-1]:
        raise OutsideTheStep("the props bridge is written under a step's tmp/ only, not under %s" % step_tmp)
    folder = os.path.join(tmp, FOLDER)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, FILE)
    with gzip_writer(path + ".part", "wt") as handle:
        handle.write(overlay_layer.text(overlay_layer.layer(comment=None, rooms=rooms)))
    os.replace(path + ".part", path)
    return path
