extends SceneTree
func _initialize():
    shoot.call_deferred()

func shoot():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    var q=scene.get_node("Quest")
    await physics_frame
    var camera=Camera3D.new()
    scene.add_child(camera)
    camera.current=true
    q.ui.hide()
    for id in [6,1,44,19]:
        var worker=q.staff.actors[id]
        worker.hide()
        var base=worker.base
        camera.position=base*Vector3(.34,1.67,1.54)
        camera.look_at(base*Vector3(0,.92,0))
        camera.fov=52.
        for i in 3:await RenderingServer.frame_post_draw
        var image=root.get_texture().get_image()
        image.save_jpg("res://desk%d.jpg"%id,.94)
        worker.show()
    quit()
