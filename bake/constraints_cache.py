"""The whole map's constraints (surface_bake.build_constraints()), built at most once per distinct input and code (FEAT.223 J2).

A bake stage asked for them four times, ~30 s each, from the same inputs: the surface (surface_bake.before_notch), the land features'
stage rooms (land_features.stage_rooms), the room planes' setup (room_planes.solve) and the paint after the planes (paint_stage.run); the planes
stage and the paint run in processes of their own. constraints() is the one way they take them: the first asks build_constraints() and keeps
the context's state (SurfaceContext.snapshot()) as a pickle, every other reads it back, a fresh unpickle each, because a consumer mutates its
context (paint_stage.final_plates()).

The key is surface_resume.key_parts(): the code of SURFACE_CODE's import graph (which holds everything build_constraints() runs; a comment
or docstring edit keeps the key), the Python and numpy versions, and every field of the inputs but `ledges`. build_constraints() never reads
the ledges (they count from the notch on: surface_resume's docstring), so a release's stage 2, whose inputs differ from stage 1's in the ledges
alone, hits stage 1's entry. The workers and the caller are not in it: the bytes do not depend on them.

The folder is announced by the surface stage in the environment (announce(): the release's keep folder, surface_resume.keep_dir(), else the folder
of the surface's inputs dump), which the processes it starts inherit. Without it nothing is kept and every call builds. The folder keeps the newest KEEP
entries: a release's paint after the planes asks under its own key (its sockets differ), and stage 1's entry must outlive it for the next bake."""
from __future__ import annotations

import os
import time

from bake import ctx, reads, surface_resume
from bake.common import log

ENV = "MUME_CONSTRAINTS_DIR"
NOT_READ = ("ledges",)
KEEP = 2


def announce(resume, dump):
    """Name the folder the constraints are kept in for this bake's processes: `resume` (surface_resume.keep_dir()) or `dump`'s folder; None: none."""
    base = resume or (os.path.dirname(os.path.abspath(dump)) if dump else None)
    if base:
        os.environ[ENV] = os.path.join(base, "constraints")
    else:
        os.environ.pop(ENV, None)


def key_parts(inputs):
    """The key's parts of `inputs` (surface_resume.key_parts(): one per input field, one per code file)."""
    return surface_resume.key_parts("constraints", {k: v for k, v in inputs.items() if k not in NOT_READ})


def constraints(inputs, workers, say, caller, pieces=None):
    """The whole map's constraints for `inputs` as build_constraints() returns them (the surface's one context, filled); `caller` names
    the call in the log (surface, land_features, room_planes, paint_stage). `pieces` (surface_pieces.Pieces): the constraint objects are
    read back from the store where their stamps are the same (bake/constraint_pieces.py); the same objects either way."""
    from bake import constraint_pieces, surface_bake
    folder = os.environ.get(ENV)
    if pieces is None and caller != constraint_pieces.OWNER:
        reader = constraint_pieces.readback()
        if reader is not None:
            try:
                return constraints(inputs, workers, say, caller, reader)
            finally:
                reader.close()
    if not folder:
        return surface_bake.build_constraints(inputs, workers, say, caller=caller, pieces=pieces)
    began = time.time()
    parts = key_parts(inputs)
    key = surface_resume.key_of_parts(parts)
    state = surface_resume.load(folder, key, parts, say)
    if state is not None:
        C = ctx.fork_context()
        C.install(state)
        log("  clock constraints (%s): cache hit %s, read back in %.1fs" % (caller, key[:12], time.time() - began))
        return C
    t = time.time()
    with reads.recording() as made:
        C = surface_bake.build_constraints(inputs, workers, say, caller=caller, pieces=pieces)
    built = time.time() - t
    surface_resume.save(folder, key, C.snapshot(), parts, keep=KEEP, reads=reads.data_fingerprint(made))
    log("  clock constraints (%s): cache miss (built %.1fs), kept %s" % (caller, built, key[:12]))
    return C
