import os


def is_handed(value):
    return isinstance(value, str) and (os.sep in value or os.path.exists(value))


def handed_paths(ctx):
    """{path: name} of the files and folders the bake was handed (its arguments, Arda's paths): a window's reads name them so."""
    out = {getattr(ctx, name): "ctx:" + name for name in ("dem_path", "gis_root") if is_handed(getattr(ctx, name))}
    out.update((value, "arg:" + name) for name, value in sorted(vars(ctx.args).items()) if is_handed(value))
    return {os.path.abspath(p): n for p, n in out.items()}
