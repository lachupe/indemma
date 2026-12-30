from __future__ import annotations

import hashlib
import json
import os
import struct
import subprocess

SUFFIX = '.inside.json'
MODEL = '.glb'


def whole(number):
    return type(number) is int and number >= 0


def spans(model):
    with open(model, 'rb') as handle:
        head = handle.read(20)
        if len(head) < 20 or head[:4] != b'glTF' or head[16:20] != b'JSON':
            return []
        length = struct.unpack_from('<I', head, 12)[0]
        try:
            doc = json.loads(handle.read(length))
        except ValueError:
            return []
    doc = doc if isinstance(doc, dict) else {}
    views, start, out = doc.get('bufferViews') or [], 20 + length + 8, []
    for image in doc.get('images') or []:
        at = image.get('bufferView') if isinstance(image, dict) else None
        view = views[at] if whole(at) and at < len(views) else None
        if not isinstance(view, dict) or view.get('buffer', 0) != 0:
            continue
        offset, size = view.get('byteOffset', 0), view.get('byteLength')
        if whole(offset) and whole(size) and size:
            out.append((start + offset, size))
    return out


def find(base, files):
    wanted = {(sha, size) for path, (sha, size) in files.items() if size and not path.endswith(MODEL)}
    sizes, held = {size for _, size in wanted}, {}
    for model in sorted(path for path in files if path.endswith(MODEL)):
        file = os.path.join(base, model)
        chosen = [span for span in spans(file) if span[1] in sizes]
        if not chosen:
            continue
        with open(file, 'rb') as handle:
            for at, size in chosen:
                handle.seek(at)
                key = (hashlib.sha256(handle.read(size)).hexdigest(), size)
                if key in wanted:
                    held.setdefault(key, (model, at))
    return {path: {'glb': held[key][0], 'at': held[key][1], 'bytes': key[1]}
            for path, key in sorted(files.items()) if not path.endswith(MODEL) and tuple(key) in held}


def index_text(index):
    return '{\n' + ',\n'.join(f'\t{json.dumps(path)}: {json.dumps(spot)}' for path, spot in sorted(index.items())) + '\n}\n'


def write_index(repo, store, index):
    file = os.path.join(repo, store + SUFFIX)
    if index:
        with open(file + '.part', 'w', encoding='utf-8') as out:
            out.write(index_text(index))
        os.replace(file + '.part', file)
    elif os.path.exists(file):
        os.remove(file)


def listed(repo, store):
    paths = []
    for suffix in (SUFFIX, '.json'):
        file = os.path.join(repo, store + suffix)
        if not os.path.isfile(file):
            return []
        with open(file, encoding='utf-8') as handle:
            paths.append(json.load(handle))
    return [path for path in paths[0] if path in paths[1]['files']]


def cut(data, spot):
    return data[spot['at']:spot['at'] + spot['bytes']]


def blob(repo, name):
    done = subprocess.run(['git', '-C', repo, 'cat-file', 'blob', name], capture_output=True, check=False)
    return done.stdout if done.returncode == 0 else None


def index_at(repo, commit, store):
    return json.loads(blob(repo, f'{commit}:{store}{SUFFIX}') or b'{}')


def at_commit(repo, commit, store, path):
    data = blob(repo, f'{commit}:{store}/{path}')
    if data is not None:
        return data
    spot = index_at(repo, commit, store).get(path)
    model = blob(repo, f'{commit}:{store}/{spot["glb"]}') if spot else None
    return cut(model, spot) if model is not None else None


class Inside:
    def __init__(self, sc, repo, entry, files):
        self.sc, self.repo, self.store, self.files = sc, repo, entry['store'], files
        self.manifest_sha, self._index, self._model = entry['sha256'], None, (None, None)

    @property
    def index(self):
        if self._index is None:
            path = self.store + '.json'
            if self.sc.tree_sha(self.repo, path) == self.manifest_sha:
                file = os.path.join(self.repo, self.store + SUFFIX)
                self._index = self.sc.store_paths.read_json(file, missing_ok=True) or {}
            else:
                commit = self.sc.history_commit(self.repo, path, self.manifest_sha)
                self._index = index_at(self.repo, commit, self.store) if commit else {}
        return self._index

    def holder(self, path):
        spot = self.index.get(path)
        return os.path.join(self.repo, self.store, spot['glb'] if spot else path)

    def model(self, name):
        if self._model[0] != name:
            wanted = self.files.get(name)
            self._model = (name, self.sc.from_history(self.repo, f'{self.store}/{name}', wanted['sha256']) if wanted else None)
        return self._model[1]

    def of(self, path):
        spot = self.index.get(path)
        if not spot:
            return None
        want, file = self.files[path]['sha256'], os.path.join(self.repo, self.store, spot['glb'])
        if os.path.isfile(file):
            with open(file, 'rb') as handle:
                handle.seek(spot['at'])
                data = handle.read(spot['bytes'])
            if hashlib.sha256(data).hexdigest() == want:
                return data
        model = self.model(spot['glb'])
        data = cut(model, spot) if model is not None else None
        return data if data is not None and hashlib.sha256(data).hexdigest() == want else None
