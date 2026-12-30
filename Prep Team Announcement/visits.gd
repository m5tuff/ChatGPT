extends Node3D

# The character faces local -Z. Distances are in metres.
var expression := preload("res://expressions.gd").new()
var design: String
var mobile: bool
const SPEED := 1.08
const VO = preload("res://dialogue.gd")
var talk_audio := AudioStreamPlayer3D.new()
var host_first := false
var turn_index := -1
var next_turn := .52
var end_time := 20.
var line_end := 0.
var host_speaks := false
var pitch := 1.
enum State { WORK, LEAVE, WALK, TALK, RETURN, SIT, SEEK, WARN }
var state := State.WORK
var remaining := 0.
var elapsed := 0.0
var stride := 0.0
var home: int
var row: int
var lane: int
var staff
var guest: Node3D
var last_host := -1
var base: Transform3D
var chair: Node3D
var seat: Vector3
var turn_point: Vector3
var exit_point: Vector3
var heading: float
var side: float
var host_side: float
var path: Array[Vector3] = []
var next_sample := 0.
var role := Label3D.new()
var waypoints: Array[Vector3] = []
var partner: Node3D
var original_yaw: float
var lines: Array
var speech := Label3D.new()
var animation: AnimationPlayer
var model: Node3D
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
@onready var quest = get_parent()


func _ready() -> void:
    model = staff.CAST[design].instantiate()
    add_child(model)
    staff.dress(self,model)
    remaining = randf_range(12,104)
    if home==32: remaining=8
    if home==11: remaining=15
    if home==7: remaining=30
    if home==34: remaining=22
    if home==28: remaining=43
    heading = base.basis.get_euler().y
    seat = base * Vector3(.04,0,.65)
    turn_point = base * Vector3(.04,0,1.015)
    add_child(role)
    if home in [34,28]:
        role.text = "CARINA · SCRUM MASTER" if home==34 else "AXEL · BOSS"
        role.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        role.font_size = 30
        role.pixel_size = .0017
        role.outline_size = 9
        role.visibility_range_end = 6.
        role.modulate = Color("7ffff3" if home==34 else "ffc390")
    model.rotation.y = PI # glTF export faces +Z, route headings use -Z.
    animation = model.get_node("AnimationPlayer")
    animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    animation.play("Animation")
    # Sample the rig's working, rising, walking and conversation poses manually.
    animation.seek(0, true)
    var body := CharacterBody3D.new()
    add_child(body)
    # Keep query hits and world collision, but never pin the player in a doorway.
    quest.player.add_collision_exception_with(body)
    body.add_collision_exception_with(quest.player)
    capsule.radius = .232
    collider.shape = capsule
    body.add_child(collider)
    add_child(talk_audio)
    talk_audio.unit_size=1.6
    talk_audio.max_distance=1.0
    talk_audio.volume_db=-3.
    talk_audio.max_db=0.
    pitch=VO.PITCH.get(home,1.)
    speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech.font_size = 34
    speech.outline_size = 10
    speech.pixel_size = .00135
    speech.visibility_range_end = 1.15
    speech.hide()
    quest.add_child.call_deferred(speech)
    chair.scale.y = .87
    side = 1.
    pose_at_chair(0)

func pose_at_chair(time: float) -> void:
    # Roll clear of the cutout before swivelling toward the aisle.
    chair.position = seat.lerp(turn_point, smoothstep(0, .66, time))
    rotation.y = heading - side*PI/2 * smoothstep(.49, 1.19, time)
    chair.rotation.y = PI + rotation.y
    var rise := smoothstep(1.2, 2.55, time)
    # Adjust seated reach for each build and release the offset when standing.
    var reach := Vector3.ZERO
    if design=="Leon": reach = Vector3(0,-.055,-.065)
    elif design!="Finn": reach = Vector3(0,-.028,-.028)
    model.position = reach * (1.-rise)
    position = chair.position.lerp(exit_point, rise)
    capsule.height = lerpf(1.46, 1.76, rise)
    collider.position.y = capsule.height / 2
    role.position.y = capsule.height+.15
    animation.seek(2 + clampf(time - 1.2, 0, 1.35), true)
    if time>.2 and time<1.6:
        rest_arms(smoothstep(.2,.62,time)*(1.-smoothstep(1.16,1.6,time)))

