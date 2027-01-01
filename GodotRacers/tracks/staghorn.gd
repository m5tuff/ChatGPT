extends RefCounted
## One reusable branching colony. Each branch has a curved axis and rounded tip.
var st := SurfaceTool.new()
var cursor:=0

func mesh() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var az := 2.4*i
		var d := Vector3(cos(az),0,sin(az))
		var u := Vector3.UP
		var lateral := u.cross(d)
		var h := 1.0 - i*.092
		var reach := .08 + i*.103
		var a := d*.025
		var b := d*reach*.75 + u*h*.48
		var c := d*reach + u*h*.81 + lateral*.045
		var e := d*reach*.96 + u*h + lateral*.024
		branch([a,b,c,e], [.106,.077,.055,.041])
		for side in [-1,1]:
			var start := b.lerp(c,.27 if side==1 else -.05)
			var fork:Vector3 = start + lateral*.137*side + u*.091 + d*.041
			branch([start,fork,fork+u*(.128+.043*sin(i*7.+side))+d*.023],[.058,.043,.033])
	return st.commit()

func branch(path:Array, radii:Array):
	var offset:=cursor
	var last:int=path.size()-1
	for i in path.size()+1:
		var j:=mini(i,last)
		var axis:Vector3=(path[mini(last,j+1)]-path[maxi(0,j-1)]).normalized()
		var right:=axis.cross(Vector3.FORWARD).normalized()
		var front:=axis.cross(right)
		var p:Vector3=path[j]+(axis*radii[j]*.82 if i>last else Vector3.ZERO)
		var r:float=radii[j]*(.53 if i>last else 1.)
		for k in 6:
			var a:=k*TAU/6.
			var n:=right*cos(a)+front*sin(a)
			var v:=p+n*r
			var light:=smoothstep(-.04,.78,v.y+.13*n.y)
			st.set_color(Color(.18,.24,.48).lerp(Color(1.,.98,.93),light))
			st.set_normal((n+axis*(1.9 if i>last else .14)).normalized())
			st.add_vertex(v)
			cursor+=1
			var idx:=offset+6*i+k
			var next:=offset+6*i+(k+1)%6
			if i>0:
				for index in [idx-6,idx,next,next,next-6,idx-6]: st.add_index(index)
	var top:=offset+(last+1)*6
	for k in range(1,5):
		for index in [top,top+k+1,top+k]: st.add_index(index)
