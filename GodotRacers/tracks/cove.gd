extends RefCounted

const COLORS := ["ff3658","ffac18","148aef","ff568e","ffea66"]
const ARCH_RISE := 4.15
const WOOD := "824019"
const GOLD := "ffad34"
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var stone := SurfaceTool.new()
var surface := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var root: Node3D
var ball := SphereMesh.new()
var tube := CylinderMesh.new()
var cube := BoxMesh.new()
var bubble_material:=ShaderMaterial.new()
var glow := ShaderMaterial.new()
var palms: Array[Transform3D] = []
var lantern_glass := CylinderMesh.new()

func setup(track, model):
	root=track
	rng.seed=902
	ball.radial_segments=10
	ball.rings=5
	tube.radial_segments=10
	glow.shader=preload("res://road/grid_glow.gdshader")
	lantern_glass.top_radius=.52
	lantern_glass.bottom_radius=.38
	lantern_glass.radial_segments=8
	var light=StandardMaterial3D.new()
	light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color=Color(3.,1.78,.32)
	lantern_glass.material=light
	var mats=[]
	for i in 4:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://tracks/reef.gdshader")
		mat.set_shader_parameter("surf",preload("res://tracks/surf.png"))
		mat.set_shader_parameter("kind",i)
		mats.append(mat)
	var colors={"Material.014":1,"Material.016":0,"Material.017":0,"Material.034":1,"cliff_mat":1,"cliff_mat.002":1,"Material.039":2,"Material.047":3,"Material.048":3}
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m in model.find_children("*","MeshInstance3D",true,false):
		# The original bridge had eleven rail sections plus two end caps.
		if m.name in ["fence_003","fence_004"] or (m.name.begins_with("sand_pile_") and int(m.name.get_slice("_",2)) in range(27,38)):
			m.hide()
			continue
		for i in m.mesh.get_surface_count():
			var name=m.mesh.surface_get_material(i).resource_name
			if colors.has(name): m.set_surface_override_material(i,mats[colors[name]])
		# The old cliff overhung the seaward lane on the merge. Keep its
		# attached corals together and move the outcrop clear of the shoulder.
		if m.name in ["cliff_jump_001","coral2_low_015","coral05_016","coral05_017"]:
			m.position+=Vector3(4.2,0,2.4)/model.scale.x
		# Position the freestanding keep beside the entrance, clear of the arch.
		if m.name == "sand_castle_018":
			m.position += Vector3(20, -3, 21) / model.scale.x
		if m.name == "sand_castle013":
			m.position.x+=34/model.scale.x
		if m.name in ["sand_castle_017","sand_castle_008"]:
			m.position.x+=32/model.scale.x
		if m.name in ["arrows_002","arrows_003"]:
			# Keep the distant chevrons submerged and above the road surface.
			var bounds: AABB=model.transform*m.transform*m.get_aabb()
			m.position.y+=(track.sea_level-2.6-bounds.end.y)/model.scale.y
		var box: AABB=model.transform*m.transform*m.get_aabb()
		var p=box.get_center()
		p.y=box.end.y
		if m.name.begins_with("sand_castle_") and box.size.x<32 and p.z > -100:
			turret(p,box.size.x*.5)
		if m.name.begins_with("palm"):
			m.visible=false
			palm(p-U*box.size.y,box.size.y*.91)
	bridge()
	reef()
	island()
	for base in [Vector3(-191,-3.3,188),Vector3(-123,-6,193),Vector3(11,-4,234),Vector3(6,-4.8,214),Vector3(-228,10,106),Vector3(-131,-3,166),Vector3(-105,0,168),Vector3(-199,-4,184),Vector3(14,-4,233)]:
		oval(base-U*4,Vector3(17,9,10),"494250")
		bloom(base)
	# Sand bank below the seaward wall, beyond the playable area.
	oval(Vector3(156,-13,-10),Vector3(194,32,89),"e3a057")
	spawn_palms()
	castle()
	shore()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	fallside()
	cove_accents()
	stone.index()
	var outcrops=MeshInstance3D.new()
	outcrops.name="ReefBoulders"
	outcrops.mesh=stone.commit()
	outcrops.material_override=mats[1]
	root.add_child(outcrops)
	surface.index()
	var obj=MeshInstance3D.new()
	obj.name="CoveDetails"
	obj.mesh=surface.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.74
	mat.emission_enabled=true
	mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission=Color.WHITE
	mat.emission_energy_multiplier=.095
	obj.material_override=mat
	root.add_child(obj)

func part(mesh:PrimitiveMesh,p:Vector3,b:Basis,c:String):

	var a=mesh.get_mesh_arrays()
	var normals=b.inverse().transposed()
	var color=Color(c)
	for i in a[Mesh.ARRAY_INDEX]:
		surface.set_color(color)
		surface.set_normal((normals*a[Mesh.ARRAY_NORMAL][i]).normalized())
		surface.add_vertex(p+b*a[Mesh.ARRAY_VERTEX][i])

func oval(p,size,c,rot:=Basis.IDENTITY):
	part(ball,p,rot*Basis.from_scale(size),c)

