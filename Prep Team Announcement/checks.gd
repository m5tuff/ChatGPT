extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    seed(7633)
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    await physics_frame
    var p: CharacterBody3D = scene.player
    if scene.solids < 200 or not scene.door:
        fail("Missing office meshes")
        return
    for i in 30:
        scene.walk(Vector3.ZERO, 1.0/60)
    if not p.is_on_floor() or absf(p.position.y) > 0.02:
        fail("Invalid spawn")
        return
    p.position = Vector3(2.2, 0.01, -3.91)
    for i in 60:
        scene.walk(Vector3.LEFT, 1.0/60)
    if p.position.x < 1.78 or p.position.x > 1.92:
        fail("Desk collision %s" % p.position)
        return
    for point in [Vector3(2.2,0.01,0), Vector3(11.25,0.23,0)]:
        p.position = point
        for i in 10:
            scene.walk(Vector3.ZERO, 1.0/60)
        for i in 34:
            scene.walk(Vector3.RIGHT, 1.0/60)
        if p.position.x < point.x + 1.55 or absf(p.position.y - point.y - 0.21) > 0.025:
            fail("Step up %s" % p.position)
            return
        for i in 34:
            scene.walk(Vector3.LEFT, 1.0/60)
        if absf(p.position.y - point.y) > 0.025:
            fail("Step down %s" % p.position)
            return
    var q = scene.get_node("Quest")
    if not check_chairs(scene):
        fail("Chair blocking")
        return
    var colleague=q.staff.actors[1]
    var saved:Vector3=colleague.position
    var saved_chair:Vector3=colleague.chair.position
    q.seated=false
    colleague.position=Vector3(2.2,0,0)
    colleague.chair.position=saved_chair
    p.position=Vector3(2.2,.01,.8)
    var pushed:=false
    for i in 36:
        scene.walk(Vector3.FORWARD,1./60)
        colleague._physics_process(1./60)
        if colleague.give.length()>.081:
            fail("Excessive nudge")
            return
        pushed=pushed or colleague.give.length()>.015
    if not pushed or p.position.z>-.7 or colleague.give.length()>.01:
        fail("NPC passage or recovery %s %s %s"%[pushed,p.position,colleague.give])
        return
    colleague.position=saved
    colleague.chair.position=saved_chair
    q.seated=true
    print("NPC contact, passage and recovery checked")
    var seats:={21:"Elle",7:"Ravi",11:"Lucy",28:"Axel",32:"Adrian",34:"Carina"}
    for id in seats:
        if q.staff.actors[id].name!=seats[id]:
            fail("Incorrect assigned colleague")
            return
    if q.staff.actors.has(6) or q.laptop.global_position.x<=q.EYE.x or q.opening.ravi.home!=7:
        fail("Desk 06 orientation or opening cast")
        return
    if not check_captions(q):
        fail("Song captions")
        return
    for npc in q.people:
        if npc.talk_audio.max_distance!=1. or npc.talk_audio.playing:
            fail("Ambient conversation range or opening chatter")
            return
    if not check_visits(q):
        fail("Worker visit cycle")
        return
    print("Player yielding and roaming managers checked")
    if q.focus()!="pick4":
        fail("Initial task aim")
        return
    q.stage = 1
    q.phones.play(3.)
    q.opening.update_blur()
    if not q.opening.intro() or q.focus()!="" or not q.opening.blur.visible:
        fail("Opening announcement")
        return
    q.phones.stop()
    for at in [3.78,5.9,6.41,12.]:
        q.resume_at=at
        q.opening.update_blur()
        if q.opening.blur.visible!=(at<6.4):
            fail("Announcement blur timing")
            return
    q.resume_at=20.
    q.left_down = true
    q.update_hold("headphones",1.0)
    q.update_hold("",0.1)
    if q.held != 0 or q.removing:
        fail("Interrupted hold")
        return
    q.left_down = false
    if not check_prototypes(q):
        fail("Studio task or timer")
        return
    for i in 24:q.complete_task()
    if q.finished:
        fail("Fast clicks bypassed work timer")
        return
    for i in 24:
        q.studio.activity=5.
        q.studio.tick(5.,true)
    q.complete_task()
    if not q.finished or q.cleared!=0 or not q.seated or not q.result.begins_with("Work complete"):
        fail("Work-only route")
        return
    q.finished = false
    q.work = 3
    q.studio.active_time=0.
    q.studio.reset()
    if not check_warning(q):
        fail("Overtime failure")
        return
    q.finished = false
    q.pressure = 0.0
    q.warned=false
    q.used_excuses.clear()
    q.stage = 1
    if not check_headset(q):
        fail("Headset placement and desk persistence")
        return
    q.seat.look_at(q.laptop.global_position)
    if not q.laptop.is_visible_in_tree() or not q.aimed_device(q.laptop.global_position,q.LAPTOP_SIZE) or scene.get_node("Office/desk_006").visible:
        fail("Player workstation or laptop targeting")
        return
    print("Laptop position ",q.laptop.global_position)
    q.seat.look_at(q.SCREEN)
    print("Headset placed and retained through standing, walking and sitting")
    q.opening.cut(1.6)
    var face:Vector3=q.opening.ravi.position+Vector3.UP*1.215
    if -q.seat.global_basis.z.dot(q.EYE.direction_to(face))<.99:
        fail("Camera missed desk 07")
        return
    q.opening.cut(3.3)
    if q.source.playing:
        fail("Laptop started before the end of the gap")
        return
    q.opening.cut(.2)
    if not q.source.playing or q.laptop_pending:
        fail("Laptop music did not start")
        return
    q.opening.cut(1.3)
    q.opening.update_blur()
    if not q.opening.blur.visible or q.focus()!="laptop":
        fail("Laptop framing")
        return
    q.left_down=true
    q.update_hold(q.focus(),4.9)
    if q.opening.mode!="":
        fail("Laptop muted early")
        return
    q.update_hold(q.focus(),.11)
    q.opening.cut(.66)
    if not q.source.playing or q.opening.lid.rotation.x<=0:
        fail("Hinge motion before mute")
        return
    q.opening.cut(.8)
    q.opening.update_blur()
    if q.laptop.mesh.get_surface_count()!=2 or q.opening.lid.get_child(0).mesh.get_surface_count()!=3:
        fail("Laptop base or display geometry missing")
        return
    if not q.opening.closed or q.opening.blur.visible:
        fail("Closed lid")
        return
    if not check_stand(q):
        fail("First stand")
        return
    if q.remaining<5 or q.remaining>10 or q.source.playing:
        fail("Laptop mute did not give a quiet gap")
        return
    q.tick_audio(30.)
    if not q.awaiting_work or q.stage!=2:
        fail("Laptop work gate")
        return
    file_task(q)
    q.tick_audio(10.1)
    if q.stage!=3 or not q.source.playing:
        fail("Office hunt did not start")
        return
    q.points = 0
    q.seated = false
    p.position = q.manager(0)
    if q.phones.stream.loop_offset != 22.0 or q.phones.stream.get_length()<216:
        fail("Opening music or repeat cue")
        return
    q.press_primary("scrum")
    q.update_hold("scrum",4.9)
    if q.seconds>0 or q.held<.97:
        fail("Scrum approved early")
        return
    q.update_hold("",.2)
    q.update_hold("scrum",.1)
    if q.seconds>0 or q.held>.021:
        fail("Interrupted Scrum request")
        return
    q.update_hold("scrum",4.9)
    if q.seconds != 75 or q.hunt.active.size()!=1:
        fail("Time request or source count")
        return
    q.press_primary("boss")
    if not q.shopping or q.left_down:
        fail("Immediate shop opening")
        return
    q.pointer = Vector2(500,130)
    q.press_primary(q.shop_focus())
    if not q.shopping or q.owned[0] or q.points!=0:
        fail("Shop affordability")
        return
    q.pointer = Vector2(500,590)
    q.press_primary(q.shop_focus())
    if q.shopping or q.left_down:
        fail("Immediate close")
        return
    var hunt=q.hunt
    var total:=0
    var spent:=86
    var seen:={}
    var eyes:Camera3D=p.get_node("Eyes")
    for wave in range(1,16):
        if wave>1:
            if q.remaining<5 or q.remaining>10 or q.source.playing:
                fail("Round gap")
                return
            q.tick_audio(60.)
            if not q.awaiting_work or hunt.wave!=wave-1:
                fail("Round advanced without work")
                return
            q.seated=true
            q.tick_audio(60.)
            if not q.awaiting_work or hunt.wave!=wave-1:
                fail("Sitting alone started a wave")
                return
            file_task(q)
            if q.awaiting_work:
                fail("Task click failed to resume")
                return
            q.seated=false
            q.tick_audio(q.remaining-.1)
            if q.source.playing:
                fail("Next wave early")
                return
            q.tick_audio(.2)
        var count:int=hunt.WAVES[wave-1]
        if hunt.active.size()!=count or hunt.wave!=wave or hunt.voices.size()!=count:
            fail("Wave size %d"%wave)
            return
        if wave==6:
            if not check_reminder(q):
                fail("Wave 6 reminder")
                return
        if wave in [8,9]:
            var index:int={8:0,9:2}[wave]
            q.press_primary("boss")
            q.pointer=Vector2(350,130+index*82)
            q.press_primary(q.shop_focus())
            var balance:int=q.points
            q.press_primary(q.shop_focus())
            if not q.owned[index] or q.points!=balance:
                fail("Equipment purchase %d"%index)
                return
            q.press_primary("close")
        hunt.ping()
        hunt.update(.1)
        var desks:={}
        for obj in hunt.active:
            if seen.has(obj.pose.origin) or (wave<=4 and desks.has(obj.desk)) or obj.marker.visible or hunt.thermal.visible!=q.owned[2]:
                fail("Repeated location or radar visibility")
                return
            if wave==1 and (obj.desk!=-1 or obj.label!="radio" or absf(obj.box.position.y-1.8355)>.005):
                fail("First device not on shelf 014")
                return
            if wave<=4 and (obj.size_class=="small" or not obj.exposed):
                fail("Small early device")
                return
            desks[obj.desk]=true
            seen[obj.pose.origin]=true
        if wave>=5 and desks.size()<2:
            fail("Wave concentrated on one desk")
            return
        if wave==4 and not desks.has(44):
            fail("Missing can")
            return
        if q.owned[2]:
            var viewer=hunt.thermal
            hunt.update(1.9)
            if viewer.leds.size()!=5 or not viewer.raised or not is_equal_approx(viewer.battery,3.):
                fail("Five-second thermal battery")
                return
            hunt.ping()
            hunt.update(.3)
            hunt.update(1.6)
            if viewer.visible or not is_equal_approx(viewer.battery,4.):
                fail("Thermal stow and partial charge")
                return
            hunt.ping()
            hunt.update(3.99)
            if not viewer.raised:
                fail("Partial charge lost")
                return
            hunt.update(.02)
            if viewer.raised or viewer.screen.visible or viewer.battery>0.:
                fail("Thermal battery overrun")
                return
            hunt.update(.3)
            hunt.update(8.)
            if viewer.battery!=5. or viewer.visible:
                fail("Thermal recharge")
                return
        if wave in [10,11,13,15]:
            var before:int=q.points
            q.press_primary("boss")
            for idx in ([1,3,4] if wave<15 else [3,4]):
                q.pointer=Vector2(350,130+idx*82)
                q.press_primary(q.shop_focus())
            q.press_primary("close")
            spent+=before-q.points
            if q.levels[3]!=[10,11,13,15].find(wave)+1 or q.levels[1]!=mini(wave-9,3) or q.levels[4]!=[10,11,13,15].find(wave)+1:
                fail("Upgrade levels")
                return
        if wave==2 and hunt.active[0].desk not in hunt.SECOND_LOCATIONS:
            fail("Second source outside designated area")
            return
        var clicks:=0
        while not hunt.active.is_empty():
            var item:Dictionary=hunt.active.pick_random()
            var center:Vector3=item.box.get_center()
            p.position=Vector3(center.x+.5,center.y-.7,center.z+.6)
            eyes.look_at(center)
            if q.focus()!="device" or hunt.selected!=item or item.marker.visible:
                fail("Aim on "+item.label)
                return
            var targets:int=hunt.area_targets.size() if q.levels[4]>0 else 1
            if targets<1 or (q.levels[4]>0 and not is_equal_approx(hunt.footprint.scale.x,q.RADII[q.levels[4]])):
                fail("Muting preview")
                return
            clicks+=1
            q.press_primary("device")
            var hold_time:float=[5.,3.,1.,0.][q.levels[1]]
            if hold_time>0:
                q.update_hold("device",hold_time-.1)
                if q.opening.mode!="":
                    fail("Muted early")
                    return
                q.update_hold("device",.11)
                q.opening.cut(.16)
                if q.cleared!=total or not q.arms.visible:
                    fail("Mute before touch")
                    return
                q.opening.cut(.31)
            total+=targets
            if q.cleared!=total or q.arms.visible or hunt.voices.size()!=hunt.active.size():
                fail("Mute %d"%total)
                return
            for j in hunt.active.size():
                if not hunt.voices[j].playing or hunt.voices[j].position!=hunt.active[j].box.get_center():
                    fail("Wrong emitter removed")
                    return
        if wave==15 and clicks>=count:
            fail("No multi-device clicks")
            return
        if wave==2:
            if not check_axel(q):
                fail("Axel shop visit")
                return
    if not q.finished or not q.result.begins_with("Silence achieved") or spent!=368 or q.points!=total*3-spent:
        fail("Silence route")
        return
    print("15 waves, ",total," distinct sources, independent mutes, radar, cylindrical muting, economy and both wins checked")
    if not q.headset.visible or q.headset.position != q.REST:
        fail("Headset disappeared before the end of the shift")
        return
    q.opening.voice.stop()
    await create_timer(.36).timeout
    if not check_dialogue(q):
        fail("NPC voice coverage")
        return
    print("Office checks passed")
    quit()

