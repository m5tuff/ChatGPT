extends RefCounted

const HINGE := Vector3(0,-.097,-.072)
const TOP := Vector3(-.075,.114,-.196)
const VO = preload("res://dialogue.gd")
var RAVI = VO.clip("Ravi",12)
var JUNE = VO.clip("June",13)
var q
var ravi
var voice := AudioStreamPlayer.new()
var blur := ColorRect.new()
var fx := ShaderMaterial.new()
var lid := Node3D.new()
var mode := ""
var time := 0.
var start_view: Basis
var home_view: Basis
var rest_head: Quaternion
var first := true
var greeting := false
var bold := FontVariation.new()
var closed := false
var target: Vector3

func setup(game,layer):
    q=game
    ravi=q.staff.actors[7]
    q.add_child(voice)
    voice.volume_db=1.
    bold.base_font=ThemeDB.fallback_font
    bold.variation_embolden=.85
    fx.shader=preload("res://focus.gdshader")
    blur.material=fx
    blur.mouse_filter=Control.MOUSE_FILTER_IGNORE
    blur.hide()
    layer.add_child(blur)
    layer.move_child(blur,0)
    blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    split_lid(q.laptop)

# Preserve the original UVs, textures, keys and bevels. Partition the
# joined workstation asset at the back edge of the keyboard.
func split_lid(laptop:MeshInstance3D):
    var base := ArrayMesh.new()
    var cover := ArrayMesh.new()
    var original := laptop.mesh
    for s in original.get_surface_count():
        var a := original.surface_get_arrays(s)
        for channel in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1): a[channel]=null
        var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
        var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
        var groups := [PackedInt32Array(),PackedInt32Array()]
        for i in range(0,idx.size(),3):
            var p := (v[idx[i]]+v[idx[i+1]]+v[idx[i+2]])/3.
            var group := int(p.z<-.071 and p.y>-.102)
            groups[group].append_array(idx.slice(i,i+3))
        for k in 2:
            if groups[k].is_empty(): continue
            var mesh := cover if k else base
            a[Mesh.ARRAY_INDEX]=groups[k]
            mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
            mesh.surface_set_material(mesh.get_surface_count()-1,original.surface_get_material(s))
    laptop.mesh=base
    laptop.add_child(lid)
    lid.position=HINGE
    var shell := MeshInstance3D.new()
    lid.add_child(shell)
    shell.mesh=cover
    shell.position=-HINGE

func intro() -> bool:
    return q.stage==1 and not q.removing and q.playhead()<19.65 and not q.finished

func reserve(id:int) -> bool:
    return (id==7 and (q.stage<2 or mode=="look")) or (id==34 and first)

func begin(action:String):
    mode=action
    time=0.
    q.left_down=false
    q.held=0.
    start_view=q.seat.basis
    if mode=="look":
        home_view=ravi.basis
        rest_head=ravi.expression.rig.get_bone_pose_rotation(ravi.expression.joint)
    elif mode=="tap":
        target=q.hunt.touch_point()
        q.arms.show()
        q.hands[0].hide()
        tap(0.)

const VISIT=preload("res://visit_audio.gd")
var approach_time:=0.
var revisited:=false
var reminded:=false
var boss_due:=false
var boss_visit:=false
var phase:=""
var speaker:=0
var pointing:=0.
var clips:={}

func host_id()->int:
    return 28 if boss_visit else 34

func reminder_due()->bool:
    if reminded or revisited or q.seated or q.moving or greeting or q.finished or q.dialogue or q.shopping or q.warning_pending:return false
    return q.stage==3 and not q.awaiting_work and (q.hunt.wave==6 or (q.hunt.wave==5 and q.hunt.active.is_empty()))

func remind():
    reminded=true
    boss_visit=true
    greeting=true
    phase="arrival"
    q.player.velocity=Vector3.ZERO
    q.staff.actors[28].meet_at_player()
    q.begin_warning()

func stand():
    if not first:return
    first=false
    invite(false)

func invite(boss:bool):
    boss_visit=boss
    boss_due=false
    greeting=true
    phase="arrival"
    approach_time=0.
    q.warning_pending=true
    q.left_down=false
    q.held=0.
    q.player.velocity=Vector3.ZERO
    q.staff.actors[host_id()].dispatch()
    q.note("Axel is coming over…" if boss else "Carina is coming over…")

func finish_visit():
    greeting=false
    phase=""
    q.dialogue=false
    q.left_down=false
    q.held=0.
    pointing=0.
    boss_visit=false

func say(key:String):
    if not clips.has(key):
        var stream:=AudioStreamMP3.new()
        stream.data=Marshalls.base64_to_raw({"SHOP":VISIT.SHOP,"RETURN":VISIT.RETURN,"ANSWER":VISIT.ANSWER,"BYE":VISIT.BYE}[key])
        clips[key]=stream
    speaker=host_id()
    phase=key
    q.warning_elapsed=0.
    voice.stream=clips[key]
    voice.play()

