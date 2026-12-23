"""The world folder the planes stage's passes share after its tiles (bake/planes/planes_faces_stage.py run_in()): a held WorldFolder that parses a
document's text once and packs the land once, whatever number of passes asks for them."""
from __future__ import annotations

import json
import pickle

import numpy as np

from bake.shared.world_io import META, WorldFolder


class StageFolder(WorldFolder):
    """Every pass reads what the pass before it wrote, and flush() leaves the bytes a held WorldFolder would leave. A pass that is not the last to
    change the land hands it on as the grid (keep_fine()); the last writes its files (put_fine())."""

    def __init__(self, folder):
        super().__init__(folder, held=True)
        self._copies = {}
        self._grid, self._grid_files = None, ()

    def load(self, name):
        """A JSON file as a copy of the caller's own, its text parsed once until it is written again."""
        if name in self._copies:
            return pickle.loads(self._copies[name])
        doc = super().load(name)
        self._copies[name] = pickle.dumps(doc, pickle.HIGHEST_PROTOCOL)
        return doc

    def keep_fine(self, fine):
        """The land as the next pass reads it (`fine`): the grid itself, at the file's precision. Its two files are made when somebody asks for their
        bytes; world.json's sums, sizes and ranges of them stay the last packed grid's until put_fine() or flush()."""
        grid = np.asarray(fine).astype("<f2")
        grid.flags.writeable = False
        files = tuple(self.meta[part]["file"] for part in ("height_fine", "height"))
        for name in files:
            self.write_bytes(name, b"")
        self._grid, self._grid_files = grid, files

    @property
    def fine(self):
        return super().fine if self._grid is None else self._grid

    def read_bytes(self, name):
        if name not in self._grid_files:
            return super().read_bytes(name)
        packed = WorldFolder(self.folder, held=True)
        packed.put_fine(self._grid, self.load(META))
        return packed.read_bytes(name)

    def write_bytes(self, name, data):
        self._copies.pop(name, None)
        if name in self._grid_files:
            self._grid, self._grid_files = None, ()
        super().write_bytes(name, data)

    def remove(self, name):
        self._copies.pop(name, None)
        super().remove(name)

    def flush(self):
        if self._grid is not None:
            meta = json.loads(self.read_bytes(META))
            self.put_fine(self._grid, meta)
            self.dump(META, meta, indent="\t", ensure_ascii=False)
        return super().flush()
