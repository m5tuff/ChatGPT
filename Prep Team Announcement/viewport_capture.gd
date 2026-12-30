extends SceneTree
func _initialize():
    run.call_deferred()
func snap(i):
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://desk%d.jpg"%i,.88)
func run():
    var menu=load("res://launch.tscn").instantiate()
    root.add_child(menu)
    current_scene=menu
    menu.button.pressed.emit()
    for i in 29:await process_frame
    await snap(1)
    while current_scene==menu:await process_frame
    var scene=current_scene
    scene.set_physics_process(false)
    var q=scene.get_node("Quest")
    q.set_process(false)
    q.stage=3
    q.seated=false
    var eyes:Camera3D=q.player.get_node("Eyes")
    eyes.current=true
    q.points=400
    q.hunt.wave=13
    q.hunt.start_wave()
    var target:Vector3=q.hunt.active[0].box.get_center()
    q.player.global_position=target+Vector3(0,-.8,2)
    eyes.look_at(target)
    q.buy(2)
    q.hunt.ping()
    q.hunt.update(.4)
    q.ui.queue_redraw()
    await snap(2)
    q.hunt.update(4.)
    q.ui.queue_redraw()
    await snap(3)
    quit()