func fail(reason: String) -> void:
    push_error(reason)
    quit(1)

func check_captions(q) -> bool:
    var previous := 0.0
    var cues := preload("res://song_captions.gd")
    for cue in cues.CUES:
        if cue[0]<previous or cue[1]<=cue[0] or cue[1]>q.phones.stream.get_length():
            return false
        if "[" in cue[2] or "]" in cue[2] or cues.at(cue[0])!=cue[2]:
            return false
        if ThemeDB.fallback_font.get_string_size(cue[2],HORIZONTAL_ALIGNMENT_LEFT,-1,23).x>1100:
            return false
        previous = cue[1]
    if not q.current_lyric().is_empty() or not cues.at(22.0).is_empty():
        return false
    if not cues.at(214.).begins_with("There's no") or not cues.at(24.).begins_with("We've got"):
        return false
    print(cues.CUES.size()," song cues, instrumental breaks and loop point checked")
    return true

func check_visits(q) -> bool:
    var plans = q.get_node("../IndustrialCeiling/Workstations").plans
    var desks_node=q.get_node("../IndustrialCeiling/Workstations")
    if desks_node.candidates[44].size()<40:return false
    if desks_node.candidates[-2].size()!=7:return false
    for id in q.hunt.SECOND_LOCATIONS:
        if not desks_node.candidates[id].any(func(p):return p.size_class!="small" and p.exposed):return false
    for rank in range(1,5):
        var radius:float=q.RADII[rank]
        if radius<=q.RADII[rank-1]:return false
        if not q.hunt.inside(Vector3(radius-.01,1.8,0),Vector3.ZERO,radius):return false
        if q.hunt.inside(Vector3(radius+.01,0,0),Vector3.ZERO,radius):return false
    for item in desks_node.candidates[-2]:
        if absf(item.box.position.y-1.352)>.002:return false
    for key in ["Screenprojectdesk","Screenmailbox","OffScreenmailbox"]:
        var size:Vector3=desks_node.parts[key].get_aabb().size
        if absf(size.x/size.y-21./9.)>.001:return false
    var player_screen=q.laptop.get_parent().get_node("Screenprojectdesk")
    if player_screen.mesh!=desks_node.parts.Screenprojectdesk:return false
    print("21:9 panel dimensions checked for player and all desk variants")
    var right=q.portrait_display
    if right.position.x<=0 or right.glass.mesh!=desks_node.parts.SideScreenmailbox:return false
    if absf(right.pivot.rotation_degrees.z-90.)>.01 or right.glass.material_override==null:return false
    var panel:AABB=right.pivot.transform*right.glass.transform*right.glass.mesh.get_aabb()
    if panel.position.y<.03 or absf(panel.size.x/panel.size.y-9./16.)>.001:return false
    print("Desk 06 fixed right portrait display checked")
    if absf(player_screen.global_position.x-q.SCREEN.x)>.001:return false
    for key in ["SideScreenmailbox","SideScreenprojectdesk","SideOffScreenmailbox"]:
        var bounds:Vector3=desks_node.parts[key].get_aabb().size
        if absf(bounds.x/bounds.y-16./9.)>.001:return false
    var left_count:=0
    var right_count:=1 # Desk 06
    var by_size:={}
    for pool in desks_node.candidates.values():
        for item in pool:
            by_size[item.size_class]=1+by_size.get(item.size_class,0)
    print("Sound source sizes ",by_size)
    if by_size.size()!=3:return false
    if plans.size()!=50 or q.people.size()!=25 or q.staff.actors.size()!=25: return false
    var seen := {}
    var tablets := 0
    var shirts := {}
    for id in plans:
        var layout: Array = plans[id]
        var signature := str(layout)
        if seen.has(signature): return false
        seen[signature] = true
        var props := layout.map(func(item):return item[0])
        if props.count("Display")!=1:return false
        var powered: bool = q.staff.actors.has(id)
        var off := props.count("OffScreenmailbox")+props.count("OffCanvas0")
        if off!=(0 if powered else props.count("Display")+props.count("PenMount")): return false
        var side_screens=props.filter(func(n):return n.begins_with("SideScreen") or n=="SideOffScreenmailbox")
        if side_screens.size()!=props.count("SideDisplay"):return false
        if "SideDisplay" in props:
            if "PenMount" in props or id==0 or side_screens.size()!=1:return false
            if ("SideOffScreenmailbox" in props)==powered:return false
            var stand:Transform3D=layout[props.find("SideDisplay")][1]
            if stand!=layout[props.find(side_screens[0])][1]:return false
            if stand.basis.z.x*stand.origin.x>=0:return false
            if stand.origin.x<0:left_count+=1
            else:right_count+=1
        if id==44 and props.filter(func(n):return n.begins_with("Buzz")).size()<60:return false
        if "PenMount" in props:
            if props.count("Display")!=1 or not props.any(func(n):return n.begins_with("Canvas") or n=="OffCanvas0"): return false
            tablets += 1
    print("Side panels left ",left_count," right ",right_count," tablets ",tablets)
    if left_count!=17 or right_count!=18 or tablets!=8:return false
    var counts := {}
    var mobile := 0
    for worker in q.people:
        var id: int = worker.home
        var model = worker.find_child("Worker_body_low*" if worker.design=="Finn" else "Uniform",true,false)
        if not model or not model.material_override or not model.skin: return false
        if not (model.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR): return false
        if not model.material_override.get_shader_parameter("uniform_map") or not model.material_override.get_shader_parameter("detail"):return false
        var color = model.material_override.get_shader_parameter("dye")
        var signature = str(worker.design,color)
        if shirts.has(signature): return false
        shirts[signature] = true
        counts[worker.design] = counts.get(worker.design,0)+1
        if worker.mobile: mobile += 1
        elif worker.design in ["Otto","Kit","Ravi","Boss","June","Elle"]: return false
        var rig: Skeleton3D = worker.find_child("Skeleton3D",true,false)
        if not rig or rig.get_bone_count()<18 or worker.animation.current_animation_length<8.: return false
        var face = worker.expression
        if face.joint<0 or face.marks.visible: return false
        for frame in 5:
            face.update(.125,true,false,false)
            if not face.marks.visible or face.shader.get_shader_parameter("expression")!=5+frame: return false
        face.update(.01,false,true,false)
        if face.marks.visible or face.shader.get_shader_parameter("expression")!=4: return false
        var hand := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Fingers.R")).origin)
        var err := hand.distance_to(worker.base*Vector3(.36,.71,.16))
        if err>.115:
            print("Hand off mouse ",id,hand)
            return false
    if mobile!=15 or counts.size()!=11 or q.people[0].design!="June" or q.people[1].design!="Boss": return false
    for unique in ["Kit","Ravi","Otto","June","Boss","Elle"]:
        if counts.get(unique)!=1:return false
    if tablets!=8 or shirts.size()!=25: return false
    print("50 unique desks, eight mounted pen displays and 25 dressed rigs with five speech frames and speaker-only accents")
    var world = q.get_world_3d().direct_space_state
    var sampled := {}
    for worker in q.people:
        var probe := PhysicsShapeQueryParameters3D.new()
        probe.shape = CapsuleShape3D.new()
        probe.shape.height=1.46
        probe.shape.radius=.24
        probe.exclude=[worker.collider.get_parent().get_rid(),q.player.get_rid()]
        for other in q.people:
            if other==worker: continue
            var path = q.staff.route(worker,other)
            if path.is_empty():
                print("Missing route ",worker.home," -> ",other.home)
                return false
            for point in path:
                if sampled.has(point): continue
                sampled[point] = true
                probe.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*1.)
                if not world.intersect_shape(probe,1).is_empty():
                    print("Blocked route ",point,world.intersect_shape(probe,1)[0].collider.name)
                    return false
    for worker in q.people:
        worker.remaining=0
        worker.advance(.03)
        if not worker.mobile:
            worker.advance(600.)
            if worker.state!=worker.State.WORK or q.staff.book(worker) or worker.position!=worker.seat: return false
            continue
        if worker.state!=worker.State.LEAVE or q.staff.VO.voice_for(worker.partner.design)==q.staff.VO.voice_for(worker.design): return false
        var heard := {}
        var yielded := false
        var spawn: Vector3 = q.player.position
        var aimed := false
        for tick in 2400:
            worker.advance(.06)
            if worker.state==worker.State.WALK and not yielded:
                var before: Vector3 = worker.position
                q.seated=false
                var direction: Vector3 = before.direction_to(worker.waypoints[0])
                q.player.position=before+direction*.48
                worker.advance(.03)
                if worker.position!=before: return false
                q.player.position=spawn
                q.seated=true
                yielded=true
            if worker.home in [28,34] and worker.state==worker.State.TALK and not aimed:
                q.seated=false
                var eyes: Camera3D = q.player.get_node("Eyes")
                var previous := eyes.rotation
                q.player.position=worker.position+Vector3.RIGHT*.93
                eyes.look_at(worker.position+Vector3.UP)
                if q.focus()!=("boss" if worker.home==28 else "scrum"): return false
                eyes.rotation=previous
                q.seated=true
                q.player.position=spawn
                aimed=true
            if worker.speech.visible: heard[worker.speech.text]=true
            if worker.state==worker.State.WORK: break
        if not yielded or heard.size()!=2 or worker.state!=worker.State.WORK: return false
        if not worker.position.is_equal_approx(worker.seat) or worker.speech.visible: return false
    print("600 directed routes, ",sampled.size()," waypoints, 15 return visits and 10 fixed workers checked")
    return q.staff.occupied.is_empty() and q.staff.reservations.is_empty()