func conversation(delta:float):
    q.turn_to_june(delta)
    var t:float=q.warning_elapsed
    match phase:
        "arrival":
            if t<.42:return
            if boss_visit:say("RETURN" if reminded else "SHOP")
            else:
                phase="warning"
                speaker=34
                voice.stream=JUNE
                voice.play()
        "warning":
            if t>.7+JUNE.get_length():
                phase="choice"
                q.pointer=Vector2(576,394)
        "ANSWER":
            pointing=smoothstep(8.7,9.42,t)*(1.-smoothstep(10.98,11.8,t))
            if t>voice.stream.get_length()+.65:finish_visit()
        "SHOP","RETURN":
            if t>voice.stream.get_length()+.15:
                phase="store"
                q.dialogue=false
                q.press_primary("boss")
        "BYE":
            pointing=smoothstep(2.4,3.12,t)*(1.-smoothstep(4.,4.7,t))
            if t>voice.stream.get_length()+.78:finish_visit()

func choose():
    for i in 2:
        if q.excuse_rect(i).has_point(q.pointer):
            if i==0:
                q.first_trip=true
                say("ANSWER")
            else:finish_visit()
            return

func draw_visit():
    var t:float=q.warning_elapsed
    match phase:
        "warning":line("We are very busy. You need to go back to work.",402,27)
        "choice":
            q.card(Rect2(237,350,678,166),q.INK)
            q.write("CARINA   /   SCRUM MASTER",Vector2(260,385),16,q.MINT)
            for i in 2:
                var rect:Rect2=q.excuse_rect(i)
                var over:=rect.has_point(q.pointer)
                q.card(rect,q.MINT if over else Color("254456"))
                q.write(["What is that sound?","Okay, I will."][i],rect.position+Vector2(14,27),18,q.INK if over else q.CREAM)
            q.ui.draw_circle(q.pointer,5,q.CREAM)
        "ANSWER":
            var words:="Sure, go ahead and turn it off."
            if t>=8.56:words="You can always come find me at my desk."
            elif t>=6.52:words="And if you need to step away again,"
            elif t>=4.8:words="We're really busy."
            elif t>=2.:words="Just come straight back to your desk afterwards, okay?"
            line(words,402,26)
        "RETURN":line("Hey, how’s it going?" if t<2.1 else "Can I get you anything else?",402,27)
        "SHOP":line("You're doing a good job." if t<2.1 else "Please let me know if you need something.",402,27)
        "BYE":line("If you need anything else, just come find me.",402,27)

func cut(delta:float):
    var before:=time
    time+=delta
    match mode:
        "look":
            var face:Vector3=ravi.position+Vector3.UP*1.215
            var view:=Basis.looking_at(face-q.EYE)
            var aim:Vector3=q.laptop.global_position
            var react:=smoothstep(5.,5.42,time)
            var gaze:Vector3=q.EYE.lerp(aim,react)-face
            var swivel:=Basis.looking_at(Vector3(gaze.x,0,gaze.z))
            ravi.basis=home_view.slerp(swivel,smoothstep(.55,1.24,time))
            ravi.chair.rotation.y=ravi.rotation.y+PI
            # Pitch just the head toward the sound, keeping his hips on the chair.
            var sk:Skeleton3D=ravi.expression.rig
            var head:int=ravi.expression.joint
            # Re-sample the sitting pose so the recoil never accumulates.
            ravi.animation.seek(0.,true)
            var jump:=smoothstep(.49,.74,time)*(1.-smoothstep(.79,1.43,time))
            jump+=smoothstep(5.,5.18,time)*(1.-smoothstep(5.23,5.87,time))
            var ask:=smoothstep(1.24,1.64,time)*(1.-smoothstep(2.07,2.77,time))
            var chest:=sk.find_bone("Chest")
            sk.set_bone_pose_rotation(chest,sk.get_bone_pose_rotation(chest)*Quaternion(Vector3.RIGHT,-.16*jump+.045*ask))
            ravi.rest_arms(smoothstep(.12,.62,time),jump,ask)
            var nod:=.29*react-.13*jump+.06*ask*sin(10.*time)
            sk.set_bone_pose_rotation(head,rest_head*Quaternion(Vector3.RIGHT,nod)*Quaternion(Vector3.BACK,.145*ask-.075*jump))
            q.seat.basis=start_view.slerp(view,smoothstep(0.,1.02,time)).slerp(Basis.looking_at(aim-q.EYE),smoothstep(5.42,6.32,time))
            q.seat.fov=75.-39.*smoothstep(.15,1.22,time)+39.*smoothstep(5.33,6.32,time)
            if before<1.38 and time>=1.38:
                speaker=7
                voice.stream=RAVI
                voice.play()
            if time>=5. and q.laptop_pending:
                q.laptop_pending=false
                q.transfer(true,aim)
            if time>=6.35:
                mode=""
                var final_head:=sk.get_bone_pose_rotation(head)
                var recover:=func(progress:float):
                    ravi.animation.seek(0.,true)
                    ravi.rest_arms(1.-smoothstep(.38,1.,progress))
                    sk.set_bone_pose_rotation(head,final_head.slerp(rest_head,progress))
                var t:Tween=q.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
                t.tween_method(recover,0.,1.,.86)
                t.tween_property(ravi,"rotation:y",lerp_angle(ravi.rotation.y,ravi.heading,1.),.86)
                t.tween_property(ravi.chair,"rotation:y",lerp_angle(ravi.chair.rotation.y,ravi.heading+PI,1.),.86)
        "close":
            shut(time)
        "tap":
            tap(time)

