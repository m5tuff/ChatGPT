extends RefCounted

# A single predecoded browser buffer runs independently of scene rendering.
# The audio context clock also drives lyrics and the stop/resume bookmark.
var duck:=1.
var mixer
var room := false

func prepare(song: AudioStreamMP3) -> void:
    if not OS.has_feature("web") or not JavaScriptBridge.get_interface("AudioContext"):
        return
    JavaScriptBridge.eval("""
    window.prepAudio = (() => {
        try {
            const ctx = new AudioContext({latencyHint:'playback'});
            const pan = ctx.createStereoPanner(), gain = ctx.createGain();
            pan.connect(gain).connect(ctx.destination);
            let audio, node, origin;
            return {
                load(data) {
                    const raw=atob(data), bytes=new Uint8Array(raw.length);
                    for(let i=0;i<raw.length;i++) bytes[i]=raw.charCodeAt(i);
                    ctx.decodeAudioData(bytes.buffer).then(b => audio=b).catch(()=>ctx.close());
                },
                unlock() { if(ctx.state==='suspended') ctx.resume(); },
                start(at) {
                    if(!audio || ctx.state!=='running') return false;
                    this.stop();
                    node = ctx.createBufferSource();
                    node.buffer=audio;
                    node.loop=true;
                    node.loopStart=22;
                    node.loopEnd=audio.duration;
                    node.connect(pan);
                    origin=ctx.currentTime-at;
                    node.start(0,at);
                    return true;
                },
                mix(x,v) {
                    pan.pan.setTargetAtTime(x,ctx.currentTime,.025);
                    gain.gain.setTargetAtTime(v,ctx.currentTime,.025);
                },
                position() {
                    if(!node) return -1;
                    const t=ctx.currentTime-origin;
                    return t<audio.duration?t:22+(t-22)%(audio.duration-22);
                },
                stop() { if(node){node.stop();node.disconnect();node=null;} },
                close() { this.stop(); if(ctx.state!=='closed') ctx.close(); }
            };
        } catch(e) { return null; }
    })()
    """,true)
    mixer = JavaScriptBridge.get_interface("prepAudio")
    if mixer:
        mixer.load(Marshalls.raw_to_base64(song.data))

var active := false
func start(spatial: bool, at: float) -> bool:
    room = spatial
    active = mixer != null and mixer.start(at)
    return active

func update(camera: Camera3D, point: Vector3) -> void:
    if not active: return
    if room:
        var local := camera.to_local(point)
        mixer.mix(clampf(local.normalized().x*1.35,-1,1),duck*minf(.56,1.6/maxf(.1,local.length())))
    else:
        mixer.mix(0,.316)

func stop() -> void:
    if active: mixer.stop()
    active = false
