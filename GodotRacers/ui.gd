extends CanvasLayer

signal start(trial: bool)
signal menu_requested

var tour_bar := ColorRect.new()
var tour_title: Label
var camera_shake := true
var sound := true
const NAVY := Color("#121942")
const INK := Color("#080e30")
const YELLOW := Color("#ffde44")
const MINT := Color("#49f6ce")
const PINK := Color("#ff6993")
const SKY := Color("#81dbff")
const WHITE := Color.WHITE

var menu := Control.new()
var choices := Control.new()
var options := Control.new()
var hud := Control.new()
var results := Control.new()
var title := Control.new()
var rank_label: Label
var lap_label: Label
var time_label: Label
var speed_label: Label
var message_label: Label
var meter := ColorRect.new()
var meter_label: Label
var result_label: Label
var first: Button
var retry: Button
var audio_option: Button
var shake_option: Button
var mode := false
var bold := FontVariation.new()
var italic := FontVariation.new()
var tweens := {}

# A diagonal edge keeps the kart and the landscape in view.
class Backdrop extends Control:
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-600,-600),Vector2(697,-600),Vector2(307,1320),Vector2(-600,1320)]), Color("#101840f6"))
		draw_line(Vector2(697,-600),Vector2(307,1320),Color("#49f6ce"),10,true)
		draw_line(Vector2(679,-600),Vector2(289,1320),Color("#314477"),4,true)
		for y in range(3):
			for x in range(13):
				if (x+y)%2 == 0:
					draw_rect(Rect2(24*x-5*y,24*y-12,24,24),Color("#ffffff0e"))
		for i in range(3):
			var x := 54 + i*16
			draw_line(Vector2(x,271),Vector2(x+10,251),Color("#49f6ce"),9,true)

class Symbol extends Control:
	var kind := ""
	func _draw() -> void:
		var c := Color("#101840")
		match kind:
			"race":
				draw_line(Vector2(-11,-13),Vector2(-11,14),c,3,true)
				for x in range(4):
					for y in range(3):
						if (x+y)%2 == 0:
							draw_rect(Rect2(-10+6*x,-12+6*y,6,6),c)
			"timer":
				draw_arc(Vector2(0,2),11,0,TAU,32,c,3,true)
				draw_line(Vector2(-5,-14),Vector2(5,-14),c,3,true)
				draw_line(Vector2(0,3),Vector2(5,-4),c,3,true)
			"settings":
				for i in range(3):
					var y := (i-1)*9
					draw_line(Vector2(-13,y),Vector2(13,y),c,3,true)
					draw_circle(Vector2(5 if i==1 else -5,y),4,c)

func _ready() -> void:
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.15
	italic.base_font = bold.base_font
	italic.variation_embolden = 1.65
	italic.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.2,1),Vector2.ZERO)
	for layer in [menu,hud,results]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(Backdrop.new())
	menu.add_child(title)
	title.position = Vector2(49,44)
	title.rotation = -0.05
	_text(title,"GODOT",Rect2(17,7,440,108),92,INK,true)
	_text(title,"GODOT",Rect2(17,0,440,108),92,WHITE,true)
	_text(title,"RACERS",Rect2(1,91,460,110),95,INK,true)
	_text(title,"RACERS",Rect2(1,86,460,110),95,Color("#f68a37"),true)
	_text(title,"RACERS",Rect2(1,80,460,110),95,YELLOW,true)
	_text(menu,"SUNBERRY BAY",Rect2(111,239,330,43),23,MINT,true)
	menu.add_child(choices)
	menu.add_child(options)
	first = _button(choices,"RACE",309,YELLOW,func(): start.emit(false),"race")
	_button(choices,"TIME TRIAL",404,MINT,func(): start.emit(true),"timer")
	_button(choices,"OPTIONS",499,PINK,_open_options,"settings")
	audio_option = _button(options,"SOUND    ON",309,MINT,_toggle_sound)
	shake_option = _button(options,"SHAKE    ON",404,SKY,_toggle_shake)
	_button(options,"BACK",499,YELLOW,show_menu)
	_text(menu,"W   Drive    S   Brake / reverse    A / D   Steer",Rect2(50,607,380,31),17,WHITE)
	_text(menu,"SPACE   Jump · Hold to drift    ESC   Menu",Rect2(50,639,380,31),17,WHITE)
	_build_hud()
	_build_results()
	add_child(tour_bar)
	tour_bar.color = Color("101739ed")
	tour_bar.position.y = 635
	tour_bar.size = Vector2(1280,85)
	tour_title = _text(tour_bar,"",Rect2(42,0,750,85),34,YELLOW,true)
	_text(tour_bar,"SPACE    Skip tour",Rect2(1020,0,250,85),21,WHITE)
	tour_bar.hide()
	show_menu()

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

func _button(parent: Control, caption: String, y: float, color: Color, action: Callable, icon := "") -> Button:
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
	if icon != "":
		var glyph := Symbol.new()
		glyph.kind = icon
		glyph.position = Vector2(36,36)
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(glyph)
		_text(btn,"›",Rect2(287,0,32,68),38,NAVY,false,true)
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

func _open_options() -> void:
	choices.hide()
	options.show()
	audio_option.grab_focus()

func _toggle_sound() -> void:
	sound = not sound
	audio_option.text = "SOUND    ON" if sound else "SOUND    OFF"

func _toggle_shake() -> void:
	camera_shake = not camera_shake
	shake_option.text = "SHAKE    ON" if camera_shake else "SHAKE    OFF"

func show_menu() -> void:
	hud.hide()
	results.hide()
	menu.show()
	options.hide()
	choices.show()
	first.grab_focus()
	for btn in choices.get_children():
		btn.scale = Vector2.ONE*0.75
		_bounce(btn,1.0)

func _panel(parent: Control, box: Rect2) -> Panel:
	var panel := Panel.new()
	panel.position = box.position
	panel.size = box.size
	panel.add_theme_stylebox_override("panel",_box(Color("#101840ed"),Color("#070a263d")))
	parent.add_child(panel)
	return panel

func _build_hud() -> void:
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
	message_label = _text(hud,"",Rect2(0,128,1280,102),57,YELLOW,true,true)
	message_label.add_theme_color_override("font_outline_color",INK)
	message_label.add_theme_constant_override("outline_size",15)

func show_race(trial: bool) -> void:
	mode = trial
	menu.hide()
	results.hide()
	hud.show()
	update_hud(1,1,0,0,0,0,"")

func update_hud(lap: int, position_rank: int, speed: float, time: float, charge: float, boost: float, message: String) -> void:
	rank_label.text = "TRIAL" if mode else "%d / 4" % position_rank
	lap_label.text = "LAP %d / 3" % clampi(lap,1,3)
	time_label.text = "%02d:%02d.%02d" % [int(time/60),int(time)%60,int(time*100)%100]
	speed_label.text = str(roundi(absf(speed)))
	meter_label.text = "BOOST!" if boost > 0 else ("RELEASE!" if charge >= 1 else "DRIFT")
	meter.color = YELLOW if boost > 0 else MINT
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
	menu.hide()
	results.show()
	result_label.text = result
	retry.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if options.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		show_menu()
		get_viewport().set_input_as_handled()
