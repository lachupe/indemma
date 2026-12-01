#!/usr/bin/env python3
"""Splits a Meshy "kit" model into one GLB per item.

Meshy makes one model per generation, so a prompt for a kit (fences, crates, rocks, signposts
laid out side by side) comes back as a single mesh with one texture atlas. A game wants each
item on its own. This tool finds the items and writes each one as a separate GLB:

- Pieces are the connected parts of the mesh (vertices welded by position, because Meshy splits
  them along texture seams). A piece belongs to another when it sits mostly inside the other's
  box (a bucket in a well), when it is much smaller and touches it (a wheel on a barrow), or when
  it is a flat pad under 1 cm lying on the ground under it. Two similar neighbours whose boxes
  merely touch (two bushes, two rock piles) stay apart.
- Items are numbered back row to front row, left to right. The numbers stay the same when the
  same kit is split again with hand merges, so a merge list written from one run's preview still
  means the same items: a merged item keeps the lowest number, and the other numbers are left out.
- Each item gets its own texture atlas, made from just its islands of the kit's textures and at
  the kit's texel density. Copying the whole kit atlas into every file would make each one as
  heavy as the kit (35 MB for a 4096 px kit).
- The origin is the bottom centre of the item. Sizes stay as in the kit; index.json keeps each
  item's size, triangle count and place in the kit, which tools/meshy_kit/preview.sh uses to put
  the kit back together for a check.

Every item's colours are checked against the kit before it is written: the base colour sampled at
each vertex must match the kit's within JPEG noise, or the tool stops.

  tools/meshy_kit/split.py KIT.glb OUT_DIR STEM [--merge 23+24 --merge 29+38] [--drop 36]

Hand merges and drops use the numbers of a run without them (see the preview). See docs/current/assets-and-models.md, "Meshy kits".
"""
import argparse, io, json, os, struct, sys
import numpy as np
from PIL import Image

PAD = 4  # texture pixels kept around each island so mipmaps do not bleed in neighbours


def read_glb(path):
    f = open(path, 'rb').read()
    jl = struct.unpack('<I', f[12:16])[0]
    j = json.loads(f[20:20 + jl])
    b = f[20 + jl + 8:]

    def view(i):
        v = j['bufferViews'][i]; o = v.get('byteOffset', 0)
        return b[o:o + v['byteLength']]

    def accessor(i):
        a = j['accessors'][i]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a['componentType']]
        x = np.frombuffer(view(a['bufferView']), dtype=dt, offset=a.get('byteOffset', 0), count=a['count'] * n)
        return x.reshape(-1, n) if n > 1 else x
    return j, view, accessor


def components(T, n):
    """Connected components over triangles T of n vertices: a label per vertex."""
    lab = np.arange(n)
    while True:
        m = lab[T].min(1); new = lab.copy()
        for k in range(3): np.minimum.at(new, T[:, k], m)
        new = new[new]; new = new[new]
        if (new == lab).all(): return lab
        lab = new


def group_pieces(P, I, contain, small_ratio):
    _, weld = np.unique(np.round(P * 1e5).astype(np.int64), axis=0, return_inverse=True)
    weld = weld.ravel()
    tl = components(weld[I], weld.max() + 1)[weld[I[:, 0]]]
    comps = []
    for c in np.unique(tl):
        tri = np.where(tl == c)[0]; p = P[I[tri].ravel()]; comps.append((tri, p.min(0), p.max(0)))
    g = list(range(len(comps)))

    def find(a):
        while g[a] != a: g[a] = g[g[a]]; a = g[a]
        return a
    for a in range(len(comps)):
        for b in range(a + 1, len(comps)):
            A, C = comps[a], comps[b]
            ov = np.clip(np.minimum(A[2], C[2]) - np.maximum(A[1], C[1]), 0, None).prod()
            va, vc = (A[2] - A[1]).prod(), (C[2] - C[1]).prod()
            touch = (A[1] - 0.002 <= C[2]).all() and (C[1] - 0.002 <= A[2]).all()
            if ov > contain * min(va, vc) or (touch and min(va, vc) < small_ratio * max(va, vc)):
                g[find(a)] = find(b)
    for a, A in enumerate(comps):
        ext = A[2] - A[1]
        if ext[1] < 0.01 and max(ext[0], ext[2]) < 0.07:
            for b, C in enumerate(comps):
                if b != a and (C[2] - C[1])[1] > 0.02 and (A[1][[0, 2]] - 0.02 <= C[2][[0, 2]]).all() \
                        and (C[1][[0, 2]] - 0.02 <= A[2][[0, 2]]).all():
                    g[find(a)] = find(b); break
    groups = {}
    for a in range(len(comps)): groups.setdefault(find(a), []).append(a)
    items = []
    for mem in groups.values():
        items.append((np.concatenate([comps[m][0] for m in mem]),
                      np.min([comps[m][1] for m in mem], 0), np.max([comps[m][2] for m in mem], 0)))
    # rows of about 15 cm in depth, back to front, then left to right
    items.sort(key=lambda t: (round(float((t[1][2] + t[2][2]) / 2) / 0.15), float(t[1][0])))
    return items


