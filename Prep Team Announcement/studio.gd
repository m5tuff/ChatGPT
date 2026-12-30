extends Node3D
# Temporary desktop prototypes. A single set of ray hits drives all three panels.
const MODES:=["Retopo","UV fit","Materials","Normals","Review"]
const HELP:=["Connect the dots in order","Rotate the island to match","Pick the requested finish","Flip the red faces","Route the shot on the right"]
const PALETTE:=["ffad65","55dcd3","b5a2ff","ff8396","8fcafa"]
const FINISH:=["Copper","Porcelain","Graphite","Jade"]
const SWATCH:=["e58450","efdbbe","798596","4fd6ac"]
const NOTES:=["Edges need cleanup","Paint the surface","Ready for lighting","Client signed off"]
const LANES:=["Modeling","Texture","Lighting","Approved"]
const LIMIT:=120.
var q
var panels:Array[MeshInstance3D]=[]
var canvases:Array[Control]=[]
var mode:=0
var step:=0
var turn:=0
var flipped:=[]
var order:=[]
var target:=0
var active_time:=0.
var activity:=0.
var hover:=""
var error:=0.
var title_font:=FontVariation.new()
var paper:=Color("eff6ff")
var faded:=Color("adc3da")
var bg:=Color("101c30")
var blue:=Color("243b56")
var ink:=Color("071726")
var accent:=Color("ffad65")

func panel(res:Vector2i,center:Vector3,yaw:float):
    var viewport:=SubViewport.new()
    viewport.size=res
    viewport.disable_3d=true
    viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
    add_child(viewport)
    var canvas:=Control.new()
    viewport.add_child(canvas)
    canvas.size=Vector2(res)
    canvas.draw.connect(paint.bind(canvas,canvases.size()))
    canvases.append(canvas)
    var face:=MeshInstance3D.new()
    var plane:=QuadMesh.new()
    plane.size=Vector2(res)*.001
    face.mesh=plane
    var m:=StandardMaterial3D.new()
    m.albedo_texture=viewport.get_texture()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.disable_fog=true
    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
    face.material_override=m
    face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(face)
    face.position=center
    face.rotation.y=yaw
    panels.append(face)

func setup(game):
    q=game
    title_font.base_font=ThemeDB.fallback_font
    title_font.variation_embolden=.65
    panel(Vector2i(940,402),q.SCREEN,PI)
    var glass:MeshInstance3D=q.portrait_display.glass
    panel(Vector2i(326,580),glass.to_global(glass.mesh.get_aabb().get_center()+Vector3.BACK*.005),PI-.30)
    panel(Vector2i(940,62),q.SCREEN+Vector3(0,-.249,-.023),PI)
    reset()

func reset():
    step=0
    turn=0
    error=0.
    accent=Color(PALETTE[mode])
    target=1+q.work%3 if mode==1 else (q.work*3+1)%4
    order=[[4,5,8,7],[0,1,4,3],[2,5,4,1],[7,6,3,4]][q.work%4]
    flipped=[(q.work+2)%8,(q.work+5)%8]
    redraw()

func redraw():
    for canvas in canvases:
        canvas.queue_redraw()
        canvas.get_viewport().render_target_update_mode=SubViewport.UPDATE_ONCE

func pixel(i:int)->Vector2:
    var face:=panels[i]
    var start:=face.to_local(q.seat.global_position)
    var ray:Vector3=face.global_basis.inverse()*(-q.seat.global_basis.z)
    if ray.z>=-.00001:return Vector2(-100,-100)
    var point:=start-ray*(start.z/ray.z)
    return Vector2(point.x,-point.y)*1000.+canvases[i].size*.5

func looking()->bool:
    for i in panels.size():
        if Rect2(Vector2.ZERO,canvases[i].size).grow(12).has_point(pixel(i)):return true
    return false

func dot_pos(i:int)->Vector2:
    return Vector2(470+(i%3-1)*147,201+(floori(i/3.)-1)*83+abs(i%3-1)*13)
func tile(i:int)->Rect2:
    return Rect2(85+i%4*195,98+floori(i/4.)*117,184,107)
func lane(i:int)->Rect2:
    return Rect2(19,185+i*83,288,69)