func change(next: State) -> void:
    elapsed = 0
    state = next

func begin_visit(other,route: Array[Vector3]) -> void:
    partner = other
    last_host = other.home
    original_yaw = partner.rotation.y
    path = route
    exit_point = path.front()
    side = signf((base.affine_inverse()*exit_point).x)
    host_side = signf((other.base.affine_inverse()*path.back()).x)
    waypoints.assign(path.slice(1))
    var pair := VO.exchange(design,other.design)
    host_first=pair[0]
    lines=[pair[1],pair[2]]
    turn_index=-1
    next_turn=.52
    end_time=20.
    line_end=0.
    change(State.LEAVE)

func blocked(point: Vector3) -> bool:
    if quest.seated:
        return false
    var p: Vector3 = quest.player.position
    p.y = position.y
    return point.distance_to(p) < .57 and point.distance_to(p) < position.distance_to(p)

func face(point: Vector3, delta: float) -> void:
    var offset := point - position
    rotation.y = rotate_toward(rotation.y, atan2(-offset.x, -offset.z), delta * 5)

func travel(delta: float) -> void:
    var goal := waypoints[0]
    var step := position.move_toward(goal, (1.95 if on_call else SPEED) * delta)
    if home in [28,34] and not quest.seated and quest.near(position):
        face(quest.player.position,delta)
    else:face(goal, delta)
    if blocked(step):
        animation.seek(3.5, true)
        return
    stride = fmod(stride + position.distance_to(step) / SPEED, 1.0)
    animation.seek(4 + stride, true)
    position = step
    if position.is_equal_approx(goal):
        waypoints.pop_front()
        if waypoints.is_empty() and state!=State.SEEK:
            change(State.TALK if state == State.WALK else State.SIT)

# Swing bones in character space, retaining each rig's own twist and lengths.
func aim_limb(joint:String,child:String,direction:Vector3,weight:float):
    var rig:Skeleton3D=expression.rig
    var i:=rig.find_bone(joint)
    var j:=rig.find_bone(child)
    if i<0 or j<0:return
    var parent:=rig.get_bone_parent(i)
    var old_axis:=rig.get_bone_global_pose(j).origin-rig.get_bone_global_pose(i).origin
    var desired:=rig.global_basis.inverse()*global_basis*direction
    var parent_space:=rig.get_bone_global_pose(parent).basis.inverse()
    var swing:=Quaternion((parent_space*old_axis).normalized(),(parent_space*desired).normalized())
    rig.set_bone_pose_rotation(i,Quaternion.IDENTITY.slerp(swing,weight)*rig.get_bone_pose_rotation(i))

func rest_arms(weight:float,startle:=0.,gesture:=0.):
    for suffix in [".L",".R"]:
        var sign_x:float=-1. if suffix==".L" else 1.
        var lift:float=gesture if suffix==".R" else 0.
        aim_limb("UpperArm"+suffix,"Forearm"+suffix,Vector3(sign_x*(.22+.24*startle),-1.,-.08-.16*lift),weight)
        aim_limb("Forearm"+suffix,"Palm"+suffix,Vector3(-sign_x*.46,-.47+.35*startle+.89*lift,-1.),weight)
        aim_limb("Palm"+suffix,"Fingers"+suffix,Vector3(-sign_x*.36,-.22+.38*lift,-1.),weight)

