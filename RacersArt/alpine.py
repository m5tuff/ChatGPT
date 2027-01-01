"""Blender 5.3: continuous eroded ridgelines beyond Sunberry Bay."""
from pathlib import Path
import bpy
import numpy as np

out=Path(__file__).resolve().parents[1]/'GodotRacers'
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=np.random.default_rng(815)

def noise(x,z,period):
    x,z=x/period,z/period
    i,j=np.floor(x).astype(int),np.floor(z).astype(int)
    a,b=x-i,z-j
    a,b=a*a*(3-2*a),b*b*(3-2*b)
    grid=rng.uniform(-1,1,(256,256))
    def row(k):return (1-a)*grid[i%256,k%256]+a*grid[(i+1)%256,k%256]
    return (1-b)*row(j)+b*row(j+1)

def blend(c,d,w):
    return c+(np.array(d)-c)*np.clip(w,0,1)[...,None]

# Angular sampling keeps the ridges equally detailed across the horizon.
angle,r=np.meshgrid(np.linspace(1.13,5.19,861),np.linspace(274,649,99))
x,z=r*np.sin(angle),r*np.cos(angle)
s=angle*465
warp=s+noise(x,z,94)*27+noise(x,z,33)*6
crest=r+noise(x,z,115)*32
h=np.zeros_like(x)-15
for i in range(34):
    mid=520+i*56+rng.uniform(-19,19)
    ridge=rng.uniform(442,532)
    height=rng.uniform(136,204)
    h=np.maximum(h,height-np.hypot((warp-mid)*rng.uniform(.72,1.22),(crest-ridge)*.95))
# Spurs run down from the crest. Carve progressively finer branching gullies.
for period,depth in [(78,38),(37,22),(16,13),(8,6),(4,2.7)]:
    h+=depth*(.33-np.abs(noise(warp,crest*.69,period)))
h=np.maximum(h,65-np.abs(crest-346)*.82+noise(x,z,66)*28+noise(x,z,23)*17+noise(x,z,8)*8)
h-=np.maximum(308-r,0)*2.8+np.maximum(r-589,0)*3
h-=np.maximum(np.abs(angle-3.16)-1.77,0)*920
# Leave a low, open bay west of the original island for the new district.
# Move the western ridge as one continuous surface, fading toward the north.
west=np.clip((-x-140)/122,0,1)*np.clip((z+250)/210,0,1)
x=x-336*west**2*(3-2*west)
# Two distant passes keep a strip of sky behind the viaduct and
# along the westward sightline as the race emerges from the tunnel.
def pass_weight(offset, radius):
    w=np.clip(1-np.abs(offset)/radius,0,1)
    return w*w*(3-2*w)
# Shape the distant saddle by elevation angle from the middle of
# the Mills pan, preserving the left shoulder behind the first arches.
distance=np.maximum(-z-55.5,1)
bearing=(x-98)/distance
north=pass_weight(bearing-.09,.30)*np.clip((-z-275)/45,0,1)
skyline=30.5+distance*(.36-.19*north)+noise(x,z,27)*12
h-=np.maximum(h-skyline,0)*np.clip(north*8,0,1)
# A second, more distant folded ridge rises behind the open saddle.
# Keep the valley between summits low enough for the sunlit cloud bank.
profile=np.interp(bearing,[-.17,-.09,-.044,.012,.042,.082,.135,.187,.245,.31],
                  [.105,.206,.246,.21,.23,.197,.235,.259,.221,.1])
summit=30.5+distance*profile-np.abs(z+527+21*np.sin(23*bearing))*.85
summit+=noise(x,z,11)*5+noise(x,z,5)*2
h=np.where((z<-370)&(abs(bearing-.07)<.245),np.maximum(h,summit),h)
westward=pass_weight(z+199,190)*np.clip((-x-275)/95,0,1)
h-=np.maximum(h,0)*(.72*westward)
points=np.stack([x,h,z],axis=-1)
dr,da=np.gradient(points,axis=(0,1))
normal=np.cross(dr,da)
normal/=np.linalg.norm(normal,axis=2,keepdims=True)
slope=normal[:,:,1]
# Snow sits in bowls, exposing the steep faces and knife edges.
crags=noise(x,z,13)
snow=(h-119)/98+(slope-.75)*2.95+crags*.48
rock=blend(np.array([.061,.094,.17]),[.24,.28,.39],slope+.21*crags)
green=blend(np.array([.024,.083,.086]),[.15,.26,.092],slope+crags*.29)
stone=blend(green,rock,(h-70)/37+(.64-slope)*1.7)
color=blend(stone,[.75,.87,1],snow*3.4)
# Baked lateral sunlight and occlusion from neighbouring spurs.
shade=np.clip(.54+.49*normal[:,:,0]-.21*normal[:,:,2]+.23*slope,.32,1.28)
for offset in (3,7,14,24):
    obstruction=np.roll(h,-offset,axis=1)-h-offset*1.1
    shade*=np.clip(1-obstruction*.013,.77,1)

for k in [1,3,7]:
    valley=(np.roll(h,k,1)+np.roll(h,-k,1)-2*h)/k
    shade*=np.clip(1-valley*.047,.67,1.05)