func bar(a:Vector3,b:Vector3,r:float,c:String,top:float=-1):
	var v=b-a
	var rot=Basis(Quaternion(U,v.normalized()))
	tube.top_radius=.5 if top<0 else .5*top/r
	part(tube,(a+b)*.5,rot*Basis.from_scale(Vector3(2*r,v.length()*.5,2*r)),c)

func tri(a,b,c,col):
	var normal=(b-a).cross(c-a).normalized()
	if normal.y<0: normal=-normal
	for pt in [a,b,c]:
		surface.set_color(Color(col))
		surface.set_normal(normal)
		surface.add_vertex(pt)

func flag(p,h):
	bar(p,p+U*h,.033*h,WOOD)
	var a=p+U*h
	tri(a,a+(X*.84+Z*.5)*h*.96-U*h*.16,a-U*h*.4,"ff1462")
	oval(a,U*h*.14+Vector3(.1,.01,.1)*h,GOLD)

func turret(p,r):
	flag(p-U*.08*r,r*.88)
	for j in 2:
		var q=p-U*r*(1.12+j*.21)
		bar(q,q+U*.12*r,r*1.025,"ffbd5b")
	for j in 12:
		var rot=Basis(U,j*TAU/12)
		var d=rot*Z
		part(cube,p-U*r*.97+d*r*.94,rot*Basis.from_scale(Vector3(.24,.31,.19)*r),"ffbb60")
		if j%2==0:
			oval(p-U*r*1.88+d*r*.71,Vector3(.19,.42,.29)*r,"67312b",rot)

func palm(p:Vector3,h:float):
	var turn=Basis(U,rng.randf_range(0,TAU))
	palms.append(Transform3D(turn.scaled(Vector3.ONE*h/7.35),p))

func spawn_palms():
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=preload("res://tracks/sunberry_palm.obj")
	batch.instance_count=palms.size()
	for i in palms.size():
		batch.set_instance_transform(i,palms[i])
	var foliage=ShaderMaterial.new()
	foliage.shader=preload("res://canopy.gdshader")
	foliage.set_shader_parameter("boughs",preload("res://island_boughs.png"))
	var trees=MultiMeshInstance3D.new()
	trees.name="SunberryPalms"
	trees.material_override=foliage
	trees.multimesh=batch
	root.add_child(trees)

func banner(p:Vector3,w:float,angle:float=-.31):
	var panel=MeshInstance3D.new()
	var plane=QuadMesh.new()
	plane.size=Vector2(w,w*1.84)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("res://landmarks_bay_flags.png")
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled=true
	mat.emission_texture=mat.albedo_texture
	mat.emission=Color.WHITE
	mat.emission_energy_multiplier=.03
	mat.albedo_color=Color(.77,.69,.97)
	panel.mesh=plane
	panel.material_override=mat
	panel.position=p
	panel.rotation.y=angle
	root.add_child(panel)
	var right=Basis(U,angle)*X
	var top=p+U*w*.92
	bar(top-right*w*.64,top+right*w*.64,w*.054,GOLD)
	for j in [-1,1]:
		oval(top+right*j*w*.64,Vector3.ONE*w*.13,"7e3219")
		var hem=p-U*w*.91
		tri(hem,hem+right*j*w*.5,hem+right*j*w*.5-U*w*.39,"1236a3")
		bar(hem,hem+right*j*w*.5-U*w*.39,w*.028,GOLD)

func rope(a,b,festival=false):
	var last=a
	for j in 12:
		var t=(j+1)/12.
		var q=a.lerp(b,t)-U*sin(PI*t)*a.distance_to(b)*.09
		bar(last,q,.1 if festival else .175,"ffc154" if j%2 else "ffe2a2")
		if festival: tri(last,q,(last+q)*.5-U*3.1,COLORS[j%5])
		last=q

func lantern(p):
	bar(p,p+U*.24,.78,"47213c")
	bar(p+U*1.55,p+U*1.75,.9,"661e17")
	for j in 4:
		var d=Basis(U,j*PI*.5+.7)*X
		bar(p+d*.6,p+d*.82+U*1.68,.095,"612312")
	bar(p+U*1.75,p+U*2.32,1.03,"5c2531",.12)
	oval(p+U*2.32,Vector3.ONE*.32,GOLD)
	var bulb=MeshInstance3D.new()
	bulb.mesh=lantern_glass
	bulb.scale=Vector3(1.55,.76,1.55)
	bulb.position=p+U*.88
	root.add_child(bulb)
	var halo=MeshInstance3D.new()
	var disc=QuadMesh.new()
	disc.size=Vector2(7.5,7.5)
	halo.mesh=disc
	halo.material_override=glow
	halo.position=bulb.position+Z*.83
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)

