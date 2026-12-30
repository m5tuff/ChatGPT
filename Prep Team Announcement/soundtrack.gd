extends RefCounted

# A single predecoded browser buffer runs independently of scene rendering.
# The audio context clock also drives lyrics and the stop/resume bookmark.
var duck:=1.
var emitters:Array[Vector3]=[]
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
            const outputs=[];
            function removeAt(i){
                const out=outputs.splice(i,1)[0];
                node.disconnect(out.pan);
                out.pan.disconnect(); out.gain.disconnect();
            }
            return {
                load(data) {
                    const raw=atob(data), bytes=new Uint8Array(raw.length);
                    for(let i=0;i<raw.length;i++) bytes[i]=raw.charCodeAt(i);
                    ctx.decodeAudioData(bytes.buffer).then(b => audio=b).catch(()=>ctx.close());
                },
                unlock() { if(ctx.state==='suspended') ctx.resume(); },
                start(at,count) {
                    if(!audio || ctx.state!=='running') return false;
                    this.stop();
                    node = ctx.createBufferSource();
                    node.buffer=audio;
                    node.loop=true;
                    node.loopStart=22;
                    node.loopEnd=audio.duration;
                    if(!count) node.connect(pan);
                    for(let i=0;i<count;i++){
                        const p=ctx.createStereoPanner(), g=ctx.createGain();
                        g.gain.value=0;
                        node.connect(p).connect(g).connect(ctx.destination);
                        outputs.push({pan:p,gain:g});
                    }
                    origin=ctx.currentTime-at;
                    node.start(0,at);
                    return true;
                },
                removeAt,
                field(data) {
                    const values=JSON.parse(data);
                    outputs.forEach((out,i)=>{
                        out.pan.pan.setTargetAtTime(values[i*2],ctx.currentTime,.025);
                        out.gain.gain.setTargetAtTime(values[i*2+1],ctx.currentTime,.025);
                    });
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
                stop() { if(node){while(outputs.length) removeAt(0);node.stop();node.disconnect();node=null;} },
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
    active = mixer != null and mixer.start(at,emitters.size())
    return active

# Twice the original distance scale. Leave a quiet, directional room bed
# even at opposite corners, then budget the combined level across emitters.
func gain_at(distance:float)->float:
    var d:=distance*.5
    return .13+.87/(1.+d*d/2.7)

func update(camera: Camera3D, point: Vector3) -> void:
    if not active: return
    if not emitters.is_empty():
        var values:Array[float]=[]
        var total:=0.
        for pos in emitters:
            var offset:=camera.to_local(pos)
            var gain:=gain_at(offset.length())
            values.append(clampf(offset.normalized().x*1.35,-1,1))
            values.append(gain)
            total+=gain
        for i in range(1,values.size(),2):
            values[i]*=duck*.57/maxf(1.,total)
        mixer.field(JSON.stringify(values))
    elif room:
        var local := camera.to_local(point)
        mixer.mix(clampf(local.normalized().x*1.35,-1,1),duck*.56*gain_at(local.length()))
    else:
        mixer.mix(0,.316)

func stop() -> void:
    if active: mixer.stop()
    active = false
