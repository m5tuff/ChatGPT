extends RefCounted

const WAVES:=[1,1,2,3,5,7,9,11,13,16,19,22,25,28,30]
const RADAR:=preload("res://radar.gdshader")
var wave:=0
var active:Array[Dictionary]=[]
var selected:Dictionary={}
var pool:Dictionary
var q
var scan:=0.
var cooldown:=0.
var heat:=ShaderMaterial.new()
var thermal:=ColorRect.new()
var armed:=false
var recharge:=0.
var clock:=0.
var hover:=ShaderMaterial.new()
var voices:Array[AudioStreamPlayer3D]=[]
var used:Dictionary={}

func setup(game,desks):
    q=game
    pool=desks.candidates
    heat.shader=RADAR
    thermal.material=heat
    thermal.mouse_filter=Control.MOUSE_FILTER_IGNORE
    thermal.hide()
    var layer=q.ui.get_parent()
    layer.add_child(thermal)
    layer.move_child(thermal,q.ui.get_index())
    thermal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hover.shader=preload("res://outline.gdshader")
    print("Workstation layout entries ",desks.total)

func start_wave():
    wave+=1
    var desks:=pool.keys()
    desks.shuffle()
    if wave==1:desks=[-1]
    var count:int=WAVES[wave-1]
    # Give the can collection a turn even on a short playthrough.
    if wave==4:
        desks.erase(44)
        desks.push_front(44)
    # One physical item per desk in each wave. Use fresh items before repeats.
    for id in desks:
        var options:Array=pool[id].filter(func(p):return not used.has(p.pose.origin))
        if wave<=4:options=options.filter(func(p):return p.size_class!="small" and p.exposed)
        if options.is_empty():continue
        var item:Dictionary=options.pick_random().duplicate()
        used[item.pose.origin]=true
        var marker:=MeshInstance3D.new()
        marker.mesh=item.mesh
        marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        marker.hide()
        q.add_child(marker)
        marker.global_transform=item.pose
        item.marker=marker
        item.need=-1
        if wave>=5 and (active.size()==1 or item.label in ["radio","phone","calculator","clock","speaker"]):item.need=1
        active.append(item)
        if active.size()==count:break
    assert(active.size()==count)
    ensure_affordable()
    q.stop_song()
    q.source.position=active[0].box.get_center()
    q.audio.emitters=positions()
    if not q.audio.start(true,q.resume_at):
        for i in active.size():
            var emitter:AudioStreamPlayer3D=q.source if i==0 else q.source.duplicate()
            if i>0:q.add_child(emitter)
            emitter.position=active[i].box.get_center()
            emitter.volume_db=-60.
            emitter.play(q.resume_at)
            voices.append(emitter)
        mix_voices(q.get_viewport().get_camera_3d())
    else:
        q.audio.update(q.get_viewport().get_camera_3d(),q.source.position)
    q.note("Round %d   ·   %d playing"%[wave,count])

# Leave enough hand-mutable devices to earn the screwdriver even if
# the player spends their balance on a different upgrade mid-round.
func ensure_affordable():
    if wave<5 or q.owned[1]:return
    var funds:int=q.points
    for item in active:
        if item.need<0:funds+=3
    for item in active:
        if funds>=q.COSTS[1][0]:break
        if item.need>=0:
            item.need=-1
            funds+=3

func positions()->Array[Vector3]:
    var out:Array[Vector3]=[]
    for item in active:out.append(item.box.get_center())
    return out

func stop():
    for v in voices:
        v.stop()
        if v!=q.source:v.queue_free()
    voices.clear()
    q.audio.emitters.clear()

func closest()->Vector3:
    var dist:=INF
    var result:=Vector3.ZERO
    for item in active:
        var p:Vector3=item.box.get_center()
        var d:float=p.distance_squared_to(q.player.position)
        if d<dist:
            result=p
            dist=d
    return result

func aim()->bool:
    var camera:Camera3D=q.player.get_node("Eyes")
    var origin:=camera.global_position
    var end:=origin-camera.global_basis.z*2.7
    var best:=INF
    var hit:Dictionary={}
    for item in active:
        var box:AABB=item.box
        if not q.near(box.get_center()):continue
        var pt=box.grow(.021).intersects_segment(origin,end)
        if pt!=null and origin.distance_squared_to(pt)<best:
            best=origin.distance_squared_to(pt)
            hit=item
    if selected!=hit:
        q.held=0.
        selected=hit
    return not selected.is_empty()

func equipped()->bool:
    return not selected.is_empty() and (selected.need<0 or q.owned[selected.need])

func mute():
    if not equipped() or q.finished or not q.near(selected.box.get_center()):return
    remove_source(selected)

func remove_source(item:Dictionary):
    var i:=active.find(item)
    if i<0:return
    item.marker.hide()
    item.marker.queue_free()
    if active.size()==1:
        q.stop_song()
    elif q.audio.active:
        q.audio.mixer.removeAt(i)
        q.audio.emitters.remove_at(i)
    else:
        # Keep the first player as the master playback clock, even when
        # muting the item it originally belonged to.
        if i==0:
            q.source.position=voices[1].position
            i=1
        voices[i].stop()
        voices[i].queue_free()
        voices.remove_at(i)
    active.erase(item)
    if selected==item:selected={}
    q.points+=3
    q.cleared+=1
    if active.is_empty():
        scan=0.
        if wave==WAVES.size():q.end_shift("Silence achieved. All 15 rounds cleared.")
        else:
            q.remaining=q.quiet_gap()
            q.note("+3 SP   ·   Round %d cleared"%wave)
    else:q.note("+3 SP   ·   %d still playing"%active.size())

