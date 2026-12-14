import dataclasses

from bake.land.handed_paths import is_handed
from bake.shared import manifest


WINDOW_BY_ARDA = ("arda", "fit_report", "box", "grid")
NOT_INPUTS = ("started", "stage_marks", "planes_dump", "reads", "rooms")
PER_WINDOW = ("spaces",)
WITHHELD = ("paths", "moved", "shaped", "spaces_source")


def window_shared(ctx):
    """What every window of the solve is handed whole: every field the stages before it set (Arda's by its key), the arguments' values
    and the environment's knobs, but the rooms and the spaces (PER_WINDOW: per room and per window in solve_regions.window_keys()) and the
    fields the window's solve takes none of (WITHHELD: the trodden paths, the counts of moved and sized rooms and the spaces' source, whose
    rooms reach it in their records; solve_regions hands the window None for them). Not the code: a window names the code set of the solve
    that made it (bake/land/solve_regions.py)."""
    out = {"knobs": manifest.knobs()}
    for field in dataclasses.fields(ctx):
        name, value = field.name, getattr(ctx, field.name)
        if name in NOT_INPUTS + PER_WINDOW + WITHHELD or value is None:
            continue
        if name in WINDOW_BY_ARDA:
            out[name] = ctx.arda["key"]
        elif name == "args":
            out[name] = {k: (None if is_handed(v) else v) for k, v in sorted(vars(value).items())}
        else:
            out[name] = None if is_handed(value) else value
    return out
