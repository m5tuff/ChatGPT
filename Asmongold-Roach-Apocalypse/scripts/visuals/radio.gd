extends Node2D
## Rescue beacons and radio subtitles. Drawn on the HUD layer.
const NAMES := ["MIRA  /  THE KEEPER", "PIP  /  THE FERRYMAN", "VESPER  /  THE ALCHEMIST"]
const LINES := [
	"I rang the flood bell. Something below rang back. Find Pip in the east.  +25 HP",
	"The King stole our bell to call his brood. The chapel keeper knows how to silence it.  +1 bounce",
	"The bell is inside his crown. Shatter it and the tunnels will go quiet.  +20% damage"
]
const WAVES := [
	"The drowned bell is ringing. Find three survivors and break the Roach King's crown.",
	"That clicking is getting closer. Walk over fallen weapons to equip them. Q switches guns.",
	"The east passage leads to the flooded works. Look for a gold beacon.",
	"The bell rings twice for every blow. Have you tried bouncing shots around corners?",
	"The northern chapel is still lit. Someone there knows what woke the King.",
	"The brood is moving north. Follow the red carpet to the throne.",
	"His crown is starting to crack. Keep moving when the sparks gather.",
	"The last ferry is leaving. Get the survivors out before you face him.",
	"The bell has gone quiet. One more swarm is coming.",
	"Last stand. Finish the swarm or go straight for the King in the northeast."
]
const CLOTH := ["#46c6bc", "#ef9542", "#b687ee"]
const BODY := [
	".....#######.....",
	"....#hhaaaaa#....",
	"...#haaabbaab#...",
	"..#haaagggbbab#..",
	"..#aab#####bbb#..",
	".#aa#sfffsfs#bb#.",
	".#ab#ff#ff#f#bb#.",
	".#bb#sf#ff#s#bb#.",
	"..#bb#sfffs#bb#..",
	"...#bb#sss#bb#...",
	"..#haabgggbbab#..",
	".#haaab#g#bbabb#.",
	".#aab#aagbb#abb#.",
	".#ssb#haabb#bss#.",
	"..##b#ddggd#b##..",
	"...#bahabbabb#...",
	"..#bahaa#bbbbc#..",
	"..#aabb###bbbc#..",
	"...#dd#...#dd#...",
	"..#ddd#...#ddd#..",
	"..#####...#####.."
]
var game
var icons: Array[Texture2D] = []
var message := ""
var speaker := ""
var remaining := 0.0

func setup(owner_game) -> void:
	game = owner_game
	for i in range(3):
		var dye := Color(CLOTH[i])
		var palette := {"#":Color("#170f22"),"h":dye.lightened(0.45),"a":dye,"b":dye.darkened(0.45),
			"c":Color("#412748"),"g":Color("#ffce69"),"f":Color("#ffd6a2"),"s":Color("#bc7458"),"d":Color("#62394a")}
		var img := Image.create(17,21,false,Image.FORMAT_RGBA8)
		for y in range(BODY.size()):
			for x in range(17):
				var key: String = BODY[y][x]
				if key != ".": img.set_pixel(x,y,palette[key])
		if i == 1:
			img.fill_rect(Rect2i(1,4,15,2), Color("#643846"))
			img.fill_rect(Rect2i(2,4,13,1), Color("#ffcf66"))
		if i == 2:
			for x in [6,9]:
				img.fill_rect(Rect2i(x,6,3,2), Color("#482a60"))
				img.set_pixel(x+1,6,Color("#88fffc"))
		icons.append(ImageTexture.create_from_image(img))

func say(title: String, line: String, duration := 6.0) -> void:
	speaker = title
	message = line
	remaining = duration

func _process(dt: float) -> void:
	if not game.paused and not game.upgrade_open:
		remaining = maxf(0, remaining - dt)
	queue_redraw()

func _draw() -> void:
	if game.game_over or game.paused or game.upgrade_open: return
	if game.boss_spawned and game.boss_max_hp > 0 and (remaining <= 0 or speaker not in NAMES):
		var ratio: float = clampf(game.boss_hp / game.boss_max_hp, 0, 1)
		var bar := Rect2(376,667,528,15)
		draw_rect(bar.grow(7),Color("#130d20"))
		draw_rect(bar.grow(4),Color("#c59257"))
		draw_rect(bar.grow(2),Color("#401527"))
		draw_rect(Rect2(bar.position,Vector2(528 * ratio,15)),Color("#c92540"))
		draw_rect(Rect2(bar.position,Vector2(528 * ratio,4)),Color("#ff8372"))
		draw_string_outline(ThemeDB.fallback_font, Vector2(376,649),"THE ROACH KING",HORIZONTAL_ALIGNMENT_CENTER,528,22,6,Color("#120f18"))
		draw_string(ThemeDB.fallback_font, Vector2(376,649),"THE ROACH KING",HORIZONTAL_ALIGNMENT_CENTER,528,22,Color("#ffdb94"))
		return
	var target: int = game.nearby()
	var title := speaker
	var line := message
	if target >= 0:
		title = NAMES[target]
		line = "[E]  Talk and guide to safety"
	elif remaining <= 0:
		title = "THE DROWNED BELL     •     %d / 3 SAFE" % game.rescued.size()
		line = "WASD  Move     •     Space  Dash     •     Click  Fire     •     Q  Switch     •     Esc  Pause"
		if game.wave == 10 and game.enemies.is_empty() and game.spawn_left == 0:
			line = "The swarm is gone. Enter the northeast throne room to silence the bell."
	var rect := Rect2(273,626,734,80)
	draw_rect(rect.grow(3),Color("#110d17"))
	draw_rect(rect.grow(1),Color("#956a4a"))
	draw_rect(rect,Color("#181322f4"))
	draw_rect(Rect2(273,626,4,80),Color("#f7b258"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(294,652),title,HORIZONTAL_ALIGNMENT_LEFT,690,16,Color("#ffcb73"))
	draw_multiline_string(font,Vector2(294,676),line,HORIZONTAL_ALIGNMENT_LEFT,697,16,2,Color("#fff2df"))
