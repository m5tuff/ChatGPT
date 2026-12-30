extends SceneTree
func _initialize():
    run.call_deferred()

func snap(i):
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://desk%d.jpg"%i,.8)

func run():
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    await physics_frame
    var q=scene.get_node("Quest")
    q.set_process(false)
    q.stage=1
    q.stop_song()
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    for i in [1,2]:
        q.resume_at=5. if i==1 else 19.
        q.opening.update_blur()
        q.ui.queue_redraw()
        await snap(i)
    q.stage=3
    q.seated=false
    var eyes:Camera3D=q.player.get_node("Eyes")
    eyes.current=true
    q.points=400
    q.shopping=true
    q.ui.queue_redraw()
    await snap(3)
    q.shopping=false
    q.hunt.wave=13
    q.hunt.start_wave()
    var target:Vector3=q.hunt.active[0].box.get_center()
    q.player.global_position=target+Vector3(0,-.8,2)
    eyes.look_at(target)
    q.buy(3)
    q.buy(5)
    q.hunt.ping()
    q.hunt.update(.1)
    q.ui.queue_redraw()
    await snap(4)
    quit()
