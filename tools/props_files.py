"""The files of the props bake: the layer written gzipped and the word dump read (split out of props_bake.py, which may not grow)."""
import json
import os

from bake.inputs import overlay_layer  # noqa: E402


def write_gz(path, data):
    """The layer in overlay_layer's canonical text, gzipped (level 9, no name or time in the header: the same inputs give the
    same bytes), through a temporary file and an atomic replace."""
    import gzip
    temporary = path + '.tmp'
    with open(temporary, 'wb') as raw:
        with gzip.GzipFile(filename='', mode='wb', fileobj=raw, compresslevel=9, mtime=0) as z:
            z.write(overlay_layer.text(data).encode('utf-8'))
    os.replace(temporary, path)


def load_dump(path):
    with open(path, encoding='utf-8') as f:
        return {int(k): v for k, v in json.load(f)['rooms'].items()}
