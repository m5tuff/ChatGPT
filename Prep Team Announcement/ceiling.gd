extends Node3D

# Batch repeated hardware by profile and finish for the Web renderer.
var groups_by_finish := {}
const COLORS := {
    "deck": "50575b", "rail": "363f46", "zinc": "acbac1",
    "band": "677782", "fire": "a84936", "copper": "b47951",
    "diffuser": "fff4d9", "slot": "1d282d", "paint": "faf9f5"
}

func finish(key: String) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color.from_string(COLORS[key], Color.WHITE)
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = 0.88
    if key in ["zinc", "band", "copper"]:
        mat.metallic = 0.25
        mat.roughness = 0.46
    if key == "diffuser":
        mat.emission_enabled = true
        mat.emission = mat.albedo_color
        mat.emission_energy_multiplier = 1.65
    return mat

func piece(key: String, center: Vector3, size: Vector3, tube := false, angle := 0.0) -> void:
    var tag := key + (":tube" if tube else ":box")
    if not groups_by_finish.has(tag):
        groups_by_finish[tag] = []
    var basis3 := Basis(Vector3.RIGHT, angle) * Basis.from_scale(size)
    groups_by_finish[tag].append(Transform3D(basis3, center))

func batch() -> void:
    for tag in groups_by_finish:
        var items: Array = groups_by_finish[tag]
        var mesh: PrimitiveMesh
        if tag.ends_with(":tube"):
            var cylinder := CylinderMesh.new()
            cylinder.height = 1.0
            cylinder.radial_segments = 16
            cylinder.rings = 0
            mesh = cylinder
        else:
            mesh = BoxMesh.new()
        mesh.material = finish(tag.get_slice(":", 0))
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = mesh
        mm.instance_count = items.size()
        for i in items.size():
            mm.set_instance_transform(i, items[i])
        var group := MultiMeshInstance3D.new()
        group.multimesh = mm
        add_child(group)
    groups_by_finish.clear()

func duct(x: float, start: float, end: float) -> void:
    var length := end - start
    var mid := (start + end) / 2.0
    piece("zinc", Vector3(x,3.57,mid), Vector3(0.52,0.32,length))
    for k in 2:
        var offset := 0.47 + k * 0.18
        var diameter := 0.09 if k == 0 else 0.056
        piece("fire" if k == 0 else "copper", Vector3(x+offset,3.57,mid), Vector3(diameter,length,diameter),true,PI/2)
    for i in range(ceili(length/2.0)):
        var z := start + 0.45 + i * 2.0
        if z > end - 0.15:
            break
        piece("band", Vector3(x,3.57,z), Vector3(0.54,0.34,0.055))
        for dx in [-0.31,0.76]:
            piece("rail",Vector3(x+dx,3.685,z),Vector3(0.018,0.61,0.018))
        piece("rail",Vector3(x+0.225,3.38,z),Vector3(1.13,0.035,0.045))
        for j in 2:
            var diameter := 0.115 if j == 0 else 0.08
            piece("band",Vector3(x+0.47+j*0.18,3.57,z),Vector3(diameter,0.08,diameter),true,PI/2)
        if i % 2 == 0 and z + 1.5 < end:
            piece("band",Vector3(x,3.38,z+1),Vector3(0.46,0.08,0.79))
            piece("slot",Vector3(x,3.333,z+1),Vector3(0.395,0.021,0.72))
            for j in 11:
                piece("zinc",Vector3(x,3.314,z+0.69+j*0.062),Vector3(0.39,0.024,0.025))

func lamp(x: float, z: float, height := 3.09) -> void:
    for side in [-1,1]:
        var top := 2.81 if height < 2.8 else 3.98
        piece("rail",Vector3(x+side*0.87,(height+top)/2,z),Vector3(0.013,top-height,0.013))
    piece("rail",Vector3(x,height,z),Vector3(2.42,0.095,0.255))
    piece("diffuser",Vector3(x,height-0.058,z),Vector3(2.35,0.03,0.213))

func _ready() -> void:
    var carpet := ShaderMaterial.new()
    carpet.shader = preload("res://carpet.gdshader")
    carpet.set_shader_parameter("irradiance",preload("res://irradiance.png"))
    var concrete := finish("deck")
    var white := finish("paint")
    for item in $"../Office".get_children():
        if item is MeshInstance3D and str(item.name).begins_with("office_"):
            var id := str(item.name).trim_prefix("office_")
            if id in ["7","17","19"]:
                item.material_override = carpet
            if not id.is_valid_int() or int(id) in [2,7,15,16,17,19]:
                continue
            item.material_override = concrete if int(id) in [11,30] else white
            item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
    for i in 17:
        var z := -13.1 + 2.0*i
        var left := -5.2 if z < 16.7 else -2.15
        var right := 19.7 if z < -7.1 else (18.0 if z < 13.88 else 15.5)
        piece("rail",Vector3((left+right)/2,3.91,z),Vector3(right-left,0.15,0.11))
    duct(1.99,-13.95,20.72)
    duct(11.04,-13.95,20.72)
    duct(16.95,-13.95,13.85)
    piece("zinc",Vector3(9.47,3.57,-13.52),Vector3(15.48,0.32,0.51))
    for z in [-6.0,-1.45,3.25,8.0,12.4]:
        lamp(-1.6,z)
    for z in [-11.4,-5.7,-0.6,4.8,10.8,16.0,19.1]:
        lamp(6.7,z)
    for z in [-11.0,-5.5,-0.25,4.6,10.2]:
        lamp(14.55,z)
    lamp(-2.2,-11.5,2.61)
    lamp(0.4,18.3)
    batch()
    # Broad daylight at the glazing complements the shadowed directional sun.
    for p in [Vector2(-4.89,-10.8),Vector2(-4.89,-2.36),Vector2(-4.89,5.3),Vector2(-4.89,11.9),Vector2(-1.83,18.7),Vector2(4.98,-13.65),Vector2(9.9,-13.65),Vector2(15.7,-13.65)]:
        var sky := OmniLight3D.new()
        sky.position = Vector3(p.x,2.39,p.y)
        sky.light_color = Color("e0efff")
        sky.light_energy = 1.28
        sky.omni_range = 9.0
        sky.omni_attenuation = 0.75
        add_child(sky)
    # Share wide, soft pools across rows to limit overlapping WebGL lights.
    for p in [Vector2(-1.6,-1.45),Vector2(-1.6,8),Vector2(6.7,-5.7),Vector2(6.7,4.8),Vector2(6.7,16),Vector2(14.55,-5.5),Vector2(14.55,4.6),Vector2(14.55,10.2)]:
        var light := SpotLight3D.new()
        light.position = Vector3(p.x,2.99,p.y)
        light.rotation.x = -PI/2
        light.spot_angle = 72
        light.spot_range = 6.7
        light.spot_attenuation = 0.6
        light.light_energy = 0.68
        light.light_color = Color("fff0d6")
        add_child(light)
