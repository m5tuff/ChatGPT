extends RefCounted

const ART := preload("res://assets/hud.png")
const WEAPONS := ["pistol", "laser", "shotgun", "grenade"]
const ICONS := ["damage", "rate", "health", "speed", "dash", "multishot", "armor",
	"magnet", "crit", "bounce", "blast", "pierce", "speed_move"]


static func _slice(x: int, y: int, w: int, h: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = ART
	tex.region = Rect2(x, y, w, h)
	return tex


static func weapon_icon(key: String) -> Texture2D:
	return _slice(maxi(0, WEAPONS.find(key)) * 32, 212, 32, 16)


static func _place(parent: Node, item: Control, box: Rect2) -> void:
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.position = box.position
	item.size = box.size
	parent.add_child(item)


static func _picture(parent: Node, tex: Texture2D, box: Rect2) -> TextureRect:
	var img := TextureRect.new()
	img.texture = tex
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(parent, img, box)
	return img


static func _label(parent: Node, message: String, box: Rect2, size: int, tint := "#ffe4a8") -> Label:
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(tint))
	label.add_theme_color_override("font_outline_color", Color("#100b20"))
	label.add_theme_constant_override("outline_size", 5)
	if size >= 20:
		var strong := FontVariation.new()
		strong.base_font = ThemeDB.fallback_font
		strong.variation_embolden = 0.65
		label.add_theme_font_override("font", strong)
	_place(parent, label, box)
	return label


static func _block(parent: Node, box: Rect2, tint: String) -> ColorRect:
	var block := ColorRect.new()
	block.color = Color(tint)
	_place(parent, block, box)
	return block


static func build(g) -> void:
	var layer := CanvasLayer.new()
	g.hud_layer = layer
	layer.layer = 10
	g.add_child(layer)
	_picture(layer, _slice(328,252,152,42), Rect2(16,16,304,84))
	_picture(layer, _slice(0,164,44,44), Rect2(12,14,88,88))
	var heart := _slice(48,164,13,12)
	for i in range(5):
		_picture(layer, heart, Rect2(108+i*26,30,26,24)).name = "Heart%d" % i
	_label(layer, "", Rect2(237,29,65,24), 15).name = "Health"
	g.hp_bar = ProgressBar.new()
	g.hp_bar.show_percentage = false
	for key in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#401b32" if key == "background" else "#ff4957")
		g.hp_bar.add_theme_stylebox_override(key,style)
	_place(layer,g.hp_bar,Rect2(110,56,190,4))
	_label(layer, "DASH", Rect2(107,62,47,22), 13, "#a2fac8")
	_block(layer,Rect2(160,69,140,10),"#382644")
	_block(layer,Rect2(160,69,140,10),"#50da93").name = "Dash"
	_block(layer,Rect2(160,69,140,3),"#aeffb9").name = "Shine"
	_picture(layer, _slice(202,252,122,36), Rect2(518,12,244,72))
	g.hud_label = _label(layer, "", Rect2(518,18,244,32), 23)
	_label(layer, "", Rect2(518,47,244,23), 14, "#f7ba64").name = "Score"
	_picture(layer, _slice(262,164,104,80), Rect2(1056,14,208,160))
	var map := Image.create(60,40,false,Image.FORMAT_RGBA8)
	map.fill(Color("#100d20"))
	for cell in g.walkable_cells:
		map.set_pixelv(cell,Color("#37616b"))
	_picture(layer, ImageTexture.create_from_image(map), Rect2(1070,34,180,120))
	_block(layer,Rect2(1214,70,9,9),"#fd5259")
	for i in range(g.SURVIVORS.size()):
		_block(layer,Rect2(Vector2(1068,32)+Vector2(g.SURVIVORS[i])*3,Vector2(7,7)),
			"#ffca54").name = "NPC%d" % i
	_block(layer,Rect2(0,0,9,9),"#eefff6").name = "Pin"
	_picture(layer, _slice(202,252,122,36), Rect2(16,632,244,72))
	_picture(layer,weapon_icon(g.weapon),Rect2(36,645,86,43)).name = "Gun"
	_label(layer,"",Rect2(124,643,115,26),18).name = "Weapon"
	_label(layer,"",Rect2(121,669,120,21),12,"#89f3ce").name = "Stats"
	_block(layer,Rect2(0,0,1280,720),"#0d071ec9").name = "Shade"
	g.overlay_label = _label(layer,"",Rect2(0,0,1280,720),38)
	_label(layer,"WASD / arrows   MOVE      Mouse   AIM & FIRE      Space   DASH",
		Rect2(220,454,840,32), 18,"#83efd5").name = "Controls"
	update(g)