func conversation(delta: float) -> void:
    face(partner.position, delta)
    if elapsed>=next_turn and turn_index<1:
        turn_index+=1
        host_speaks=host_first != (turn_index==1)
        var actor=partner if host_speaks else self
        var cue:int=lines[turn_index]
        talk_audio.pitch_scale=actor.pitch
        talk_audio.stream=VO.clip(actor.design,cue)
        talk_audio.global_position=actor.global_position+Vector3.UP*(1.22 if host_speaks else 1.53)
        talk_audio.play()
        speech.text=VO.TEXT[cue]
        speech.modulate=Color("ffe6a1") if host_speaks else Color.WHITE
        speech.position=actor.position+Vector3.UP*(1.85 if host_speaks else 2.13)
        line_end=elapsed+talk_audio.stream.get_length()/actor.pitch
        next_turn=line_end+randf_range(.32,.54)
        if turn_index==1: end_time=minf(20.,line_end+.78)
    speech.visible=elapsed<line_end
    var turn := -host_side*1.96 * (1.0 - smoothstep(end_time-.64,end_time,elapsed))
    partner.rotation.y = rotate_toward(partner.rotation.y, original_yaw + turn, delta * 3.2)
    partner.chair.rotation.y = partner.rotation.y + PI
    animation.seek(6 + fmod(elapsed, 2) if speech.visible and not host_speaks else 3.5, true)
    if elapsed >= end_time:
        talk_audio.stop()
        speech.hide()
        partner.rotation.y = original_yaw
        partner.chair.rotation.y = original_yaw + PI
        partner.guest = null
        path.reverse()
        waypoints.assign(path.slice(1))
        change(State.RETURN)

var give := Vector3.ZERO
var chair_give := Vector3.ZERO

func _physics_process(delta: float) -> void:
    # Preserve the route and chair anchors. Only the displayed pose yields.
    position -= give
    chair.position -= chair_give
    simulate(delta)
    if home in [28,34] and not quest.seated and quest.near(position) and not quest.opening.greeting:
        if state==State.TALK or (state==State.WORK and guest):
            face(quest.player.position,delta*2.)
            if state==State.WORK:chair.rotation.y=rotation.y+PI
        if state in [State.WALK,State.RETURN,State.TALK,State.LEAVE,State.SIT] and settling==0.:
            var rig:Skeleton3D=expression.rig
            var head:int=expression.joint
            var eye:Vector3=quest.player.get_node("Eyes").global_position
            var local:=global_basis.inverse()*(eye-rig.to_global(rig.get_bone_global_pose(head).origin))
            var yaw:=clampf(atan2(-local.x,-local.z),-1.12,1.12)
            var tilt:=clampf(atan2(local.y,Vector2(local.x,local.z).length()),-.25,.35)
            rig.set_bone_pose_rotation(head,rig.get_bone_pose_rotation(head)*Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,-tilt))
    yield_space(delta)

func yield_space(delta:float) -> void:
    var away:Vector3 = position - quest.player.position
    away.y = 0
    var sitting := state == State.WORK
    var target := Vector3.ZERO
    if not quest.seated and away.length()<.53:
        var dir:=away.normalized()
        if sitting:
            var lateral:=base.basis.x
            dir=dir*.65+lateral*dir.dot(lateral)*.35
        target=dir*(.045 if sitting else .075)*(1.-smoothstep(.22,.53,away.length()))
    give=give.lerp(target,1.-exp(-delta*15.))
    if give.length()<.0001:give=Vector3.ZERO
    if not give.is_zero_approx():
        var body := collider.get_parent() as CharacterBody3D
        var hit := KinematicCollision3D.new()
        if body.test_move(body.global_transform.translated(Vector3.UP*.025),give,hit):
            give = hit.get_travel()
    chair_give = give if sitting else Vector3.ZERO
    position += give
    chair.position += chair_give

var settling:=0.
var rejoin:=0.
var walk_pose:Array[Transform3D]=[]

# Keep the original route and animation clock while turning to the player.
func address_player(delta:float,answering:bool):
    var rig:Skeleton3D=expression.rig
    if settling==0.:
        rejoin=0.
        walk_pose.clear()
        for i in rig.get_bone_count():walk_pose.append(rig.get_bone_pose(i))
    settling+=delta
    var blend:=smoothstep(0.,.26,settling)
    face(quest.player.position,delta)
    animation.seek(6.+fmod(settling,2.) if answering else 3.5,true)
    rest_arms(.82 if not answering else .22)
    if blend<1.:
        for i in rig.get_bone_count():
            rig.set_bone_pose(i,walk_pose[i].interpolate_with(rig.get_bone_pose(i),blend))
    look_up(delta,answering,blend)

