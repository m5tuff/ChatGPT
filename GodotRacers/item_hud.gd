extends Control
## Crosshair and pickup card in the same 1280 × 720 canvas as the race HUD.
const RADIUS := 60.0
const NAVY := Color("#101840ed")
const INK := Color("#080e30")
const MINT := Color("#49f6ce")
const GOLD := Color("#ffde44")
const PINK := Color("#ff6993")
const SKY := Color("#81dbff")
const WHITE := Color.WHITE
const COLORS := [WHITE, SKY, PINK, GOLD, MINT]
const TITLES := ["", "BEACH BALL", "ROCKETS", "TURBO", "SLAP"]
const HEADING := preload("res://type/Lilita.ttf")
var aiming := false
var rear := false
var active_turbo := false
var cooldown := 0.0
var _kind := 0
var _ammo := 0
var _remaining := 0.0
var _aim := Vector2.ZERO
var _lock := 0.0
var _damage := 0.0
var _panel := StyleBoxFlat.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.bg_color = NAVY
	_panel.set_corner_radius_all(18)

func display(kind: int, ammo: int, remaining: float, aim: Vector2, lock_time: float, damage: float) -> void:
	if kind == 0 and _kind == 0 and damage <= 0 and _damage <= 0: return
	_kind = kind
	_ammo = ammo
	_remaining = remaining
	_aim = aim
	_lock = clampf(lock_time / 2.0, 0, 1)
	_damage = damage
	queue_redraw()

var wheel_angle := 0.0

func spin(winner:int,progress:float):
	_kind = 5
	_damage = 0
	wheel_angle = (TAU*3-(winner-1)*PI/2)*(1-pow(1-progress,2.4))
	queue_redraw()

func _wheel():
	var center := Vector2(115,210)
	draw_circle(center,88,NAVY,true,-1,true)
	draw_arc(center,82,0,TAU,92,WHITE,4,true)
	for i in 4:
		var pos := center+Vector2.UP.rotated(wheel_angle+i*PI/2)*50
		draw_circle(pos,30,INK,true,-1,true)
		draw_arc(pos,29,0,TAU,40,COLORS[i+1],3,true)
		draw_set_transform(pos,0,Vector2.ONE*0.75)
		match i:
			0: _ball()
			1: _rocket(pos,0.75)
			2: _lightning()
			3: _hand()
		draw_set_transform(Vector2.ZERO)
	draw_colored_polygon([center+Vector2(-16,-94),center+Vector2(16,-94),center+Vector2(0,-68)],GOLD)
	draw_circle(center,12,GOLD,true,-1,true)
	draw_circle(center,6,INK,true,-1,true)

func _draw() -> void:
	if _kind == 5:
		_wheel()
		return
	if _damage > 0:
		draw_style_box(_panel, Rect2(540,603,200,60))
		draw_string(HEADING,Vector2(540,634),"RECOVERING",HORIZONTAL_ALIGNMENT_CENTER,200,23,PINK)
		draw_line(Vector2(560,646),Vector2(720,646),Color("#404a78"),6)
		draw_line(Vector2(560,646),Vector2(560+160*(1-_damage/2),646),PINK,6)
		return
	if not _kind: return
	var accent: Color = COLORS[_kind]
	var center := Vector2(81,172)
	draw_style_box(_panel, Rect2(30,120,292,104))
	draw_circle(center,38,INK,true,-1,true)
	var time_fraction := 1.0
	if _kind == 3 or _kind == 4:
		time_fraction = clampf(_remaining / (10 if _kind == 3 else 20),0,1)
	draw_arc(center,37,0,TAU,64,Color("#404a78"),4,true)
	draw_arc(center,37,-PI/2,-PI/2+TAU*time_fraction,64,accent,4,true)
	draw_set_transform(center)
	var title: String = TITLES[_kind]
	var action := "F   Throw"
	var hint := "Space   Hop / drift"
	match _kind:
		1: _ball()
		2:
			_rocket()
			title += "   ×%d" % _ammo
			action = "F   Fire • Hold to lock" if aiming else "F   Enter aim mode"
			hint = "A/D aim  W front  S rear" if aiming else "Space   Hop / drift"
		3:
			_lightning()
			title += "   %.1fs" % _remaining
			action = "Full power" if active_turbo else "F   Activate"
			hint = "SPACE   Hop / drift"
		4:
			_hand()
			title += "   ×%d    %ds" % [_ammo,ceili(_remaining)]
			action = "F   Strike" if cooldown <= 0 else "Ready in %.1fs" % cooldown
	draw_set_transform(Vector2.ZERO)
	draw_string(HEADING, Vector2(132,155), title,HORIZONTAL_ALIGNMENT_LEFT,-1,25,accent)
	draw_string(ThemeDB.fallback_font,Vector2(132,182),action,HORIZONTAL_ALIGNMENT_LEFT,-1,17,WHITE)
	draw_string(ThemeDB.fallback_font,Vector2(132,205),hint,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("#cfdafe"))
	if _kind == 2 and aiming:
		draw_style_box(_panel,Rect2(568,26,144,42))
		draw_string(HEADING,Vector2(568,55),"REAR" if rear else "FRONT",HORIZONTAL_ALIGNMENT_CENTER,144,22,GOLD if rear else MINT)
		_crosshair()