def pack(rects):
    area = sum((w + 2 * PAD) * (h + 2 * PAD) for w, h in rects)
    W = 64
    while W * W < area * 1.15: W *= 2
    order = sorted(range(len(rects)), key=lambda i: -rects[i][1])
    while True:
        pos = [None] * len(rects); x = y = sh = 0; ok = True
        for i in order:
            w, h = rects[i][0] + 2 * PAD, rects[i][1] + 2 * PAD
            if w > W: ok = False; break
            if x + w > W: x = 0; y += sh; sh = 0
            pos[i] = (x + PAD, y + PAD); x += w; sh = max(sh, h)
        if ok and y + sh <= W: return W, pos
        W *= 2


def write_glb(path, idx, pos, nrm, uv, images, material):
    chunks, views, accs = [], [], []

    def add(data, target=None):
        off = sum(len(c) for c in chunks)
        chunks.append(data + b'\0' * ((-len(data)) % 4))
        v = {'buffer': 0, 'byteOffset': off, 'byteLength': len(data)}
        if target: v['target'] = target
        views.append(v); return len(views) - 1
    small = len(pos) < 65536
    accs.append({'bufferView': add(idx.astype(np.uint16 if small else np.uint32).tobytes(), 34963),
                 'componentType': 5123 if small else 5125, 'count': idx.size, 'type': 'SCALAR'})
    accs.append({'bufferView': add(pos.astype(np.float32).tobytes(), 34962), 'componentType': 5126,
                 'count': len(pos), 'type': 'VEC3', 'min': pos.min(0).tolist(), 'max': pos.max(0).tolist()})
    accs.append({'bufferView': add(nrm.astype(np.float32).tobytes(), 34962), 'componentType': 5126,
                 'count': len(pos), 'type': 'VEC3'})
    accs.append({'bufferView': add(uv.astype(np.float32).tobytes(), 34962), 'componentType': 5126,
                 'count': len(pos), 'type': 'VEC2'})
    jimgs, jtex = [], []
    for k, data in enumerate(images):
        jimgs.append({'mimeType': 'image/jpeg', 'bufferView': add(data)}); jtex.append({'source': k, 'sampler': 0})
    doc = {'asset': {'version': '2.0', 'generator': 'Indemma tools/meshy_kit/split.py'},
           'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': os.path.basename(path)[:-4]}],
           'meshes': [{'primitives': [{'attributes': {'POSITION': 1, 'NORMAL': 2, 'TEXCOORD_0': 3},
                                       'indices': 0, 'material': 0, 'mode': 4}]}],
           'materials': [material], 'textures': jtex, 'images': jimgs,
           'samplers': [{'magFilter': 9729, 'minFilter': 9987, 'wrapS': 33071, 'wrapT': 33071}],
           'accessors': accs, 'bufferViews': views, 'buffers': [{'byteLength': sum(len(c) for c in chunks)}]}
    js = json.dumps(doc, separators=(',', ':')).encode(); js += b' ' * ((-len(js)) % 4)
    bin_ = b''.join(chunks)
    with open(path, 'wb') as o:
        o.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(bin_)))
        o.write(struct.pack('<II', len(js), 0x4E4F534A)); o.write(js)
        o.write(struct.pack('<II', len(bin_), 0x004E4942)); o.write(bin_)


