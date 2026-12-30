extends RefCounted

const WAVES:=[1,1,2,3,5,7,9,11,13,16,19,22,25,28,30]
var wave:=0
var active:Array[Dictionary]=[]
var selected:Dictionary={}
var pool:Dictionary
var q
var thermal:=preload("res://thermal_viewer.gd").new()
const SECOND_LOCATIONS:=[21,26,23,31,45,-3,-4]
var footprint:=MeshInstance3D.new()
var center:=Vector3.ZERO
var area_targets:Array[Dictionary]=[]
var on_surface:=false
var ray_exclusions:Array[RID]=[]
var direct:=false
var clock:=0.
var hover:=ShaderMaterial.new()
var voices:Array[AudioStreamPlayer3D]=[]
var used:Dictionary={}

func setup(game,desks):
    q=game
    ray_exclusions.append(q.player.get_rid())
    for npc in q.people:ray_exclusions.append(npc.collider.get_parent().get_rid())
    var disc:=CylinderMesh.new()
    disc.top_radius=1.
    disc.bottom_radius=1.
    disc.height=.012
    disc.radial_segments=96
    var material:=ShaderMaterial.new()
    material.shader=preload("res://mute_zone.gdshader")
    footprint.mesh=disc
    footprint.material_override=material
    footprint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    footprint.name="MutingArea"
    footprint.hide()
    q.add_child(footprint)
    pool=desks.candidates
    q.player.get_node("Eyes").add_child(thermal)
    thermal.build()
    hover.shader=preload("res://outline.gdshader")
    print("Workstation layout entries ",desks.total)

func start_wave():
    wave+=1
    var desks:=pool.keys()
    desks.shuffle()
    if wave==1:desks=[-1]
    if wave==2:desks=desks.filter(func(id):return id in SECOND_LOCATIONS)
    var count:int=WAVES[wave-1]
    # Give the can collection a turn even on a short playthrough.
    if wave==4:
        desks.erase(44)
        desks.push_front(44)
    # Give each desk one turn. Later rounds often add nearby companions,
    # leaving a mix of small clusters and isolated sources.
    for id in desks:
        var options:Array=pool[id].filter(func(p):return not used.has(p.pose.origin))
        if wave<=4:options=options.filter(func(p):return p.size_class!="small" and p.exposed)
        if options.is_empty():continue
        var first:Dictionary=options.pick_random()
        activate(first)
        if wave>=5 and id>=0 and active.size()<count and randf()<.72:
            var neighbors:=options.filter(func(p):
                var distance:float=p.box.get_center().distance_to(first.box.get_center())
                return distance>.11 and distance<.95 and p.exposed)
            neighbors.shuffle()
            var extra:=2 if randf()<.42 else 1
            for other in neighbors:
                if used.has(other.pose.origin):continue
                if active.any(func(p):return p.box.grow(.015).intersects(other.box)):continue
                activate(other)
                extra-=1
                if extra==0 or active.size()==count:break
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
            emitter.volume_db=-60.
            emitter.play(q.resume_at)
            voices.append(emitter)
        mix_voices(q.get_viewport().get_camera_3d())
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
    direct=not hit.is_empty()
    if q.levels[4]>0:
        on_surface=false
        area_targets.clear()
        var ray:=PhysicsRayQueryParameters3D.create(origin,end,1,ray_exclusions)
        var result:=camera.get_world_3d().direct_space_state.intersect_ray(ray)
        if not result.is_empty() and result.normal.y>.65:
            center=result.position
            if result.collider.name==&"tall_table":
                var table_plane:=Plane(Vector3.UP,result.collider.position.y+.336)
                var surface=table_plane.intersects_segment(origin,end)
                if surface!=null:center=surface
            on_surface=true
        # A steep or side-on view may miss the supporting plane entirely.
        if not hit.is_empty() and (not on_surface or not inside(hit.box.get_center(),center,.55)):
            center=hit.box.get_center()
            center.y=hit.box.position.y
            on_surface=true
        if on_surface:
            var radius:float=q.RADII[q.levels[4]]
            footprint.scale=Vector3(radius,1.,radius)
            footprint.global_position=center+Vector3.UP*.012
            for item in active:
                if inside(item.box.get_center(),center,radius):area_targets.append(item)
        if hit.is_empty() and not area_targets.is_empty():hit=area_targets[0]
    if selected!=hit and (q.levels[4]==0 or hit.is_empty() or selected not in area_targets):
        q.held=0.
    selected=hit
    return not selected.is_empty()