func hit()->String:
    var p:=pixel(2)
    if Rect2(0,0,940,62).has_point(p):return "mode"+str(floori(p.x/188.))
    if mode==4:
        p=pixel(1)
        for i in 4:
            if lane(i).has_point(p):return "pick"+str(i)
        return ""
    p=pixel(0)
    match mode:
        0:
            for i in 9:
                if p.distance_to(dot_pos(i))<=38:return "pick"+str(i)
        1:
            if Rect2(111,83,400,246).has_point(p):return "pick0"
            if Rect2(570,168,287,88).has_point(p):return "pick1"
        2:
            for i in 4:
                if Rect2(40+218*i,95,205,235).has_point(p):return "pick"+str(i)
        3:
            for i in 8:
                if tile(i).has_point(p):return "pick"+str(i)
    return ""

func tick(dt:float,working:bool):
    var key:=hit() if working else ""
    var dirty:=key!=hover
    hover=key
    if error>0:
        error=maxf(0.,error-dt)
        dirty=dirty or error==0.
    if working and looking() and activity>0.:
        var old:=floori(active_time)
        active_time=minf(LIMIT,active_time+minf(activity,dt))
        activity=maxf(0.,activity-dt)
        dirty=dirty or old!=floori(active_time)
    else:activity=0.
    if dirty:redraw()

func click(key:String):
    if key.begins_with("mode"):
        mode=int(key.right(1))
        reset()
        return
    if not key.begins_with("pick"):return
    var n:=int(key.right(1))
    var done:=false
    error=0.
    match mode:
        0:
            if order[step]==n:
                step+=1
                done=step==4
            else:error=.6
        1:
            if n==0:turn=(turn+1)%4
            elif turn==target:done=true
            else:error=.6
        2,4:
            if n==target:done=true
            else:error=.6
        3:
            if flipped.has(n):flipped.erase(n)
            else:flipped.append(n)
            done=flipped.is_empty()
    if done or (error==0. and mode==0) or (mode==3 and not flipped.has(n)) or (mode==1 and n==0 and turn==target):
        activity=5.
    if done:q.complete_task()
    else:redraw()

func box(c:Control,r:Rect2,color:Color,radius:=10):
    var style:=StyleBoxFlat.new()
    style.bg_color=color
    style.set_corner_radius_all(radius)
    c.draw_style_box(style,r)
