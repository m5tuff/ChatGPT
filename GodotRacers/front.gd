extends CanvasLayer

const FONT = preload("res://type/Lilita.ttf")
const INK = Color("152045")
const TRACK = "res://main.tscn"
const COLORS = [Color("1680f8"),Color("00b69b"),Color("ff5478")]
var sound := true
const GRAPHICS := [
	{"label": "Low", "scale": 0.5, "msaa": Viewport.MSAA_DISABLED},
	{"label": "Medium", "scale": 0.75, "msaa": Viewport.MSAA_2X},
	{"label": "High", "scale": 1.0, "msaa": Viewport.MSAA_2X},
	{"label": "Ultra", "scale": 1.0, "msaa": Viewport.MSAA_4X},
]
var graphics_index := 2
var experimental_handling := true
var screen := Control.new()
var music := AudioStreamPlayer.new()
var page := ""
var phone := preload("res://touch_drive.gd").mobile()
var fullscreen_label: Label
var notice: Label
var back_button: Button
var lab_button: Button
var import_button: Button
var picker := preload("res://custom/picker.gd").new()
var heading: Control
var buttons: Array[Button] = []
var splash_button: Button
var hint: Label
var pattern: Pattern
var game
var packed_track: PackedScene
var loaded_parts := {}

var progress: ProgressBar
var caption: Label
var loading_stage: Label

# Keep the descriptions paired with the assets in import order.
const TRACK_PARTS := {
	"road/circuit": "Loading the racetrack",
	"island": "Loading trees and coastline",
	"landmarks": "Loading landmarks",
	"bay": "Building the waterfront",
	"mountain": "Loading the mountain tunnel",
	"alpine": "Loading distant peaks",
	"verge": "Loading roadside plants",
	"park": "Loading gardens",
	"cars": "Loading parked cars",
	"boulevard": "Loading city buildings",
	"coast": "Loading the harbor",
	"karts/gear": "Loading racers and karts",
	"karts/bird": "Loading racers and karts",
	"karts/fox": "Loading racers and karts",
	"karts/turtle": "Loading racers and karts",
}