func bridge():
	for side in [-1,1]:
		var last
		for i in 8:
			var z=280.6+i*5.18
			var x=-133.-.008*(z-296)*(z-296)+side*7.7
			var p=Vector3(x,-37.2-.061*(z-296)-.002*(z-296)*(z-296),z-side*(z-296)*-.13)
			var q=p+U*(4.48 if i==7 else 3.25)
			bar(p-U*2,q,.47,WOOD,.4)
			bar(q-U*.22,q,.51,"ffb43c")
			bar(q,q+U*.09,.44,"693020")
			bar(p+U*.45,p+U*.68,.55,"522232")
			for k in 3: bar(q-U*(.44+k*.15),q-U*(.36+k*.15),.42,"efaf5a")
			if i:
				rope(last-U*.55,q-U*.55)
				var along=(q-last).normalized()
				var across=U.cross(along).normalized()
				var b=Basis(across,along.cross(across),along)
				part(cube,(last+q)*.5-U*2.28,b*Basis.from_scale(Vector3(.29,.44,q.distance_to(last))),"bb7744")
				part(cube,(last+q)*.5-U*2.02,b*Basis.from_scale(Vector3(.38,.09,q.distance_to(last))),"f4ae59")
			last=q
			if i in [0,3,7]: lantern(q)
			if i in [1,5]:
				bar(p,q+U*6.05,.21,WOOD)
				banner(q+U*3.52+X*side*1.85,3.28)
	starfish(Vector3(-130.5,-37.4,315.2),X,-Z,1.14)
	var last
	for j in 7:
		var p=Vector3(-214+j*14,28-j*4.85,92+j*7.6)
		bar(p-U*12,p+U*2,.48,WOOD)
		if j: rope(last,p,true)
		last=p

func fish(p,s,c):
	var b=Basis(U,-.32 if p.x < -138 else PI-.32)
	var d=b*X*s
	var u=U*s
	var f=b*Z*s
	oval(p,Vector3(1.92,1,.65)*s,c,b)
	tri(p-d*.66,p-d*1.48+u*.48,p-d*1.48-u*.45,"ffac02")
	tri(p+d*.2,p-d*.6,p-d*.44+u*.71,c)
	for j in [-1,1]:
		oval(p+d*.52+u*.12+f*.245*j,Vector3.ONE*.18*s,"08072c")
		for t in [-.42,.15]:
			oval(p+d*t+f*.218*j,Vector3(.19,.89,.23)*s,"fff4db" if c=="ff5004" else "162355",b)

func reef():
	for q in [Vector3(-111,-24,321),Vector3(-168,-28,304),Vector3(-158,-33,301),Vector3(-111,-27,300),Vector3(-107,-23,239),Vector3(-190,-31,260)]:
		for i in 4:
			fish(q+Vector3(i*3,rng.randf_range(-2,2),rng.randf_range(-2,2)),rng.randf_range(.8,1.44),["ff5004","ffcb00","1f66ff","ffcb00"][i])
	for p in [Vector3(-101,0,169),Vector3(-94,-6,182),Vector3(-131,-4,186),Vector3(-97,-3,172)]:
		palm(p-U*9,23.)

func garden(p:Vector3,scale:float):
	for j in 10:
		var d=Basis(U,j*2.4)*X
		var b=p+d*scale*rng.randf_range(.1,1.3)
		var rot=Basis(d,.45)
		oval(b,Vector3(1,.9,.95)*scale,["22661a","579300","7cac12"][j%3],rot)
		if j%2==0:
			oval(b+U*scale*.43,Vector3.ONE*.45*scale,["ff4032","ffaf18","ff2671"][j%3])

func plate(p,r,col):
	var last
	for j in 41:
		var theta=TAU*j/40.
		var dir=Vector3(cos(theta),0,sin(theta))
		var span=r*(1.+.085*sin(theta*5.)+.06*cos(3.*theta))
		var rim=p+dir*span+U*r*(.39+.082*sin(theta*4)+.034*sin(theta*13))
		if j>0:
			var a=p.lerp(last,.85)-U*.13
			var b=p.lerp(rim,.85)-U*.13
			tri(p,a,b,col.darkened(.09 if j%2 else .21))
			tri(a,b,rim,col.lightened(.18))
			tri(a,rim,last,col.lightened(.59))
			tri(last,rim,p-U*r*.36,col.darkened(.52))
		last=rim

func shelf(p:Vector3,col:String):
	for j in 4:
		var b=p+Basis(U,2.4*j)*X*rng.randf_range(.3,1.55)+U*j*.74
		plate(b,1.86-j*.14,Color(col))
	for j in 6:
		var b=p+Basis(U,2.4*j)*X*2.
		var q=b+U*rng.randf_range(1.7,3.8)+Basis(U,2.4*j)*X*.8
		bar(b,q,.18,"ff8723",.39)
		oval(q+U*.04,Vector3(.58,.14,.58),"a23e22")

