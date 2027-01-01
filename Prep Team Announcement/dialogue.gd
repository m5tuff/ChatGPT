extends RefCounted

const TEXT = [
    "Is the stand-up still standing?",
    "How many points for this chat?",
    "Can we skip the retro?",
    "We've moved it to a sit-down.",
    "Three. Five if we document it.",
    "Let's look back on that next week.",
    "Can I expense my headphones?",
    "Is there a budget for silence?",
    "Any news on my promotion?",
    "Only if you can hear the anthem.",
    "We spent it on speakers.",
    "You're now in charge of reminders.",
    "What was that?",
    "We are very busy. You need to go back to work.",
    "You need to get back to work.",
    "Fair enough. You have twenty seconds.",
    "No more excuses. Back to work!",
    "Approved.",
    "Complete another task before renewing."
]
# Variant outfits have stable pitch offsets. Cache each underlying take once.
const PITCH = {21:.935,24:1.07,26:.94,27:1.06,29:1.08,31:.92,14:1.065,
    35:1.085,37:.94,39:.91,42:1.035,44:1.04,46:.96,48:.965,50:.90}
const TAKES = {
    "Finn":preload("res://vo_Finn.gd").DATA,
    "Nina":preload("res://vo_Nina.gd").DATA,
    "Milo":preload("res://vo_Milo.gd").DATA,
    "Kit":preload("res://vo_Kit.gd").DATA,
    "Boss":preload("res://vo_Boss.gd").DATA,
    "Mara":preload("res://vo_Mara.gd").DATA,
    "Leon":preload("res://vo_Leon.gd").DATA,
    "Otto":preload("res://vo_Otto.gd").DATA,
    "Ravi":preload("res://vo_Ravi.gd").DATA,
    "June":preload("res://vo_June.gd").DATA,
}
static var cache := {}

# Reuse the desk 21 recordings with its existing pitch and share the decode cache.
static func voice_for(design:String) -> String:
    return "Mara" if design=="Elle" else design

static func clip(actor:String, cue:int) -> AudioStreamMP3:
    actor=voice_for(actor)
    var key:=actor+str(cue)
    if not cache.has(key):
        var stream:=AudioStreamMP3.new()
        stream.data=Marshalls.base64_to_raw(TAKES[actor][cue])
        cache[key]=stream
    return cache[key]

# Questions 0–2 pair with 3–5. Management questions 6–8 pair with 9–11.
# Allow the seated character to lead when they have the matching recording.
static func exchange(visitor:String,host:String) -> Array:
    visitor=voice_for(visitor)
    host=voice_for(host)
    var options: Array=[]
    for reverse in [false,true]:
        var a:String=host if reverse else visitor
        var b:String=visitor if reverse else host
        for i in [0,1,2,6,7,8]:
            if TAKES[a].has(i) and TAKES[b].has(i+3):
                options.append([reverse,i,i+3])
    return options.pick_random()
