extends RefCounted

# Mouth baseline, half width, eye height, half eye spacing and eye radius
# in millimeters, measured on the undeformed meshes.
const LANDMARKS := {
    "Elle":[1458,37,1524,36,23],
    "Finn":[1471,59,1562,39,32],"Mara":[1386,46,1467,47,30],
    "Kit":[1367,37,1436,49,28],"Ravi":[1466,42,1527,31,20],
    "Boss":[1425,51,1502,37,22],"June":[1393,46,1475,44,26],
    "Milo":[1368,60,1450,42,24],"Leon":[1385,61,1460,40,19],
    "Nina":[1348,45,1429,43,27],"Otto":[1650,51,1735,34,25]
}
const MOUTHS := preload("res://lips.svg")
const MARKS := preload("res://speech_marks.svg")
var shader: ShaderMaterial
var marks := Sprite3D.new()
var rig: Skeleton3D
var joint: int
var actor: Node3D
var mood := 0
var timer := 0.
var talking := false
var beat := 0.
var last := -1
var blink := 2.

func setup(worker, material: ShaderMaterial) -> void:
    actor=worker
    shader=material
    var m: Array=LANDMARKS[worker.design]
    shader.set_shader_parameter("mouths",MOUTHS)
    shader.set_shader_parameter("face_size",Vector4(m[1],m[0]-m[2],m[3],m[4]))
    shader.set_shader_parameter("skin",Color("b8623d" if worker.design=="Ravi" else ("f39f6e" if worker.design=="Finn" else "ffac7b")))
    rig=worker.model.find_child("Skeleton3D",true,false)
    joint=rig.find_bone("Head")
    marks.texture=MARKS
    marks.hframes=3
    marks.pixel_size=.00074
    marks.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    marks.visibility_range_end=7.
    marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    marks.hide()
    worker.add_child(marks)
    timer=1.+worker.home%6*.61
    blink=.6+worker.home%9*.32

func update(dt:float,speaking:bool,listening:bool,stern:bool) -> void:
    timer-=dt
    blink-=dt
    if blink<-.14: blink=randf_range(2.1,5.8)
    if timer<=0:
        mood=([0,1,2,3,4] if mood==0 else [0]).pick_random()
        timer=randf_range(2.3,5.7) if mood==0 else (.86 if mood==2 else randf_range(1.4,2.9))
    var frame := 3 if stern else (4 if listening else mood)
    if speaking:
        if not talking: beat=0.
        frame=5+int(beat*8.)%5
        beat+=dt
        marks.frame=[0,0,1,0,2][frame-5]
        marks.scale=Vector3.ONE*(1.+.11*sin(beat*26.))
        var pivot := rig.to_global(rig.get_bone_global_pose(joint).origin)
        marks.global_position=pivot+actor.global_basis*Vector3(.229,.134,-.092)
    marks.visible=speaking
    talking=speaking
    var key := frame+10*int(blink<=0.)
    if key!=last:
        shader.set_shader_parameter("expression",frame)
        shader.set_shader_parameter("shut",blink<=0. or frame==1 or frame==9)
        last=key
