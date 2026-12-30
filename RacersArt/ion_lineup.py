"""Render a studio lineup from Ion.blend in the current directory. Run with bpy 5.3: python ion_lineup.py WIDTH SAMPLES [ANGLE]."""
import bpy,math,random,sys
from mathutils import Vector,Matrix
from math import radians
D='./'
bpy.ops.wm.open_mainfile(filepath=D+'Ion.blend')
sc=bpy.context.scene
sc.render.engine='CYCLES'
sc.cycles.samples=int(sys.argv[2])
sc.cycles.use_denoising=True
sc.cycles.max_bounces=3
sc.render.resolution_percentage=100
sc.render.resolution_x=int(sys.argv[1])
sc.render.resolution_y=int(sys.argv[1])*9//16
sc.render.image_settings.file_format='PNG'
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.world=bpy.data.worlds.new('Studio sky')
nt=sc.world.node_tree
bg=nt.nodes.get('Background')
bg.inputs[0].default_value=(.4,.61,1,1)
lp=nt.nodes.new('ShaderNodeLightPath')
mul=nt.nodes.new('ShaderNodeMath')
mul.operation='MULTIPLY_ADD'
mul.inputs[1].default_value=1.65
mul.inputs[2].default_value=.67
nt.links.new(lp.outputs[0],mul.inputs[0])
nt.links.new(mul.outputs[0],bg.inputs[1])
deps=bpy.context.evaluated_depsgraph_get()
solo=len(sys.argv)>3
for o in list(sc.objects):
 o.hide_render=True
 if o.type!='MESH' or o.name=='Plane':continue
 mesh=bpy.data.meshes.new_from_object(o.evaluated_get(deps),depsgraph=deps)
 for x,angle in ([(0,float(sys.argv[3]))] if solo else [(3.62,0),(1.22,-47),(-1.39,-90),(-3.79,180)]):
  inst=bpy.data.objects.new('Display',mesh)
  sc.collection.objects.link(inst)
  inst.matrix_world=Matrix.Translation((x,0,0))@Matrix.Rotation(radians(angle)+math.atan(x/20),4,'Z')@o.matrix_world
random.seed(123)
R=random.uniform
def mat(c):
 m=bpy.data.materials.new('Finish')
 m.diffuse_color=(*c,1)
 m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*c,1)
 return m
stone=mat((.73,.67,.605)); white=mat((.94,.89,.82)); glass=mat((.106,.227,.411)); dark=mat((.038,.052,.084))
blue=mat((.015,.079,.51)); bark=mat((.123,.059,.03))
leaf=[mat(c) for c in [(.031,.158,.016),(.12,.29,.02),(.31,.52,.025),(.22,.38,.023)]]
bpy.ops.mesh.primitive_cube_add(size=1)
block=bpy.context.object
block.hide_render=True
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1)
globe=bpy.context.object
globe.hide_render=True
def shape(base,p,d,m):
 o=bpy.data.objects.new('Stage',base.data.copy())
 sc.collection.objects.link(o)
 o.location=p
 o.scale=d
 o.data.materials.clear()
 o.data.materials.append(m)
def box(p,d,m): shape(block,p,d,m)
def crown(p,r,m): shape(globe,p,(r,r,r),m)
road=mat((.1,.1,.11))
nt=road.node_tree
bs=nt.nodes.get('Principled BSDF')
tc=nt.nodes.new('ShaderNodeTexCoord')
ns=nt.nodes.new('ShaderNodeTexNoise')
ns.inputs['Scale'].default_value=76
ns.inputs['Detail'].default_value=3
nt.links.new(tc.outputs['Object'],ns.inputs[0])
ramp=nt.nodes.new('ShaderNodeValToRGB')
ramp.color_ramp.elements[0].color=(.037,.04,.055,1)
ramp.color_ramp.elements[1].color=(.205,.185,.187,1)
nt.links.new(ns.outputs[0],ramp.inputs[0])
nt.links.new(ramp.outputs[0],bs.inputs[0])
bump=nt.nodes.new('ShaderNodeBump')
bump.inputs['Strength'].default_value=.33
bump.inputs['Distance'].default_value=.007
nt.links.new(ns.outputs[0],bump.inputs['Height'])
nt.links.new(bump.outputs[0],bs.inputs['Normal'])
box((0,-15,-.103),(100,80,.2),road)
for s in (-1,1):
 for j in range(12):
  box((s*3.71,2.7-j*4,-.002),(.145,2,.003),white)
 box((s*8,-23,.1),(5,60,.215),stone)
 box((s*6.37,-25,.56),(.98,51,.77),white)
 for j in range(6):
  y=-2-j*6
  h=R(5,12)
  box((s*10,y,h/2),(4,5.95,h),glass)
  for k in range(int(h/2)+1):
   box((s*10,y,2*k),(4.5,6,.22),white)
  for k in range(5):box((s*8,y-2.8+k*1.35,h/2),(.17,.13,h),stone)
  box((s*6.28,y,2.45),(.19,.21,4.7),bark)
  for k in range(14):
   crown((s*6.28+R(-1.22,1.22),y+R(-1.32,1.32),R(3.88,5.9)),R(.65,1.37),random.choice(leaf))
  box((s*5.77,y-1.6,2.23),(.054,.054,4.46),dark)
  box((s*5.24,y-1.6,3.012),(.97,.071,1.69),blue)
  box((s*5.24,y-1.555,3.012),(.54,.034,.45),white)
  box((s*5.24,y-1.526,3.012),(.4,.034,.305),blue)
 for j in range(95):
  crown((s*6.23,-j*.3,1),R(.32,.54),random.choice(leaf))
for i in range(30):
 h=R(5,20)
 box(((random.choice([-1,1])*R(5,25)),R(-76,-40),h/2),(R(2,5),4,h),random.choice([glass,stone,white]))
box((0,-22,3.8),(17,2,1.42),glass)
for z in [3,4.57]:box((0,-22,z),(17,2.44,.2),stone)
for x in range(-8,9):box((x,-20.98,3.8),(.072,.11,1.5),dark)
def point(o,target):
 o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN',location=(-3,-3,6))
sun=bpy.context.object
sun.data.energy=6
sun.data.color=(1,.76,.53)
sun.data.angle=.11
point(sun,(0,0,0))
for pos,power,size,col in [((3,4,5),450,5,(1,.85,.77)),((-5,1,5),310,3,(.6,.7,1)),((0,-3,4),810,5,(1,.81,.56))]:
 bpy.ops.object.light_add(type='AREA',location=pos)
 l=bpy.context.object
 l.data.energy=power;l.data.size=size;l.data.color=col
 point(l,(0,0,1))
bpy.ops.object.camera_add()
sc.camera=cam=bpy.context.object
cam.data.lens=73
cam.location=(0,20,1.58) if not solo else (0,9.55,2.17)
point(cam,(0,0,1.62 if not solo else 1.01))
cam.data.dof.use_dof=True
cam.data.dof.focus_distance=20 if not solo else 9.6
cam.data.dof.aperture_fstop=.39 if not solo else 1.65
sc.render.filepath=D+'Ion-'+(sys.argv[3] if solo else 'lineup')+'.png'
bpy.ops.render.render(write_still=True)