func check_headset(q) -> bool:
    if q.headset.visible or q.hands.size() != 2:
        return false
    for wrist in q.hands:
        var arm: MeshInstance3D = wrist.find_child("Player arm*",true,false)
        if not arm or not arm.skin or arm.skin.get_bind_count() != 19:
            return false
    q.seat.rotation.y += PI/2
    q.left_down = true
    q.update_hold(q.focus(),2.1)
    if not q.removing:
        return false
    var removal: Tween = get_processed_tweens().back()
    removal.custom_step(1.45)
    if not q.headset.visible or not q.arms.visible or q.headset.position.y < .9:
        return false
    removal.custom_step(1.3)
    var placed: Transform3D = q.headset.global_transform
    if q.stage != 2 or not q.laptop_pending or (q.remaining < 5 or q.remaining > 10) or placed.origin != q.REST:
        return false
    var ray := PhysicsRayQueryParameters3D.create(placed.origin,placed.origin+Vector3.DOWN*.1)
    var hit := root.world_3d.direct_space_state.intersect_ray(ray)
    if hit.is_empty() or hit.collider.name != &"desk_006" or absf(hit.position.y+.048-placed.origin.y) > .002:
        return false
    return q.opening.mode=="look"

func check_stand(q) -> bool:
    var placed:Transform3D=q.headset.global_transform
    q.move_seat(false)
    get_processed_tweens().back().custom_step(1)
    if q.seated or q.arms.visible or not q.headset.visible:
        return false
    var june=q.people[0]
    for i in 800:
        june.advance(.04)
        if q.dialogue:break
    if not q.dialogue or not q.opening.greeting:return false
    q.opening.conversation(.5)
    if q.opening.voice.stream!=q.opening.JUNE:return false
    q.opening.conversation(4.)
    if q.opening.phase!="choice":return false
    q.pointer=q.excuse_rect(0).get_center()
    q.opening.choose()
    if not q.first_trip:return false
    q.opening.conversation(10.)
    june.advance(.04)
    if q.opening.pointing<.95:return false
    q.opening.conversation(3.)
    if q.dialogue or q.opening.first or q.warned or q.used_excuses.size():return false
    for i in 800:
        june.advance(.04)
        if june.state==june.State.WORK:break
    if june.state!=june.State.WORK:return false
    q.opening.invite(false)
    for i in 800:
        june.advance(.04)
        if q.dialogue:break
    q.opening.conversation(.5)
    q.opening.conversation(4.)
    q.pointer=q.excuse_rect(1).get_center()
    q.opening.choose()
    if q.dialogue or q.opening.greeting or q.opening.phase!="":return false
    for i in 800:
        june.advance(.04)
        if june.state==june.State.WORK:break
    if june.state!=june.State.WORK:return false
    print("Intro, Ravi, laptop hinge, both Carina choices, pointing and return checked")
    q.player.position += Vector3.RIGHT * 3
    q.player.rotation.y += 1
    if not q.headset.global_transform.is_equal_approx(placed):
        return false
    q.player.position = q.HOME+Vector3(0,-.99,-.96)
    q.move_seat(true)
    get_processed_tweens().back().custom_step(1)
    q.seat.look_at(q.SCREEN)
    if q.first_trip:return false
    return q.seated and q.arms.visible and q.headset.visible and q.headset.global_transform.is_equal_approx(placed)

