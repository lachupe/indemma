"""A release step's own record (PERF.91 B4, ADR 0314): what one run of the step read and ran, written for bake/step_run.py.

Every Python entry of a release step calls begin() first. Without MUME_STEP_RECORD (any run but the release's) it does nothing. With it, the run
records its data reads (bake/shared/reads.py), the code it ran (bake/shared/code_ran.py, a span: the files of every step run inside it) and the piece
kinds it read and wrote (bake/shared/store.py), and at exit writes them as JSON to the file the variable names. MUME_STEP_NAMES (JSON, {path: name})
names the paths the run was handed, so a read of a file of the release's scratch folder is by name, not by where the folder is. The wrapper keeps the file
only for a run that ended well."""
from __future__ import annotations

import atexit
import json
import os

ENV = "MUME_STEP_RECORD"
NAMES = "MUME_STEP_NAMES"
_BEGUN = []


def begin():
    path = os.environ.get(ENV)
    if not path or _BEGUN:
        return None
    from bake.shared import code_ran, paths, reads, store
    names = json.loads(os.environ.get(NAMES) or "{}")
    reading = reads.start()
    recording = store.recording()
    collector = recording.__enter__()
    run = code_ran.span("release step")
    run.__enter__()
    _BEGUN.append(run)

    def write():
        reads.stop(reading)
        scratch = os.path.abspath(paths.scratch(create=False))
        fingerprint = [row for row in reading.fingerprint(names) if not (os.path.isabs(row[1]) and (row[1] + os.sep).startswith(scratch + os.sep))]
        code = {} if run.unseen else run.code()
        run.__exit__(None, None, None)
        recording.__exit__(None, None, None)
        kinds = sorted(collector.read | collector.written)
        seqs = {}
        if os.path.isfile(paths.bake_store()):
            handle = store.Store(paths.bake_store(), create=False)
            try:
                seqs = handle.reader().seqs(kinds)
            finally:
                handle.close()
        record = {"reads": fingerprint, "code": code, "unseen": list(run.unseen), "kinds": seqs,
                  "rewritten": sorted({row[1] for row in fingerprint if row[2] == reads.REWRITTEN})}
        with open(path + ".part", "w") as handle:
            json.dump(record, handle, sort_keys=True)
        os.replace(path + ".part", path)

    atexit.register(write)
    return run
