"""Bake the seated FK rig and steering wheel to one synchronized steering clip."""
from pathlib import Path
from math import radians, pi
import sys


import bpy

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

sys.path.insert(0,str(HERE))
from gear_art import sculpt, build_kart

drop = .195
root = rig.pose.bones['Root']
root.location -= root.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, drop))
sculpt(rig)
build_kart(kart, rim)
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
    shoulder = pivot + spine @ (Vector((side*.275, 0, 1.033)) - pivot)
    center = Vector((0, -.516, .815))
    wrist = center + wheel @ Vector((side*.26, .088, .097))
    delta = spine.inverted() @ (wrist - shoulder)
    upper = Vector((side*.216, -.014, -.15))
    lower = Vector((side*.231, -.014, -.143))
    direction = delta.normalized()
    reach = min(delta.length, upper.length + lower.length)
    along = (upper.length_squared - lower.length_squared + reach**2) / (2*reach)
    bend = Vector((side*.8, 0, -1))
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
if len(sys.argv)>1:
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1])
bpy.ops.export_scene.gltf(
    filepath=str(Path(sys.argv[1]).with_suffix('.glb') if len(sys.argv)>1 else HERE.parent / 'GodotRacers/karts/gear.glb'), use_selection=True,
    export_animation_mode='SCENE', export_anim_scene_split_object=False,
    export_force_sampling=True, export_frame_range=True)