func check_warning(q) -> bool:
    var june = q.people[0]
    var spawn: Vector3=q.player.position
    q.seated=true
    q.pressure=12
    q.seconds=5
    q.tick_clock(900.)
    if q.pressure!=12 or q.seconds!=5: return false
    q.seated=false
    q.player.position=q.HOME+Vector3(0,-.99,-.96)
    q.tick_clock(5.)
    if q.seconds!=0 or q.pressure!=12: return false
    for attempt in 4:
        q.tick_clock(25)
        if not q.warning_pending or q.pressure!=50:return false
        for step in 1600:
            june.advance(.04)
            if q.dialogue:break
        if not q.dialogue:
            print("Carina stalled ",june.position," ",june.state," ",june.waypoints.size())
            return false
        q.turn_to_june(3.)
        var eyes: Camera3D=q.player.get_node("Eyes")
        if -eyes.global_basis.z.dot(eyes.global_position.direction_to(june.position+Vector3.UP*1.43))<.99: return false
        if attempt in [1,2]:
            q.answer_warning(0)
            if not q.dialogue: return false
        q.answer_warning(attempt%3)
        if q.dialogue: return false
        if attempt<3:
            if q.pressure!=0 or q.seconds!=20: return false
            q.tick_clock(20)
        elif q.pressure!=50 or q.seconds!=0: return false
        for step in 1600:
            june.advance(.04)
            if june.state==june.State.WORK:break
        if june.state!=june.State.WORK:return false
    q.tick_clock(26.)
    q.player.position=spawn
    q.seated=true
    print("Seat pause, four intercepts, three distinct excuses, refusal and return checked")
    return q.finished and q.result.begins_with("Fired")