class Pattern extends Control:
	func _draw():
		for y in 72:
			draw_rect(Rect2(0,y*10,1280,10),Color("fff662").lerp(Color("ffcd23"),y/72.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 754
		for row in 15:
			for col in 55:
				if (col+row)%2 or rng.randf() > (row+3)/16.0: continue
				var w := rng.randf_range(7,25)
				draw_rect(Rect2(col*25-row*4,380+row*24,w,w),Color("d791153a"))

class Badge extends Control:
	var kind: int
	func disc(p: Vector2, r: float, color: Color):
		draw_circle(p,r,color,true,-1,true)
	func _draw():
		var ink := Color("162149")
		var white := Color.WHITE
		var gold := Color("ffdc30")
		draw_set_transform(Vector2.ZERO,0.12)
		for i in 3:
			draw_line(Vector2(-119+i*12,-21+i*20),Vector2(-48,-21+i*20),Color("ffffff75"),9,true)
		match kind:
			0:
				draw_line(Vector2(-47,64),Vector2(-47,-60),ink,13,true)
				disc(Vector2(-47,-61),9,gold)
				for x in 6:
					for y in 4:
						var p := PackedVector2Array()
						for d in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
							var u: float = x+d.x
							p.append(Vector2(-43+u*19,-51+(y+d.y)*19-8*sin(u*1.04)))
						draw_colored_polygon(p,white if (x+y)%2 else ink)
			1:
				draw_line(Vector2(0,-69),Vector2(0,-40),ink,15,true)
				draw_line(Vector2(-17,-67),Vector2(17,-67),gold,14,true)
				draw_line(Vector2(46,-43),Vector2(30,-23),ink,16,true)
				disc(Vector2(0,7),59,ink)
				disc(Vector2(0,7),51,white)
				draw_arc(Vector2(0,7),39,-PI/2,-0.1,36,gold,9,true)
				draw_line(Vector2(0,7),Vector2(22,-21),ink,8,true)
				disc(Vector2(0,7),9,ink)
			2:
				for i in 8:
					var v := Vector2.RIGHT.rotated(i*TAU/8)
					draw_line(v*34,v*64,white,26,true)
				disc(Vector2.ZERO,51,white)
				disc(Vector2.ZERO,30,ink)
				disc(Vector2.ZERO,18,gold)

func _ready():
	add_child(picker)
	picker.picked.connect(import_track)
	picker.failed.connect(import_error)
	apply_graphics()
	add_child(screen)
	screen.size = Vector2(1280,720)
	if phone:
		get_window().content_scale_size = Vector2i(720,720)
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_viewport().size_changed.connect(layout)
		if OS.has_feature("web"):
			JavaScriptBridge.eval("document.querySelector('canvas').style.touchAction='none'")

	add_child(music)
	music.stream = preload("res://soundtrack/lobby.ogg")
	music.stream.loop = true
	# On the single-threaded web build, stream mixing stalls during imports
	# and shader compilation. Web Audio can loop this sample independently.
	music.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
	music.volume_db = -6.5
	if DisplayServer.get_name() != "headless": music.play()
	get_viewport().size_changed.connect(update_display)
	splash()

func clear(next: String):
	page = next
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	buttons.clear()
	pattern = Pattern.new()
	pattern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pattern.size = screen.size
	screen.add_child(pattern)
	pattern.top_level = phone
	pattern.z_index = -1
	layout.call_deferred()

func text(parent: Control, value: String, pos: Vector2, px: int, color: Color, outline := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",INK)
	label.add_theme_constant_override("outline_size",outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.size = label.get_combined_minimum_size()
	label.position = pos-label.size/2
	return label

func logo(y: float, factor: float):
	var title := Control.new()
	title.scale = Vector2.ONE*0.48
	screen.add_child(title)
	heading = title
	title.position = Vector2(640,y)
	title.rotation = -0.045
	var back := text(title,"RACERS",Vector2(0,26),161,INK,46)
	back.add_theme_color_override("font_outline_color",Color.WHITE)
	text(title,"RACERS",Vector2(0,34),161,INK,27)
	text(title,"RACERS",Vector2(0,23),161,Color("ffba21"),21)
	text(title,"RACERS",Vector2(0,16),161,Color("ffed59"),16)
	var top := text(title,"Godot",Vector2(0,-79),108,Color("49bcff"),24)
	top.add_theme_color_override("font_outline_color",Color.WHITE)
	text(title,"Godot",Vector2(0,-79),108,Color("49bcff"),13)
	spring(title,factor)

func spring(item: Control, target: float, delay := 0.0):
	if item.has_meta("motion"): item.get_meta("motion").kill()
	var tween := item.create_tween()
	item.set_meta("motion",tween)
	tween.tween_property(item,"scale",Vector2.ONE*target,0.36).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func splash():
	clear("splash")
	logo(320,1.15)
	var btn := Button.new()
	splash_button = btn
	btn.flat = true
	btn.size = screen.size
	screen.add_child(btn)
	btn.pressed.connect(menu)
	hint = text(btn,"Press to start",Vector2(640,551),44,Color.WHITE,12)
	var pulse := hint.create_tween().set_loops()
	pulse.tween_property(hint,"modulate:a",0.6,0.7)
	pulse.tween_property(hint,"modulate:a",1.0,0.7)

func _input(event):
	if page == "splash" and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		menu()
	elif page in ["options","import_error","tracks"] and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		menu()

func layout():
	if not phone or screen.get_child_count() == 0: return
	var area := get_viewport().get_visible_rect().size
	var tall := area.y > area.x
	var factor := minf(1.0,area.x/1280)
	if tall and page in ["menu","options","splash","tracks"]: factor = minf(0.9,area.y/(1640 if page=="tracks" else 1200))
	screen.scale = Vector2.ONE*factor
	screen.position = (area-screen.size*factor)/2
	pattern.scale = area/screen.size
	if page == "splash":
		splash_button.size = area/factor
		splash_button.position = -screen.position/factor
		hint.position = splash_button.size/2+Vector2(0,190)-hint.size/2
	if page == "tracks":
		heading.position.y = (-309 if tall else 122)-heading.size.y/2
		notice.position.y = (-386 if tall else 49)-notice.size.y/2
		for i in buttons.size():
			buttons[i].position = card_position(i,tall)
		back_button.position.y = 1090 if tall else 620
		import_button.position.y = back_button.position.y
	if page in ["menu","options"]:
		if page == "menu":
			heading.position.y = -116 if tall else 150
		else:
			heading.position.y = (-115 if tall else 104)-heading.size.y/2
		for i in buttons.size():
			var btn := buttons[i]
			if page=="menu":
				btn.position = Vector2(480,20+283*i) if tall else Vector2(111+369*i,312)
			else:
				btn.position = Vector2(455,-5+i*145) if tall else option_position(i)
		if page == "menu":
			notice.position.y = 851 if tall else 596
			lab_button.position = (area-screen.position)/factor-lab_button.size-Vector2(18,18)

func fullscreen() -> bool:
	if OS.has_feature("web"): return JavaScriptBridge.eval("!!(document.fullscreenElement || document.webkitFullscreenElement)")
	return get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]

func update_display():
	if page != "options": return
	if not fullscreen_label.get_parent().disabled: fullscreen_label.text = "On" if fullscreen() else "Off"

func toggle_fullscreen():
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""
			(() => {
				const d=document, el=d.documentElement;
				const exit=d.exitFullscreen || d.webkitExitFullscreen;
				const enter=el.requestFullscreen || el.webkitRequestFullscreen;
				if (d.fullscreenElement || d.webkitFullscreenElement) exit.call(d);
				else if (enter) enter.call(el)?.catch(()=>{});
			})()
		""")
	else:
		get_window().mode = Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
	await get_tree().create_timer(0.4).timeout
	update_display()

func option_position(i: int) -> Vector2:
	if i==4: return Vector2(455,491)
	return Vector2(240+430*(i%2),185+153*floori(i/2.0))

func apply_graphics():
	# Keep the HUD and touch coordinates at native resolution.
	var preset: Dictionary = GRAPHICS[graphics_index]
	get_viewport().scaling_3d_scale = preset.scale
	get_viewport().msaa_3d = preset.msaa

func options():
	heading = text(screen,"Options",Vector2(640,104),92,Color.WHITE,19)
	var names := ["Sound","Fullscreen","Graphics","Handling","Back"]
	for i in names.size():
		var btn: Button = CheckBox.new() if names[i]=="Handling" else Button.new()
		screen.add_child(btn)
		buttons.append(btn)
		btn.size = Vector2(370,120)
		btn.pivot_offset = btn.size/2
		btn.position = option_position(i)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var style := StyleBoxFlat.new()
		style.bg_color = COLORS[i%3] if i!=names.size()-1 else INK
		style.set_corner_radius_all(24)
		style.set_border_width_all(5)
		style.border_color = Color.WHITE
		style.shadow_color = Color("bb751c80")
		style.shadow_offset = Vector2(0,7)
		for state in ["normal","hover","pressed","hover_pressed","focus"]: btn.add_theme_stylebox_override(state,style)
		btn.focus_entered.connect(spring.bind(btn,1.05))
		btn.focus_exited.connect(spring.bind(btn,1.0))
		btn.mouse_entered.connect(btn.grab_focus)
		btn.button_down.connect(spring.bind(btn,0.94))
		btn.button_up.connect(spring.bind(btn,1.05))
		if i==0: btn.grab_focus()
		if names[i]=="Handling":
			btn.add_theme_icon_override("checked",preload("res://handling_on.svg"))
			btn.add_theme_icon_override("unchecked",preload("res://handling_off.svg"))
			style.content_margin_left = 22
			text(btn,"Experimental",Vector2(202,39),40,Color.WHITE,7)
			text(btn,"handling",Vector2(202,86),32,INK)
			btn.button_pressed = experimental_handling
			btn.toggled.connect(func(enabled: bool): experimental_handling = enabled)
			continue
		if names[i]=="Back":
			text(btn,"Back",Vector2(185,60),46,Color.WHITE)
			btn.pressed.connect(menu)
			continue
		text(btn,names[i],Vector2(185,39),43,Color.WHITE,7)
		var value := text(btn,"",Vector2(185,86),32,INK)
		value.position.x=0
		value.size.x=370
		match names[i]:
			"Graphics":
				value.text = GRAPHICS[graphics_index].label
				btn.pressed.connect(func():
					graphics_index = (graphics_index + 1) % GRAPHICS.size()
					apply_graphics()
					value.text = GRAPHICS[graphics_index].label
				)
			"Fullscreen":
				fullscreen_label=value
				update_display()
				btn.pressed.connect(toggle_fullscreen)
			"Sound":
				value.text="On" if sound else "Off"
				btn.pressed.connect(func():
					sound = not sound
					music.stream_paused = not sound
					if sound and not music.playing: music.play()
					value.text="On" if sound else "Off"
				)
	if OS.has_feature("web") and not JavaScriptBridge.eval("!!(document.fullscreenEnabled || document.webkitFullscreenEnabled)"):
		fullscreen_label.text = "Unavailable"
		fullscreen_label.get_parent().disabled = true

func menu(show_options := false):
	clear("options" if show_options else "menu")
	if show_options:
		options()
		return
	logo(150,0.76)
	for i in 3:
		var btn := Button.new()
		screen.add_child(btn)
		buttons.append(btn)
		btn.size = Vector2(320,245)
		btn.pivot_offset = btn.size/2
		btn.position = Vector2(111+369*i,312)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(26)
		style.set_border_width_all(7)
		style.border_color = Color.WHITE
		style.bg_color = COLORS[i]
		style.shadow_color = Color("bb751c80")
		style.shadow_offset = Vector2(0,9)
		style.shadow_size = 3
		for state in ["normal","hover","pressed","focus"]:
			btn.add_theme_stylebox_override(state,style)
		var focus := StyleBoxFlat.new()
		focus.set_expand_margin_all(6)
		focus.set_corner_radius_all(30)
		focus.set_border_width_all(6)
		focus.draw_center = false
		focus.border_color = INK
		btn.add_theme_stylebox_override("focus",focus)
		var label: Label
		var badge := Badge.new()
		badge.kind = i
		badge.position = Vector2(160,98)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(badge)
		label = text(btn,["Race","Time Trial","Options"][i],Vector2(160,205),58,Color.WHITE,13)
		if i == 2: btn.pressed.connect(menu.bind(true))
		else: btn.pressed.connect(choose_track.bind(i == 1))
		label.pivot_offset = label.size/2
		btn.focus_entered.connect(func():
			spring(btn,1.085)
			spring(label,1.12)
		)
		btn.focus_exited.connect(func():
			spring(btn,1)
			spring(label,1)
		)
		btn.mouse_entered.connect(btn.grab_focus)
		btn.button_down.connect(spring.bind(btn,0.94))
		btn.button_up.connect(spring.bind(btn,1.085))
		btn.scale = Vector2.ONE*0.55
		if i == 0: btn.grab_focus()
		spring(btn,1.085 if i==0 else 1.0,i*0.065)
	notice = text(screen,"Stick   Drive     Space   Hop / drift     F   Item" if phone else "W / S    Drive & brake       A / D    Steer       Space    Hop & drift      F    Item      Esc    Pause",Vector2(640,610),24,INK)
	lab_button = pill_button("Gravity Lab",Vector2(1082,648),180,launch_lab)

const COURSE_KEYS := ["sunberry","beach","city","chess","canyon","purr"]

func card_position(i: int,tall: bool) -> Vector2:
	if tall: return Vector2(448,-252+i*215)
	if i < 3: return Vector2(30+i*418,172)
	return Vector2(30+(i-3)*418,389)

func beach_available() -> bool:
	return ResourceLoader.exists("res://tracks/beach.glb") and FileAccess.file_exists("res://road/beach.json")

func choose_track(trial: bool):
	clear("tracks")
	heading = text(screen,"Choose a track",Vector2(640,122),78,Color.WHITE,18)
	notice = text(screen,"TIME TRIAL    /    3 LAPS" if trial else "RACE    /    3 LAPS",Vector2(640,49),28,INK)
	var courses := [
		["Sunberry Bay",preload("res://tracks/sunberry.svg"),Color("1465d8")],
		["Castaway Cove",preload("res://tracks/beach.svg"),Color("009b88")],
		["Skyline Circuit",preload("res://tracks/city.svg"),Color("007acb")],
		["Checkmate Gardens",preload("res://tracks/chess.svg"),Color("b8492a")],
		["Copper Canyon",preload("res://tracks/canyon.svg"),Color("aa2351")],
		["Purrloom Heights",preload("res://tracks/purr.svg"),Color("753895")],
	]
	for i in courses.size():
		var card := Button.new()
		screen.add_child(card)
		buttons.append(card)
		card.size = Vector2(384,194)
		card.pivot_offset = card.size/2
		card.position = card_position(i,false)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var frame := StyleBoxFlat.new()
		frame.set_corner_radius_all(26)
		frame.shadow_color = Color("ae690968")
		frame.shadow_offset = Vector2(0,10)
		frame.shadow_size = 3
		frame.bg_color = courses[i][2]
		frame.border_color = Color.WHITE
		frame.set_border_width_all(7)
		for state in ["normal","hover","pressed"]:
			card.add_theme_stylebox_override(state,frame)
		var focus := StyleBoxFlat.new()
		focus.set_expand_margin_all(6)
		focus.set_corner_radius_all(31)
		focus.set_border_width_all(6)
		focus.draw_center = false
		focus.border_color = INK
		card.add_theme_stylebox_override("focus",focus)
		var mask := Panel.new()
		mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		mask.position = Vector2(10,10)
		mask.size = Vector2(364,126)
		var corners := StyleBoxFlat.new()
		corners.set_corner_radius_all(16)
		corners.bg_color = Color.WHITE
		mask.add_theme_stylebox_override("panel",corners)
		card.add_child(mask)
		var picture := TextureRect.new()
		picture.texture = courses[i][1]
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.size = mask.size
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mask.add_child(picture)
		text(card,courses[i][0],Vector2(192,160),35,Color.WHITE,8)
		card.focus_entered.connect(spring.bind(card,1.05))
		card.focus_exited.connect(spring.bind(card,1.0))
		card.mouse_entered.connect(card.grab_focus)
		card.button_down.connect(spring.bind(card,0.96))
		card.button_up.connect(spring.bind(card,1.05))
		if i == 1 and not beach_available():
			card.disabled = true
			card.focus_mode = Control.FOCUS_NONE
			card.mouse_default_cursor_shape = Control.CURSOR_ARROW
			card.add_theme_stylebox_override("disabled",frame)
			card.modulate = Color(0.86,0.86,0.86)
			text(card,"Awaiting track files",Vector2(192,103),27,Color.WHITE,10)
		else:
			card.pressed.connect(launch.bind(trial,i))
		card.scale = Vector2.ONE*0.65
		if i == 0: card.grab_focus()
		spring(card,1.05 if i==0 else 1.0,i*0.065)
	back_button = pill_button("Back",Vector2(394,620),164,menu)
	import_button = pill_button("Import Custom Track",Vector2(580,620),306,picker.choose)
	import_button.tooltip_text = "Solo test drive • Blender or GLB"

func pill_button(title: String,pos: Vector2,width: int,action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",26)
	for state in ["normal","hover","focus","pressed"]:
		var pill := StyleBoxFlat.new()
		pill.set_corner_radius_all(26)
		pill.bg_color = INK if state=="normal" else Color("6244cd")
		pill.set_border_width_all(3)
		pill.border_color = Color.WHITE
		button.add_theme_stylebox_override(state,pill)
	button.position = pos
	button.size = Vector2(width,54)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	screen.add_child(button)
	return button

func import_error(reason: String):
	clear("import_error")
	logo(176,0.65)
	text(screen,"Couldn’t load track",Vector2(640,337),48,INK)
	var detail := text(screen,reason,Vector2.ZERO,28,INK)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size = Vector2(800,112)
	detail.position = Vector2(240,390)
	pill_button("Back to menu",Vector2(520,536),240,menu).grab_focus()

func import_track(path: String,bytes: PackedByteArray):
	if page != "tracks": return
	var wheel := begin_loading("Reading custom track")
	var converter := preload("res://custom/convert.gd").new()
	await loading_step("Converting track geometry",22)
	var model: Node3D
	if OS.has_feature("web") or not bytes.is_empty():
		model = converter.decode(path.get_extension().to_lower(),bytes)
	else:
		model = await converter.desktop(path,get_tree())
	if not model:
		import_error(converter.error)
		return
	await loading_step("Building collision meshes",55)
	game = load("res://custom/drive.gd").new()
	game.ui.phone = phone
	game.ui.sound = sound
	game.experimental = experimental_handling
	add_child(game)
	game.set_physics_process(false)
	game.set_process_input(false)
	var reason: String = await game.setup(model,loading_step)
	if not reason.is_empty():
		game.queue_free()
		game = null
		import_error(reason)
		return
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	await loading_step("Ready to drive!",100)
	finish_loading(wheel)
	game.return_requested.connect(return_home)
	game.set_process_input(true)
	game.set_physics_process(true)
	game.engine.active(sound)

func launch_lab():
	if page != "menu": return
	var wheel := begin_loading("Preparing Gravity Lab")
	await get_tree().create_timer(0.35).timeout
	await loading_step("Loading Gravity Lab",15)
	var scene := load("res://gravity/lab.tscn") as PackedScene
	if not scene:
		load_failed()
		return
	await loading_step("Building the planets and tower",35)
	game = scene.instantiate()
	game.phone = phone
	game.sound = sound
	game.staged = true
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.return_requested.connect(return_home)
	add_child(game)
	await game.setup(loading_step)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	await loading_step("Ready to drive!",100)
	finish_loading(wheel)
	game.process_mode = Node.PROCESS_MODE_INHERIT
	game.engine.active(sound)

class LoadingWheel extends Node2D:
	const ART := """
	<svg xmlns="http://www.w3.org/2000/svg" width="56" height="56" viewBox="0 0 56 56">
		<circle cx="28" cy="28" r="26" fill="#152045" stroke="white" stroke-width="3"/>
		<circle cx="28" cy="28" r="17" fill="#1680f8" stroke="#394673" stroke-width="2"/>
		<path d="M28 11 V45 M13 19 L43 37 M13 37 L43 19" stroke="white" stroke-width="5"/>
		<circle cx="28" cy="28" r="7" fill="#ffdc30" stroke="#152045" stroke-width="3"/>
		<path d="M13 13 Q24 3 37 9" stroke="#ffdc30" stroke-width="4" fill="none" stroke-linecap="round"/>
	</svg>
	"""
	var overlay: JavaScriptObject

	func _ready():
		position = Vector2(557,447)
		# A compositor animation can keep turning when WebGL blocks the
		# main thread. Match the game's centered, letterboxed 1280x720 canvas.
		if OS.has_feature("web"):
			var document := JavaScriptBridge.get_interface("document")
			overlay = document.createElement("img")
			overlay.alt = "Loading"
			overlay.src = "data:image/svg+xml;base64," + Marshalls.utf8_to_base64(ART)
			overlay.style.cssText = "position:fixed;pointer-events:none;z-index:10;will-change:transform;" + \
				"font-size:min(0.078125vw,0.138889vh);width:56em;height:56em;" + \
				"left:calc(50vw - 111em);top:calc(50vh + 59em)"
			document.body.appendChild(overlay)
			var frames: JavaScriptObject = JavaScriptBridge.create_object("Object")
			frames.transform = JavaScriptBridge.create_object("Array","rotate(0turn)","rotate(1turn)")
			var timing: JavaScriptObject = JavaScriptBridge.create_object("Object")
			timing.duration = 900
			timing.iterations = INF
			overlay.animate(frames,timing)
			return
		var art := Image.new()
		art.load_svg_from_string(ART,2)
		var wheel := Sprite2D.new()
		wheel.texture = ImageTexture.create_from_image(art)
		wheel.scale = Vector2.ONE*0.5
		add_child(wheel)
		create_tween().set_loops().tween_property(self,"rotation",TAU,0.9).from(0.0)

	func _exit_tree():
		if overlay: overlay.remove()

class LoadingBar extends ProgressBar:
	var track: JavaScriptObject
	var fill: JavaScriptObject

	func _ready():
		step = 0.01
		if not OS.has_feature("web"): return
		# Like the wheel, animate on the browser compositor while WebGL is busy.
		# The fill tracks completed work. The moving highlight indicates activity.
		var document := JavaScriptBridge.get_interface("document")
		track = document.createElement("div")
		track.style.cssText = "position:fixed;pointer-events:none;z-index:10;overflow:hidden;" + \
			"font-size:min(0.078125vw,0.138889vh);width:540em;height:24em;border-radius:12em;" + \
			"left:calc(50vw - 270em);top:calc(50vh + 135em);background:#152045"
		fill = document.createElement("div")
		fill.style.cssText = "height:100%;background:#1680f8;overflow:hidden;will-change:transform;" + \
			"transform-origin:left;transform:scaleX(0);transition:transform 240ms ease-out"
		var glint = document.createElement("div")
		glint.style.cssText = "height:100%;will-change:transform;background:linear-gradient(100deg,transparent 28%,#ffffff66,transparent 72%)"
		var frames: JavaScriptObject = JavaScriptBridge.create_object("Object")
		frames.transform = JavaScriptBridge.create_object("Array","translateX(-80%)","translateX(80%)")
		var timing: JavaScriptObject = JavaScriptBridge.create_object("Object")
		timing.duration = 1250
		timing.iterations = INF
		fill.appendChild(glint)
		track.appendChild(fill)
		document.body.appendChild(track)
		glint.animate(frames,timing)
		hide()
		value_changed.connect(func(amount: float):
			if amount >= max_value: fill.style.transition = "none"
			fill.style.transform = "scaleX(%f)" % ratio
		)

	func _exit_tree():
		if track: track.remove()

func loading_step(message: String, amount: float):
	loading_stage.text = message
	progress.value = amount
	await get_tree().process_frame

func begin_loading(title: String) -> LoadingWheel:
	clear("loading")
	logo(260,0.87)
	caption = text(screen,"Loading",Vector2(679,447),40,INK)
	var wheel := LoadingWheel.new()
	screen.add_child(wheel)
	progress = LoadingBar.new()
	progress.position = Vector2(370,495)
	progress.size = Vector2(540,24)
	progress.show_percentage = false
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		style.bg_color = INK if key == "background" else COLORS[0]
		progress.add_theme_stylebox_override(key,style)
	screen.add_child(progress)
	loading_stage = text(screen,title,Vector2(640,557),32,INK)
	loading_stage.position.x = 370
	loading_stage.size.x = 540
	progress.value = 5
	return wheel

func launch(trial: bool, course := 0):
	if page not in ["menu","tracks"]: return
	if course == 1 and not beach_available():
		load_failed()
		return
	var wheel := begin_loading("Preparing the race")
	if sound and OS.has_feature("web"):
		for i in 3:
			await get_tree().process_frame
			preload("res://race_score.gd").load_song(i, true)
	else:
		await get_tree().create_timer(0.35).timeout
	# The single-threaded web export needs a draw opportunity between imports.
	# Keep the GLBs across restarts. Only load models for the selected course.
	var parts := TRACK_PARTS
	if course != 0:
		var key: String = COURSE_KEYS[course]
		parts = {"tracks/"+key: "Loading Purrloom Heights" if key=="purr" else "Loading "+key.capitalize()+" Track"}
		for part in TRACK_PARTS:
			if part.begins_with("karts/"): parts[part] = TRACK_PARTS[part]
	var pending := []
	for part in parts:
		if not loaded_parts.has(part): pending.append(part)
	for i in pending.size():
		var part: String = pending[i]
		loading_stage.text = parts[part]
		await get_tree().process_frame
		var asset := load("res://%s.glb" % part)
		if not asset:
			load_failed()
			return
		loaded_parts[part] = asset
		progress.value = 5 + 23.0*(i+1)/pending.size()
	if not packed_track:
		loading_stage.text = "Loading race systems"
		await get_tree().process_frame
		packed_track = load(TRACK)
		if not packed_track:
			load_failed()
			return
	await loading_step("Preparing sky and lighting", 30)
	game = packed_track.instantiate()
	if course == 1: game.use_beach(load("res://tracks/beach.gd").new())
	if course >= 2: game.use_legacy(COURSE_KEYS[course])
	game.ui.phone = phone
	game.ui.sound = sound
	game.ui.experimental.set_pressed_no_signal(experimental_handling)
	game.ui.experimental.toggled.connect(func(enabled: bool): experimental_handling = enabled)
	game.return_requested.connect(return_home)
	game.state = "loading"
	add_child(game)
	# Keep every real draw pass, but use smaller render targets while the
	# loading canvas covers the track. MSAA and the 2D canvas stay unchanged.
	var viewport := get_viewport()
	var race_scale := viewport.scaling_3d_scale
	var web := OS.has_feature("web")
	const SHADOW := "rendering/lights_and_shadows/directional_shadow/"
	var shadow_bits: bool = ProjectSettings.get_setting_with_override(SHADOW + "16_bits")
	if web:
		viewport.scaling_3d_scale = 0.25
		RenderingServer.directional_shadow_atlas_set_size(512, shadow_bits)
	await game.setup(loading_step)
	await game.prepare_tour(trial,progress,loading_stage)
	if web:
		viewport.scaling_3d_scale = race_scale
		var shadow_size: int = ProjectSettings.get_setting_with_override(SHADOW + "size")
		RenderingServer.directional_shadow_atlas_set_size(shadow_size, shadow_bits)
		# Allocate the race targets and draw the opening view before revealing it.
		await RenderingServer.frame_post_draw
	if sound and OS.has_feature("web"):
		await game.score.prepare(loading_step)
	loading_stage.text = "Ready to race!"
	progress.value = 100
	await get_tree().process_frame
	finish_loading(wheel)
	game.begin_tour(trial)

func finish_loading(wheel: LoadingWheel):
	screen.remove_child(progress)
	progress.queue_free()
	screen.remove_child(wheel)
	wheel.queue_free()
	music.stop()
	screen.hide()
	page = "playing"

func load_failed():
	clear("failed")
	caption = text(screen,"Track unavailable",Vector2(640,447),40,INK)
	await get_tree().create_timer(2).timeout
	menu()

func return_home():
	game.queue_free()
	game = null
	if sound: music.play()
	screen.show()
	menu()