func island():
	for k in [Vector3(-159,-34,317),Vector3(-114,-32,320),Vector3(-153,-32,305)]:
		oval(k-U*1.8,Vector3(6,5,6),"25405b")
		plate(k+U*.7,2.65,Color("d01985" if k.x < -150 else "fc5822"))
	oval(Vector3(-119,-38,284),Vector3(12,14,13),"20324d")
	for k in range(5):
		oval(Vector3(-118+k*2,-36,286+k*1.6),Vector3(10,11,10),"304767" if k%2 else "254063",Basis(X,k*.4))
	var center=Vector3(38,-6,196)
	for i in 12:
		var d=Basis(U,TAU*i/12)*X
		var base=center+d*13-U*6
		oval(base,Vector3(25,21,23),"605363",Basis(d,.22))
		garden(base+U*10,3.)
	for i in 3:
		palm(center+X*(i-1)*10,20.+i*3)
	for p in [Vector3(-119,-35,325),Vector3(-116,-35,318),Vector3(-169,-33,317),Vector3(-166,-34,310),Vector3(-114,-27,279)]:
		shelf(p,"ff3b76" if p.x<-150 else "ff6433")

func starfish(p:Vector3,side:Vector3,up:Vector3,r:float):
	for j in 5:
		var a=j*TAU/5.0
		var ray=side*sin(a)+up*cos(a)
		bar(p,p+ray*r,.29*r,"ff5530",.038*r)
		oval(p+ray*.5*r+side.cross(up)*.2*r,Vector3.ONE*.09*r,"ffc482")

func castle():
	# A stepped keep sits behind the battlements on the landward side.
	var peak=Vector3(26,35,111)
	bar(peak-U*52,peak-U*13,12.3,"e69a5a",9.25)
	bar(peak-U*13,peak,9.3,"ffbf71",.22)
	turret(peak,10.6)
	# The gatehouse spans the two paths. Both arches spring from the
	# same central pier, above the waterline in the opening shot.
	var t=float(root.GATE_INDEX)/root.sample_count
	var road:Vector3=root.sample(t)
	var out:Vector3=(root.sample(t+.001)-root.sample(t-.001)).slide(U).normalized()
	var side=U.cross(out)
	var frame=Basis(side,U,out)
	var center=Vector3(road.x,root.sea_level+1.05,road.z)
	var depth=center.y-road.y+4.
	var sand="e89a52"
	var angle=atan2(out.x,out.z)
	var pier=root.PIER_HALF-.35
	var span=15.2
	var edge=pier+span
	part(cube,center+U*(ARCH_RISE+1.56-depth)*.5,frame*Basis.from_scale(Vector3(2*pier-.08,depth+ARCH_RISE+1.56,3.8)),sand)
	for j in [-1,1]:
		var gate=center+side*j*(pier+span*.5)
		arch(gate,frame,span*.5,depth)
		var wing=center+side*j*(edge+7.05)
		part(cube,wing+U*(4.-depth)*.5,frame*Basis.from_scale(Vector3(14,depth+4.,3.4)),sand)
		part(cube,wing+U*4,frame*Basis.from_scale(Vector3(14,.8,4.1)),"ffc177")
		for k in 5:
			var p=center+side*j*(edge+2.+k*2.35)
			part(cube,p+U*5,frame*Basis.from_scale(Vector3(1.42,1.6,2.1)),"fdb065")
		for face in [-1,1]:
			banner(wing-side*j*2.7+out*2.6*face+U*.85,2.77,angle)
			starfish(wing+side*j*1.28+out*1.93*face-U*.5,side,U*face,1.45)
		var tower=center+side*j*(edge+14.)
		# Fluted plinths and a trim band at the spring line of each arch.
		for height in [-11.,-.36,3.]:
			part(cube,wing+U*height,frame*Basis.from_scale(Vector3(14.,.38,3.87)),"ffc879")
		part(cube,wing+U*4.45,frame*Basis.from_scale(Vector3(14.,.15,4.17)),"995327")
		bar(tower-U*depth,tower+U*6.8,5.6,sand,4.2)
		bar(tower+U*5.8,tower+U*6.35,4.63,"b66835")
		bar(tower+U*6.35,tower+U*7.3,4.92,"ffc977")
		for k in 12:
			var b=Basis(U,k*TAU/12)
			if k%2==0:
				oval(tower+U*3+b*Z*4.43,Vector3(.88,2.3,.57),"713b25",b)
			part(cube,tower+U*7.94+b*Z*4.12,b*Basis.from_scale(Vector3(1.52,1.62,1.27)),"fdaf63")
		flag(tower+U*7.2,5.7)
		# Follow the grade down to the doors with brass-capped guide posts.
		for index in [111,122,131,137]:
			var loc=float(index)/root.sample_count
			var across:Vector3=U.cross(root.sample(loc+.001)-root.sample(loc-.001)).normalized()
			var base:Vector3=root.sample(loc)+across*j*lerpf(14.5,edge+.44,smoothstep(121,140,index))
			base.y=root.surface_y(base,loc)
			var top=base+U*3.4
			bar(base-U*3,top,.62,WOOD)
			bar(top-U*.52,top-U*.29,.68,GOLD)
			lantern(top)
			oval(base+across*j*2,Vector3(5,2.4,6),"203f5b")
			plate(base+across*j*2+U,1.3,Color("ff5214"))
		for k in 3:
			var p=road+side*j*(9.+k*1.05)-out*(4.+k*2.7)
			p.y=root.sea_level-.95-.46*sin(k*2.+j)
			fish(p,.67,["ffce14","ff551f","ffce14"][k])
	var width=edge*2+2.6
	part(cube,center+U*(ARCH_RISE+2.15),frame*Basis.from_scale(Vector3(width,1.4,3.9)),sand)
	part(cube,center+U*(ARCH_RISE+2.95),frame*Basis.from_scale(Vector3(width+.6,.53,4.5)),"ffce84")
	for k in range(-7,8):
		part(cube,center+U*(ARCH_RISE+3.84)+side*k*2.38,frame*Basis.from_scale(Vector3(1.36,1.48,2.44)),"fdb065")
	flag(center+U*(ARCH_RISE+4.1),5.45)
	for face in [-1,1]:
		banner(center+out*2.6*face+U*2.42,2.24,angle)
		starfish(center+out*2.6*face+U*5.56,side,U*face,1.07)
	divider()