func file_task(q):
    var st=q.studio
    for index in st.order:
        var pixel:Vector2=st.dot_pos(index)
        q.seat.look_at(st.panels[0].to_global(Vector3(pixel.x-470,201-pixel.y,0)*.001))
        q.press_primary(q.focus())

func aim_click(q,index:int,at:Vector2):
    var offset:Vector2=at-q.studio.canvases[index].size*.5
    q.seat.look_at(q.studio.panels[index].to_global(Vector3(offset.x,-offset.y,0)*.001))
    q.press_primary(q.focus())

func check_prototypes(q)->bool:
    var st=q.studio
    for i in 5:
        var old:int=q.work
        aim_click(q,2,Vector2(94+i*188,31))
        if st.mode!=i or q.work!=old:return false
        match i:
            0:file_task(q)
            1:
                for j in st.target:aim_click(q,0,Vector2(311,203))
                aim_click(q,0,Vector2(710,212))
            2:aim_click(q,0,Vector2(142+218*st.target,180))
            3:
                for n in st.flipped.duplicate():aim_click(q,0,st.tile(n).get_center())
            4:aim_click(q,1,st.lane(st.target).get_center())
        if q.work!=old+1:return false
    st.tick(10.,true)
    if st.active_time!=5.:return false
    st.tick(10.,false)
    if st.active_time!=5.:return false
    aim_click(q,2,Vector2(94,31))
    q.seat.look_at(q.SCREEN)
    st.active_time=0.
    print("Five selectors, both screens, task credits and idle pause checked")
    return true

