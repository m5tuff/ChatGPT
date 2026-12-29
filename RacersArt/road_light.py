"""Bake diffuse sky visibility, bounce tint and sun visibility along the racing line.
Run after exporting the scenery meshes. Texture rows correspond to road/path.json.
"""
from pathlib import Path
import bpy, json, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
from PIL import Image, ImageFilter

root=Path(__file__).resolve().parents[1]/'GodotRacers'
path=np.array(json.loads((root/'road/path.json').read_text()))
widths=np.array(json.loads((root/'road/widths.json').read_text()))
bpy.ops.wm.read_factory_settings(use_empty=True)
verts,faces,tints=[],[],[]
# Classify blockers by their dominant reflected colour. Approximate the gaps in
# alpha-cut foliage with partial transmittance rather than solid black shadows.
for name in ['mountain','landmarks','boulevard','coast','island','road/circuit']:
    bpy.ops.import_scene.gltf(filepath=str(root/(name+'.glb')))
    for ob in list(bpy.context.scene.objects):
        if ob.type!='MESH' or ob.name.startswith('Distant_') or ob.name in ['Tarmac','mint','light','cream','Spruce','Ivy']:continue
        crown=ob.name.startswith('Canopy')
        tint=(.26,.43,.12,.48) if crown else (.13,.10,.08,1.) if name=='mountain' else (.52,.40,.30,1.)
        mesh=ob.data
        start=len(verts)
        verts.extend(ob.matrix_world@v.co for v in mesh.vertices)
        for f in mesh.polygons:
            faces.append(tuple(start+i for i in f.vertices))
            tints.append(tint)
    bpy.ops.wm.read_factory_settings(use_empty=True)
tree=BVHTree.FromPolygons(verts,faces)
rays=[]
for j in range(40):
    r=math.sqrt((j+.5)/40)
    rays.append(Vector((r*math.cos(j*2.4),r*math.sin(j*2.4),math.sqrt(1-r*r))))
# Godot's light points along local -Z. Convert the direction toward
# the sun from Godot XYZ to Blender X, -Z, Y for the bounce rays.
elevation, yaw = map(math.radians, (33, 10))
sun = Vector((math.cos(elevation)*math.sin(yaw),
              -math.cos(elevation)*math.cos(yaw), math.sin(elevation)))
result=np.zeros((len(path),25,3))
for i,p in enumerate(path):
    side=np.cross(path[(i+1)%len(path)]-path[i-1],[0,1,0])
    side/=np.linalg.norm(side)
    for k,d in enumerate(np.linspace(-widths[i],widths[i],25)):
        x,y,z=p+side*d
        origin=Vector((x,-z,y+.16))
        ambient,warm,green=0.,0.,0.
        for ray in rays:
            hit,n,index,dist=tree.ray_cast(origin,ray,36)
            if hit is None:
                ambient+=1
                continue
            red,g,b,alpha=tints[index]
            ambient+=1-alpha
            if tree.ray_cast(hit+sun*.09,sun,38)[0] is None:
                strength=alpha*abs(n.dot(sun))/(1+dist*.07)
                warm+=strength*red
                green+=strength*g
        result[i,k]=[ambient/40,warm/10,green/10]
img=Image.fromarray(np.uint8(result.clip(0,1)*255)).filter(ImageFilter.GaussianBlur(.95))
img.save(root/'road'/'indirect.png')