var swiveling:=false

func look_up(delta:float,answering:bool,blend:=1.):
    var rig:Skeleton3D=expression.rig
    var head:int=expression.joint
    var eye:Vector3=quest.player.get_node("Eyes").global_position
    var to_eye:=eye-rig.to_global(rig.get_bone_global_pose(head).origin)
    var tilt:=clampf(atan2(to_eye.y,Vector2(to_eye.x,to_eye.z).length()),-.25,.35)
    rig.set_bone_pose_rotation(head,rig.get_bone_pose_rotation(head)*Quaternion(Vector3.RIGHT,-tilt*blend))
    expression.update(delta,answering,not answering,false)

func simulate(delta: float) -> void:
    if quest.opening.reserve(home):
        var scene_time:float=quest.opening.time
        var looking:bool=home==7 and quest.opening.mode=="look"
        expression.update(delta,looking and quest.opening.voice.playing,looking,false)
        if looking and ((scene_time>.56 and scene_time<1.43) or (scene_time>=5. and scene_time<5.72)):
            expression.shader.set_shader_parameter("shut",false)
            expression.shader.set_shader_parameter("expression",2)
            expression.last=-1
        if not looking: animation.seek(fmod(Time.get_ticks_msec()*.001,2.),true)
        return
    var paused: bool=not quest.started or quest.finished or quest.shopping or quest.opening.first
    var chat=guest if guest and guest.state==State.TALK else self
    var in_chat:bool=chat.state==State.TALK
    var speaking:bool=in_chat and chat.elapsed<chat.line_end and chat.host_speaks==(chat!=self)
    var listening:bool=in_chat and not speaking
    if home==quest.opening.speaker and quest.opening.voice.playing:
        speaking=true
        listening=false
    var interacting:bool=not on_call and home in [28,34] and quest.left_down and quest.focused == ("boss" if home==28 else "scrum")
    var replying:bool=home==quest.opening.speaker and quest.opening.voice.playing
    var nearby:bool=home in [28,34] and not quest.seated and not quest.moving and not quest.opening.greeting and not quest.dialogue and not quest.finished and quest.near(position)
    if state==State.WORK and home in [28,34] and not quest.warning_pending and not quest.opening.greeting:
        if nearby or swiveling:
            var offset:Vector3=quest.player.position-position
            var target:=atan2(-offset.x,-offset.z) if nearby else heading
            rotation.y=rotate_toward(rotation.y,target,delta*5.)
            chair.rotation.y=rotation.y+PI
            swiveling=nearby or absf(angle_difference(rotation.y,heading))>.01
            animation.seek(fmod(elapsed,2.),true)
            rest_arms(1.)
            look_up(delta,replying)
            if not guest:return
    var engaged:bool=(home==28 and quest.shopping) or (home==34 and (interacting or replying))
    if state in [State.WALK,State.RETURN,State.SEEK] and engaged and not quest.warning_pending and not quest.opening.greeting and not quest.dialogue and not quest.finished:
        address_player(delta,replying)
        return
    if settling>0.:
        var rig:Skeleton3D=expression.rig
        for i in rig.get_bone_count():walk_pose[i]=rig.get_bone_pose(i)
        settling=0.
        rejoin=.24
    if state==State.TALK:
        var hold_chat:bool=paused or interacting or quest.opening.greeting or quest.opening.voice.playing or quest.dialogue
        talk_audio.stream_paused=hold_chat
        if hold_chat:
            expression.update(delta,false,false,on_call)
            speech.hide()
            return
    if in_chat and chat.talk_audio.stream_paused: speaking=false
    if home==34 and quest.focused=="scrum" and quest.left_down: listening=true
    expression.update(delta,speaking and not paused,listening,on_call)
    if paused:
        speech.hide()
        return
    if not on_call and home in [28,34] and quest.left_down and quest.focused == ("boss" if home==28 else "scrum"):
        return
    advance(delta)
    if rejoin>0.:
        rejoin=maxf(0.,rejoin-delta)
        var rig:Skeleton3D=expression.rig
        for i in rig.get_bone_count():
            rig.set_bone_pose(i,rig.get_bone_pose(i).interpolate_with(walk_pose[i],smoothstep(0.,.24,rejoin)))
        if rejoin==0.:walk_pose.clear()