func arch(p:Vector3,frame:Basis,r:float,depth:float):
	var out=frame.z
	var side=frame.x
	for j in [-1,1]:
		var jamb=p+side*j*(r+.63)
		for k in 10:
			var b=jamb-U*(k+.5)*depth*.1
			part(cube,b,frame*Basis.from_scale(Vector3(1.26,depth*.1-.012,4.4)),"faba69" if k%2 else "ffd490")
		# Each leaf follows the low elliptical opening when folded shut.
		var hinge=jamb-out*2.24
		for k in 10:
			var x=(k+.5)*.1
			var h=depth+ARCH_RISE*sqrt(1.-(1.-x)*(1.-x))
			var plank=hinge-out*x*r+U*(h*.5-depth)
			part(cube,plank,frame*Basis.from_scale(Vector3(.56,h,r*.1-.015)),"7d381c" if k%2 else "9e4929")
		for level in [0.,-4.8,-9.6,-14.4]:
			var rail=hinge+U*level
			bar(rail,rail-out*r,.39,"452127")
			for k in [1,4,7]:
				oval(rail-out*r*k/8.,Vector3.ONE*.88,GOLD)
	# Each wedge shares its cut with its neighbours. Build the shaded
	# underside and sandstone above it from the same ellipse.
	var last=[]
	for k in 22:
		var theta=PI*k/21.
		var inside=p+side*r*cos(theta)+U*ARCH_RISE*sin(theta)
		var rim=inside+1.26*(side*cos(theta)+U*sin(theta))
		var roof=rim+U*(ARCH_RISE+1.56-(rim-p).y)
		var section=[roof+out*1.9,rim+out*1.9,rim+out*2.2,inside+out*2.2,
			inside-out*2.2,rim-out*2.2,rim-out*1.9,roof-out*1.9]
		if k>0:
			var stone="ffe2a0" if k%2 else "f4a858"
			var colors=["e89a52","bb733b",stone,"7f4025",stone,"bb733b","e89a52"]
			# Use a single normal per stone face, even on vertical faces.
			for i in 7:
				var a:Vector3=last[i]
				var b:Vector3=section[i]
				var c:Vector3=section[i+1]
				var d:Vector3=last[i+1]
				surface.set_normal((b-a).cross(c-a).normalized())
				surface.set_color(Color(colors[i]))
				for v in [a,c,b,a,d,c]:
					surface.add_vertex(v)
		last=section

func divider():
	# Sample the same taper used by collision. The low kerb follows
	# the banked sand on both sides, including the downhill exit.
	var previous=[]
	for index in range(root.GATE_INDEX-22,root.GATE_INDEX+16):
		var loc=float(index)/root.sample_count
		var along:Vector3=(root.sample(loc+.001)-root.sample(loc-.001)).slide(U).normalized()
		var right=along.cross(U)
		var p:Vector3=root.sample(loc)
		var weight=root.divider_weight(index)
		var half_width=maxf(.01,root.PIER_HALF*weight)
		var rise=smoothstep(.0,.09,weight)
		var section=[]
		for j in [-1,1]:
			var edge=p+right*j*half_width
			edge.y=root.surface_y(edge,loc)
			section.append(edge-U*.32)
			section.append(edge+U*(rise*.64-.07))
			section.append(edge+U*(rise*.86-.07)-right*j*half_width*.21)
		if previous:
			for span in [[0,1],[1,2],[2,5],[5,4],[4,3]]:
				var i=span[0]
				var k=span[1]
				var col="d79957" if i==2 else ("f84432" if index%4<2 else "fff4dc")
				tri(previous[i],section[i],section[k],col)
				tri(previous[i],section[k],previous[k],col)
		previous=section
		if index==root.GATE_INDEX+6:
			bar(p,p+U*1.64,.52,WOOD)
			lantern(p+U*1.64)
		if index==root.GATE_INDEX-11:
			var face=Basis(U.cross(along),U,along)
			var sign_pos=p+U*3.24
			bar(p,sign_pos-U*1.1,.24,WOOD)
			part(cube,sign_pos,face*Basis.from_scale(Vector3(3.55,2.32,.29)),GOLD)
			part(cube,sign_pos,face*Basis.from_scale(Vector3(3.4,2.16,.33)),"10214b")
			lantern(sign_pos+U*1.16)
			for j in [-1,1]:
				for k in [-1,1]:
					var stripe=Basis(Z,-j*k*.84)*Basis.from_scale(Vector3(1.04,.36,.15))
					part(cube,sign_pos+face.x*j*.81+U*k*.34-along*.2,face*stripe,"ffdd49")


