"""The world folder the planes stage's passes share after its tiles (bake/planes/planes_faces_stage.py run_in()): a held WorldFolder that parses a
document's text once and packs the land once, whatever number of passes asks for them, and a pass over it whose result is kept (kept_pass())."""
from __future__ import annotations

import hashlib
import json
import os
import pickle

import numpy as np

from bake.shared.data_sums import files_under
from bake.shared.world_io import META, WorldFolder

KEPT_PASSES = ("word_cliffs", "join", "face_kinds")
KEPT_KINDS = tuple("land_keep." + slot for slot in KEPT_PASSES)


class StageFolder(WorldFolder):
    """Every pass reads what the pass before it wrote, and flush() leaves the bytes a held WorldFolder would leave. A pass that is not the last to
    change the land hands it on as the grid (keep_fine()); the last writes its files (put_fine())."""

    def __init__(self, folder):
        super().__init__(folder, held=True)
        self._copies = {}
        self._grid, self._grid_files = None, ()
        self._sums = {}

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

    def sums(self):
        """{file: sum of its content} of the folder as the next pass reads it, the held files and those on the disk alike. A grid nobody packed
        yet goes by its own bytes. The folder is the stage's own work, so its listing is no input of the step (data_sums.files_under())."""
        for name in sorted({os.path.relpath(path, self.folder) for path in files_under(self.folder)} | set(self._held)):
            if name not in self._sums:
                data = self._grid if name in self._grid_files else self.read_bytes(name) if self.exists(name) else None
                self._sums[name] = None if data is None else hashlib.sha256(np.ascontiguousarray(data) if name in self._grid_files else data).hexdigest()
        return {name: seen for name, seen in sorted(self._sums.items()) if seen is not None}

    def taken(self, before):
        """What the passes since the sums `before` left: (the grid nobody packed yet or None, {file: its bytes, None where it was removed})."""
        now = self.sums()
        names = [name for name in sorted(set(before) | set(now)) if before.get(name) != now.get(name) and name not in self._grid_files]
        return self._grid if any(before.get(name) != now[name] for name in self._grid_files) else None, {
            name: self.read_bytes(name) if name in now else None for name in names}

    def put_back(self, taken):
        """What taken() took, laid on a folder with the same sums."""
        grid, files = taken
        for name, data in files.items():
            if data is None:
                self.remove(name)
            else:
                self.write_bytes(name, data)
        if grid is not None:
            self.keep_fine(grid)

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
        self._sums.pop(name, None)
        if name in self._grid_files:
            self._grid, self._grid_files = None, ()
        super().write_bytes(name, data)

    def remove(self, name):
        self._copies.pop(name, None)
        self._sums.pop(name, None)
        super().remove(name)

    def flush(self):
        if self._grid is not None:
            meta = json.loads(self.read_bytes(META))
            self.put_fine(self._grid, meta)
            self.dump(META, meta, indent="\t", ensure_ascii=False)
        return super().flush()


def kept_pass(keep, slot, folder, values, call, say=print):
    """call()'s answer, a pass of the stage (`slot`: one of KEPT_PASSES) that reads `folder` (a StageFolder), `values` ({name: value}) and files, and leaves its work in `folder`
    and in its answer. With `keep` (the stage's store, None for none) both are kept in the state `land_keep.<slot>` (bake/shared/surface_resume.py)
    and laid again where the folder, the values, the knobs, the pass's code and the files it read are the same."""
    from bake.shared import manifest, reads, surface_resume
    if not (keep or {}).get("store"):
        return call()
    before = folder.sums()
    parts = surface_resume.key_parts(slot, {"folder": before, "knobs": manifest.knobs(), **values})
    key, state = surface_resume.key_of_parts(parts), surface_resume.StoreKeep(slot)
    kept = state.load(key, parts, say)
    if kept is not None:
        folder.put_back(kept["taken"])
        say("planes and faces: %s: what it left read back (%s, the same land, code and inputs)" % (slot, key[:12]))
        return kept["answer"]
    with surface_resume.making(slot, callers=False) as (made, record):
        answer = call()
    state.save(key, {"taken": folder.taken(before), "answer": answer}, parts, reads=reads.making_fingerprint(made), code=record.code())
    return answer
