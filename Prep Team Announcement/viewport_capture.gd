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
    q.arms.hide()
    scene.process_mode=Node.PROCESS_MODE_DISABLED
    var first=int(OS.get_cmdline_user_args()[0])
    for id in range(first,first+25,5):
        var desk=scene.get_node("Office/desk" if id==0 else "Office/desk_%03d"%id)
        var base=desk.transform.rotated_local(Vector3.UP,PI)
        var worker=q.staff.actors.get(id)
        if worker:worker.hide()
        camera.position=base*Vector3(.06,1.56,1.71)
        camera.look_at(base*Vector3(0,.92,0))
        camera.fov=46.
        for i in 2:await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_jpg("res://desk%d.jpg"%id,.89)
        if worker:worker.show()
    quit()
