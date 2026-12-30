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
    var base=scene.get_node("Office/desk_006").transform.rotated_local(Vector3.UP,PI)
    q.arms.hide()
    for id in [1,6]:
        camera.position=base*(Vector3(.06,1.52,1.71) if id==6 else Vector3(-.43,1.55,1.78))
        camera.look_at(base*Vector3(0,.92,0))
        camera.fov=46.
        for i in 3:await RenderingServer.frame_post_draw
        var image=root.get_texture().get_image()
        image.save_jpg("res://desk%d.jpg"%id,.95)
    quit()
