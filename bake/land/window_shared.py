import dataclasses

from bake.land.handed_paths import is_handed
from bake.shared import manifest


WINDOW_BY_ARDA = ("arda", "fit_report", "box", "grid")
NOT_INPUTS = ("started", "stage_marks", "planes_dump", "reads", "rooms")
PER_WINDOW = ("spaces",)
WITHHELD = ("paths", "moved", "shaped", "spaces_source")


class Withheld:
    """What a window's solve is handed for a WITHHELD field: any use of it stops the solve, so a field its key does not hold cannot be read."""

    def __init__(self, name):
        object.__setattr__(self, "name", name)

    def _refuse(self, *_args, **_kwargs):
        raise RuntimeError("a height window's solve used ctx.%s, which its key does not hold (window_shared.WITHHELD)" % object.__getattribute__(self, "name"))

    __bool__ = __len__ = __iter__ = __contains__ = __getitem__ = __setitem__ = __call__ = __eq__ = __lt__ = __index__ = __int__ = _refuse
    __float__ = __str__ = __format__ = __add__ = __or__ = __and__ = __sub__ = _refuse
    __hash__ = None

    def __getattr__(self, attr):
        self._refuse()

    def __setattr__(self, attr, value):
        self._refuse()

    def __repr__(self):
        return "Withheld(%r)" % object.__getattribute__(self, "name")


def window_shared(ctx):
    """What every window of the solve is handed whole: every field the stages before it set (Arda's by its key), the arguments' values
    and the environment's knobs, but the rooms and the spaces (PER_WINDOW: per room and per window in solve_regions.window_keys()) and the
    fields the window's solve takes none of (WITHHELD: the trodden paths, the counts of moved and sized rooms and the spaces' source, whose
    rooms reach it in their records; solve_regions hands the window a Withheld for each, whose every use stops the solve). Not the code: a window names the code set of the solve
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
