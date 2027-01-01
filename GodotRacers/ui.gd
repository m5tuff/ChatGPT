extends CanvasLayer

signal start(trial: bool)
signal menu_requested

var tour_bar := Panel.new()
var sound := true
const NAVY := Color("#121942")
const INK := Color("#080e30")
const YELLOW := Color("#ffde44")
const MINT := Color("#49f6ce")
const PINK := Color("#ff6993")
const SKY := Color("#81dbff")
const WHITE := Color.WHITE

var wrong_way: Label
var touch
var phone := preload("res://touch_drive.gd").mobile()
var hud := Control.new()
var minimap := preload("res://minimap.gd").new()
var pause_overlay := ColorRect.new()
var resume: Button
var experimental := CheckBox.new()
var results := Control.new()
var rank_label: Label
var lap_label: Label
var time_label: Label
var speed_label: Label
var message_label: Label
var meter := ColorRect.new()
var meter_label: Label
var result_label: Label
var retry: Button
var mode := false
var bold := FontVariation.new()
var italic := FontVariation.new()
var tweens := {}

func _init() -> void:
	experimental.set_pressed_no_signal(true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.15
	italic.base_font = bold.base_font
	italic.variation_embolden = 1.65
	italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.2,1),Vector2.ZERO)
	for layer in [hud,results]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_results()
	_build_pause()
	add_child(tour_bar)
	tour_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tour_bar.add_theme_stylebox_override("panel",_box(Color("101739db"),Color.TRANSPARENT,24))
	tour_bar.size = Vector2(158 if phone else 240,48)
	tour_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tour_bar.position = get_viewport().get_visible_rect().size - tour_bar.size - Vector2(24,22)
	_text(tour_bar,"Tap to skip" if phone else "SPACE    Skip tour",Rect2(Vector2.ZERO,tour_bar.size),21,WHITE,false,true)
	tour_bar.hide()
	hud.hide()
	results.hide()
	if phone:
		touch = preload("res://touch_drive.gd").new()
		hud.add_child(touch)
		touch.pause_requested.connect(set_paused.bind(true))
		get_viewport().size_changed.connect(layout_phone)
		layout_phone()

func layout_phone():
	var area := get_viewport().get_visible_rect().size
	var portrait := area.y > area.x
	var middle := area * 0.5
	rank_label.get_parent().position = Vector2(135,26)
	time_label.get_parent().position = Vector2(area.x-254,26)
	minimap.position = Vector2(area.x-145,245)
	minimap.scale = Vector2.ONE*0.86
	var dash := speed_label.get_parent() as Panel
	dash.scale = Vector2.ONE*(0.62 if portrait else 0.78)
	dash.position = Vector2(middle.x-dash.size.x*dash.scale.x/2,area.y-dash.size.y*dash.scale.y-15)
	message_label.position = Vector2(middle.x-640,area.y*0.24)
	wrong_way.position = Vector2(middle.x-150,area.y*0.36)
	pause_overlay.get_child(0).position = middle-Vector2(222,210)
	results.get_child(0).position = middle-Vector2(310,242)
	if get_parent().state == "race":
		get_parent().cam.fov = 85 if portrait else 62

func _text(parent: Control, content: String, box: Rect2, px: int, color: Color, slanted := false, centered := false) -> Label:
	var label := Label.new()
	label.text = content
	label.add_theme_font_override("font",italic if slanted else bold)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.position = box.position
	label.size = box.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _box(color: Color, shadow: Color, radius: int = 18) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.shadow_color = shadow
	style.shadow_offset = Vector2(0,6)
	style.shadow_size = 1
	return style

func _button(parent: Control, caption: String, y: float, color: Color, action: Callable) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.size = Vector2(338,72)
	btn.position = Vector2(53,y)
	btn.pivot_offset = btn.size/2
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font",italic)
	btn.add_theme_font_size_override("font_size",30)
	for state in ["normal","hover","pressed","focus","hover_pressed"]:
		var key: String = "font_color" if state == "normal" else "font_"+state+"_color"
		btn.add_theme_color_override(key,INK)
	btn.add_theme_stylebox_override("normal",_box(color,color.darkened(0.35)))
	btn.add_theme_stylebox_override("hover",_box(color.lightened(0.22),color.darkened(0.35)))
	btn.add_theme_stylebox_override("pressed",_box(color.darkened(0.12),INK))
	var focus := _box(Color.TRANSPARENT,Color.TRANSPARENT,22)
	focus.border_color = WHITE
	focus.set_border_width_all(3)
	focus.set_expand_margin_all(5)
	btn.add_theme_stylebox_override("focus",focus)
	parent.add_child(btn)
	btn.mouse_entered.connect(_bounce.bind(btn,1.055))
	btn.mouse_exited.connect(_bounce.bind(btn,1.0))
	btn.button_down.connect(_bounce.bind(btn,0.93))
	btn.button_up.connect(_bounce.bind(btn,1.0))
	btn.pressed.connect(action)
	return btn