func bloom(p:Vector3):
	for j in 7:
		var b=p+Vector3(rng.randf_range(-6,6),-.7,rng.randf_range(-2.,2.))
		for k in 8:
			var d=Basis(U,k*2.4)*X
			var up=(U*rng.randf_range(.62,1.8)+d).normalized()
			var length=rng.randf_range(3.,6.)
			oval(b+up*length*.4,Vector3(1.65,length,1.21),["466709","85a70a","2e5718"][k%3],Basis(Quaternion(U,up)))
		var center=b+U*3.43+Z
		for k in 5:
			var rad=TAU*k/5.
			var petal=X*sin(rad)+U*cos(rad)
			oval(center+petal*.99,Vector3(1.21,2.1,1.2),"ff4427" if j%2 else "ff9416",Basis(Quaternion(U,petal)))
		oval(center+Z*.48,Vector3.ONE*1.22,"ffcb24")

# Painted canvas kiosks on timber piers outside the racing lanes.
func pavilion(p:Vector3,r:float,col:String):
	var high=p+U*r*1.14
	bar(p-U*.84,p,r*1.12,"6c3523")
	bar(p,p+U*.42,r*1.15,"f3ae5a")
	bar(high,high+U*.36,r,"9d4227")
	for k in 16:
		var a=Basis(U,k*TAU/16)*X
		var b=Basis(U,(k+1)*TAU/16)*X
		var tip=high+U*r*.54
		tri(tip,high+b*r,high+a*r,"fff3cc" if k%2 else col)
		bar(high+a*r,high+b*r,.24,GOLD)
		var base=p+a*r
		if k%2==0:
			bar(base-U*7,base+U*2,.4,WOOD)
			bar(base+U*2,base+U*2.35,.48,GOLD)
		if k%4==0:
			bar(p+a*r*.7,high+a*r*.7,.39,WOOD)
			lantern(base+U*2.35)
		bar(base+U*1.54,p+b*r+U*1.54,.18,"e89b41")
	bar(p+U*.45,p+U*2.4,r*.56,"be5328")
	bar(p+U*2.4,p+U*2.86,r*.61,"ffd15d")
	flag(high+U*r*.51,r*.54)

func manta(p:Vector3,s:float):
	var right=Vector3(.68,0,.733)*s
	var nose=Vector3(-.733,-.85,.68).normalized()*s
	for j in [-1,1]:
		var last=[]
		for i in 15:
			var t=i/14.
			var ridge=p+right*j*t+U*s*(.21*cos(t*PI*1.5)+.37*pow(t,6))
			var row=[]
			for k in 9:
				var v=k/8.
				var a=ridge+nose*(.48*(1-t*t)-v*(1.-t)*(.98-.45*t)-.18*t)+U*s*.13*sin(PI*v)*(1.-t)
				row.append(a)
				if k*i>0:
					var hue=Color("205dc0").lerp(Color("8bf7ff"),.65 if k in [1,8] else t*.5)
					tri(last[k-1],row[k-1],a,hue)
					tri(last[k-1],a,last[k],hue)
				if i%2==1 and k in [2,4,6]:
					oval(a,Vector3.ONE*s*.036,"adf3ff")
			last=row
		var eye=p+right*j*.17+nose*.35+U*s*.247
		oval(eye,Vector3.ONE*s*.11,"102954")
		oval(eye+nose*.035+U*.03*s,Vector3.ONE*s*.041,"ddfbff")
	var base=p-nose*.46+U*s*.21
	for i in 10:
		var a=base-.12*nose+U*s*.04*cos(i*.54)
		bar(base,a,s*(.034-i*.003),"79d9ff")
		base=a

func bubbles(p:Vector3):
	var spray=CPUParticles3D.new()
	spray.amount=16
	spray.lifetime=6.
	spray.preprocess=6.
	spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
	spray.emission_sphere_radius=1.3
	spray.direction=U
	spray.spread=6
	spray.initial_velocity_min=2.45
	spray.initial_velocity_max=2.85
	spray.gravity=Vector3.ZERO
	spray.scale_amount_min=.22
	spray.scale_amount_max=1.18
	var bead=SphereMesh.new()
	bead.radial_segments=14
	bead.rings=7
	bead.material=bubble_material
	spray.mesh=bead
	spray.position=p
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spray)

