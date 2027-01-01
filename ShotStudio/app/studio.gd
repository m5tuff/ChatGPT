extends "res://set.gd"

const CACHE := "user://beach_studio_frames_v1.json"
const INK := Color("0d1930")
const TEXT := Color("edf6ff")
const MUTED := Color("b6c9df")
const MINT := Color("57efcf")
const GOLD := Color("ffda58")
var cam := Camera3D.new()
var original: Array
var shots: Array
var history := []
var dragging := false
var hud := Control.new()
var modal := ColorRect.new()
var output := TextEdit.new()
var info: Label
var status: Label
var notice: Label
var locks := []
var undo_button: Button
var current := ""
var last_error := ""

func vector(a: Array,i: int) -> Vector3:
	return Vector3(a[i],a[i+1],a[i+2])

func pose(a: Array) -> Transform3D:
	return Transform3D(Basis(vector(a,3),vector(a,6),vector(a,9)),vector(a,0))

func _ready():
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://defaults.json"))
	original = data.shots
	shots = original.duplicate(true)
	if FileAccess.file_exists(CACHE):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(CACHE))
		if saved is Array and saved.size()==5:
			for i in 5:
				if saved[i] is Dictionary and saved[i].get("locked",false) and saved[i].get("transform",[]).size()==12:
					shots[i]=saved[i]
	light()
	add_child(track)
	for i in 4:
		var car = preload("res://kart.gd").new()
		car.driver=i
		add_child(car)
		car.transform=pose(data.grid[i])
		cars.append(car)
	paint_grid()
	for loc in track.pickups:
		var prize = preload("res://item_art.gd").pickup()
		add_child(prize)
		prize.position=loc+Vector3.UP
	add_child(cam)
	cam.current=true
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_controls()
	layer.add_child(modal)
	draw_export()
	refresh()
	recall(0,false)

func recall(i: int, saved: bool):
	var shot = shots[i] if saved else original[i]
	cam.transform=pose(shot.transform)
	cam.fov=shot.vertical_fov_deg
	cam.near=shot.near
	cam.far=shot.far
	current="F%d   %s   /   %s" % [i+1,shot.name,"Saved" if shot.get("locked",false) else "Original"]
	dragging=false
	track.water_view(cam,atmosphere,sun)

func capture(i: int):
	var t := cam.transform
	history.append([i,shots[i]])
	if history.size()>50: history.pop_front()
	var shot: Dictionary = original[i].duplicate()
	shot.transform=[t.origin.x,t.origin.y,t.origin.z,t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z]
	shot.vertical_fov_deg=cam.fov
	shot.near=cam.near
	shot.far=cam.far
	shot.locked=true
	shots[i]=shot
	current="F%d   %s   /   Saved" % [i+1,shot.name]
	persist()
	refresh()

func undo():
	if history.is_empty(): return
	var old = history.pop_back()
	shots[old[0]]=old[1]
	persist()
	recall(old[0],true)
	refresh()

func persist():
	var file = FileAccess.open(CACHE,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(shots,"",true,true))
		file.close()
	else:
		last_error="Storage unavailable. Export before closing."

func refresh():
	for i in 5:
		var locked: bool = shots[i].get("locked",false)
		locks[i].text = ("✓  " if locked else "")+"F%d"%(i+1)
		locks[i].add_theme_color_override("font_color",MINT if locked else TEXT)
	undo_button.disabled=history.is_empty()

func _input(event):
	if event is InputEventMouseButton and not event.pressed: dragging=false
	if modal.visible:
		if event.is_action_pressed("ui_cancel"): modal.hide()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H: hud.visible=not hud.visible
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			recall(event.keycode-KEY_1,not event.shift_pressed)
		if event.keycode==KEY_Z and event.is_command_or_control_pressed(): undo()

func _unhandled_input(event):
	if modal.visible: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: dragging=true
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var amount := -1.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0
			cam.fov=clampf(cam.fov+amount*(0.5 if event.shift_pressed else 2.0)*event.factor,10,110)
			current="Free camera"
	if event is InputEventMouseMotion and dragging:
		if not event.button_mask & (MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT):
			dragging=false
			return
		var offset: Vector2 = event.relative * 0.0025 * (cam.fov/50.0)
		cam.rotation=Vector3(clampf(cam.rotation.x-offset.y,-1.56,1.56),cam.rotation.y-offset.x,0)
		current="Free camera"

func axis(plus: Key,minus: Key) -> int:
	return int(Input.is_physical_key_pressed(plus))-int(Input.is_physical_key_pressed(minus))

func _process(delta):
	if modal.visible: return
	if not get_window().has_focus(): dragging=false
	elif not Input.is_key_pressed(KEY_CTRL):
		var move := cam.basis.x*axis(KEY_D,KEY_A) + cam.basis.z*axis(KEY_S,KEY_W) + Vector3.UP*axis(KEY_E,KEY_Q)
		if move.length_squared()>0.0:
			var speed := 55.0 if Input.is_key_pressed(KEY_SHIFT) else (2.0 if Input.is_key_pressed(KEY_ALT) else 12.0)
			cam.position+=move.normalized()*minf(delta,0.12)*speed
			current="Free camera"
	track.water_view(cam,atmosphere,sun)
	info.text="%.1f° FOV     /     %+.1f m sea level" % [cam.fov,cam.position.y-track.sea_level]
	status.text=current if last_error.is_empty() else last_error

