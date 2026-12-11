import dataclasses

from bake.land.handed_paths import is_handed
from bake.shared import manifest


WINDOW_BY_ARDA = ("arda", "fit_report", "box", "grid")
NOT_INPUTS = ("started", "stage_marks", "planes_dump", "reads", "rooms", "landforms")
SOURCE_PROVENANCE = ("found",)


def window_shared(ctx):
    """What every window of the solve is handed whole: every field the stages before it set (Arda's by its key, the rooms per room in
    window_keys(), the paths by what is read through them, the spaces' source without its provenance: SOURCE_PROVENANCE, found.json's
    header, which the solve never reads), the arguments' values and the environment's knobs. Not the code: a window names the code set of the solve that made it (bake/land/solve_regions.py)."""
    out = {"knobs": manifest.knobs()}
    for field in dataclasses.fields(ctx):
        name, value = field.name, getattr(ctx, field.name)
        if name in NOT_INPUTS or value is None:
            continue
        if name in WINDOW_BY_ARDA:
            out[name] = ctx.arda["key"]
        elif name == "args":
            out[name] = {k: (None if is_handed(v) else v) for k, v in sorted(vars(value).items())}
        elif name == "spaces_source":
            out[name] = {k: v for k, v in value.items() if k not in SOURCE_PROVENANCE}
        else:
            out[name] = None if is_handed(value) else value
    return out
