extends Control

signal pause_requested
const FONT = preload("res://type/Lilita.ttf")
const INK := Color("0d193c66")
const RIM := Color("ffffff89")
const ACTIVE := Color("63ecffcf")
const STICK := 110.0
const SPACE := 78.0
const ITEM := 61.0
const ESC := Vector2(70,65)
var origin: Vector2
var jump: Vector2
var item: Vector2
var axis := Vector2.ZERO
var stick_id := -1
var jump_id := -1
var item_id := -1
var tap_jump := false
var tap_item := false

static func mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or (OS.has_feature("web") and JavaScriptBridge.eval("navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches"))

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(layout)
	visibility_changed.connect(reset)
	layout()

func layout():
	var bottom := size.y - (202 if size.y > size.x else 165)
	origin = Vector2(173,bottom)
	jump = Vector2(size.x-124,bottom+23)
	item = Vector2(size.x-270,bottom-80)
	reset()

func reset():
	stick_id = -1
	item_id = -1
	jump_id = -1
	tap_jump = false
	tap_item = false
	axis = Vector2.ZERO
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset()

func steer() -> float:
	return signf(axis.x)*clampf((absf(axis.x)-0.12)/0.62,0,1)

func _input(event):
	if not is_visible_in_tree() or get_tree().paused: return
	if event is InputEventScreenDrag:
		if event.index != stick_id: return
		axis = ((event.position-origin)/STICK).limit_length()
	elif event is InputEventScreenTouch:
		var id := int(event.index)
		var p: Vector2 = event.position
		if not event.pressed or event.canceled:
			if id == stick_id:
				stick_id = -1
				axis = Vector2.ZERO
			elif id == jump_id: jump_id = -1
			elif id == item_id: item_id = -1
			else: return
		elif p.distance_to(ESC) < 56:
			pause_requested.emit()
		elif stick_id < 0 and p.distance_to(origin) < STICK+45:
			stick_id = id
			axis = ((p-origin)/STICK).limit_length()
		elif jump_id < 0 and p.distance_to(jump) < SPACE+14:
			jump_id = id
			tap_jump = true
		elif item_id < 0 and p.distance_to(item) < ITEM+14:
			item_id = id
			tap_item = true
		else: return
	else: return
	get_viewport().set_input_as_handled()
	queue_redraw()

func disc(center: Vector2, radius: float, pressed: bool):
	draw_circle(center,radius,INK,true,-1,true)
	draw_arc(center,radius,0,TAU,80,ACTIVE if pressed else RIM,4 if pressed else 3,true)
	if pressed: draw_circle(center,radius-4,Color("65d9ff40"),true,-1,true)

func caption(center: Vector2, word: String, px: int):
	draw_string(FONT,center+Vector2(-80,px*0.34),word,HORIZONTAL_ALIGNMENT_CENTER,160,px,Color("ffffffce"))

func _draw():
	disc(origin,STICK,stick_id >= 0)
	for i in 4:
		var d := Vector2.UP.rotated(i*PI/2)
		var side := d.orthogonal()*13
		draw_polyline(PackedVector2Array([origin+d*80+side,origin+d*92,origin+d*80-side]),RIM,5,true)
	var knob := origin+axis*72
	draw_circle(knob,48,Color("ffffff52"),true,-1,true)
	draw_arc(knob,48,0,TAU,64,Color("ffffffbb"),3,true)
	disc(jump,SPACE,jump_id >= 0)
	disc(item,ITEM,item_id >= 0)
	caption(jump,"SPACE",33)
	caption(item,"F",46)
	disc(ESC,43,false)
	for x in [-9,9]:
		draw_line(ESC+Vector2(x,-15),ESC+Vector2(x,15),Color("ffffffcf"),9,true)