func shut(t:float):
    var reach:=smoothstep(0.,.48,t)*(1.-smoothstep(.9,1.38,t))
    var fold:=smoothstep(.46,.93,t)
    lid.rotation.x=2.1*fold
    var rim:=lid.to_global(TOP-HINGE)
    var eye:Vector3=q.EYE.lerp(q.laptop.global_position+Vector3(-.32,.43,-.41),reach)
    q.seat.position=eye
    q.seat.basis=start_view.slerp(Basis.looking_at(q.laptop.global_position-eye),reach)
    var basis:=Basis(Vector3.UP,.53)*Basis(Vector3.RIGHT,PI/2+.24*fold)*Basis(Vector3.UP,PI)
    var pose:Transform3D=q.work_wrist(0).interpolate_with(Transform3D(basis,rim-basis.y*.125+Vector3.UP*.027),reach)
    pose.origin.y+=.105*sin(PI*reach)
    q.hands[0].pose(pose,eye,Basis(Vector3.UP,PI+.53))
    if t>=.93 and not closed:
        closed=true
        q.mute_laptop()
    if t>=1.38:
        q.work_pose(1.)
        mode=""

func tap(t:float):
    var cam:Camera3D=q.player.get_node("Eyes")
    var heading:Basis=q.player.global_basis
    var eye:=cam.global_position
    var reach:=smoothstep(0.,.205,t)*(1.-smoothstep(.235,.45,t))
    var direction:Vector3=(target-eye).normalized()
    var right:=direction.cross(Vector3.UP).normalized()
    if right.length_squared()<.1: right=heading.x
    var wrist:=Basis(-right,direction,-right.cross(direction))
    var origin:=eye+cam.global_basis*Vector3(.28,-.45,-.19)
    var pos:=origin.lerp(target-direction*.16,reach)
    pos.y+=sin(PI*reach)*.135
    q.hands[1].pose(Transform3D(wrist,pos),eye,heading)
    if t>=.205 and not closed_tap:
        closed_tap=true
        q.silence()
    if t>=.45:
        q.hands[0].show()
        q.arms.hide()
        mode=""
        closed_tap=false
var closed_tap:=false

func update_blur():
    var full:bool=intro() and q.playhead()>=2.28 and q.playhead()<6.40
    var laptop:bool=q.stage==2 and q.playing(true) and not closed
    blur.visible=(full or laptop) and not q.finished
    if not blur.visible:return
    fx.set_shader_parameter("full",full)
    fx.set_shader_parameter("strength",1.)
    if full:return
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    var box:=Rect2(cam.unproject_position(q.laptop.global_position),Vector2.ZERO)
    for x in [-.204,.204]:
        for yz in [Vector2(-.11,.20),Vector2(-.11,-.072),Vector2(.115,-.196)]:
            var p:Vector3=q.laptop.to_global(Vector3(x,yz.x,yz.y))
            if cam.is_position_behind(p):
                blur.hide()
                return
            box=box.expand(cam.unproject_position(p))
    fx.set_shader_parameter("center",box.get_center()/blur.size)
    fx.set_shader_parameter("radius",box.size*.51/blur.size)
    fx.set_shader_parameter("strength",smoothstep(5.52,6.32,time) if mode=="look" else 1.)

func line(words:String,y:float,size:int,heavy:=false,gold:=false):
    var font:Font=bold if heavy else ThemeDB.fallback_font
    var w:=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    var p:=Vector2((q.ui.size.x-w)*.5,y+(font.get_ascent(size)-font.get_descent(size))*.5)
    q.ui.draw_string_outline(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,10,Color.BLACK)
    q.ui.draw_string(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,q.GOLD if gold else Color.WHITE)

func titles():
    var t:float=q.playhead()
    if t>=2.28 and t<3.78: line("LADIES AND GENTLEMEN,",324,54,true)
    elif t>=3.78 and t<6.4:
        line("I HAVE AN IMPORTANT",294,49,true)
        line("CORPORATE UPDATE.",354,49,true)
    elif t>=10.08 and t<19.65:
        var zoom:=lerpf(.85,1.30,(t-10.08)/9.57)
        q.ui.draw_set_transform(Vector2(576,324)*(1.-zoom),0.,Vector2.ONE*zoom)
        line("THE PREP TEAM",281,78,true,true)
        line("IS LOOKING FOR YOU!",371,50,true)
        q.ui.draw_set_transform(Vector2.ZERO)

func carina(cue:int):
    speaker=34
    voice.stream=VO.clip("June",cue)
    voice.play()
