"""Convert m5tuff/GodotKart b3785038. Run python legacy_tracks.py REPO city or chess."""
import argparse
from pathlib import Path
from PIL import Image
import io
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d as smooth
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation
import re, json, struct, numpy as np

cli = argparse.ArgumentParser(description=__doc__)
cli.add_argument("source", type=Path)
cli.add_argument(
    "--output", type=Path, default=Path(__file__).resolve().parents[1] / "GodotRacers"
)
cli.add_argument("key",choices=["city","chess"])
args = cli.parse_args()
root = args.output
key=args.key
assets = args.source / "content/Track" / (key.title()+" Track")
s = (assets / f"{key}_track.tscn").read_text()
nodes = re.findall(r'^\[node name="([^"]*)"([^\n]*)\]\n([^\[]*)', s, re.M)


def glb(f):
    b = open(f, "rb").read()
    n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20 : 20 + n]), b[28 + n :]


g, buf = glb(assets / f"{key}_track.glb")


def acc(i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    return np.frombuffer(
        buf,
        dtype={5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]],
        offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
        count=a["count"] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]],
    ).reshape(a["count"], -1)


def mesh(n):
    p = g["meshes"][n["mesh"]]["primitives"]
    vs = []
    ts = []
    off = 0
    for a in p:
        v = acc(a["attributes"]["POSITION"])
        vs.append(
            Rotation.from_quat(n.get("rotation", [0, 0, 0, 1])).apply(
                v * n.get("scale", [1] * 3)
            )
            + n.get("translation", [0] * 3)
        )
        ts.append(acc(a["indices"]).reshape(-1, 3).astype(int) + off)
        off += len(v)
    return np.vstack(vs), np.vstack(ts)


# The Chess scene has a stale copy of City's AI spline. Recover the
# 133 cross sections directly from the exported dirt ribbon instead.
road = next(n for n in g["nodes"] if n["name"] == "BezierCurve.001")
v,t = mesh(road)
if key == 'chess':
    assert len(v)==2670
    edge = v[:266].reshape(-1,2,3)
    origin = edge.mean(1)
    right = edge[:,1]-edge[:,0]
    start = np.argmin(abs(origin[:10,2]))
    knots = np.roll(np.c_[origin,right],-start,axis=0)
    knots = np.vstack([knots,knots[0]])
    scale = 3.2
else:
    scene = (args.source / 'Scenes/Tracks/City_Track.tscn').read_text()
    knots = np.fromstring(re.search(r'"points": PoolVector3Array\( (.*?) \)', scene)[1],sep=',').reshape(-1,9)[:,6:]
    scale = 2.45

def resample(k,step):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(k[:,:3],axis=0),axis=1))]
    return CubicSpline(d,k,bc_type="periodic")(np.linspace(0,d[-1],round(d[-1]/step)+1))

def unit(a):
    return a / np.linalg.norm(a,axis=1,keepdims=True)

data=resample(resample(knots,.1),1.25/scale)[:-1]
center=data[:,:3]
forward=unit(np.roll(center,-1,0)-np.roll(center,1,0))
if key=='chess':
    up=unit(np.cross(data[:,3:],forward))
else:
    up=np.tile([0.,1.,0.],(len(data),1))