func advance(delta: float) -> void:
    if home==quest.opening.host_id() and quest.warning_pending and not quest.moving and state in [State.LEAVE,State.SIT] and (blocked(turn_point) or blocked(exit_point) or blocked(seat)) and visible_player():
        # The player is blocking the chair. Address them here and resume the transition afterwards.
        quest.begin_warning()
        chair_warning=true
        return
    if chair_warning:
        if quest.dialogue:
            face(quest.player.position,delta)
            return
        chair_warning=false
    if home==quest.opening.host_id() and quest.warning_pending and (not on_call or state==State.RETURN):
        dispatch()
    elapsed += delta
    match state:
        State.SEEK:
            seek(delta)
        State.WARN:
            face(quest.player.position,delta)
            animation.seek(6+fmod(elapsed,2.) if quest.opening.voice.playing else 3.5,true)
            if home==quest.opening.host_id() and quest.opening.pointing>0:point_at_desk(quest.opening.pointing)
            if not quest.dialogue: head_home()
        State.WORK:
            if guest and guest.state==State.TALK:
                var t:float=guest.elapsed
                animation.seek(fmod(elapsed,2.),true)
                rest_arms(smoothstep(0.,.42,t)*(1.-smoothstep(guest.end_time-.52,guest.end_time,t)))
                next_sample=elapsed
                return
            if elapsed >= next_sample:
                var dist := position.distance_squared_to(quest.seat.position if quest.seated else quest.player.position)
                next_sample = elapsed + (.05 if dist<25 else (.16 if dist<100 else .6))
                animation.seek(fmod(elapsed, 2), true)
            if not mobile: return
            remaining -= delta
            if remaining <= 0 and not guest and not blocked(turn_point):
                if not staff.book(self): remaining=randf_range(2,6)
        State.LEAVE:
            if blocked(exit_point) or blocked(turn_point):
                elapsed -= delta
                return
            pose_at_chair(elapsed)
            if elapsed >= 2.55:
                change(State.SEEK if on_call else State.WALK)
        State.WALK, State.RETURN:
            travel(delta)
        State.TALK:
            conversation(delta)
        State.SIT:
            if blocked(turn_point) or blocked(seat):
                elapsed -= delta
                return
            # Turn to put the chair behind him before reversing the rise.
            if elapsed < .73:
                rotation.y = rotate_toward(rotation.y, heading-side*PI/2, delta * 5)
                animation.seek(3.5, true)
            else:
                pose_at_chair(maxf(0, 3.28 - elapsed))
            if elapsed >= 3.28:
                if on_call:
                    staff.occupied.erase(lane)
                    on_call=false
                else:
                    staff.release(self)
                next_sample=0.
                remaining = randf_range(74, 160)
                change(State.WORK)

var chair_warning := false
var on_call := false
var replan := 0.
var door_cell: Vector3

func dispatch() -> void:
    if guest or state==State.SIT or state==State.LEAVE: return
    if state==State.WORK:
        if staff.occupied.has(lane): return
        side = signf((base.affine_inverse()*quest.player.position).x)
        if side==0: side=1
        if staff.nav.is_point_solid(staff.anchor(self,side)): side=-side
        exit_point = base*Vector3(.04+.64*side,0,1.015)
        change(State.LEAVE)
    else:
        if not on_call:
            if partner.guest==self:
                partner.guest=null
                partner.rotation.y=original_yaw
                partner.chair.rotation.y=original_yaw+PI
            staff.release(self)
            talk_audio.stop()
            partner=null
            speech.hide()
        change(State.SEEK)
    staff.occupied[lane]=home
    door_cell = base*Vector3(.04+.81*side,0,1.36)
    on_call=true
    replan=0.
    waypoints.clear()