func _bounce(btn: Button, target: float) -> void:
	if tweens.has(btn):
		tweens[btn].kill()
	var tween := create_tween()
	tweens[btn] = tween
	tween.tween_property(btn,"scale",Vector2.ONE*target,0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _panel(parent: Control, box: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = box.position
	panel.size = box.size
	panel.add_theme_stylebox_override("panel",_box(Color("#101840ed"),Color("#070a263d")))
	parent.add_child(panel)
	return panel

func _build_hud() -> void:
	hud.add_child(minimap)
	minimap.setup(get_parent().track)
	var race := _panel(hud,Rect2(30,26,292,76))
	rank_label = _text(race,"",Rect2(0,0,144,76),29,YELLOW,true,true)
	lap_label = _text(race,"",Rect2(144,0,138,76),23,WHITE,true,true)
	var clock := _panel(hud,Rect2(1020,26,230,76))
	time_label = _text(clock,"",Rect2(0,0,230,76),29,MINT,true,true)
	var dash := _panel(hud,Rect2(973,536,277,151))
	speed_label = _text(dash,"",Rect2(6,0,155,83),60,WHITE,true,true)
	_text(dash,"KM/H",Rect2(162,18,104,64),25,YELLOW,true)
	meter_label = _text(dash,"DRIFT",Rect2(25,82,220,26),17,MINT,true)
	var base := ColorRect.new()
	base.color = Color("#404a78")
	base.size = Vector2(227,12)
	base.position = Vector2(25,117)
	dash.add_child(base)
	base.add_child(meter)
	meter.size = Vector2(0,12)
	wrong_way = _text(hud,"WRONG WAY",Rect2(490,218,300,44),29,YELLOW,true,true)
	wrong_way.add_theme_color_override("font_outline_color",INK)
	wrong_way.add_theme_constant_override("outline_size",9)
	wrong_way.hide()
	message_label = _text(hud,"",Rect2(0,128,1280,102),57,YELLOW,true,true)
	message_label.add_theme_color_override("font_outline_color",INK)
	message_label.add_theme_constant_override("outline_size",15)

func show_race(trial: bool) -> void:
	wrong_way.hide()
	mode = trial
	results.hide()
	hud.show()
	update_hud(1,1,0,0,0,0,"")

func update_hud(lap: int, position_rank: int, speed: float, time: float, charge: float, boost: float, message: String) -> void:
	minimap.update_positions(get_parent())
	rank_label.text = "TRIAL" if mode else "%d / 4" % position_rank
	lap_label.text = "LAP %d / 3" % clampi(lap,1,3)
	time_label.text = "%02d:%02d.%02d" % [int(time/60),int(time)%60,int(time*100)%100]
	speed_label.text = str(roundi(absf(speed)))
	var stage := preload("res://racer.gd").tier(charge)
	meter_label.text = "" if boost > 0 else ["DRIFT","DRIFT  I","DRIFT  II","DRIFT  III   RELEASE!"][stage]
	meter.color = YELLOW if boost > 0 else [MINT,SKY,YELLOW,PINK][stage]
	meter_label.add_theme_color_override("font_color",meter.color)
	meter.size.x = 227*clampf(boost if boost>0 else charge,0,1)
	message_label.text = message

func _build_results() -> void:
	var card := _panel(results,Rect2(330,118,620,484))
	_text(card,"FINISH!",Rect2(0,15,620,101),72,YELLOW,true,true)
	result_label = _text(card,"",Rect2(15,118,590,115),30,WHITE,false,true)
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	retry = _button(card,"RACE AGAIN",253,MINT,func(): start.emit(mode))
	retry.position.x = 141
	_button(card,"MAIN MENU",349,PINK,func(): menu_requested.emit()).position.x = 141

func finish(result: String) -> void:
	hud.hide()
	results.show()
	result_label.text = result
	retry.grab_focus()

func _build_pause() -> void:
	add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color("080e3099")
	var card := _panel(pause_overlay,Rect2(418,150,444,420))
	_text(card,"PAUSED",Rect2(0,12,444,106),60,YELLOW,true,true)
	resume = _button(card,"RESUME",126,MINT,set_paused.bind(false))
	experimental.text = "Experimental handling"
	experimental.position = Vector2(53,214)
	experimental.size = Vector2(338,60)
	experimental.add_theme_font_override("font",bold)
	experimental.add_theme_font_size_override("font_size",24)
	experimental.add_theme_constant_override("h_separation",12)
	experimental.add_theme_color_override("font_pressed_color",MINT)
	experimental.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_child(experimental)
	experimental.toggled.connect(func(enabled: bool):
		for racer in get_parent().racers:
			racer.set_experimental(enabled)
	)
	_button(card,"EXIT RACE",288,PINK,_exit_race)
	pause_overlay.hide()

func set_paused(active: bool) -> void:
	if phone:
		touch.reset()
		touch.visible = not active
	pause_overlay.visible = active
	get_tree().paused = active
	if active: resume.grab_focus()

func _exit_race() -> void:
	set_paused(false)
	menu_requested.emit()

func _input(event: InputEvent) -> void:
	if get_parent().state == "race" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		set_paused(not pause_overlay.visible)
