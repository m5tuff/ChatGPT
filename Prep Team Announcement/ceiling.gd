extends Node3D

# Batch repeated hardware by profile and finish for the Web renderer.
var groups_by_finish := {}
const COLORS := {
    "paper":"e7e5d7","ochre":"d7953c","coral":"bf5946","sea":"227675","moss":"456847","sage":"9eb58b","oak":"c99460","glazing":"7196ae","brick":"ab8872","coffee":"38211b","note":"ffda68","screen":"79cec1",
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
    furnish()
    batch()
    # Broad daylight at the glazing complements the shadowed directional sun.
    for p in [Vector2(-4.89,-10.8),Vector2(-4.89,-2.36),Vector2(-4.89,5.3),Vector2(-4.89,11.9),Vector2(-1.83,18.7),Vector2(4.98,-13.65),Vector2(9.9,-13.65),Vector2(15.7,-13.65)]:
        var sky := OmniLight3D.new()
        sky.position = Vector3(p.x,2.39,p.y)
        sky.light_color = Color("e0efff")
        sky.light_energy = 1.05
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
        light.light_energy = 0.82
        light.light_color = Color("fff0d6")
        add_child(light)

func prop(frame: Transform3D, key: String, local: Vector3, size: Vector3, yaw := 0.0, round_profile := false) -> void:
    var tag := key + (":tube" if round_profile else ":box")
    if not groups_by_finish.has(tag):
        groups_by_finish[tag] = []
    groups_by_finish[tag].append(frame * Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),local))

func furnish() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7026
    var colors := ["sea","coral","ochre","rail","sage"]
    for desk in $"../Office".get_children():
        if not str(desk.name).begins_with("desk"):
            continue
        var f: Transform3D = desk.transform
        var color: String = colors[rng.randi_range(0,4)]
        var a := rng.randf_range(-.24,.24)
        if desk.name == &"desk_020":
            continue
        # Keep the front left corner reserved for the sound hunt.
        prop(f,"rail",Vector3(0,.663,-.135),Vector3(.88,.003,.326))
        for row in 4:
            for k in 14:
                prop(f,"band",Vector3(-.211+.032*k,.697,-.199+row*.035),Vector3(.027,.005,.028))
        prop(f,"slot",Vector3(-.36,.71,-.157),Vector3(.006,.009,.038))
        prop(f,"rail",Vector3(0,.526,.353),Vector3(1.47,.089,.129))
        for j in 3:
            prop(f,"band",Vector3(.26+j*.025,.344,.376),Vector3(.009,.34,.009))
        if rng.randf()<.82:
            var pad := f*Transform3D(Basis(Vector3.UP,a),Vector3(.498,.664,-.203))
            prop(pad,color,Vector3(0,.013,0),Vector3(.192,.024,.254))
            prop(pad,"paper",Vector3(0,.027,0),Vector3(.181,.005,.245))
            prop(pad,"rail",Vector3(-.085,.032,0),Vector3(.007,.005,.24))
            for line in 7:
                prop(pad,"band",Vector3(0,.031,.086-line*.019),Vector3(rng.randf_range(.07,.135),.001,.002))
            prop(pad,"sea",Vector3(.056,.038,-.014),Vector3(.01,.012,.162),-.32)
        if rng.randf()<.76:
            prop(f,color,Vector3(-.865,.73,.302),Vector3(.099,.139,.099),0,true)
            for k in 5:
                prop(f,colors[k],Vector3(-.899+k*.015,.787,.308+rng.randf_range(-.018,.018)),Vector3(.011,rng.randf_range(.148,.242),.011))
        if rng.randf()<.56:
            prop(f,"note",Vector3(-.55,.677,-.295),Vector3(.085,.03,.085),a)
        if rng.randf()<.6:
            prop(f,"glazing",Vector3(.86,.78,-.31),Vector3(.069,.233,.069),0,true)
            prop(f,"rail",Vector3(.86,.915,-.31),Vector3(.043,.043,.043),0,true)
        for k in 3:
            prop(f,"rail",Vector3(-.15+k*.04,.82,.39),Vector3(.008,.32,.01))
        if rng.randf()<.62:
            prop(f,"band",Vector3(-.29,.975,.354),Vector3(.016,.585,.019))
            prop(f,"rail",Vector3(-.29,1.31,.27),Vector3(.015,.016,.18))
            prop(f,"slot",Vector3(-.29,1.31,.179),Vector3(.089,.043,.037))
    # Acoustic timber slats, notice board and pinned schedules on the south wall.
    for j in 42:
        piece("oak",Vector3(3.2+j*.157,2.52,13.821),Vector3(.086,2.79,.065))
    piece("rail",Vector3(12.05,1.92,13.793),Vector3(3.75,1.67,.08))
    piece("oak",Vector3(12.05,1.92,13.74),Vector3(3.64,1.56,.04))
    for j in 10:
        var xx: float = 10.62+(j%5)*.7
        var yy: float = 1.59+floori(j/5.0)*.71
        piece("paper",Vector3(xx,yy,13.708),Vector3(.41,.534,.019))
        piece(colors[j%5],Vector3(xx,yy+.156,13.69),Vector3(.33,.073,.014))
        for k in 5:
            piece("band",Vector3(xx,yy+.062-k*.049,13.69),Vector3(.26,.008,.01))
        piece("coral",Vector3(xx,yy+.24,13.683),Vector3(.035,.035,.02))
    for j in 10:
        var a := TAU*j/10
        piece("paper",Vector3(-2.2+1.23*cos(a),.8,-11.55+.48*sin(a)),Vector3(.172,.009,.217))
        piece("sea",Vector3(-2.1+1.23*cos(a),.806,-11.55+.48*sin(a)),Vector3(.012,.012,.166))
    # Windows face a block of staggered facades below the office skyline.
    for j in 12:
        var side := j<6
        var x := -21.0-rng.randf_range(0,6) if side else -15.0+(j-6)*9.0
        var z := -20.0+j*9.0 if side else -30.0-rng.randf_range(0,6)
        var frame := Transform3D(Basis(Vector3.UP,PI/2 if side else 0.0),Vector3(x,0,z))
        var top := rng.randf_range(1,9)
        prop(frame,"brick" if j%2==0 else "zinc",Vector3(0,top-12,0),Vector3(8.7,24,7))
        prop(frame,"rail",Vector3(0,top,0),Vector3(8.85,.29,7.1))
        prop(frame,"band",Vector3(.7,top+.58,0),Vector3(2.45,1.12,2.1))
        for floor_id in 7:
            for col in 5:
                prop(frame,"glazing",Vector3(-3.23+col*1.6,top-1.6-3.15*floor_id,3.54),Vector3(1.24,1.93,.11))
