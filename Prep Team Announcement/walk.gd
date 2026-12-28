extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var eyes: Camera3D = $Player/Eyes
@onready var hint: Label = $HUD/Hint
var door: MeshInstance3D
var solids := 0
var climbing := 0.0
const STEP := Vector3(0, 0.235, 0)
const START := Vector3(2.2, 0.025, 11)

func _ready() -> void:
    for item in $Office.find_children("*", "MeshInstance3D", true, false):
        var part := item as MeshInstance3D
        if part.name == &"Glass_door":
            door = part
        if part.name in [&"office_2", &"office_16", &"office_15"]:
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if str(part.name).begins_with("Window_"):
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if str(part.name).begins_with("White_vertical") or part.name == &"office_12":
            continue
        var shape := part.mesh.create_trimesh_shape()
        shape.backface_collision = true
        var body := StaticBody3D.new()
        var collider := CollisionShape3D.new()
        collider.shape = shape
        part.add_child(body)
        body.add_child(collider)
        solids += 1
    # Close the two floor-level exits beyond the modeled interior.
    for z in [-7.89, 14.725]:
        var body := StaticBody3D.new()
        var collider := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = Vector3(0.12, 4, 1.76)
        collider.shape = box
        add_child(body)
        body.position = Vector3(19.76, 2, z)
        body.add_child(collider)
    if door:
        # Swing the leaf inward around its original hinge for walkthrough access.
        door.rotation.y += deg_to_rad(90)
    print("Office ready: ", solids, " collision meshes")

func _input(event: InputEvent) -> void:
    if $Quest.seated or $Quest.finished:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event.is_action_pressed("ui_cancel"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        player.rotate_y(-event.relative.x * 0.0024)
        eyes.rotation.x = clampf(eyes.rotation.x - event.relative.y * 0.0024, -1.5, 1.5)

func _physics_process(delta: float) -> void:
    if $Quest.seated or $Quest.finished:
        hint.hide()
        return
    hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
    var axis := Vector3.ZERO
    if not hint.visible:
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
            if obstacle and obstacle.get_parent().name in [&"office_1", &"office_20", &"office_7", &"office_17", &"office_14", &"office_18"]:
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