# The ring is the cross-section of a vertical cylinder spanning all shelves.
func inside(point:Vector3,axis:Vector3,radius:float)->bool:
    return Vector2(point.x-axis.x,point.z-axis.z).length_squared()<=radius*radius

func touch_point()->Vector3:
    if q.levels[4]>0:return center
    return selected.box.get_center()+Vector3.UP*selected.box.size.y*.48

func equipped()->bool:
    return not selected.is_empty()

func mute():
    if not equipped() or q.finished:return
    if q.levels[4]==0:
        if q.near(selected.box.get_center()):remove_source(selected)
        return
    var hits:=area_targets.size()
    for item in area_targets:remove_source(item)
    area_targets.clear()
    on_surface=false
    footprint.hide()
    if hits>1 and not q.finished:q.note("%d muted   ·   +%d SP"%[hits,3*hits])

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
    if q.cleared==2:q.opening.boss_due=true
    if active.is_empty():
        thermal.raised=false
        if wave==WAVES.size():q.end_shift("Silence achieved. All 15 rounds cleared.")
        else:
            q.require_work()
            q.note("+3 SP   ·   Round %d cleared"%wave)
    else:q.note("+3 SP   ·   %d still playing"%active.size())

func ping():
    if available() and q.owned[2]:
        thermal.toggle()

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

func update(dt:float):
    clock+=dt
    footprint.visible=on_surface and available() and not active.is_empty() and q.focused in ["","device"] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
    if footprint.visible:footprint.material_override.set_shader_parameter("strength",q.held if q.focused=="device" else 0.)
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    mix_voices(cam)
    if q.owned[2]:thermal.tick(dt,available(),positions())
    for item in active:
        var marker:MeshInstance3D=item.marker
        marker.visible=(item==selected or item in area_targets) and q.focused=="device" and not thermal.visible
        if marker.visible:marker.material_override=hover

func waves(cam:Camera3D,p:Vector3):
    if cam.is_position_behind(p) or cam.global_position.distance_to(p)>q.RANGES[q.levels[3]]:return
    var pos:=cam.unproject_position(p)
    for i in 3:
        var t:=fmod(clock*1.1+i/3.,1.)
        for angle in [0.,PI]:
            q.ui.draw_arc(pos,16.+32.*t,angle-.59,angle+.59,14,Color(.02,.09,.13,.8*(1.-t)),5.,true)
            q.ui.draw_arc(pos,16.+32.*t,angle-.59,angle+.59,14,Color(.51,1.,.89,1.-t),2.6,true)

func draw():
    if q.finished or q.shopping or q.dialogue:return
    var cam:Camera3D=q.get_viewport().get_camera_3d()
    if q.stage==2 and q.playing(true) and q.opening.mode=="":waves(cam,q.laptop.global_position)
    if q.stage!=3:return
    q.write("Round %d/15   ·   %d left"%[wave,active.size()],Vector2(839,49),16,q.CREAM)
    if not available():return
    if not thermal.visible:
        for item in active:waves(cam,item.box.get_center())
    if thermal.visible:return
    if q.owned[2]:
        q.card(Rect2(881,73,250,33),q.INK)
        q.write("RMB   ·   Thermal   %d%%"%floori(thermal.battery*20.),Vector2(898,96),16,q.MINT)

func activate(source:Dictionary):
    var item:=source.duplicate()
    used[item.pose.origin]=true
    var marker:=MeshInstance3D.new()
    marker.mesh=item.mesh
    marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    marker.hide()
    q.add_child(marker)
    marker.global_transform=item.pose
    item.marker=marker
    active.append(item)
