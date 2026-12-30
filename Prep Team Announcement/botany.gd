extends RefCounted

# Profiles and blade control points use millimetres. Each plant is built once
# for instancing, including the soil, foot, rolled rim, stems and midribs.
var st: SurfaceTool
var compact: bool
var vertex_count:=0

func make(key:String) -> ArrayMesh:
    compact = key == "Sprout"
    vertex_count=0
    st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    pot()
    if compact:
        for i in 18:
            var tier := floori(i/7.)
            blade(i*2.39996, 9.-tier*3., 59.+tier*6., 52.-tier*15.,
                18.+tier*13.+3.*sin(i), 4.+tier*2., 13.-tier*2.,
                Color("498f75").lerp(Color("b0cf64"),i/22.))
    else:
        for i in 16:
            var tier := floori(i/6.)
            var angle := i*2.39996+.12*sin(2.*i)
            var root := 52.-tier*18.+7.*sin(i)
            var height := 227.+tier*44.+12.*cos(i)
            stem(angle,root,height)
            var tint := Color("396725").lerp(Color("a0bf39"),.24*tier+.13+.11*sin(i))
            blade(angle,root,height,148.-tier*24.+5.*cos(i),
                -56.+tier*34.+12.*sin(i),47.+5.*cos(i),42.-tier*5.,tint)
    var mat:=StandardMaterial3D.new()
    mat.resource_name = "Celadon" if compact else "Ivory and citron"
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = .54
    st.set_material(mat)
    return st.commit()

func vertex(v:Vector3,n:Vector3,c:Color):
    st.set_color(c)
    st.set_normal(n.normalized())
    st.add_vertex(v*.001)
    vertex_count+=1

func strip(start:int,rows:int,columns:int,reverse:=false):
    for row in rows-1:
        for col in columns-1:
            var k:=start+row*columns+col
            var indices:=[k,k+columns,k+1,k+1,k+columns,k+columns+1]
            if reverse:indices.reverse()
            for index in indices:
                st.add_index(index)

func pot():
    var profile: Array[Vector2] = [
        Vector2(.01,0), Vector2(47,0), Vector2(49,2), Vector2(49,5),
        Vector2(52,6), Vector2(55,10), Vector2(68,139), Vector2(68,143),
        Vector2(66,145), Vector2(62,145), Vector2(60,143), Vector2(59,130),
        Vector2(58,131), Vector2(.01,134)]
    var palette := ["674434","806450","bb9781","81695d","b99886","d5bba4",
        "f7e9d8","fceee4","fff8ea","f6dfc6","c4a99b","8e7363","39241c","533728"]
    if compact:
        profile = [Vector2(.01,0), Vector2(27,0), Vector2(28,2), Vector2(28,4),
            Vector2(31,5), Vector2(34,8), Vector2(41,36), Vector2(40,52),
            Vector2(38,54), Vector2(35,54), Vector2(34,52), Vector2(33,47),
            Vector2(32,47), Vector2(.01,49)]
    var steps:=24
    for j in profile.size():
        var p:=profile[j]
        var tangent:=profile[mini(j+1,profile.size()-1)]-profile[maxi(0,j-1)]
        for i in steps+1:
            var radial:=Vector3(cos(TAU*i/steps),0,sin(TAU*i/steps))
            var shade:=Color(palette[j])
            if compact and j>=5 and j<=8:
                shade=shade.lerp(Color("a5cbc0"),.41)
            vertex(radial*p.x+Vector3.UP*p.y,radial*tangent.y-Vector3.UP*tangent.x,shade)
    strip(0,profile.size(),steps+1,true)

func stem(angle:float,radius:float,height:float):
    var start:=vertex_count
    var radial:=Vector3(cos(angle),0,sin(angle))
    for j in 4:
        var t:=j/3.
        var center:=radial*lerpf(6.,radius,t*t)+Vector3.UP*lerpf(128.,height,t)
        center.z*=.90
        for i in 6:
            var normal:=Vector3(cos(TAU*i/5),0,sin(TAU*i/5))
            vertex(center+normal*(3.4-1.6*t),normal,Color("3e531a").lerp(Color("8daa35"),t))
    strip(start,4,6,true)

func blade(angle:float,r:float,h:float,tip:float,rise:float,arch:float,width:float,tint:Color):
    var start:=vertex_count
    var radial:=Vector3(cos(angle),0,sin(angle))
    var side:=Vector3(-sin(angle),0,cos(angle))
    var across:=[-1.,-.89,-.53,-.043,0.,.043,.53,.89,1.]
    var sections:=[.07,.75,.98,1.,.86,.56,.27,.012] if not compact else [.3,.49,.72,.92,1.,.89,.59,.025]
    var twist:=sin(angle*4.)*.35
    for j in sections.size():
        var t:=float(j)/(sections.size()-1)
        var span:float=width*sections[j]
        var center:=radial*lerpf(r,tip,t)+Vector3.UP*(h+rise*t+arch*4.*t*(1.-t))
        var along:=radial*(tip-r)+Vector3.UP*(rise+4.*arch*(1.-2.*t))
        var up:=side.cross(along).normalized()
        var drift:float=twist*span
        var root_tint:=tint.lerp(Color("1d3818"),.46*(1.-t))
        for u:float in across:
            var k:=absf(u)
            var fold:=.5 if not compact else -.26
            var point:=center+side*span*u+up*(drift*u-span*fold*u*u)
            var normal:=up+side*(2.*fold*u-twist)
            var c:=root_tint
            if compact:
                c=c.lerp(Color("e5c074"),.35*pow(k,9.)+.36*t*t*t)
            elif k==0.:
                c=c.lerp(Color("ffef8a"),.85)
            elif k>.9:
                c=c.lerp(Color("daea71"),.55)
            else:
                c=c.lerp(Color("213914"),.28*k)
            if not compact:point.z*=.90
            vertex(point,normal,c)
    strip(start,sections.size(),across.size())