side=unit(np.cross(forward,up))
# Intersect each local cross-section with the actual road triangles, including
# vertical and banked sections. Store offsets along the section normal.
a,b,c=v[t].transpose(1,0,2)
ab=b-a
ac=c-a
normal=np.cross(ab,ac)
tree=cKDTree((a+b+c)/3)
offsets=np.linspace(-7,7,57)
def section_profiles():
    profiles=[]
    widths=[]
    for i,p in enumerate(center):
        ids=tree.query_ball_point(p,18)
        den=normal[ids]@up[i]
        ok=den>.00001
        ids=np.array(ids,dtype=int)[ok]
        den=den[ok]
        delta=p+offsets[:,None,None]*side[i]-a[ids]
        u=np.einsum('ijk,jk->ij',delta,np.cross(ac[ids],up[i]))/den
        w=np.einsum('ijk,jk->ij',delta,np.cross(up[i],ab[ids]))/den
        h=-np.einsum('ijk,jk->ij',delta,normal[ids])/den
        hit=(u>=-1e-5)&(w>=-1e-5)&(u+w<1.00001)&(abs(h)<2)
        heights=np.full(len(offsets),np.nan)
        ii,jj=np.where(hit)
        order=np.argsort(abs(h[ii,jj]))[::-1]
        heights[ii[order]]=h[ii[order],jj[order]]
        valid=np.isfinite(heights)
        if not valid[28]: print('gap',i,p.round(2))
        if not valid.any(): raise ValueError(i)
        line=np.interp(offsets,offsets[valid],heights[valid])
        profiles.append(line[::2] * scale)
        widths.append([-offsets[valid].min()*scale,offsets[valid].max()*scale])
    profiles=np.array(profiles)
    return profiles,widths

profiles,widths=section_profiles()
if key=='city':
    # Estimate the bank from the asphalt, then resample perpendicular to
    # the bank. A vertical ray would cut through the lower side of the turn.
    gradient=smooth((profiles[:,15]-profiles[:,13])/scale,3,mode='wrap')
    up=unit(np.cross(side+gradient[:,None]*up,forward))
    side=unit(np.cross(forward,up))
    profiles,widths=section_profiles()
widths=np.clip(smooth(np.array(widths),2,axis=0,mode='wrap')-.42,3.8,14)
center=center*scale+up*profiles[:,14,None]
profiles-=profiles[:,14,None].copy()
print(key,len(center),np.percentile(widths,[0,50,100]),np.max(np.linalg.norm(np.diff(center,axis=0),axis=1)))
for i in range(0,len(center),60):print(i,center[i].round(1),up[i].round(1),widths[i].round(1))
route=np.c_[center,widths,up,profiles]
(root/'road'/(key+'.json')).write_text(json.dumps(dict(scale=scale,path=route.round(4).tolist()),separators=(',',':'),allow_nan=False))

hidden={name for name,attrs,props in nodes if 'visible = false' in props}
keep=[]
for n in g["nodes"]:
    name=n["name"].replace(".","")
    if name in hidden or name in ('Sun','start_sign','Text006') or 'camera' in n:
        n.pop('mesh',None)
    n.pop('extensions',None)
    if 'mesh' in n: keep.append(n)
for k in ('extensions','extensionsUsed','extensionsRequired','cameras'):
    g.pop(k,None)
for m in g["materials"]:
    if m.get('alphaMode')=='BLEND':
        m['alphaMode']='MASK'
        m['alphaCutoff']=.4
# Pack the Blender texture atlas into the WebGL budget.
images = {img["bufferView"]: img for img in g["images"]}
out = bytearray()
for i, b in enumerate(g["bufferViews"]):
    start = b.get("byteOffset", 0)
    bits = buf[start : start + b["byteLength"]]
    if i in images:
        img = images[i]
        tex = Image.open(io.BytesIO(bits))
        if max(tex.size) > 1024:
            tex.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
            dst = io.BytesIO()
            if "A" in tex.mode and tex.getextrema()[-1][0] < 255:
                tex.save(dst, format="PNG")
                img["mimeType"] = "image/png"
            else:
                tex.convert("RGB").save(dst, format="JPEG", quality=92, subsampling=0)
                img["mimeType"] = "image/jpeg"
            bits = dst.getvalue()
    b.update(byteOffset=len(out), byteLength=len(bits))
    out.extend(bits)
    out.extend(b"\0" * (-len(out) % 4))
g["buffers"][0]["byteLength"] = len(out)
meta = json.dumps(g, separators=(",", ":")).encode()
meta += b" " * (-len(meta) % 4)
open(root / f"tracks/{key}.glb", "wb").write(
    struct.pack("<4sIII4s", b"glTF", 2, 28 + len(out) + len(meta), len(meta), b"JSON")
    + meta
    + struct.pack("<I4s", len(out), b"BIN\0")
    + out
)
print(len(out), len(keep))
