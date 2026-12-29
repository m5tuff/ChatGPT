# Run headless after moving the office furniture to refresh the navigation grid.
extends SceneTree
func _initialize():
    var room=preload("res://main.tscn").instantiate()
    root.add_child(room)
    sample.call_deferred(room)
func sample(room):
    await physics_frame
    var space=root.world_3d.direct_space_state
    var probe=PhysicsShapeQueryParameters3D.new()
    var capsule=CapsuleShape3D.new()
    capsule.height=1.48
    capsule.radius=.35
    probe.shape=capsule
    probe.exclude=[room.player.get_rid()]
    var ray=PhysicsRayQueryParameters3D.new()
    ray.exclude=probe.exclude
    var table=[]
    for z in range(-70,70):
        var line=""
        for x in range(-29,96):
            var point=Vector3(x*.2,0,z*.2)
            ray.from=point+Vector3.UP*.505
            ray.to=point-Vector3.UP*.06
            var hit=space.intersect_ray(ray)
            if hit.is_empty() or hit.normal.y<.98:
                line+="#"
                continue
            probe.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*(maxf(.25,hit.position.y+.26)+.74))
            if not space.intersect_shape(probe,1).is_empty():
                line+="#"
                continue
            line+=str(roundi(hit.position.y/.22))
        table.append(line)
    FileAccess.open("res://aisles.gd",FileAccess.WRITE).store_string("extends RefCounted\n# Generated from the collision scene by bake_routes.gd at 20 cm per cell.\nconst MAP := [\n    "+",\n    ".join(table.map(func(s):return JSON.stringify(s)))+"\n]\n")
    quit()
