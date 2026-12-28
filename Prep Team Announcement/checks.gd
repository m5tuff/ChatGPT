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
    print("Office checks passed")
    quit()

func fail(reason: String) -> void:
    push_error(reason)
    quit(1)