func ping():
    if not available() or not q.owned[3] or active.is_empty() or cooldown>0:return
    scan=4.
    cooldown=12.
    q.note("Radar   ·   %d signals"%active.size())

func mix_voices(cam:Camera3D):
    if voices.is_empty():return
    var gains:=PackedFloat32Array()
    var total:=0.
    for voice in voices:
        var gain:float=q.audio.gain_at(cam.global_position.distance_to(voice.global_position))
        gains.append(gain)
        total+=gain
    for i in voices.size():
        voices[i].volume_db=linear_to_db(.57*gains[i]*q.audio.duck/maxf(1.,total))

func available()->bool:
    return q.stage==3 and not (q.finished or q.seated or q.moving or q.dialogue or q.shopping or q.opening.greeting or q.opening.mode!="")

func can_fire()->bool:
    return armed and q.owned[5] and available()

func fire_hint()->String:
    if recharge>0:return "Recharge %.1fs   ·   Scroll for hand"%recharge
    if not selected.is_empty() and not equipped():return "Needs screwdriver   ·   Scroll for hand"
    return "Click to pulse   ·   Scroll for hand"

func fire():
    if not can_fire() or recharge>0:return
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    var level:int=q.levels[5]
    var cutoff:=cos(deg_to_rad(q.CONE[level]))
    var hits:=0
    recharge=4.
    for item in active.duplicate():
        if item.need>=0 and not q.owned[item.need]:continue
        var offset:Vector3=item.box.get_center()-cam.global_position
        if offset.length()<=q.REACH[level] and -cam.global_basis.z.dot(offset.normalized())>=cutoff:
            remove_source(item)
            hits+=1
    if active.is_empty() and not q.finished:q.note("Round %d cleared   ·   +%d SP"%[wave,3*hits])
    elif not active.is_empty():q.note("Pulse   ·   %d muted   ·   +%d SP"%[hits,3*hits])

func update(dt:float):
    if q.finished:scan=0.
    clock+=dt
    recharge=maxf(0.,recharge-dt)
    scan=maxf(0.,scan-dt)
    cooldown=maxf(0.,cooldown-dt)
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    mix_voices(cam)
    thermal.visible=scan>0 and available()
    var spots:=PackedVector4Array()
    if thermal.visible:spots.resize(30)
    var n:=0
    for item in active:
        var marker:MeshInstance3D=item.marker
        marker.visible=item==selected and q.focused=="device" and not thermal.visible
        if marker.visible:marker.material_override=hover
        if thermal.visible:
            var p:Vector3=item.box.get_center()
            if cam.is_position_behind(p):continue
            var uv:Vector2=cam.unproject_position(p)/q.ui.size
            var radius:=.066+.42/(1.+cam.global_position.distance_to(p))
            spots[n]=Vector4(uv.x,uv.y,radius,0.)
            n+=1
    if thermal.visible:
        heat.set_shader_parameter("sources",spots)
        heat.set_shader_parameter("count",n)

func waves(cam:Camera3D,p:Vector3):
    if cam.is_position_behind(p) or cam.global_position.distance_to(p)>q.RANGES[q.levels[4]]:return
    var pos:=cam.unproject_position(p)
    for i in 3:
        var t:=fmod(clock*1.1+i/3.,1.)
        for angle in [0.,PI]:
            q.ui.draw_arc(pos,16.+32.*t,angle-.59,angle+.59,14,Color(.02,.09,.13,.8*(1.-t)),5.,true)
            q.ui.draw_arc(pos,16.+32.*t,angle-.59,angle+.59,14,Color(.51,1.,.89,1.-t),2.6,true)

func draw_gun():
    var ui:Control=q.ui
    var kick:=maxf(0.,1.-(4.-recharge)*4.)
    var tip:=Vector2(805,486)+Vector2(18,30)*kick
    var end:=Vector2(1030,676)
    var glow:Color=q.MINT if recharge<=0 else q.GOLD
    ui.draw_line(tip,end,q.INK,105,true)
    ui.draw_line(tip,end,Color("667b8c"),86,true)
    for i in 5:
        var at:=tip.lerp(end,i*.073)
        ui.draw_circle(at,54.+i*2.,q.INK,true,-1,true)
        ui.draw_circle(at,50.+i*2.,glow if i<q.levels[5] else Color("506174"),true,-1,true)
    ui.draw_line(tip.lerp(end,.32),end,q.INK,125,true)
    ui.draw_line(tip.lerp(end,.32),end,Color("405261"),108,true)
    ui.draw_line(tip.lerp(end,.39),tip.lerp(end,.8),q.INK,41,true)
    ui.draw_line(tip.lerp(end,.39),tip.lerp(end,.39+.41*(1.-recharge/4.)),glow,12,true)
    if kick>0:
        ui.draw_line(tip,Vector2(576,324),Color(.5,1.,.94,kick),9*kick,true)
        ui.draw_arc(Vector2(576,324),15+330*(1.-kick),0,TAU,92,Color(.5,1.,.94,kick),8.,true)

func draw():
    if q.finished or q.shopping or q.dialogue:return
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    if q.stage==2 and q.playing(true) and q.opening.mode=="":waves(cam,q.laptop.global_position)
    if q.stage!=3:return
    q.write("Round %d/15   ·   %d left"%[wave,active.size()],Vector2(839,49),16,q.CREAM)
    if not available():return
    for item in active:waves(cam,item.box.get_center())
    if can_fire():draw_gun()
    if q.owned[3]:
        q.card(Rect2(881,73,250,33),q.INK)
        q.write("Radar   ·   Right-click" if cooldown<=0 else ("Scanning…" if scan>0 else "Radar ready in %ds"%ceili(cooldown)),Vector2(898,96),16,q.MINT)
