"""Bake the seated FK rig and steering wheel to one synchronized steering clip."""
from pathlib import Path
from math import radians, pi
import io
from tempfile import TemporaryDirectory
from PIL import Image
import bpy
import bmesh
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(HERE / "Godot.blend"))
scene = bpy.context.scene
scene.frame_set(3)  # seated pose
rig = next(o for o in scene.objects if o.type == 'ARMATURE')
kart = scene.objects['Kart']
rim = scene.objects['Steering']
chassis = scene.objects['Chassis']
for obj in (rig, kart):
    obj.animation_data_clear()
kart.location.z = 0
kart.rotation_euler.z = 0
rig.rotation_euler.z = pi
rig.name = 'Pilot'

# glTF cannot encode Blender's MixRGB node. Flatten the decal onto the
# same cobalt as the crown before exporting an opaque base color.
tree = bpy.data.materials["Painted face"].node_tree
texture = tree.nodes["Image Texture"]
decal = Image.open(io.BytesIO(texture.image.packed_file.data)).convert("RGBA")
base = Image.new("RGB", decal.size, "#275cca")
base.paste(decal, mask=decal.getchannel("A"))
with TemporaryDirectory() as folder:
    path = Path(folder) / "Cobalt.png"
    base.save(path)
    texture.image = bpy.data.images.load(str(path))
    texture.image.pack()
tree.links.new(texture.outputs["Color"], tree.nodes["Principled BSDF"].inputs["Base Color"])

bpy.ops.object.select_all(action='DESELECT')
for part in rig.children:
    part.select_set(True)
bpy.context.view_layer.objects.active = rig.children[0]
bpy.ops.object.join()
bpy.context.object.name = 'Suit'

# Move the three disconnected spokes from the fixed chassis to the wheel pivot.
bm = bmesh.new()
bm.from_mesh(chassis.data)
for element in [*bm.faces, *bm.edges, *bm.verts]:
    element.select_set(False)
drop = 0.105
root = rig.pose.bones['Root']
root.location -= root.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, drop))
todo = set(bm.verts)
while todo:
    stack = [todo.pop()]
    island = []
    while stack:
        v = stack.pop()
        island.append(v)
        for edge in v.link_edges:
            w = edge.other_vert(v)
            if w in todo:
                todo.remove(w)
                stack.append(w)
    spoke = min((v.co - rim.location).length for v in island) < .03 and .20 < max(
        (v.co - rim.location).length for v in island) < .26
    # Lower the cushion and steering assembly with the seated driver.
    center = sum((v.co for v in island), Vector()) / len(island)
    hub = (center - rim.location).length < .1 and abs(center.x) < .01
    column = (center - Vector((0, .46, .71))).length < .01
    seat = (center - Vector((0, -.205, .50))).length < .01
    for v in island:
        if hub or column or seat:
            v.co.z -= drop
        v.select_set(spoke)
bm.select_flush(True)
bm.to_mesh(chassis.data)
bm.free()
bpy.ops.object.select_all(action='DESELECT')
chassis.select_set(True)
bpy.context.view_layer.objects.active = chassis
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
chassis.select_set(False)
rim.select_set(True)
bpy.context.view_layer.objects.active = rim
bpy.ops.object.join()
rim.location.z -= drop
rim.rotation_mode = 'QUATERNION'
rest = rim.rotation_quaternion.copy()


def rot(axis, degrees):
    return Matrix.Rotation(radians(degrees), 3, axis)


def pose(name, rotation):
    bone = rig.pose.bones[name]
    basis = bone.bone.matrix_local.to_3x3()
    bone.rotation_quaternion = (basis.inverted() @ rotation @ basis).to_quaternion()


def grip(side, suffix, spine, wheel):
    # Solve both links in shoulder space, keeping the wrist on the rotating rim.
    pivot = Vector((0, 0, .67))
    shoulder = pivot + spine @ (Vector((side*.186, 0, .96)) - pivot)
    center = Vector((0, -.516, .815))
    wrist = center + wheel @ Vector((side*.248, .139, .04))
    delta = spine.inverted() @ (wrist - shoulder)
    upper = Vector((side*.18, -.014, -.12))
    lower = Vector((side*.184, -.014, -.122))
    direction = delta.normalized()
    reach = min(delta.length, upper.length + lower.length)
    along = (upper.length_squared - lower.length_squared + reach**2) / (2*reach)
    bend = Vector((side*.7, 0, -1))
    elbow = direction*along + (bend - bend.project(direction)).normalized() * (
        max(0, upper.length_squared - along**2)**.5)
    arm = upper.rotation_difference(elbow).to_matrix()
    forearm = lower.rotation_difference(delta - elbow).to_matrix()
    pose('Arm'+suffix, arm)
    pose('Forearm'+suffix, arm.inverted() @ forearm)
    pose('Hand'+suffix, (spine @ forearm).inverted() @ wheel @ rot('Z', -95*side) @ rot('Y', -26*side))


scene.name = "Drive"
scene.frame_start, scene.frame_end = 0, 30
scene.render.fps = 30
for frame in range(31):
    steer = (frame - 15) / 15
    spine = rot('Y', -12*steer)
    pose('Spine', spine)
    pose('Head', rot('Z', -14*steer) @ rot('Y', -3*steer))
    rim.rotation_quaternion = rest @ rot('Z', -25*steer).to_quaternion()
    rim.keyframe_insert('rotation_quaternion', frame=frame)
    wheel = Matrix.Rotation(radians(-25*steer), 3, Vector((0, .946, .326)))
    grip(1, '.L', spine, wheel)
    grip(-1, '.R', spine, wheel)
    for bone in rig.pose.bones:
        bone.keyframe_insert('rotation_quaternion', frame=frame)
        bone.keyframe_insert('location', frame=frame)

scene.frame_set(15)
bpy.ops.object.select_all(action='DESELECT')
for obj in [rig, kart, *rig.children, *kart.children]:
    obj.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=str(HERE.parent / 'GodotRacers/karts/gear.glb'), use_selection=True,
    export_animation_mode='SCENE', export_anim_scene_split_object=False,
    export_force_sampling=True, export_frame_range=True)
