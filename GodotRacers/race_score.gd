extends Node

const SONGS := [
	preload("res://soundtrack/lap1.ogg"),
	preload("res://soundtrack/lap2.ogg"),
	preload("res://soundtrack/lap3.ogg")
]
const FADE := 0.5
const LEVEL := 0.45
var lap := 0
var decks: Array[AudioStreamPlayer] = []
var signal_player := AudioStreamPlayer.new()
var fade_left := 0.0

func _ready():
	for song in SONGS:
		var deck := AudioStreamPlayer.new()
		# Web Audio plays samples independently of the single-threaded game loop.
		deck.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
		song.loop = true
		deck.stream = song
		add_child(deck)
		decks.append(deck)
	signal_player.volume_db = -4.5
	add_child(signal_player)

func prepare(progress: ProgressBar) -> void:
	if not OS.has_feature("web"): return
	# Keep the resource-backed buffers across retries. Register under the
	# loading screen so neither GO nor a lap change has to decode a song.
	for i in SONGS.size():
		var song = SONGS[i]
		if not AudioServer.is_stream_registered_as_sample(song):
			AudioServer.register_stream_as_sample(song)
			progress.value = 45 + 10.0*(i+1)/SONGS.size()
			await RenderingServer.frame_post_draw

func reset():
	for deck in decks: deck.stop()
	signal_player.stop()
	fade_left = 0
	lap = 0

func cue(stream: AudioStream):
	signal_player.stop()
	signal_player.stream = stream
	signal_player.play()

func advance(next: int):
	if next <= lap: return
	var incoming := decks[next-1]
	if lap == 0:
		incoming.volume_linear = LEVEL
		incoming.play()
	else:
		var previous := decks[lap-1]
		# Lap three has a 19.03 s phrase where lap two takes 19.20 s.
		# Match the beat at entry and leave both recordings at native speed.
		var offset := previous.get_playback_position()
		if next == 3: offset *= 19.03/19.20
		incoming.volume_linear = 0
		incoming.play(fposmod(offset,incoming.stream.get_length()))
		cue(preload("res://soundtrack/lap_complete.ogg"))
		fade_left = FADE
	lap = next

func _process(delta):
	if fade_left <= 0: return
	fade_left = maxf(0,fade_left-delta)
	var angle := (1.0-fade_left/FADE)*PI/2
	decks[lap-1].volume_linear = LEVEL*sin(angle)
	decks[lap-2].volume_linear = LEVEL*cos(angle)
	if fade_left == 0: decks[lap-2].stop()
