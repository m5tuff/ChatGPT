extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var scene = load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    await physics_frame
    var p: CharacterBody3D = scene.player
    if scene.solids < 220 or not scene.door:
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
    if not check_visits(q):
        fail("Worker visit cycle")
        return
    print("Both coworker visits, player yielding and return checked")
    if not q.aims_at(q.button.position,q.PIN):
        fail("Initial task aim")
        return
    q.stage = 1
    q.left_down = true
    q.update_hold("headphones",1.0)
    q.update_hold("",0.1)
    if q.held != 0 or q.removing:
        fail("Interrupted hold")
        return
    q.left_down = false
    for i in 24:
        q.complete_task()
    if not q.finished or q.cleared!=0 or not q.seated or not q.result.begins_with("Work complete"):
        fail("Work-only route")
        return
    q.finished = false
    q.work = 3
    q.tick_clock(51.0)
    if not q.finished or not q.result.begins_with("Fired"):
        fail("Overtime failure")
        return
    q.finished = false
    q.pressure = 0.0
    q.stage = 1
    if not check_headset(q):
        fail("Headset placement and desk persistence")
        return
    q.seat.look_at(q.laptop.global_position)
    if not q.laptop.is_visible_in_tree() or not q.aimed_device(q.laptop.global_position,q.LAPTOP_SIZE) or scene.get_node("Office/desk_020").visible:
        fail("Player workstation or laptop targeting")
        return
    print("Laptop position ",q.laptop.global_position)
    q.seat.look_at(q.SCREEN)
    print("Headset placed and retained through standing, walking and sitting")
    q.points = 0
    q.stage = 3
    q.seated = false
    p.position = q.SCRUM
    if q.phones.stream.loop_offset != 22.0 or q.phones.stream.get_length()<216:
        fail("Opening music or repeat cue")
        return
    q.left_down = true
    q.update_hold("scrum",.7)
    if q.seconds != 70 or q.sources.size()!=10:
        fail("Time request or source count")
        return
    q.left_down = true
    q.update_hold("boss",.7)
    q.left_down = true
    q.update_hold("buy0",.7)
    if not q.shopping or q.owned[0] or q.points!=0:
        fail("Shop affordability")
        return
    q.shopping = false
    for i in 10:
        p.position = q.sources[i]
        q.left_down = true
        q.update_hold("device",2.01)
        if q.cleared != i+1:
            fail("Source interaction %d" % i)
            return
        if i==2:
            q.shopping = true
            for k in [0,0,1,2]:
                q.left_down = true
                q.update_hold("buy"+str(k),.72)
            if q.points != 0 or q.owned.has(false):
                fail("Equipment purchase or duplicate charge")
                return
            q.left_down = true
            q.update_hold("close",.7)
    if not q.finished or not q.result.begins_with("Silence achieved") or q.points!=21:
        fail("Silence route")
        return
    print("All ten sources, loop offset, both wins, permits, purchases and overtime checked")
    if not q.headset.visible or q.headset.position != q.REST:
        fail("Headset disappeared before the end of the shift")
        return
    print("Office checks passed")
    quit()

func fail(reason: String) -> void:
    push_error(reason)
    quit(1)

func check_visits(q) -> bool:
    var worker = q.get_node("VisitingWorker")
    var skeleton: Skeleton3D = worker.find_child("Skeleton3D", true, false)
    var head := skeleton.find_bone("Head")
    var seated_height := skeleton.get_bone_global_pose(head).origin.y
    var mouse_hand := skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("Fingers.R")).origin)
    if mouse_hand.distance_to(Vector3(.88,.71,8.82)) > .115:
        return false
    var met := {}
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = worker.capsule
    probe.exclude = [worker.collider.get_parent().get_rid(), q.player.get_rid()]
    for visit in 2:
        worker.remaining = 0
        worker.advance(.03)
        var heard := {}
        var yielded := false
        for tick in 1200:
            worker.advance(1.0/30)
            if worker.state in [worker.State.WALK,worker.State.RETURN]:
                if skeleton.get_bone_global_pose(head).origin.y < seated_height + .12:
                    return false
                if tick % 3 == 0:
                    probe.transform = Transform3D(Basis.IDENTITY,worker.position + Vector3.UP*.91)
                    for hit in worker.get_world_3d().direct_space_state.intersect_shape(probe):
                        if hit.collider.get_parent() != worker.chair:
                            print("Blocked route ",worker.position,hit.collider.get_parent().name)
                            return false
                if not yielded and worker.position.x > 1.24:
                    var before: Vector3 = worker.position
                    var spawn: Vector3 = q.player.position
                    q.seated = false
                    q.player.position = before + Vector3.RIGHT*.55
                    worker.advance(.03)
                    q.player.position = spawn
                    q.seated = true
                    if before != worker.position:
                        return false
                    yielded = true
            if worker.speech.visible:
                heard[worker.speech.text] = true
                met[worker.target] = true
            if worker.state == worker.State.WORK:
                break
        if not yielded or heard.size()!=2 or worker.state != worker.State.WORK:
            return false
        if not worker.position.is_equal_approx(worker.SEAT) or worker.speech.visible:
            return false
    return met.size() == 2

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
    if q.stage != 2 or not q.laptop_pending or q.remaining != 5 or placed.origin != q.REST:
        return false
    var ray := PhysicsRayQueryParameters3D.create(placed.origin,placed.origin+Vector3.DOWN*.1)
    var hit := root.world_3d.direct_space_state.intersect_ray(ray)
    if hit.is_empty() or hit.collider.get_parent().name != &"desk_020" or absf(hit.position.y+.048-placed.origin.y) > .002:
        return false
    q.move_seat(false)
    get_processed_tweens().back().custom_step(1)
    if q.seated or q.arms.visible or not q.headset.visible:
        return false
    q.player.position += Vector3.RIGHT * 3
    q.player.rotation.y += 1
    if not q.headset.global_transform.is_equal_approx(placed):
        return false
    q.player.position = Vector3(.52,.01,10.58)
    q.move_seat(true)
    get_processed_tweens().back().custom_step(1)
    q.seat.look_at(q.SCREEN)
    return q.seated and q.arms.visible and q.headset.visible and q.headset.global_transform.is_equal_approx(placed)