func check_chairs(scene)->bool:
    var count:=0
    for chair in scene.get_node("Office").get_children():
        if not str(chair.name).begins_with("Task_chair"):continue
        count+=1
        var body=chair.get_node(str(chair.name))
        var own:bool=chair.name==&"Task_chair_desk_006"
        if body.collision_layer!=(2 if own else 1):return false
        if body.get_node("Shape").shape.height<.9:return false
    if count!=51:return false
    var player=scene.player
    var chair_pos:Vector3=scene.get_node("Office/Task_chair_desk_002").global_position
    player.position=chair_pos+Vector3(0,.01,-1.03)
    for i in 32:scene.walk(Vector3.BACK,1./60)
    if player.position.z>chair_pos.z-.54 or player.position.y>.03:return false
    print("Chair passage blocked, desk 06 query-only")
    return true

func check_dialogue(q) -> bool:
    var vo=preload("res://dialogue.gd")
    var count:int=q.opening.clips.size()
    var pairs:=0
    var longest:=0.
    for design in vo.TAKES:
        for id in vo.TAKES[design]:
            count+=1
            if vo.TEXT[id].is_empty() or vo.clip(design,id).get_length()<.25: return false
    for a in q.people:
        for b in q.people:
            if vo.voice_for(a.design)==vo.voice_for(b.design):continue
            var order=vo.exchange(a.design,b.design)
            var one=b if order[0] else a
            var two=a if order[0] else b
            var t:float=.52+vo.clip(one.design,order[1]).get_length()/one.pitch+.54+vo.clip(two.design,order[2]).get_length()/two.pitch+.78
            if t>20. or order[1]+3!=order[2]:return false
            longest=maxf(t,longest)
            pairs+=1
    print(count," voice clips, ",pairs," eligible pairings, longest visit dialogue ",longest," seconds")
    return count<=50 and pairs==540

