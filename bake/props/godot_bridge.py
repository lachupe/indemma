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


def _inside(path, folder):
    return path == folder or path.startswith(folder + os.sep)


def write(rooms, work, tag):
    """The pieces `rooms` as FILE under step `tag`'s tmp/props in the work folder `work` (<work>/<tag>/tmp, the same bytes for the same
    pieces); returns its path. Refused (OutsideTheStep): a tag that is no release step, a symlink on the way from the step's folder to
    the file, a work folder under the project's data/ or inside another step's folder."""
    from bake import recipe
    from bake.shared import paths
    if tag not in recipe.RELEASE_STEPS:
        raise OutsideTheStep("no release step %s" % tag)
    real = os.path.realpath(work)
    if _inside(real, os.path.realpath(os.path.join(paths.ROOT, "data"))):
        raise OutsideTheStep("the props bridge is never written under data/ (%s)" % work)
    above = os.path.dirname(real)
    while above != os.path.dirname(above):
        if os.path.basename(above) in recipe.RELEASE_STEPS and any(os.path.isdir(os.path.join(above, sub)) for sub in ("in", "out", "tmp")):
            raise OutsideTheStep("the work folder %s lies inside the step folder %s" % (work, above))
        above = os.path.dirname(above)
    step = os.path.join(real, tag)
    tmp = os.path.join(step, "tmp")
    folder = os.path.join(tmp, FOLDER)
    path = os.path.join(folder, FILE)
    for link in (step, tmp, folder, path, path + ".part"):
        if os.path.islink(link):
            raise OutsideTheStep("the props bridge follows no symlink: %s" % link)
    os.makedirs(folder, exist_ok=True)
    with gzip_writer(path + ".part", "wt") as handle:
        handle.write(overlay_layer.text(overlay_layer.layer(comment=None, rooms=rooms)))
    os.replace(path + ".part", path)
    return path
