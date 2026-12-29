extends Node3D

# Bind the continuous mesh to a chain of cross sections along the original
# forearm and rolled sleeve. The hand stays rigid relative to its wrist.
const MODEL := preload("res://Arm-Low.glb")
const STEP := .024
const CENTERS := [
    Vector2(0,0), Vector2(-4,2), Vector2(-8,1), Vector2(-11,2),
    Vector2(-15,-1), Vector2(-18,1), Vector2(-23,4), Vector2(-27,6),
    Vector2(-29,10), Vector2(-26,9), Vector2(-25,7), Vector2(-17,2),
    Vector2(-9,-6), Vector2(1,-16), Vector2(13,-26), Vector2(28,-39),
    Vector2(43,-55), Vector2(61,-72), Vector2(76,-85)
]
var skeleton := Skeleton3D.new()
var side := -1.0

func build(right: bool) -> void:
    var model := MODEL.instantiate() as Node3D
    add_child(model)
    if right:
        side = 1.0
        model.scale.x = -1
    model.add_child(skeleton)
    var sleeve := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
    var arrays := sleeve.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var joints := PackedInt32Array()
    var weights := PackedFloat32Array()
    for vertex in vertices:
        var k := clampf(-vertex.y / STEP,0,CENTERS.size()-1)
        var bone := mini(floori(k),CENTERS.size()-2)
        joints.append_array(PackedInt32Array([bone,bone+1,0,0]))
        weights.append_array(PackedFloat32Array([1-(k-bone),k-bone,0,0]))
    arrays[Mesh.ARRAY_BONES] = joints
    arrays[Mesh.ARRAY_WEIGHTS] = weights
    var skinned := ArrayMesh.new()
    skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    skinned.surface_set_material(0,sleeve.mesh.surface_get_material(0))
    var skin := Skin.new()
    for i in CENTERS.size():
        skeleton.add_bone("Sleeve%02d" % i)
        var offset: Vector2 = CENTERS[i] * .001
        var bind := Transform3D(Basis.IDENTITY, Vector3(offset.x,-i*STEP,offset.y))
        skeleton.set_bone_rest(i,bind)
        skin.add_bind(i,bind.affine_inverse())
    sleeve.mesh = skinned
    sleeve.skin = skin
    sleeve.skeleton = sleeve.get_path_to(skeleton)
    sleeve.extra_cull_margin = 1.0

func pose(wrist: Transform3D, eye: Vector3, heading: Basis) -> void:
    transform = wrist
    var shoulder := eye + heading*Vector3(.188*side,-.225,.115)
    var elbow := shoulder.lerp(position,.47) + heading*Vector3(.115*side,-.20,0)
    var end := skeleton.to_local(shoulder)
    var bend := skeleton.to_local(elbow)
    var fore := Vector3.DOWN * clampf(end.length()*.38,.09,.28)
    for i in range(1,CENTERS.size()):
        var t := float(i)/(CENTERS.size()-1)
        var center := Vector3.ZERO.bezier_interpolate(fore,bend,end,t)
        var tangent := Vector3.ZERO.bezier_derivative(fore,bend,end,t).normalized()
        skeleton.set_bone_pose_position(i,center)
        skeleton.set_bone_pose_rotation(i,Quaternion(Vector3.DOWN,tangent))
