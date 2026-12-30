extends SceneTree
func _initialize():
    run.call_deferred()
func run():
    var menu=load("res://launch.tscn").instantiate()
    root.add_child(menu)
    current_scene=menu
    menu.button.pressed.emit()
    var last:=Time.get_ticks_msec()
    var prev:=""
    while current_scene==menu:
        await RenderingServer.frame_post_draw
        var now:=Time.get_ticks_msec()
        if current_scene==menu:
            print("TIMING ",now-last," ",menu.status.text)
            last=now
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://desk1.jpg",.85)
    quit()
