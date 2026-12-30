"""Run with Blender's Python: bake_ion.py seated.blend destination.glb"""
from pathlib import Path
import sys, json, struct, math
import bpy
import numpy as np
from PIL import Image

src, dst = map(Path, sys.argv[-2:])
bpy.ops.wm.open_mainfile(filepath=str(src.resolve()))
sc=bpy.context.scene
sc.frame_set(15)
sc.render.engine='CYCLES'
sc.cycles.samples=2
sc.cycles.use_denoising=False
sc.render.bake.margin=6
sc.render.bake.margin_type='EXTEND'
# The rolling wheels cast local occlusion onto the frame but receive no bake.
# Split shared metals before export so stationary hubs keep their AO.
wheel_materials={}
for i in range(4):
    tire=sc.objects[f'Tire{i}']
    for slot in tire.material_slots:
        mat=slot.material
        if mat not in wheel_materials:
            wheel_materials[mat]=mat.copy()
            wheel_materials[mat].name=mat.name+' wheel'
        slot.material=wheel_materials[mat]
meshes=[sc.objects[name] for name in ('Chassis','Steering','Jaw','Suit')]
bpy.data.objects['Plane'].hide_render=True
bpy.ops.object.select_all(action='DESELECT')
for ob in meshes:
    ob.select_set(True)
    uv=ob.data.uv_layers
    assert len(uv)==1
    uv.new(name='Occlusion')
    uv.active_index=1
    uv[0].active_render=True
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(correct_aspect=False,angle_limit=math.radians(34),island_margin=.010,margin_method='ADD',rotate_method='AXIS_ALIGNED')
bpy.ops.object.mode_set(mode='OBJECT')
print('Unwrapped',flush=True)
size=2048
im=bpy.data.images.new('IonAO',width=size,height=size,float_buffer=True)
im.colorspace_settings.name='Non-Color'
# A short ray distance keeps contact shading local to the moving parts.
restore=[]
for mat in {m for o in meshes for m in o.data.materials}:
    nt=mat.node_tree
    out=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL')
    surface=out.inputs['Surface']
    old=surface.links[0].from_socket
    ao=nt.nodes.new('ShaderNodeAmbientOcclusion')
    ao.inputs['Distance'].default_value=.175
    ao.samples=32
    emit=nt.nodes.new('ShaderNodeEmission')
    nt.links.new(ao.outputs['AO'],emit.inputs['Color'])
    nt.links.new(emit.outputs[0],surface)
    target=nt.nodes.new('ShaderNodeTexImage')
    target.image=im
    nt.nodes.active=target
    restore.append((nt,surface,old,ao,emit,target))
assert 'FINISHED' in bpy.ops.object.bake(type='EMIT',uv_layer='Occlusion')
buf=np.empty(size*size*4,dtype=np.float32)
im.pixels.foreach_get(buf)
rgba=buf.reshape(size,size,4)[::-1]
values=rgba[:,:,0]
print('AO',np.percentile(values[rgba[:,:,3]>.5],[1,25,50,95]),flush=True)
pixels=np.where(rgba[:,:,3]>.5, .26+.74*values, 1)
png=dst.with_suffix('.png')
Image.fromarray(np.rint(pixels.clip(0,1)*255).astype('uint8')).save(png)
for nt,surface,old,*nodes in restore:
    nt.links.new(old,surface)
    for n in nodes: nt.nodes.remove(n)
for ob in meshes: ob.data.uv_layers.active_index=0
for ob in sc.objects:
    if ob.name!='Plane': ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(dst), use_selection=True,export_animation_mode='SCENE',
    export_anim_scene_split_object=False,export_force_sampling=True,export_frame_range=True)
# Embed the linear atlas on TEXCOORD_1 without repacking the original normal maps.
raw=dst.read_bytes()
n=struct.unpack_from('<I',raw,12)[0]
g=json.loads(raw[20:20+n])

data=raw[28+n:]
img=png.read_bytes()
g['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(img)))
g['images'].append(dict(bufferView=len(g['bufferViews'])-1,mimeType='image/png',name='Occlusion'))
g['textures'].append(dict(source=len(g['images'])-1))
for mesh in g['meshes']:
    for primitive in mesh['primitives']:
        if 'TEXCOORD_1' in primitive['attributes']:
            mat=g['materials'][primitive['material']]
            mat['occlusionTexture']=dict(index=len(g['textures'])-1,texCoord=1)
data+=img+b'\0'*(-len(img)%4)
g['buffers'][0]['byteLength']=len(data)
j=json.dumps(g,separators=(',',':')).encode()
j+=b' '*(-len(j)%4)
dst.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(j)+len(data),len(j),b'JSON')+j+struct.pack('<I4s',len(data),b'BIN\0')+data)
