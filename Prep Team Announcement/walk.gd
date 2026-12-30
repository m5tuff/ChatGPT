extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var eyes: Camera3D = $Player/Eyes

var door: MeshInstance3D
var solids := 0
var climbing := 0.0
const STEP := Vector3(0, 0.235, 0)
const START := Vector3(2.2, 0.025, 11)

var staged:=false

func _ready() -> void:
    if not staged:initialize()

func initialize(loader=null) -> void:
    if loader:await loader.step(78.,"Connecting floor and furniture blockers")
    solids=$Graybox.get_child_count()
    for item in $Office.find_children("*", "MeshInstance3D", true, false):
        var part := item as MeshInstance3D
        if part.name == &"Glass_door":
            door = part
        if part.name in [&"office_2", &"office_16", &"office_15"]:
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if str(part.name).begins_with("Window_"):
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if loader:await loader.step(81.,"Attaching chair blockers")
    for body in $Graybox.get_children():
        if str(body.name).begins_with("Task_chair"):
            var chair:Node3D=$Office.get_node(str(body.name))
            body.reparent(chair,false)
            body.position=Vector3.UP*.53
    if door:
        # Swing the leaf inward around its original hinge for walkthrough access.
        door.rotation.y += deg_to_rad(90)
    print("Office ready: ", solids, " collision meshes")

func _physics_process(delta: float) -> void:
    if $Quest.opening.mode!="" or $Quest.opening.greeting or $Quest.dialogue or $Quest.shopping or $Quest.seated or $Quest.finished or $Quest.moving:
        return
    var axis := Vector3.ZERO
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        axis.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
        axis.z = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
    walk(axis, delta)

func walk(axis: Vector3, delta: float) -> void:
    var direction := player.basis * axis.normalized()
    var motion := direction * 3.2 * delta
    var grounded := player.is_on_floor()
    if grounded and not motion.is_zero_approx():
        var hit := KinematicCollision3D.new()
        if player.test_move(player.global_transform, motion, hit):
            var obstacle := hit.get_collider() as StaticBody3D
            if obstacle and obstacle.name in [&"StepOne",&"StepTwo"]:
                var raised := player.global_transform.translated(STEP)
                if not player.test_move(player.global_transform, STEP) and not player.test_move(raised, motion):
                    player.position += STEP
                    climbing = 0.13
    player.velocity.x = direction.x * 3.2
    player.velocity.z = direction.z * 3.2
    player.velocity.y = -0.5 if grounded else player.velocity.y - 20.0 * delta
    if climbing > 0 and not motion.is_zero_approx():
        player.velocity.y = 0
        player.floor_snap_length = 0.0
    else:
        player.floor_snap_length = 0.28
    climbing = maxf(0.0, climbing - delta)
    player.move_and_slide()
    if player.position.y < -2:
        player.position = START
        player.velocity = Vector3.ZERO