func text(c:Control,s:String,x:float,y:float,size:int,color:Color,bold:=false):
    var font:Font=title_font if bold else ThemeDB.fallback_font
    var w:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    c.draw_string(font,Vector2(x-w*.5,y+size*.34),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func island(c:Control,pos:Vector2,angle:int,s:float):
    var pts:=PackedVector2Array()
    for v in [Vector2(-1,-1),Vector2(.06,-1),Vector2(.06,-.12),Vector2(1,-.12),Vector2(1,1),Vector2(-1,1)]:
        pts.append(pos+v.rotated(angle*PI/2.)*s)
    c.draw_colored_polygon(pts,accent)
    pts.append(pts[0])
    c.draw_polyline(pts,paper,4,true)
    c.draw_line(pts[3],pts[5],ink,3,true)
    c.draw_line(pts[2],pts[0],ink,3,true)
func ball(c:Control,pos:Vector2,r:float,i:int):
    var color:=Color(SWATCH[i])
    for j in 35:
        var f:=j/35.
        c.draw_circle(pos+Vector2(-.26,-.37)*r*f,r*(1.-f),color.darkened(.68).lerp(color,sqrt(f)*1.3),true,-1,true)
    c.draw_circle(pos+Vector2(-.35,-.42)*r,r*.14,Color(1,1,1,.62),true,-1,true)
func paint(c:Control,index:int):
    c.draw_rect(Rect2(Vector2.ZERO,c.size),bg)
    if index==2:
        for i in 5:
            var hot:=hover=="mode"+str(i)
            box(c,Rect2(i*188+3,3,182,56),paper if hot else (accent if mode==i else blue))
            text(c,MODES[i],94+i*188,31,26,ink if hot or mode==i else paper,true)
        return
    if index==1:
        text(c,"ASSET  /  %03d"%(q.work+1),163,46,30,accent,true)
        text(c,["Edge loop","UV target","Reference","Face check","Set status"][mode],163,112,35,paper,true)
        match mode:
            0:
                for i in 4:
                    var v:=Vector2(163,302)+(dot_pos(order[i])-Vector2(470,201))*.76
                    var prev:=Vector2(163,302)+(dot_pos(order[(i+3)%4])-Vector2(470,201))*.76
                    c.draw_line(prev,v,accent,5,true)
                for i in 4:
                    var v:=Vector2(163,302)+(dot_pos(order[i])-Vector2(470,201))*.76
                    c.draw_circle(v,24,accent)
                    text(c,str(i+1),v.x,v.y,28,ink,true)
            1:island(c,Vector2(163,301),target,88)
            2:
                ball(c,Vector2(163,284),97,target)
                text(c,FINISH[target],163,431,34,paper,true)
            3:
                text(c,"%d"%flipped.size(),163,272,104,accent,true)
                text(c,"inverted",163,369,32,paper)
            4:
                for i in 4:
                    var hot:=hover=="pick"+str(i)
                    box(c,lane(i),accent if hot else blue)
                    text(c,LANES[i],163,220+i*83,30,ink if hot else paper,true)
        text(c,"SHOT   /   %02d"%((q.work%12)+1),163,546,24,faded)
        return
    box(c,Rect2(0,0,940,65),blue,0)
    text(c,MODES[mode].to_upper(),116,31,28,accent,true)
    text(c,HELP[mode],531,32,28,paper,true)
    match mode:
        0:
            for i in 9:
                if i%3!=2:c.draw_line(dot_pos(i),dot_pos(i+1),blue,5,true)
                if i<6:c.draw_line(dot_pos(i),dot_pos(i+3),blue,5,true)
            for i in range(1,step):c.draw_line(dot_pos(order[i-1]),dot_pos(order[i]),accent,8,true)
            for i in 9:
                var pos:=dot_pos(i)
                var n:=order.find(i)
                c.draw_circle(pos,32,paper if hover=="pick"+str(i) else (accent if n>=0 and n<=step else blue),true,-1,true)
                if n>=0:text(c,str(n+1),pos.x,pos.y,29,ink if n<=step else faded,true)
        1:
            for i in 10:
                for j in 6:c.draw_rect(Rect2(111+40*i,83+40*j,40,40),blue if (i+j)%2 else Color("38516c"))
            island(c,Vector2(311,203),turn,97)
            text(c,"Click to rotate",712,124,30,paper)
            box(c,Rect2(570,168,287,88),paper if hover=="pick1" else accent)
            text(c,"Pack UV",713,212,35,ink,true)
        2:
            for i in 4:
                var hot:=hover=="pick"+str(i)
                box(c,Rect2(40+i*218,95,205,235),accent if hot else blue)
                ball(c,Vector2(142+i*218,187),75,i)
                text(c,FINISH[i],142+i*218,293,27,ink if hot else paper,true)
        3:
            for i in 8:
                var rect:=tile(i)
                var reverse:=flipped.has(i)
                var color:=Color("df495c") if reverse else Color("307fc4")
                box(c,rect,color.lightened(.3) if hover=="pick"+str(i) else color,5)
                var mid:=rect.get_center()
                var dy:=Vector2(0,28 if reverse else -28)
                c.draw_line(mid-dy,mid+dy,paper,7,true)
                for side in [-1,1]:c.draw_line(mid+dy,mid+dy*.31+Vector2(19*side,0),paper,7,true)
        4:
            box(c,Rect2(72,102,796,201),blue)
            text(c,"SUPERVISOR NOTE     /     SHOT %02d"%((q.work%12)+1),470,150,26,accent,true)
            text(c,NOTES[target],470,226,48,paper,true)
    text(c,"Retry" if error>0 else "%02d filed"%q.work,110,371,25,Color("ff8891") if error>0 else faded)
    box(c,Rect2(226,363,501,15),blue,7)
    if active_time>0:box(c,Rect2(226,363,501*active_time/LIMIT,15),accent,7)
    text(c,"Finish task" if active_time>=LIMIT else "%ds / 120s"%floori(active_time),831,371,25,paper,true)