static func update(g) -> void:
	var layer: CanvasLayer = g.hud_layer
	if not layer:
		return
	g.hud_label.text = "WAVE   %02d / 10" % g.wave
	layer.get_node("Score").text = "%d KILLS    %06d PTS" % [g.kills, g.score]
	g.hp_bar.max_value = g.max_hp
	g.hp_bar.value = g.player_hp
	layer.get_node("Health").text = "%d HP" % ceili(maxf(0,g.player_hp))
	for i in range(5):
		layer.get_node("Heart%d" % i).modulate = Color.WHITE if g.player_hp*5 > i*g.max_hp else Color("#382237")
	var length := roundf(140 * clampf(1.0-g.dash_cooldown/1.15,0,1))
	layer.get_node("Dash").size.x = length
	layer.get_node("Shine").size.x = length
	layer.get_node("Pin").position = Vector2(1067,31)+Vector2(g._cell_for(g.player))*3
	for i in range(g.SURVIVORS.size()):
		layer.get_node("NPC%d" % i).visible = not g.rescued.has(i)
	if layer.get_node("Weapon").text != g.weapon.to_upper():
		layer.get_node("Gun").texture = weapon_icon(g.weapon)
		layer.get_node("Weapon").text = g.weapon.to_upper()
	layer.get_node("Stats").text = "%d SHOT   %d%% ARM" % [g.extra_shots + (6 if g.weapon == "shotgun" else 1), int(g.armor*100)]
	g.overlay_label.visible = g.paused or g.game_over
	layer.get_node("Shade").visible = g.overlay_label.visible
	layer.get_node("Controls").visible = g.paused
	if g.paused:
		g.overlay_label.text = "PAUSED\nPress ESC to continue"
	elif g.game_over and g.player_hp <= 0.0:
		g.overlay_label.text = "ROOM OVERRUN\nPress R to run it back"
	elif g.game_over:
		g.overlay_label.text = "ROOM SECURED!   %d / 3 rescued\nPress R to play again" % g.rescued.size()


static func cards(g) -> void:
	if g.upgrade_layer:
		g.upgrade_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 20
	g.add_child(layer)
	g.upgrade_layer = layer
	var shade := _block(layer,Rect2(0,0,1280,720),"#09061bea")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_picture(layer,_slice(0,252,198,36),Rect2(343,74,594,108))
	_label(layer,"LEVEL UP",Rect2(343,74,594,108),51,"#ffcf64")
	_label(layer,"CHOOSE ONE UPGRADE",Rect2(340,186,600,35),20)
	for i in range(g.upgrade_choices.size()):
		var choice: Dictionary = g.upgrade_choices[i]
		var button := Button.new()
		button.position = Vector2(164+i*328,244)
		button.size = Vector2(296,324)
		button.pivot_offset = button.size/2
		button.flat = true
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		layer.add_child(button)
		_picture(button,_slice(i*152,0,148,162),Rect2(0,0,296,324))
		var icon := maxi(0, ICONS.find(choice.kind))
		_picture(button,_slice(icon*20,229,20,20),Rect2(108,52,80,80))
		_label(button,choice.name,Rect2(12,175,272,35),21)
		var desc := _label(button,choice.desc,Rect2(25,210,246,61),17,"#fff6e6")
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(button,"[ %d ]   SELECT" % (i + 1),Rect2(20,278,256,30),15,"#ffd262")
		button.mouse_entered.connect(func(): button.scale = Vector2.ONE*1.04)
		button.mouse_exited.connect(func(): button.scale = Vector2.ONE)
		button.pressed.connect(g._choose_upgrade.bind(i))
