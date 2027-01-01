extends Node

# Keep the original Ogg bytes in the pack for browser-native decoding.
# Retain the same stream IDs across races so the sample cache is reusable.
static var songs: Array[AudioStreamOggVorbis] = []
static var decoder: JavaScriptObject

static func load_song(index: int, background: bool):
	# A muted first race creates decks without registering any samples.
	if index < songs.size() and (not background or AudioServer.is_stream_registered_as_sample(songs[index])):
		return
	var bytes := FileAccess.get_file_as_bytes("res://soundtrack/lap%d.ogg" % (index+1))
	if index == songs.size():
		var song := AudioStreamOggVorbis.load_from_buffer(bytes)
		song.loop = true
		songs.append(song)
	if background and OS.has_feature("web"):
		if not decoder and JavaScriptBridge.eval(WEB_DECODE, false):
			decoder = JavaScriptBridge.get_interface("kartDecoder")
		if decoder:
			decoder.start(str(songs[index].get_instance_id()), Marshalls.raw_to_base64(bytes))

# Godot 4.8 Web keys sample streams by signed instance ID. Use the same
# registry as AudioStreamPlayer, leaving playback, buses and fades in Godot.
const WEB_DECODE := """
(() => {
	if (typeof GodotAudio === 'undefined') return false;
	const {ctx, sample_driver: driver} = GodotAudio;
	if (!ctx?.decodeAudioData || !driver?.createStream || !driver?.getStream) return false;
	const pending = new Set();
	window.kartDecoder = {
		busy(id) { return pending.has(id); },
		async start(id, encoded) {
			pending.add(id);
			try {
				const bytes = Uint8Array.fromBase64 ? Uint8Array.fromBase64(encoded)
					: Uint8Array.from(atob(encoded), c => c.charCodeAt(0));
				const audio = await ctx.decodeAudioData(bytes.buffer);
				if (!driver.getStream(id)) driver.createStream(id, audio, {loopMode:'forward'});
			} catch (error) {
				console.warn('Using Godot music decoder', error);
			} finally {
				pending.delete(id);
			}
		}
	};
	return true;
})()
"""
const FADE := 0.5
const LEVEL := 0.45
var lap := 0
var decks: Array[AudioStreamPlayer] = []
var signal_player := AudioStreamPlayer.new()
var fade_left := 0.0

func _ready():
	for i in 3:
		load_song(i, false)
		var song := songs[i]
		var deck := AudioStreamPlayer.new()
		# Web Audio plays samples independently of the single-threaded game loop.
		deck.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
		deck.stream = song
		add_child(deck)
		decks.append(deck)
	signal_player.volume_db = -4.5
	add_child(signal_player)

func prepare(report: Callable) -> void:
	if not OS.has_feature("web"): return
	# Keep the resource-backed buffers across retries. Register under the
	# loading screen so neither GO nor a lap change has to decode a song.
	var deadline := Time.get_ticks_msec() + 1500
	for i in songs.size():
		var song = songs[i]
		var id := str(song.get_instance_id())
		while decoder and decoder.busy(id) and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		# Older browsers may lack Vorbis support or the sample registry.
		if not AudioServer.is_stream_registered_as_sample(song):
			await report.call("Preparing lap %d music" % (i+1), 99)
			if not AudioServer.is_stream_registered_as_sample(song):
				AudioServer.register_stream_as_sample(song)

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