func visible_player(limit:=1.55) -> bool:
    var origin := global_position+Vector3.UP*1.43
    var target: Vector3 = quest.player.global_position+Vector3.UP*1.55
    if origin.distance_to(target)>limit: return false
    var ray := PhysicsRayQueryParameters3D.create(origin,target)
    ray.exclude=[collider.get_parent().get_rid(),quest.player.get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func head_home() -> void:
    waypoints.assign(staff.follow_path(position,door_cell))
    waypoints.append(exit_point)
    change(State.RETURN)

func seek(delta: float) -> void:
    if not quest.warning_pending:
        head_home()
        return
    # A player beside a chair may be outside the aisle grid. Once at
    # the closest reachable point, allow a little extra speaking distance.
    var arrived:=visible_player()
    if not arrived and elapsed>4. and waypoints.is_empty() and position.distance_to(quest.player.position)<2.1:
        arrived=visible_player(2.2)
    if not quest.moving and quest.opening.mode=="" and arrived:
        change(State.WARN)
        quest.begin_warning()
        return
    replan-=delta
    if replan<=0:
        replan=.38
        waypoints.assign(staff.follow_path(position,quest.player.position))
    if not waypoints.is_empty():
        travel(delta)
    else:
        face(quest.player.position,delta)
        animation.seek(3.5,true)

func point_at_desk(weight:float):
    var to_desk:Vector3=base.origin-position
    to_desk.y=0.
    if to_desk.length_squared()<.001:return
    # Turn in profile so the pointing arm clears the torso.
    var toward_player:Vector3=quest.player.position-position
    toward_player.y=0.
    var toward_desk:=to_desk.normalized()
    var halfway:=toward_player.normalized().lerp(toward_desk,.48)
    if halfway.length()<.15:halfway=toward_desk.cross(Vector3.UP)
    var facing:=atan2(-toward_player.x,-toward_player.z)
    rotation.y=lerp_angle(facing,atan2(-halfway.x,-halfway.z),weight)
    var local:=global_basis.inverse()*toward_desk
    var suffix:=".R" if local.x>0 else ".L"
    var direction:Vector3=local+Vector3.DOWN*.12
    aim_limb("UpperArm"+suffix,"Forearm"+suffix,direction+Vector3.DOWN*.25,weight)
    aim_limb("Forearm"+suffix,"Palm"+suffix,direction,weight)
    aim_limb("Palm"+suffix,"Fingers"+suffix,direction,weight)

# Cut directly to an open aisle beside desk 06. Keep the return path intact.
func meet_at_player():
    if state==State.WORK:
        dispatch()
        pose_at_chair(2.55)
    var best:=INF
    var origin:Vector3=quest.player.position
    var aisle:Vector2i=staff.nearest_cell(origin)
    for dx in range(-9,10):
        for dz in range(-9,10):
            var cell:Vector2i=staff.cell(origin)+Vector2i(dx,dz)
            if not staff.nav.region.has_point(cell) or staff.nav.is_point_solid(cell):continue
            var offset:=Vector3(cell.x*.2-origin.x,0,cell.y*.2-origin.z)
            if offset.length()<.95:continue
            var score:=absf(offset.length()-1.36)+.18*offset.normalized().dot(quest.player.basis.z)
            if score>=best:continue
            var ray:=PhysicsRayQueryParameters3D.create(origin+Vector3.UP*1.43,origin+offset+Vector3.UP*1.43,1,[quest.player.get_rid(),collider.get_parent().get_rid()])
            if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
            aisle=cell
            best=score
    var index:Vector2i=aisle-staff.ORIGIN
    position=Vector3(aisle.x*.2,float(staff.GRID[index.y][index.x])*.22,aisle.y*.2)
    face(origin,1.)
    animation.seek(3.5,true)
    change(State.WARN)