func rect(parent,widget,x,y,w,h):
	parent.add_child(widget)
	widget.position=Vector2(x,y)
	widget.size=Vector2(w,h)
	return widget

func style(color: Color, radius:=10):
	var box := StyleBoxFlat.new()
	box.bg_color=color
	box.set_corner_radius_all(radius)
	return box

func panel(parent,x,y,w,h,color:Color):
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",style(color,14))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return rect(parent,p,x,y,w,h)

func label(parent,caption,x,y,w,h,sz,color:=TEXT):
	var l:=Label.new()
	l.text=caption
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	return rect(parent,l,x,y,w,h)

func button(parent,caption,x,y,w,h,action,accent:=false):
	var b:=Button.new()
	b.text=caption
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",style(GOLD if accent else Color("273c59"),8))
	b.add_theme_stylebox_override("hover",style(Color("ffec95") if accent else Color("416387"),8))
	b.add_theme_stylebox_override("pressed",style(Color("21afa6"),8))
	b.add_theme_stylebox_override("disabled",style(Color("1d2c42"),8))
	for key in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(key,INK if accent else TEXT)
	b.pressed.connect(action)
	return rect(parent,b,x,y,w,h)

func draw_controls():
	panel(hud,18,16,484,44,Color("0d1930ec"))
	label(hud,"BEACH  /  16:9",34,16,122,44,15,MINT)
	status=label(hud,"",164,16,334,44,16)
	panel(hud,963,16,299,44,Color("0d1930ec"))
	info=label(hud,"",980,16,276,44,16)
	panel(hud,18,580,1244,126,Color("0d1930f9"))
	label(hud,"DRAG   Look       W A S D   Move       Q / E   Down / up       WHEEL   Zoom       SHIFT   Fast       ALT   Slow       H   Hide UI",36,584,1075,31,15,MUTED)
	label(hud,"Snap to original",36,616,156,36,17,MUTED)
	label(hud,"Lock current",36,659,156,36,17,MINT)
	for i in 5:
		var x := 195+i*166
		var title: String = original[i].name
		var snap = button(hud,"F%d  %s"%[i+1,title],x,616,158,36,recall.bind(i,false))
		snap.add_theme_font_size_override("font_size",14)
		snap.tooltip_text="First frame   •   Shift + %d"%(i+1)
		var lock = button(hud,"F%d"%(i+1),x,659,88,36,capture.bind(i))
		lock.tooltip_text="Save the live camera to F%d"%(i+1)
		locks.append(lock)
		var view = button(hud,"View",x+93,659,65,36,recall.bind(i,true))
		view.tooltip_text="Recall F%d   •   %d"%[i+1,i+1]
	undo_button=button(hud,"Undo last lock",1036,616,206,36,undo)
	button(hud,"Export shots  ↗",1036,659,206,36,show_export,true)

func draw_export():
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.color=Color("050f22bc")
	modal.hide()
	panel(modal,232,88,816,544,INK)
	label(modal,"Export camera data",266,111,650,40,28)
	label(modal,"All five first frames are included. Unlocked slots use the original camera.",266,159,765,32,17,MUTED)
	rect(modal,output,266,205,748,306)
	output.editable=false
	output.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	notice=label(modal,"",266,517,755,34,16,MINT)
	button(modal,"Close",266,563,110,43,modal.hide)
	button(modal,"Save JSON",649,563,164,43,download)
	button(modal,"Copy all",825,563,189,43,copy_all,true)

func show_export():
	dragging=false
	var frames := {}
	for i in 5:
		var frame: Dictionary = shots[i].duplicate()
		frame.locked=frame.get("locked",false)
		frames["F%d"%(i+1)]=frame
	var report := {"track":"Beach Track","format":"Godot 4 Camera3D v1","frame":"first","duration_seconds":3,"viewport":[1280,720],"projection":"perspective KEEP_HEIGHT","transform_order":"world XYZ metres, basis X, basis Y, basis Z. Forward is -Z.","shots":frames}
	output.text=JSON.stringify(report,"  ",true,true)
	output.scroll_vertical=0
	print(output.text)
	notice.text="Copy the data into chat or attach the JSON file."
	modal.show()

func copy_all():
	output.grab_focus()
	output.select_all()
	DisplayServer.clipboard_set(output.text)
	notice.text="All shots selected. If clipboard access is blocked, press Ctrl+C or Cmd+C."

func download():
	var filename := "Beach-Track-F1-F5.json"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(output.text.to_utf8_buffer(),filename,"application/json")
		notice.text="Check your browser downloads for "+filename
	else:
		var path := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(filename)
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file:
			file.store_string(output.text)
			file.close()
			notice.text="Saved to "+path
		else: notice.text="Could not save. Copy the text above."