def sample(img, t):
    h, w = img.shape[:2]
    return img[np.clip((t[:, 1] * h).astype(int), 0, h - 1), np.clip((t[:, 0] * w).astype(int), 0, w - 1)]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('kit'); ap.add_argument('out_dir'); ap.add_argument('stem')
    ap.add_argument('--merge', action='append', default=[], help='item numbers to join, e.g. 23+24')
    ap.add_argument('--drop', action='append', default=[], help='item numbers to leave out, e.g. 36 or 36,40')
    ap.add_argument('--contain', type=float, default=0.5, help='share of the smaller box inside the other to join')
    ap.add_argument('--small', type=float, default=0.2, help='volume ratio under which a touching piece joins')
    ap.add_argument('--quality', type=int, default=90, help='JPEG quality of the atlases')
    ap.add_argument('--whole', action='store_true', help='one model, not a kit: one item, its own textures kept as '
                    'they are (a remeshed model has thousands of tiny islands that a repack only blurs)')
    ap.add_argument('--metallic', type=float, help='set the metallic factor (0 for stone or wood whose map Meshy made '
                    'metallic, which draws black without reflections round it)')
    a = ap.parse_args()

    j, view, acc = read_glb(a.kit)
    if len(j['meshes']) != 1 or len(j['meshes'][0]['primitives']) != 1:
        sys.exit('expected one mesh with one primitive, as Meshy writes them')
    prim = j['meshes'][0]['primitives'][0]; at = prim['attributes']
    P, N, UV = acc(at['POSITION']), acc(at['NORMAL']), acc(at['TEXCOORD_0'])
    I = acc(prim['indices']).reshape(-1, 3).astype(np.int64)
    mat = j['materials'][prim.get('material', 0)]

    items = [(np.arange(len(I)), P.min(0), P.max(0))] if a.whole else group_pieces(P, I, a.contain, a.small)
    numbered = {n: [it] for n, it in enumerate(items, 1)}
    for spec in a.merge:
        ns = sorted(int(x) for x in spec.split('+'))
        for n in ns[1:]: numbered[ns[0]] += numbered.pop(n)
    for spec in a.drop:
        for n in spec.split(','): numbered.pop(int(n))

    isl = components(I, len(P))  # texture islands: unwelded, so seams part them
    slots = [('baseColorTexture', True), ('metallicRoughnessTexture', True), ('normalTexture', False), ('emissiveTexture', False)]
    imgs = {}
    for key, pbr in slots:
        holder = mat.get('pbrMetallicRoughness', {}) if pbr else mat
        if key not in holder: continue
        src = j['textures'][holder[key]['index']]['source']
        arr = np.asarray(Image.open(io.BytesIO(view(j['images'][src]['bufferView']))).convert('RGB'))
        if key == 'emissiveTexture' and (arr.max(2) > 40).mean() < 0.001: continue  # all but black: no glow, dropped
        imgs[key] = arr
    ref = max(x.shape[0] for x in imgs.values())

    os.makedirs(a.out_dir, exist_ok=True)
    index = []
    for n in sorted(numbered):
        parts = numbered[n]
        tri = np.concatenate([p[0] for p in parts])
        lo = np.min([p[1] for p in parts], 0); hi = np.max([p[2] for p in parts], 0)
        name = f'{a.stem}_{n:02d}'
        verts, inv = np.unique(I[tri].ravel(), return_inverse=True)
        idx = inv.reshape(-1, 3)
        pos = P[verts] - np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2], np.float32)
        uv = UV[verts].astype(np.float64); vis = isl[verts]
        if a.whole:
            # The model's own atlas and UVs, the files as they came (only a near-black emissive map dropped).
            newmat = json.loads(json.dumps(mat)); newmat['name'] = name
            if a.metallic is not None:
                newmat.setdefault('pbrMetallicRoughness', {})['metallicFactor'] = a.metallic
            images = []
            for key, pbr in slots:
                holder = newmat.setdefault('pbrMetallicRoughness', {}) if pbr else newmat
                if key not in holder: continue
                if key not in imgs:
                    holder.pop(key, None)
                    if key == 'emissiveTexture': newmat.pop('emissiveFactor', None)
                    continue
                src = (mat.get('pbrMetallicRoughness', {}) if pbr else mat)[key]['index']
                image = j['images'][j['textures'][src]['source']]
                if image.get('mimeType') != 'image/jpeg':
                    buf = io.BytesIO(); Image.fromarray(imgs[key]).save(buf, 'JPEG', quality=a.quality); data = buf.getvalue()
                else:
                    data = view(image['bufferView'])
                holder[key] = {'index': len(images), 'texCoord': 0}; images.append(data)
            path = os.path.join(a.out_dir, name + '.glb')
            write_glb(path, idx, pos, N[verts], uv, images, newmat)
            index.append({'n': n, 'file': name + '.glb', 'triangles': int(len(tri)),
                          'size_xyz_m': [round(float(s), 3) for s in hi - lo], 'kit_bottom_y': round(float(lo[1]), 4),
                          'kit_centre_xz': [round(float((lo[0] + hi[0]) / 2), 4), round(float((lo[2] + hi[2]) / 2), 4)],
                          'atlas_px': int(imgs['baseColorTexture'].shape[0]) if 'baseColorTexture' in imgs else 0,
                          'bytes': os.path.getsize(path)})
            print(f'{name}: {len(tri)} triangles, its own textures, {os.path.getsize(path) // 1024} KB')
            continue
        ids, kk = np.unique(vis, return_inverse=True)
        lo_uv = np.full((len(ids), 2), np.inf); hi_uv = np.full((len(ids), 2), -np.inf)
        for c in range(2):
            np.minimum.at(lo_uv[:, c], kk, uv[:, c] * ref); np.maximum.at(hi_uv[:, c], kk, uv[:, c] * ref)
        srcs = np.floor(lo_uv).astype(int)
        rects = [(max(1, int(w)), max(1, int(h))) for w, h in (np.ceil(hi_uv).astype(int) - srcs)]
        W, dst = pack(rects)
        newuv = (uv * ref + (np.array(dst) - srcs)[kk]) / W

        newmat = json.loads(json.dumps(mat)); newmat['name'] = name
        if a.metallic is not None:
            newmat.setdefault('pbrMetallicRoughness', {})['metallicFactor'] = a.metallic
        images = []
        for key, pbr in slots:
            holder = newmat.setdefault('pbrMetallicRoughness', {}) if pbr else newmat
            if key not in imgs:
                holder.pop(key, None)
                if key == 'emissiveTexture': newmat.pop('emissiveFactor', None)
                continue
            src_img = imgs[key]; sc = src_img.shape[0] / ref; Wk = max(16, int(W * sc))
            out = np.zeros((Wk, Wk, 3), np.uint8)
            for k in range(len(ids)):
                sx, sy = ((srcs[k] - PAD) * sc).astype(int); dx, dy = ((np.array(dst[k]) - PAD) * sc).astype(int)
                w, h = np.ceil((np.array(rects[k]) + 2 * PAD) * sc).astype(int)
                sx0, sy0 = max(sx, 0), max(sy, 0)
                sx1, sy1 = min(sx + w, src_img.shape[1]), min(sy + h, src_img.shape[0])
                ox, oy = dx + (sx0 - sx), dy + (sy0 - sy)
                cw, ch = min(sx1 - sx0, Wk - ox), min(sy1 - sy0, Wk - oy)
                if cw > 0 and ch > 0: out[oy:oy + ch, ox:ox + cw] = src_img[sy0:sy0 + ch, sx0:sx0 + cw]
            buf = io.BytesIO(); Image.fromarray(out).save(buf, 'JPEG', quality=a.quality)
            holder[key] = {'index': len(images), 'texCoord': 0}; images.append(buf.getvalue())
            if key == 'baseColorTexture':
                again = np.asarray(Image.open(io.BytesIO(images[-1])).convert('RGB')).astype(int)
                diff = np.abs(sample(src_img.astype(int), uv) - sample(again, newuv)).mean(1).mean()
                if diff > 8: sys.exit(f'{name}: colours differ from the kit by {diff:.1f}/255, the atlas is wrong')
        path = os.path.join(a.out_dir, name + '.glb')
        write_glb(path, idx, pos, N[verts], newuv, images, newmat)
        index.append({'n': n, 'file': name + '.glb', 'triangles': int(len(tri)),
                      'size_xyz_m': [round(float(s), 3) for s in hi - lo],
                      'kit_bottom_y': round(float(lo[1]), 4),
                      'kit_centre_xz': [round(float((lo[0] + hi[0]) / 2), 4), round(float((lo[2] + hi[2]) / 2), 4)],
                      'atlas_px': W, 'bytes': os.path.getsize(path)})
        print(f'{name}: {len(tri)} triangles, {W} px atlas, {os.path.getsize(path) // 1024} KB')
    json.dump({'source': os.path.basename(a.kit), 'merge': a.merge, 'drop': a.drop,
               'origin': 'bottom centre of each item', 'units': 'as in the kit', 'items': index},
              open(os.path.join(a.out_dir, 'index.json'), 'w'), indent=1)
    print(f'{len(index)} items written to {a.out_dir}')


if __name__ == '__main__':
    main()
