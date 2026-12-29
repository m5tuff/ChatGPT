extends Node3D

# The character faces local -Z. Distances are in metres.
const WORKER := preload("res://coworker.glb")
const SEAT := Vector3(.56, 0, 9.31)
const TURN := Vector3(.56, 0, 9.69)
const EXIT := Vector3(1.06, 0, 9.69)
const AISLE := 2.14
const SPEED := 1.08
const DIALOGUE := [
    [
        ["Is the stand-up still standing?", "We've moved it to a sit-down."],
        ["How many points for this chat?", "Three. Five if we document it."],
        ["Can we skip the retro?", "Let's look back on that next week."]
    ], [
        ["Can I expense my headphones?", "Only if you can hear the anthem."],
        ["Is there a budget for silence?", "We spent it on speakers."],
        ["Any news on my promotion?", "You're now in charge of reminders."]
    ]
]
enum State { WORK, LEAVE, WALK, TALK, RETURN, SIT }
var state := State.WORK
var remaining := randf_range(9, 15)
var elapsed := 0.0
var stride := 0.0
var target := randi_range(0, 1)
var waypoints: Array[Vector3] = []
var partner: Node3D
var original_yaw: float
var lines: Array
var speech := Label3D.new()
var animation: AnimationPlayer
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
@onready var quest = get_parent()
@onready var chair: Node3D = $"../../Office/Task_chair_desk_015"

func _ready() -> void:
    var model := WORKER.instantiate()
    add_child(model)
    model.rotation.y = PI # glTF export faces +Z, route headings use -Z.
    animation = model.get_node("AnimationPlayer")
    animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    animation.play("Animation")
    # Sample the rig's working, rising, walking and conversation poses manually.
    animation.seek(0, true)
    var body := CharacterBody3D.new()
    add_child(body)
    capsule.radius = .232
    collider.shape = capsule
    body.add_child(collider)
    speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    speech.font_size = 34
    speech.outline_size = 10
    speech.pixel_size = .00135
    speech.visibility_range_end = 5.5
    speech.hide()
    quest.add_child.call_deferred(speech)
    chair.scale.y = .87
    pose_at_chair(0)

func pose_at_chair(time: float) -> void:
    # Roll clear of the cutout before swivelling toward the aisle.
    chair.position = SEAT.lerp(TURN, smoothstep(0, .66, time))
    rotation.y = -PI/2 * smoothstep(.49, 1.19, time)
    chair.rotation.y = PI + rotation.y
    var rise := smoothstep(1.2, 2.55, time)
    position = chair.position.lerp(EXIT, rise)
    capsule.height = lerpf(1.46, 1.76, rise)
    collider.position.y = capsule.height / 2
    animation.seek(2 + clampf(time - 1.2, 0, 1.35), true)

func change(next: State) -> void:
    elapsed = 0
    state = next

func begin_visit() -> void:
    target = 1 - target
    partner = quest.people[target]
    original_yaw = partner.rotation.y
    lines = DIALOGUE[target].pick_random()
    # Both visitors' desks open onto the same unobstructed ground-floor aisle.
    var z := partner.position.z + (-.64 if target == 0 else .64)
    waypoints.assign([Vector3(AISLE,0,TURN.z), Vector3(AISLE,0,z), Vector3(1.23,0,z)])
    change(State.LEAVE)

func blocked(point: Vector3) -> bool:
    if quest.seated:
        return false
    var p: Vector3 = quest.player.position
    p.y = 0
    return point.distance_to(p) < .57 and point.distance_to(p) < position.distance_to(p)

func face(point: Vector3, delta: float) -> void:
    var offset := point - position
    rotation.y = rotate_toward(rotation.y, atan2(-offset.x, -offset.z), delta * 5)

func travel(delta: float) -> void:
    var goal := waypoints[0]
    var step := position.move_toward(goal, SPEED * delta)
    face(goal, delta)
    if blocked(step):
        animation.seek(3.5, true)
        return
    stride = fmod(stride + position.distance_to(step) / SPEED, 1.0)
    animation.seek(4 + stride, true)
    position = step
    if position.is_equal_approx(goal):
        waypoints.pop_front()
        if waypoints.is_empty():
            change(State.TALK if state == State.WALK else State.SIT)

func conversation(delta: float) -> void:
    face(partner.position, delta)
    var answering := elapsed >= 3.45
    var turn := (1.38 if target == 0 else -1.38) * (1.0 - smoothstep(5.96, 6.6, elapsed))
    partner.rotation.y = rotate_toward(partner.rotation.y, original_yaw + turn, delta * 3)
    speech.visible = elapsed > .45 and elapsed < 6.35
    speech.text = lines[int(answering)]
    speech.modulate = Color("ffe6a1") if answering else Color.WHITE
    speech.position = partner.position + Vector3.UP*1.59 if answering else position + Vector3.UP*1.96
    animation.seek(6 + fmod(elapsed, 2) if not answering else 3.5, true)
    if elapsed >= 6.6:
        partner.rotation.y = original_yaw
        waypoints.assign([Vector3(AISLE,0,position.z), Vector3(AISLE,0,TURN.z), EXIT])
        change(State.RETURN)

func _physics_process(delta: float) -> void:
    if not quest.started or quest.finished or quest.shopping:
        speech.hide()
        return
    advance(delta)

func advance(delta: float) -> void:
    elapsed += delta
    match state:
        State.WORK:
            animation.seek(fmod(elapsed, 2), true)
            remaining -= delta
            if remaining <= 0 and not blocked(TURN) and not blocked(EXIT):
                begin_visit()
        State.LEAVE:
            pose_at_chair(elapsed)
            if elapsed >= 2.55:
                change(State.WALK)
        State.WALK, State.RETURN:
            travel(delta)
        State.TALK:
            conversation(delta)
        State.SIT:
            # Turn to put the chair behind him before reversing the rise.
            if elapsed < .73:
                rotation.y = rotate_toward(rotation.y, -PI/2, delta * 5)
                animation.seek(3.5, true)
            else:
                pose_at_chair(maxf(0, 3.28 - elapsed))
            if elapsed >= 3.28:
                remaining = randf_range(32, 58)
                change(State.WORK)
