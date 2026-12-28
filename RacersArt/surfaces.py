"""Paint a terrain light map and layered glazing for the island mesh."""
import bpy
import numpy as np
from PIL import Image, ImageDraw
from tempfile import TemporaryDirectory
from pathlib import Path

def texture(mesh,name,pixels,roughness):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Roughness'].default_value=roughness
    node=mat.node_tree.nodes.new('ShaderNodeTexImage')
    with TemporaryDirectory() as tmp:
        path=Path(tmp)/(name+'.png')
        pixels.save(path)
        node.image=bpy.data.images.load(str(path))
        node.image.pack()
    mat.node_tree.links.new(node.outputs['Color'],shader.inputs['Base Color'])
    mesh.materials.append(mat)
    return len(mesh.materials)-1

def apply(mesh,base,colors,coords,roots):
    rng=np.random.default_rng(42)
    size=2048
    def clouds(n):
        field=Image.fromarray(rng.standard_normal((n,n)).astype('f'))
        return np.asarray(field.resize((size,size),Image.Resampling.BICUBIC))
    light=1+clouds(38)*.09+clouds(150)*.074+clouds(512)*.062+clouds(size)*.08
    for x,z,r in roots:
        a,b=[round((v+240)*size/480) for v in (x,z)]
        radius=round(r*size/480)
        if min(a,b)<radius or max(a,b)>=size-radius: continue
        yy,xx=np.ogrid[-radius:radius,-radius:radius]
        light[b-radius:b+radius,a-radius:a+radius]*=1-.59*np.exp(-4*(xx**2+yy**2)/radius**2)
    y,x=np.ogrid[:size,:size]
    sand=np.clip((np.maximum(x,y)-1790+clouds(48)*5)/28,0,1)
    grass=light[:,:,None]*([91,148,49]+sand[:,:,None]*[145,52,84])
    lawn=texture(mesh,'Wild meadow',Image.fromarray(grass.clip(0,255).astype('uint8')),.96)
    # A full storey per 64 pixels. Mullions, blinds, recessed ceilings and sky reflections.
    glass=Image.new('RGB',(512,1024))
    draw=ImageDraw.Draw(glass)
    for row in range(16):
        for col in range(8):
            x,y=64*col,64*row
            tint=np.array([45,90,132])+rng.integers(-23,23)+(15-row)*2
            def pane(dx,dy,w,h,gain):
                draw.rectangle((x+dx,y+dy,x+dx+w,y+dy+h),tuple((tint*gain).clip(0,255).astype(int)))
            pane(0,0,63,63,.56)
            pane(2,2,60,58,1)
            pane(2,3,60,9,.78)
            pane(2,51,60,8,.74)
            for k in range(2):
                at=3+k*30
                if rng.random()<.48:
                    for m in range(3,rng.integers(8,47),3): pane(at,m,27,1,1.31)
                elif rng.random()<.55: pane(at+5,9,16,2,1.7)
            pane(31,1,1,60,1.41)
            pane(2,59,60,1,1.36)
    windows=texture(mesh,'Bay glass',glass,.26)
    uv=mesh.uv_layers.active.data
    for face in mesh.polygons:
        idx=face.vertices[0]
        if base<=idx<base+121**2:
            face.material_index=lawn
            for loop in face.loop_indices:
                a,b,c=mesh.vertices[mesh.loops[loop].vertex_index].co
                uv[loop].uv=(a/480+.5,b/480+.5)
        else:
            u,v=coords[idx]
            if colors[int(v*8)*8+int(u*8)] not in ('376085','477ba3','2a5379','5796aa'): continue
            if len(face.vertices)!=4 or abs(face.normal.z)>.1: continue
            face.material_index=windows
            floors=round((max(mesh.vertices[i].co.z for i in face.vertices)-min(mesh.vertices[i].co.z for i in face.vertices)-7)/3.4)
            for loop,pair in zip(face.loop_indices,[(0,-2/16),(1,-2/16),(1,floors/16),(0,floors/16)]):
                uv[loop].uv=pair