func shore():
	pavilion(Vector3(-76,-9.6,145),9.2,"ee2634")
	pavilion(Vector3(-59,-9.6,143),6.8,"ffa428")
	pavilion(Vector3(6,-9.7,169),8.,"ed3139")
	banner(Vector3(20,14,120),6.6,-.61)
	banner(Vector3(34,12,149.5),6.6,-.62)
	manta(Vector3(-83,-29.,311),4.75)
	manta(Vector3(-91,-33.5,310),3.65)
	bubble_material.shader=preload("res://tracks/bubble.gdshader")
	for pos in [Vector3(-181,-31,298),Vector3(-172,-33,291),Vector3(-86,-30,316),Vector3(-104,-39,318)]:
		bubbles(pos)
	for i in 4:
		fish(Vector3(-145+i*3,-21.+sin(i),235+i*1.6),1.36,"ff5004")
	for i in 3:
		fish(Vector3(-107.+i*1.65,-35.+i*.99,314.),1.18,"ff5004")

# Open-sided palm hut. Overlapping courses with ragged ends catch the sun.
func palm_hut(home:Vector3, rot:Basis):
	var side=rot*X
	var front=rot*Z
	var palm_colors=["ffcb59","cf7725","f2a22c","ffdc69","de8a21"]
	for tier in 4:
		var radius=[7.9,6.3,4.45,2.52][tier]
		var y=[4.95,5.88,6.94,8.05][tier]
		var count=48-tier*8
		for i in count:
			var a=rot*Basis(U,TAU*(i+.33*tier)/count)*Z
			var b=rot*Basis(U,TAU*(i+1.0+.33*tier)/count)*Z
			var base=home+U*y
			var peak=base+U*(1.68 if tier<3 else 2.03)
			var r=maxf(0.,radius-2.65)
			var tip=base+(a+b)*(.5*radius+.14)-U*(.12+.32*abs(sin(i*47.+tier)))
			var col=Color(palm_colors[(i*7+tier)%5])
			tri(base+a*radius,peak+a*r,base+b*radius,col)
			if r>0: tri(base+b*radius,peak+a*r,peak+b*r,col.darkened(.09))
			tri(base+a*radius,base+b*radius,tip,col.darkened(.18))
		bar(home+U*(y-.15),home+U*(y+.17),radius-.26,"8a411e",radius-.12)
	bar(home+U*9.65,home+U*11.1,.48,WOOD,.12)
	oval(home+U*10.15,Vector3(.96,.54,.96),"f63b38")
	# Woven rear panels with a painted diamond band.
	for i in 16:
		var p=home+side*(i-7.5)*.57-front*3.1
		part(cube,p+U*2.7,rot*Basis.from_scale(Vector3(.56,5.4,.28)),["bf6325","e58d35"][i%2])
		if i%2==0:
			part(cube,p+U*2.98+front*.19,rot*Basis(Z,PI/4)*Basis.from_scale(Vector3(.76,.76,.14)),"872431")
	for s in [-1,1]:
		for f in [-1,1]:
			var p=home+side*4.5*s+front*3.22*f
			bar(p,p+U*5.45,.38,"63291a")
			for h in [1.1,3.8,4.65]:
				bar(p+U*h,p+U*(h+.3),.45,"ffc555")
			bar(p+U*1.5,p+U*2.48,.46,"009999",.31)
			bar(p+U*2.48,p+U*3.48,.31,"e74029",.46)
			bar(p+U*3.76,p+U*5.35-side*s*1.56,.19,WOOD)
		var base=home+front*3.35+side*s*3.1
		part(cube,base+U*.87,rot*Basis.from_scale(Vector3(3.2,1.74,.44)),"ab451b")
		part(cube,base+U*1.76,rot*Basis.from_scale(Vector3(3.55,.27,.68)),GOLD)
		garden(base+front*.95+U*.8,1.06)

# A low deck rests directly on the waterfall shelf.
func fallside():
	var home=Vector3(-120,0,197)
	var rot=Basis(U,-.55)
	var side=rot*X
	var front=rot*Z
	palm_hut(home,rot)
	for i in 10:
		var pt=home+side*(i*1.48-6.66)+front*.45
		part(cube,pt-U*.24,rot*Basis.from_scale(Vector3(1.46,.48,12.5)),"ae5a26")
	for base in [Vector3(-196,-11,193),Vector3(-177,-12,193),Vector3(-128,-10,201),Vector3(-121,-11,206),Vector3(-109,-11,193),Vector3(19,-12,206),Vector3(38,-12,216),Vector3(53,-12,216),Vector3(-159,-36,274),Vector3(-154,-38,285),Vector3(-151,-39,300),Vector3(-116,-38,296),Vector3(-114,-35,304),Vector3(-106,-34,313),Vector3(-168,-37,313),Vector3(-178,-37,306)]:
		var scale=.79 if base.y < -20 else 1.15
		for i in 6:
			var d=Basis(U,i*2.4)*X
			var radius=scale*(5.8-i*.66)
			var pos=base+d*scale*i*1.49
			crag(pos,Vector3(radius,radius*rng.randf_range(.85,1.55),radius*.9))

	crag(home-U*6.8,Vector3(10,7.1,9))
	for s in [-1,1]:
		crag(home+side*s*5+front*3-U*5.2,Vector3(5,5.3,5))

