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
    print("Office checks passed")
    quit()

func fail(reason: String) -> void:
    push_error(reason)
    quit(1)
