extends CanvasLayer

const FONT = preload("res://type/Lilita.ttf")
const INK = Color("152045")
const TRACK = "res://main.tscn"
const COLORS = [Color("1680f8"),Color("00b69b"),Color("ff5478")]
var sound := true
var shake := true
var screen := Control.new()
var music := AudioStreamPlayer.new()
var page := ""
var game
var packed_track: PackedScene
var progress: ProgressBar
var caption: Label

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
	add_child(screen)
	screen.size = Vector2(1280,720)
	add_child(music)
	music.stream = preload("res://soundtrack/lobby.ogg")
	music.stream.loop = true
	# On the single-threaded web build, stream mixing stalls during imports
	# and shader compilation. Web Audio can loop this sample independently.
	music.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
	music.volume_db = -6.5
	if DisplayServer.get_name() != "headless": music.play()
	splash()

func clear(next: String):
	page = next
	for child in screen.get_children():
		screen.remove_child(child)
		child.queue_free()
	screen.add_child(Pattern.new())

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
	btn.flat = true
	btn.size = screen.size
	screen.add_child(btn)
	btn.pressed.connect(menu)
	var hint := text(btn,"Press to start",Vector2(640,551),44,Color.WHITE,12)
	var pulse := hint.create_tween().set_loops()
	pulse.tween_property(hint,"modulate:a",0.6,0.7)
	pulse.tween_property(hint,"modulate:a",1.0,0.7)

func _input(event):
	if page == "splash" and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		menu()
	elif page == "options" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		menu()

func menu(options := false):
	clear("options" if options else "menu")
	if options:
		text(screen,"Options",Vector2(640,138),92,Color.WHITE,19)
	else:
		logo(150,0.76)
	for i in 3:
		var btn := Button.new()
		screen.add_child(btn)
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
		if options:
			label = text(btn,["Sound","Shake","Back"][i],Vector2(160,94),56,Color.WHITE,9)
			var value := text(btn,["On" if sound else "Off","On" if shake else "Off","Menu"][i],Vector2(160,163),40,INK)
			btn.pressed.connect(func():
				if i == 2:
					menu()
					return
				if i == 0:
					sound = not sound
					music.stream_paused = not sound
					if sound and not music.playing: music.play()
				else: shake = not shake
				value.text = "On" if (sound if i == 0 else shake) else "Off"
				value.reset_size()
				value.position.x = 160-value.size.x/2
			)
		else:
			var badge := Badge.new()
			badge.kind = i
			badge.position = Vector2(160,98)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(badge)
			label = text(btn,["Race","Time Trial","Options"][i],Vector2(160,205),58,Color.WHITE,13)
			if i == 2: btn.pressed.connect(menu.bind(true))
			else: btn.pressed.connect(launch.bind(i == 1))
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
	text(screen,"W / S    Drive & brake       A / D    Steer       Space    Hop & drift      F    Item      Esc    Pause",Vector2(640,656),24,INK)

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

func launch(trial: bool):
	if page != "menu": return
	clear("loading")
	logo(260,0.87)
	caption = text(screen,"Loading",Vector2(679,447),40,INK)
	var wheel := LoadingWheel.new()
	screen.add_child(wheel)
	progress = ProgressBar.new()
	progress.position = Vector2(370,495)
	progress.size = Vector2(540,24)
	progress.show_percentage = false
	for key in ["background","fill"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		style.bg_color = INK if key == "background" else COLORS[0]
		progress.add_theme_stylebox_override(key,style)
	screen.add_child(progress)
	progress.value = 5
	await get_tree().create_timer(0.35).timeout
	# The single-threaded web export needs a draw opportunity between imports.
	# Hold the resources until the race script's preloads take ownership.
	if not packed_track:
		var pieces := ["road/circuit","island","landmarks","mountain","alpine","verge","park","cars","boulevard","coast","karts/gear","karts/bird","karts/fox","karts/turtle"]
		var assets := []
		for part in pieces:
			var asset := load("res://%s.glb" % part)
			if not asset:
				load_failed()
				return
			assets.append(asset)
			progress.value = 5 + 55.0*assets.size()/pieces.size()
			await get_tree().process_frame
		packed_track = load(TRACK)
		if not packed_track:
			load_failed()
			return
	progress.value = 65
	await get_tree().process_frame
	game = packed_track.instantiate()
	game.ui.sound = sound
	game.ui.camera_shake = shake
	game.return_requested.connect(return_home)
	add_child(game)
	progress.value = 70
	await game.prepare_tour(trial,progress)
	screen.remove_child(wheel)
	wheel.queue_free()
	music.stop()
	screen.hide()
	page = "playing"
	game.begin_tour(trial)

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
