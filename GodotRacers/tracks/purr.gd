extends "res://tracks/legacy.gd"

const LOOM := [322,346]
var swings: Array[Node3D] = []

func assemble_course(model: Node3D,_route: Dictionary,_layout: Dictionary):
	for piece in model.get_children():
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://tracks/purr.gdshader")
		mat.set_shader_parameter("thread_map",preload("res://tracks/purr_weave.png"))
		mat.set_shader_parameter("fabric",["Mill","Ribbon","Pendulum","Mist","Amber","Winding","Plush"].find(piece.name))
		piece.material_override = mat
	var original = model.get_node("Pendulum")
	for i in LOOM:
		var arm = original if swings.is_empty() else original.duplicate()
		if arm != original:
			arm.material_override = original.material_override.duplicate()
			arm.material_override.set_shader_parameter("turquoise", true)
			model.add_child(arm)
		swings.append(arm)
	for t in [.082,.207,.47,.797]:
		for i in range(-2,3): pickups.append(contact(t,i*half_width(t)*.37))
	var signboard := Label3D.new()
	signboard.text = "PURRLOOM HEIGHTS"
	signboard.font = preload("res://type/Lilita.ttf")
	signboard.modulate=Color("ffdc82")
	signboard.font_size = 112
	signboard.pixel_size = .014
	signboard.position = sample(0)+Vector3.UP*8 + (sample(.001)-sample(0)).normalized()*1.04
	signboard.basis = Basis(right_at(0),Vector3.UP,right_at(0).cross(Vector3.UP)).rotated(Vector3.UP,PI)
	signboard.double_sided = true
	add_child(signboard)
	var loom = signboard.duplicate()
	var t := 322./sample_count
	loom.text="THE SUNSET LOOM"
	loom.basis=Basis(right_at(t),surface_up(Vector3.ZERO,t),right_at(t).cross(surface_up(Vector3.ZERO,t)))
	loom.position=sample(t)+loom.basis.y*13.+loom.basis.z*1.1
	add_child(loom)
	swing(0.)

func swing(clock: float):
	for j in LOOM.size():
		var t := float(LOOM[j])/sample_count
		var side := 1. if j==0 else -1.
		var axis := right_at(t)
		var normal := surface_up(Vector3.ZERO,t)
		var pivot := Basis(axis,normal,axis.cross(normal))
		var angle := .177*sin(clock*2.15+j*1.2)
		swings[j].transform = Transform3D(pivot.rotated(pivot.z,angle),contact(t,side*5.45)+normal*12.)

func check_yarn(driver):
	if driver.damage>0: return
	for arm in swings:
		var center: Vector3 = driver.car.position+Vector3.UP*0.9
		if center.distance_squared_to(arm.transform*(Vector3.DOWN*10.)) < 9.:
			driver.hit()
			return