func _crosshair() -> void:
	var color := MINT if _lock >= 1 else WHITE
	draw_arc(_aim,RADIUS,0,TAU,80,INK,5,true)
	draw_arc(_aim,RADIUS,0,TAU,80,color,2.5,true)
	for axis in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(_aim+axis*46,_aim+axis*66,INK,6,true)
		draw_line(_aim+axis*47,_aim+axis*65,color,3,true)
	draw_circle(_aim,4,INK,true,-1,true)
	draw_circle(_aim,2,color,true,-1,true)
	if _lock <= 0: return
	draw_arc(_aim,RADIUS,-PI/2,-PI/2+TAU*_lock,80,MINT if _lock >= 1 else GOLD,6,true)
	var anchor := Vector2(clampf(_aim.x,94,1186),_aim.y+(95 if _aim.y < 606 else -80))
	var label := "LOCKED  •  RELEASE" if _lock >= 1 else "LOCK  %.1fs" % (2*(1-_lock))
	draw_style_box(_panel,Rect2(anchor-Vector2(92,24),Vector2(184,34)))
	draw_string(HEADING,anchor-Vector2(92,0),label,HORIZONTAL_ALIGNMENT_CENTER,184,19,MINT if _lock >= 1 else GOLD)

func _ball() -> void:
	draw_circle(Vector2.ZERO,26,WHITE,true,-1,true)
	var hub := Vector2(-7,-10)
	for i in 3:
		var points := PackedVector2Array([hub])
		for j in 17:
			points.append(Vector2.from_angle((i*2+j/16.0)*PI/3)*26)
		draw_colored_polygon(points,[Color("#ff495f"),SKY,GOLD][i])
	draw_circle(hub,6,WHITE,true,-1,true)
	draw_circle(hub,3,Color("#f5ae23"),true,-1,true)

func _rocket(pos := Vector2(81,172), factor := 1.0) -> void:
	draw_set_transform(pos,PI/4,Vector2.ONE*factor)
	draw_colored_polygon([Vector2(-7,13),Vector2(0,32),Vector2(7,13)],GOLD)
	draw_colored_polygon([Vector2(-19,20),Vector2(-17,5),Vector2(0,-5),Vector2(17,5),Vector2(19,20),Vector2(0,11)],PINK)
	draw_colored_polygon([Vector2(-9,15),Vector2(-11,-9),Vector2(0,-28),Vector2(11,-9),Vector2(9,15)],WHITE)
	draw_colored_polygon([Vector2(-11,-9),Vector2(0,-28),Vector2(11,-9)],Color("#ff4554"))
	draw_circle(Vector2(0,1),7,INK,true,-1,true)
	draw_circle(Vector2(0,1),5,SKY,true,-1,true)

func _lightning() -> void:
	draw_colored_polygon([Vector2(3,-27),Vector2(21,-27),Vector2(5,-5),Vector2(20,-5),Vector2(-10,29),Vector2(-3,6),Vector2(-20,6)],GOLD)
	draw_line(Vector2(5,-22),Vector2(-9,-1),WHITE,3,true)

func _hand() -> void:
	for i in 4:
		var x := i*10-13
		var tip: int = [-19,-24,-21,-14][i]
		draw_line(Vector2(x,2),Vector2(x,tip),WHITE,8,true)
		draw_circle(Vector2(x,tip),4,MINT,true,-1,true)
		draw_line(Vector2(x-4,tip+6),Vector2(x+4,tip+6),INK,2)
	draw_line(Vector2(-11,13),Vector2(-26,-3),WHITE,9,true)
	draw_circle(Vector2(-26,-3),4.5,MINT,true,-1,true)
	draw_rect(Rect2(-17,1,38,16),WHITE)
	draw_rect(Rect2(-12,18,28,8),MINT)
	draw_circle(Vector2(2,9),7,INK,true,-1,true)
	draw_circle(Vector2(2,9),4,MINT,true,-1,true)
