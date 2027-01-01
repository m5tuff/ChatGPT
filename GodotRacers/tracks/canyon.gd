extends "res://tracks/legacy.gd"
## The median, collision and pursuit lines share the rock island's sampled footprint.
var divider: PackedFloat32Array
var fork: float
var outside_sign: Label3D
var express: Node3D
var smoke: Array[MeshInstance3D] = []
var hazards: Array
var press_station: float
var clearance := PackedVector2Array()
var crusher: MeshInstance3D
var press_base: Transform3D
var train_clock := 0.0


func assemble_course(model: Node3D,route: Dictionary,_layout: Dictionary):
	divider = PackedFloat32Array(route.island)
	fork = route.fork
	for pair in route.limits:
		clearance.append(Vector2(pair[0],pair[1]))
	hazards = route.hazards
	press_station = route.crusher
	var press_t: float = press_station/sample_count
	var press_side := right_at(press_t)
	var up := surface_up(Vector3.ZERO,press_t)
	press_base = Transform3D(Basis(press_side,up,press_side.cross(up)),contact(press_t,-4.))
	var surfaces := {"Buttes":1,"Sand":2,"Pavement":3,"River":4,"Lights":5,"Timber":6,"Cactus":7}
	for node: MeshInstance3D in model.get_children():
		var part := str(node.name)
		if part in surfaces or part in route.layout or part in ["Iron","Express","Crusher"]:
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://tracks/canyon.gdshader")
			mat.set_shader_parameter("surface",surfaces.get(part,0))
			mat.set_shader_parameter("rock",preload("res://mountain_Granite.png"))
			mat.set_shader_parameter("waves",preload("res://tracks/surf.png"))
			node.mesh.surface_set_material(0,mat)
		if part == "Crusher": crusher = node
		if part == "Express":
			express = node
		if part == "River":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part in route.layout:
			preload("res://tracks/skyline.gd").batch_instances(model,node,route.layout[part])
	for row in route.layout.Cactus:
		anchors.append(Vector3(row[0],row[1]+1.6,row[2]))
	# The outside line trades a little distance for a full row of pickups.
	for sample_index in route.pickup_rows:
		var t := float(sample_index)/sample_count
		for i in range(-2,3):
			pickups.append(contact(t,-3.6+1.94*i if sample_index==86 else half_width(t)*.38*i))
	for side in [-1,1]:
		var axis := Basis(Vector3.UP,PI if side < 0 else 0.)
		signboard("COPPER CANYON",Vector3(0,7.63,side*.86),axis,.012)
	var m: Array = route.mine_sign
	var mine_axis := Basis(Vector3(m[3],m[4],m[5]),Vector3(m[6],m[7],m[8]),Vector3(m[9],m[10],m[11]))
	signboard("GOLD MINE",Vector3(m[0],m[1],m[2]),mine_axis,.018)
	var t_fork := 62./sample_count
	var across := right_at(t_fork)
	var normal := surface_up(Vector3.ZERO,t_fork)
	var axis_fork := Basis(across,normal,across.cross(normal))
	for side in [-1,1]:
		var pos := contact(t_fork,fork+side*1.04)+axis_fork*Vector3(0,5.17,.34)
		if side<0:
			outside_sign = signboard("?",pos,axis_fork,.016)
		else:
			signboard("CUT",pos,axis_fork,.008)
	build_smoke()
	update_press(0.)

func set_trial(solo: bool):
	outside_sign.text = "WIDE" if solo else "?"
	outside_sign.pixel_size = .006 if solo else .016

func build_smoke():
	var puff := SphereMesh.new()
	puff.radial_segments = 16
	puff.rings = 9
	var cloud := StandardMaterial3D.new()
	cloud.albedo_color = Color("fff2db")
	puff.material = cloud
	for i in 30:
		var part := MeshInstance3D.new()
		part.mesh = puff
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		smoke.append(part)
	update_train(0.)

func signboard(title: String,pos: Vector3,axis: Basis,scale_px: float) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.font = preload("res://type/Lilita.ttf")
	label.font_size = 100
	label.pixel_size = scale_px
	label.outline_size = 8
	label.modulate = Color("fff3bc")
	label.transform = Transform3D(axis,pos)
	add_child(label)
	return label

func _process(delta: float):
	update_train(train_clock+delta)

func update_train(clock: float):
	if not express: return
	train_clock = clock
	express.position = Vector3(wrapf(-12.+clock*15.,-163.,456.),17.,-56.)
	for i in smoke.size():
		var t := fposmod(clock*.41+float(i)/smoke.size(),1.)
		smoke[i].position = express.position+Vector3(2.74-25.*t,7.55+9.*t+.72*sin(24*t)+.43*sin(48*t+i),1.25*sin(14*t))
		smoke[i].scale = Vector3.ONE*(1.35+5.3*t+.47*sin(7.*i))*(1.-smoothstep(.68,1.,t))

func safe_lane(t:float,lane:float,radius:float) -> float:
	var u := fposmod(t,1.)*sample_count
	var i := floori(u)
	var width := lerpf(divider[i],divider[(i+1)%sample_count],u-i)
	if width>0 and absf(lane-fork)<width+radius:
		return fork+(width+radius)*(1 if lane>fork else -1)
	var bounds := clearance[i].lerp(clearance[(i+1)%sample_count],u-i)
	return clampf(lane,bounds.x+radius,bounds.y-radius)

func campus_lane(t:float,lane:float) -> float:
	var i := fposmod(t,1.)*sample_count
	var choice := smoothstep(31,56,i)*(1.-smoothstep(114,146,i))
	# Begin the lane change before reaching the warning barrels.
	for obstacle in hazards:
		var dist := absf(i-obstacle[0])
		if dist < 27.:
			return lerpf(lane,-obstacle[1]*3.6,1.-smoothstep(8.,27.,dist))
	var guard := 1.-smoothstep(6.,23.,absf(press_station-i))
	lane = lerpf(lane,maxf(2.4,lane),guard)
	return lerpf(lane,8.5 if lane>1 else lane-1.6,choice)

func barrier_right(t:float,side:float) -> Vector3:
	# Slope of the warning barrels. A head-on impact should still bonk.
	var i := floori(fposmod(t,1.)*sample_count)
	var axis := 1 if side>0 else 0
	var slope := (clearance[(i+1)%sample_count][axis]-clearance[i][axis])*sample_count/length
	var right := right_at(t)
	return (right-surface_up(Vector3.ZERO,t).cross(right)*slope).normalized()

# The crusher runs on the race clock so its position is repeatable in Time Trial.
func update_press(seconds:float):
	var phase := fposmod(seconds,3.8)
	var lift := smoothstep(.8,2.,phase)*(1.-smoothstep(3.26,3.8,phase))
	crusher.transform = press_base.translated_local(Vector3.UP*4.45*lift)

func check_press(r):
	if r.damage>0 or r.car.position.distance_squared_to(press_base.origin)>64.: return
	var local: Vector3 = crusher.transform.affine_inverse()*r.car.position
	if absf(local.x)<3.76 and absf(local.z)<2.57 and local.y+r.car.model.position.y+1.68>0:
		r.hit()