color=np.clip(color*shade[...,None],0,1)
# Finer surface detail in UV space avoids adding distant geometry.
tex=np.repeat(np.repeat(color,6,axis=0),3,axis=1)
from PIL import Image
import tempfile
w,l=tex.shape[:2]
surface=np.array(Image.fromarray((color*255).astype('uint8')).resize((l,w),Image.Resampling.BICUBIC),float)
i,j=np.mgrid[:w,:l]
detail=noise(j,i,11)*.19+noise(j,i,4)*.21+noise(j,i,1.6)*.13
surface*=1+detail[:,:,None]
tmp=tempfile.TemporaryDirectory()
filename=Path(tmp.name)/'Summits.png'
Image.fromarray(np.clip(surface[::-1],0,255).astype('uint8')).save(filename)
mat=bpy.data.materials.new('Snowfields')
mat.use_nodes=True
nodes=mat.node_tree.nodes
bsdf=nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.94
attr=nodes.new('ShaderNodeTexImage')
attr.image=bpy.data.images.load(str(filename))
mat.node_tree.links.new(attr.outputs['Color'],bsdf.inputs['Base Color'])
for n in range(10):
    sl=slice(86*n,86*n+87)
    mesh=bpy.data.meshes.new(f'Alpine ridge {n}')
    p=points[:,sl].reshape(-1,3)
    a=np.arange(len(p)).reshape(-1,87)[:-1,:-1].ravel()
    faces=np.vstack([np.stack([a,a+87,a+88],1),np.stack([a,a+88,a+1],1)])
    mesh.from_pydata((p[:,[0,2,1]]*[1,-1,1]).tolist(),[],faces.tolist())
    mesh.shade_smooth()
    normals=normal[:,sl].reshape(-1,3)
    mesh.normals_split_custom_set_from_vertices((normals[:,[0,2,1]]*[1,-1,1]).tolist())
    uv=np.stack([(angle-1.13)/4.06,(r-274)/375],axis=-1)[:,sl].reshape(-1,2)
    mesh.uv_layers.new().data.foreach_set('uv',uv[faces].astype('f').ravel())
    mesh.materials.append(mat)
    bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name,mesh))
# Conifers and two turbine silhouettes on the shoulder behind the aqueduct.
# Plant at sampled terrain vertices so the feet follow the sculpted saddle.
trees=np.random.default_rng(358)
verts,faces,slots=[],[],[]
def taper(base,tip,radius,end,paint,n=5):
    axis=tip-base
    axis/=np.linalg.norm(axis)
    axis_x=np.cross(axis,[0.,0.,1.])
    axis_x/=np.linalg.norm(axis_x)
    axis_y=np.cross(axis,axis_x)
    first=len(verts)
    for center,size in [(base,radius),(tip,end)]:
        for t in np.arange(n)*2*np.pi/n:
            verts.append(center+size*(np.cos(t)*axis_x+np.sin(t)*axis_y))
    for k in range(n):
        a,b=first+k,first+(k+1)%n
        faces.append((a,b,b+n,a+n))
        slots.append(paint)

up=np.array([0.,1.,0.])
for i,j in np.argwhere((z<-318)&(z>-390)&(abs(bearing-.03)<.24)&(slope>.42)&(h>55)):
    if trees.random()>.39: continue
    base=points[i,j]-up*2
    size=trees.uniform(4.5,9)
    paint=trees.integers(0,3)
    for rise,width in [(0,.203),(.32,.147)]:
        taper(base+up*rise*size,base+up*size*(.72+rise),width*size,.04,paint)
hubs=[]
for b,phase in [(.008,.44),(.104,1.81)]:
    patch=(abs(bearing-b)<.006)&(z<-360)&(z>-395)
    base=points.reshape(-1,3)[np.argmax(np.where(patch,(h-30)/distance,-1))]
    hub=base+up*14
    taper(base-up*3,hub,.78,.38,3,8)
    taper(hub,hub+up*1.1,1.15,.85,3,8)
    hubs.append((hub+np.array([0.,.55,1.3]), phase))
paints=[]
for name,tint in [('Spruce blue',(.026,.11,.142)),('Pine shade',(.03,.105,.094)),
                  ('Larch',(.125,.235,.085)),('Porcelain',(.95,.97,1)),('Signal',(.87,.094,.035))]:
    material=bpy.data.materials.new(name)
    material.diffuse_color=(*tint,1)
    material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=material.diffuse_color
    paints.append(material)

def save_pass(name, pivot):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata((np.array(verts)[:,[0,2,1]]*[1,-1,1]).tolist(),[],faces)
    for material in paints:
        mesh.materials.append(material)
    mesh.polygons.foreach_set('material_index',np.array(slots,dtype='i'))
    obj=bpy.data.objects.new(name,mesh)
    x,y,z=pivot
    obj.location=(x,-z,y)
    bpy.context.collection.objects.link(obj)

save_pass('Pinecrest high pass', (0,0,0))
for i,(hub,phase) in enumerate(hubs):
    verts,faces,slots=[],[],[]
    for t in phase+np.arange(3)*2*np.pi/3:
        ray=np.array([np.cos(t),np.sin(t),0.])
        start=np.zeros(3)
        taper(start,start+ray*7.5,.62,.12,3)
        taper(start+ray*7.5,start+ray*8.6,.15,.06,4)
    save_pass('Ridge turbine '+str(i), hub)
bpy.ops.export_scene.gltf(filepath=str(out/'alpine.glb'),export_format='GLB',export_yup=True)
