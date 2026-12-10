from bake.shared import reads


_BEFORE_WINDOWS = []


def reads_before_windows(ctx):
    """What a window's forked solve inherits of the process's reads: the process's recording as it stood when the first windows began
    (its imports and the stages before the first solve). The recording itself runs on for the whole bake (the kept states' data); a later
    pass's windows take the same reads, never the earlier passes' scratch files."""
    if ctx.reads is None:
        return None
    if not _BEFORE_WINDOWS or _BEFORE_WINDOWS[0][0] is not ctx.reads:
        frozen = reads.Recording()
        frozen.merge(ctx.reads.reads)
        _BEFORE_WINDOWS[:] = [(ctx.reads, frozen)]
    return _BEFORE_WINDOWS[0][1]
