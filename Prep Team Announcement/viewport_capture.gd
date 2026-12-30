extends SceneTree
func _initialize():
    run.call_deferred()
func snap(i):
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://desk%d.jpg"%i,.88)
func run():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    var q=scene.get_node("Quest")
    q.set_process(false)
    q.seat.look_at(q.SCREEN+Vector3(-.25,0,0))
    q.seat.fov=38.
    q.ui.hide()
    for i in 5:
        q.studio.mode=i
        q.studio.reset()
        await snap(i+1)
    quit()
