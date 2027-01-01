extends Node

# Portal samples in RacersArt/mountain.py, in either direction of travel.
const ENTRY := 443.0
const EXIT := 505.0
const MUSIC_SEND := 0.2
const WET := 0.52
var rooms: Array[AudioEffectReverb] = []
var buses: Array[StringName] = []
var web_room: JavaScriptObject
var mix := 0.0

func setup(game):
	var effects := make_bus("Tunnel FX")
	var music := make_bus("Tunnel Music")
	for player in game.engine.get_children() + game.tour.beds + [game.note]:
		player.bus = AudioServer.get_bus_name(effects)
	for player in game.score.decks + [game.tour.cue, game.score.signal_player]:
		player.bus = AudioServer.get_bus_name(music)
	if OS.has_feature("web"):
		# Local eval can access the 4.8 sample driver inside the engine module.
		# Leave its dry connections intact even if a future template changes API.
		if JavaScriptBridge.eval(WEB_ROOM % [effects, music, MUSIC_SEND], false):
			web_room = JavaScriptBridge.get_interface("kartTunnel")
		else:
			push_warning("Web sample buses unavailable for tunnel reflections")

func make_bus(label_text:String) -> int:
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index,label_text)
	buses.append(AudioServer.get_bus_name(index))
	if not OS.has_feature("web"):
		var room := AudioEffectReverb.new()
		room.predelay_msec = 42
		room.room_size = 0.79
		room.damping = 0.58
		room.wet = 0
		room.dry = 1
		rooms.append(room)
		AudioServer.add_bus_effect(index,room)
		AudioServer.set_bus_effect_enabled(index,0,false)
	return index

func update(sample_index:float, entry := ENTRY, exit := EXIT):
	var depth := minf(sample_index-entry, exit-sample_index)
	var amount := smoothstep(-1.0,6.0,depth)
	if amount == mix: return
	mix = amount
	if web_room: web_room.setWet(WET*mix)
	for i in rooms.size():
		var bus := AudioServer.get_bus_index(buses[i])
		rooms[i].wet = WET*mix*(1.0 if i == 0 else MUSIC_SEND)
		AudioServer.set_bus_effect_enabled(bus,0,mix>0)

func _exit_tree():
	if web_room: web_room.close()
	buses.reverse()
	for label_text in buses:
		var index := AudioServer.get_bus_index(label_text)
		if index > 0: AudioServer.remove_bus(index)

# One stereo impulse shared by both sends. Early wall reflections give way
# to a diffuse tail. Build it during loading, never at the tunnel entrance.
const WEB_ROOM := """
(() => {
	if (typeof GodotAudio === 'undefined' || !GodotAudio.sample_driver?.getBus) return false;
	const ctx = GodotAudio.ctx, driver = GodotAudio.sample_driver;
	const fx = driver.getBus(%d)?.getOutputNode?.();
	const music = driver.getBus(%d)?.getOutputNode?.();
	const master = driver.getBus(0)?.getInputNode?.();
	if (!fx || !music || !master) return false;
	const room = ctx.createConvolver(), filter = ctx.createBiquadFilter();
	const wet = ctx.createGain(), send = ctx.createGain();
	const rate = ctx.sampleRate, impulse = ctx.createBuffer(2, Math.ceil(rate*1.25), rate);
	for (let c=0; c<2; c++) {
		const data = impulse.getChannelData(c);
		for (let i=Math.floor(rate*0.042); i<data.length; i++)
			data[i] = (Math.random()*2-1)*0.024*Math.exp(-5.4*i/rate);
		data[Math.floor(rate*(0.035+c*0.008))] = 0.58;
		data[Math.floor(rate*(0.087-c*0.009))] = 0.33;
	}
	room.normalize = false;
	room.buffer = impulse;
	filter.frequency.value = 4800;
	send.gain.value = %f;
	wet.gain.value = 0;
	fx.connect(wet);
	music.connect(send).connect(wet);
	wet.connect(filter).connect(room).connect(master);
	window.kartTunnel = {
		setWet(value) { wet.gain.setTargetAtTime(value, ctx.currentTime, 0.035); },
		close() {
			fx.disconnect(wet);
			music.disconnect(send);
			room.disconnect();
			delete window.kartTunnel;
		}
	};
	return true;
})()
"""
