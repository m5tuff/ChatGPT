"""Bake two constant wind phases per connected foliage card, before Godot builds LODs."""
import json
from pathlib import Path
import struct
from zlib import crc32

GAME = Path(__file__).resolve().parents[1] / 'GodotRacers'


def card_colors(points, uv, faces):
    # The exporter can split a card at a normal seam (e.g. the gridded spruces).
    # Weld for grouping only, keeping crossing cards and the render mesh intact.
    lookup = {}
    parent = [lookup.setdefault((p, t), i) for i, (p, t) in enumerate(zip(points, uv))]

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for a, *others in faces:
        for b in others:
            parent[root(b)] = root(a)

    cards = {}
    for i in range(len(points)):
        cards.setdefault(root(i), []).append(i)
    colors = [None] * len(points)
    for indices in cards.values():
        # Use the attachment point and edge direction so wider, simplified
        # versions of a branch keep the same phase at the LOD boundary.
        bottom = max(uv[i][1] for i in indices)
        edge = [i for i in indices if uv[i][1] == bottom]
        left, right = (points[op(edge, key=uv.__getitem__)] for op in (min, max))
        anchor = [(a+b)*.5 for a,b in zip(left, right)]
        axis = [a-b for a,b in zip(left, right)]
        length = sum(x*x for x in axis)**.5 or 1
        key = [round(x*100) for x in anchor + [v/length for v in axis]]
        seed = crc32(struct.pack('<6i', *key))
        color = bytes((seed & 255, (seed >> 8) & 255, 255, 255))
        for i in indices:
            colors[i] = color
    return colors


def bake_glb(path):
    # Blender exports one tightly packed GLB buffer with indexed triangles.
    data = path.read_bytes()
    size, = struct.unpack_from('<I', data, 12)
    doc = json.loads(data[20:20+size])
    binary = bytearray(data[28+size:])

    def read(index, fmt):
        acc = doc['accessors'][index]
        view = doc['bufferViews'][acc['bufferView']]
        assert 'byteStride' not in view and view['buffer'] == 0
        start = view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        # Index accessors count individual indices. Read them three at a time.
        count = acc['count']
        if acc['type'] == 'SCALAR':
            assert count % 3 == 0
            count //= 3
        size = count * struct.calcsize(fmt)
        assert acc.get('byteOffset', 0) + size <= view['byteLength']
        return list(struct.iter_unpack(fmt, binary[start:start+size]))

    for node in doc['nodes']:
        if not node['name'].startswith(('Canopy_', 'Distant_', 'Garden foliage', 'Spruce')):
            continue
        for prim in doc['meshes'][node['mesh']]['primitives']:
            attrs = prim['attributes']
            if 'COLOR_0' in attrs:
                assert doc['accessors'][attrs['COLOR_0']].get('name') == 'Branch wind'
                continue
            kind = doc['accessors'][prim['indices']]['componentType']
            faces = read(prim['indices'], {5123:'<3H', 5125:'<3I'}[kind])
            colors = card_colors(read(attrs['POSITION'], '<3f'), read(attrs['TEXCOORD_0'], '<2f'), faces)
            attrs['COLOR_0'] = len(doc['accessors'])
            doc['accessors'].append(dict(name='Branch wind', bufferView=len(doc['bufferViews']),
                                         componentType=5121, normalized=True, type='VEC4', count=len(colors)))
            doc['bufferViews'].append(dict(buffer=0, byteOffset=len(binary), byteLength=4*len(colors), target=34962))
            binary.extend(b''.join(colors))
    if len(binary) == len(data)-28-size:
        return
    doc['buffers'][0]['byteLength'] = len(binary)
    header = json.dumps(doc, separators=(',', ':'), ensure_ascii=False).encode()
    header += b' ' * (-len(header) % 4)
    path.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(binary), len(header), b'JSON')
                     + header + struct.pack('<I4s', len(binary), b'BIN\0') + binary)


def bake_obj(path):
    # Gravity Lab exports one UV per vertex, with OBJ's inverted V convention.
    original = path.read_text()
    lines = original.splitlines()
    rows = [i for i, line in enumerate(lines) if line.startswith('v ')]
    points = [tuple(map(float, lines[i].split()[1:4])) for i in rows]
    uv = [(float(u), 1-float(v)) for _,u,v in (s.split() for s in lines if s.startswith('vt '))]
    faces = ([int(x.split('/')[0])-1 for x in s.split()[1:]] for s in lines if s.startswith('f '))
    for i, (r,g,_,_) in zip(rows, card_colors(points, uv, faces)):
        lines[i] = ' '.join(lines[i].split()[:4]) + f' {r/255:.5f} {g/255:.5f} 1'
    updated = '\n'.join(lines)+'\n'
    if updated != original:
        path.write_text(updated)


if __name__ == '__main__':
    for name in ('island', 'park', 'mountain'):
        bake_glb(GAME / (name+'.glb'))
    for name in ('maple1', 'maple5', 'pine4'):
        bake_obj(GAME / 'gravity' / (name+'.obj'))