func crag(p:Vector3,size:Vector3):
	var turn=rng.randf()*TAU
	var lean=X*rng.randf_range(-.32,.32)+Z*rng.randf_range(-.22,.22)
	var rings=[]
	for i in 8:
		var d=Basis(U,turn+i*TAU/8+rng.randf_range(-.19,.19))*X*rng.randf_range(.81,1.13)
		rings.append([p+size*(d*.76-U*.9),p+size*(d+U*rng.randf_range(-.27,.18)),p+size*(d*.74+lean+U*rng.randf_range(.47,.81)),p+size*(d*.42+lean+U*rng.randf_range(.83,1.)),p+size*(lean+U*.96)])
	for i in 8:
		var a=rings[i]
		var b=rings[(i+1)%8]
		for k in 4:
			rock_face(p,a[k],b[k],a[k+1])
			if k<3:rock_face(p,b[k],b[k+1],a[k+1])

func rock_face(center:Vector3,a:Vector3,b:Vector3,c:Vector3):
	var normal=(b-a).cross(c-a).normalized()
	var outward=normal.dot(a-center)>0.
	if not outward: normal=-normal
	for v in ([a,c,b] if outward else [a,b,c]):
		var radial=(v-center).normalized()
		stone.set_normal(normal.lerp(radial,.63).normalized())
		stone.add_vertex(v)

# Flattened, forked fans growing out of the reef shoulders.
func sea_fan(base:Vector3,h:float,col:String):
	var side=Basis(U,rng.randf_range(-.55,.9))*X
	var tint=Color(col).lightened(.28).to_html(false)
	for k in range(-2,3):
		var mid=base+(side*k*.17+U*rng.randf_range(.27,.53))*h
		bar(base,mid,.096*h,col,.066*h)
		for s in [-1,1]:
			var fork=mid+(side*(s*.092+k*.036)+U*.15)*h
			var tip=fork+(U*rng.randf_range(.13,.41)+side*s*.032)*h
			bar(mid,fork,.068*h,col,.046*h)
			bar(fork,tip,.047*h,col,.034*h)
			oval(tip,Vector3.ONE*h*.071,tint)

func cove_accents():
	var palette=["f42752","ff8920","b932df","ee348a","2bc687"]
	var groups=[Vector3(-153,-35,286),Vector3(-151,-36,298),Vector3(-165,-34,312),
		Vector3(-117,-36,296),Vector3(-113,-34,305),Vector3(-107,-32,313),
		Vector3(-128,-28,257),Vector3(-154,-33,266),Vector3(-122,-31,277)]
	for i in groups.size():
		var p=groups[i]
		sea_fan(p,5.3,palette[i%5])
		sea_fan(p+X*2.15+Z*.8,3.8,palette[(i+2)%5])
		for j in 3:
			plate(p+Z*(2.1+j*.47)+U*(.7-j*.63),1.72-.27*j,Color("ff8324" if i%2 else "cf2e93"))
	# Trailing vines and small flowering tufts on the coastal ledges.
	for p in [Vector3(-192,-5,196),Vector3(-177,-6,196),Vector3(-128,-3,205),
		Vector3(-115,-4,207),Vector3(19,-4,210),Vector3(39,-5,219),Vector3(51,-5,219)]:
		garden(p,2.25)
		for j in 4:
			var start=p+X*(j-1.5)*1.1
			for k in range(3+j%3):
				var leaf=start+Z*(1.+k*.52)-U*k*.8+X*.31*sin(j+k)
				oval(leaf,Vector3(1.09,1.58,.81),["5ba022","a2c926","37741f"][k%3],Basis(Z,.45 if k%2 else -.45))
	# Sunlit rock fragments break up the long shoreline.
	for p in [Vector3(-189,-12,203),Vector3(-177,-12,205),Vector3(-130,-12,214),
		Vector3(-117,-12,214),Vector3(32,-12,224),Vector3(49,-12,226)]:
		for j in 4:
			crag(p+X*(j-1.5)*2.4+Z*sin(j*4.),Vector3(2.6,2.+sin(j*3.7),2.4))
	# Split the large rock faces at the foot of the falls.
	for p in [Vector3(-186,-10,198),Vector3(-173,-11,197),Vector3(-118,-11,210),Vector3(26,-11,221),Vector3(47,-11,222)]:
		crag(p,Vector3(5,4.7,4.5))
		garden(p+U*4,1.58)
	# Painted eaves and small arched openings around the sandcastle roofs.
	for m in root.find_children("sand_castle_*","MeshInstance3D",true,false):
		if not m.visible: continue
		var b:AABB=m.get_parent().transform*m.transform*m.get_aabb()
		if b.size.x>=32 or b.get_center().z < -100:continue
		var r=b.size.x*.5
		var top=b.get_center()+U*b.size.y*.5
		bar(top-U*.92*r,top+U*.03*r,.72*r,"d8553e",.045*r)
		bar(top-U*.95*r,top-U*.87*r,.76*r,"ffb74a",.72*r)
		for k in 8:
			var frame=Basis(U,k*TAU/8.)
			var window=top-U*1.85*r+frame*Z*.74*r
			oval(window,Vector3(.16,.38,.21)*r,"793934",frame)
			part(cube,window-U*.17*r,frame*Basis.from_scale(Vector3(.24,.07,.36)*r),"ffd18e")
