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
var pulse:=ShaderMaterial.new()
var hover:=ShaderMaterial.new()
var voices:Array[AudioStreamPlayer3D]=[]
var used:Dictionary={}

func setup(game,desks):
    q=game
    pool=desks.candidates
    pulse.shader=RADAR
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
        if wave>=7 and active.is_empty():item.need=2
        elif wave>=5 and (active.size()==1 or item.label in ["radio","phone","calculator","clock","speaker"]):item.need=1
        active.append(item)
        if active.size()==count:break
    assert(active.size()==count)
    q.stop_song()
    q.source.position=active[0].box.get_center()
    q.audio.emitters=positions()
    if not q.audio.start(true,q.resume_at):
        for i in active.size():
            var emitter:AudioStreamPlayer3D=q.source if i==0 else q.source.duplicate()
            if i>0:q.add_child(emitter)
            emitter.position=active[i].box.get_center()
            emitter.unit_size=1.8
            emitter.volume_db=-6.-linear_to_db(sqrt(float(count)))
            emitter.play(q.resume_at)
            voices.append(emitter)
    else:
        q.audio.update(q.get_viewport().get_camera_3d(),q.source.position)
    q.note("Round %d   ·   %d playing"%[wave,count])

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
    var i:=active.find(selected)
    if i<0:return
    var box:AABB=selected.box
    if selected.need==2:
        q.block(q,box.get_center(),box.size+Vector3.ONE*.009,Color("bd683b"))
        q.block(q,box.get_center(),Vector3(.015,box.size.y+.012,box.size.z+.012),q.GOLD)
    selected.marker.hide()
    selected.marker.queue_free()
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
        for v in voices:v.volume_db=-6.-linear_to_db(sqrt(float(voices.size())))
    active.erase(selected)
    selected={}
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
    if not q.owned[3] or active.is_empty() or cooldown>0 or q.shopping or q.dialogue or q.moving or q.finished:return
    scan=4.
    cooldown=12.
    q.note("Radar   ·   %d signals"%active.size())

func update(dt:float):
    if q.finished:scan=0.
    scan=maxf(0.,scan-dt)
    cooldown=maxf(0.,cooldown-dt)
    for item in active:
        var marker:MeshInstance3D=item.marker
        var aimed:bool=item==selected and q.focused=="device"
        marker.visible=scan>0 or aimed
        if marker.visible:marker.material_override=pulse if scan>0 else hover

func draw():
    if q.stage!=3 or q.finished:return
    q.write("Round %d/15   ·   %d left"%[wave,active.size()],Vector2(886,49),16,q.CREAM)
    if q.shopping or q.dialogue:return
    if not q.owned[3]:return
    q.card(Rect2(881,73,250,33),q.INK)
    q.write("Radar   ·   Right-click" if cooldown<=0 else ("Scanning…" if scan>0 else "Radar ready in %ds"%ceili(cooldown)),Vector2(898,96),16,q.MINT)
    if scan<=0:return
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    for item in active:
        var p:Vector3=item.box.get_center()
        var local:=cam.to_local(p)
        var pos:=cam.unproject_position(p) if local.z<-.001 else Vector2.ZERO
        if local.z>=-.001 or not Rect2(26,26,1100,596).has_point(pos):
            var dir:=Vector2(local.x,-local.y) if local.z<0 else Vector2(local.x,absf(local.z))
            pos=Vector2(576,324)+dir/maxf(.001,maxf(absf(dir.x)/542.,absf(dir.y)/287.))
        var radius:=12.+2.*sin(scan*8.)
        q.ui.draw_arc(pos,radius,0,TAU,32,q.INK,5,true)
        q.ui.draw_arc(pos,radius,0,TAU,32,q.GOLD,2.4,true)
