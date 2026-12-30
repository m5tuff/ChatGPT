extends SceneTree
func _initialize():
    shoot.call_deferred()
func shoot():
    root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
    root.content_scale_size=Vector2i.ZERO
    var scene=load("res://main.tscn").instantiate()
    root.add_child(scene)
    var q=scene.get_node("Quest")
    await physics_frame
    var camera=Camera3D.new()
    scene.add_child(camera)
    camera.current=true
    q.ui.hide()
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    camera.size=36.5
    camera.position=Vector3(7.5,12,3.39)
    camera.rotation.x=-PI/2
    camera.near=9.51
    print(root.size,root.get_visible_rect())
    scene.get_node("World").environment.ambient_light_energy=.62
    scene.get_node("Daylight").shadow_enabled=false
    for node in scene.get_node("IndustrialCeiling").get_children():
        if node is MultiMeshInstance3D:node.hide()
    await RenderingServer.frame_post_draw
    for desk in scene.get_node("Office").get_children():
        if not str(desk.name).begins_with("desk"):continue
        var id=str(desk.name).to_int()
        var label=Label.new()
        var special={6:"Player",7:"Ravi",11:"Lucy",32:"Adrian",34:"Carina",28:"Axel"}
        label.text="%02d"%id
        if special.has(id):label.text+="\n"+special[id]
        label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size",19 if special.has(id) else 26)
        var style=StyleBoxFlat.new()
        style.set_corner_radius_all(20)
        style.set_border_width_all(2)
        style.border_color=Color.WHITE
        style.bg_color=Color("bd511d") if id==6 else (Color("006758") if special.has(id) else Color("102335"))
        label.add_theme_stylebox_override("normal",style)
        root.add_child(label)
        label.size=Vector2(72,58) if special.has(id) else Vector2(52,42)
        label.position=camera.unproject_position(desk.global_position)-label.size*.5
    for i in 4:await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("res://desk77.jpg",.94)
    quit()