func check_axel(q)->bool:
    if not q.opening.boss_due:return false
    var boss=q.people[1]
    q.player.position=q.HOME+Vector3(0,-.99,-.96)
    q._process(.03)
    for i in 1200:
        boss.advance(.04)
        if q.dialogue:break
    if not q.dialogue or not q.opening.boss_visit:return false
    q.opening.conversation(.5)
    if q.opening.phase!="SHOP":return false
    q.opening.conversation(5.5)
    if not q.shopping or q.dialogue:return false
    q.press_primary("close")
    if q.opening.phase!="BYE" or not q.dialogue:return false
    q.opening.conversation(5.)
    for i in 1200:
        boss.advance(.04)
        if boss.state==boss.State.WORK:break
    print("Axel greeting, automatic shop, farewell and return checked")
    return not q.opening.greeting and not q.shopping and not q.dialogue and boss.state==boss.State.WORK

func check_reminder(q)->bool:
    q.opening.revisited=true
    if q.opening.reminder_due():return false
    q.opening.revisited=false
    if not q.opening.reminder_due():return false
    var boss=q.people[1]
    q.player.position=q.HOME+Vector3(0,-.99,-.96)
    q.opening.remind()
    if not q.dialogue or boss.state!=boss.State.WARN or boss.position.distance_to(q.player.position)>2.:return false
    q.opening.conversation(.5)
    if q.opening.phase!="RETURN":return false
    q.opening.conversation(4.6)
    if not q.shopping:return false
    q.press_primary("close")
    q.opening.conversation(3.5)
    boss.advance(.04)
    if q.opening.pointing<.98:return false
    q.opening.conversation(2.)
    for i in 1200:
        boss.advance(.04)
        if boss.state==boss.State.WORK:break
    print("Wave six cut, re-visit suppression, shop and pointing checked")
    return not q.opening.reminder_due() and boss.state==boss.State.WORK
