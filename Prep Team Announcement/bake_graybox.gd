# Editor utility. Run godot --headless --script bake_graybox.gd after layout edits.
extends SceneTree
var stage:=Node3D.new()
var shapes:={}
func _initialize():
    bake.call_deferred()

func box(id:String,center:Vector3,size:Vector3,yaw:=0.,round_seat:=false):
    var body:=StaticBody3D.new()
    stage.add_child(body)
    body.owner=stage
    body.name=id
    body.position=center
    body.rotation.y=yaw
    if id=="Task_chair_desk_006":
        body.collision_layer=2
        body.collision_mask=0
    var child:=CollisionShape3D.new()
    child.name="Shape"
    body.add_child(child)
    child.owner=stage
    var key:=size.snapped(Vector3.ONE*.001)
    if not shapes.has(key):
        if round_seat:
            var cylinder:=CylinderShape3D.new()
            cylinder.height=size.y
            cylinder.radius=size.x*.5
            shapes[key]=cylinder
        else:
            var shape:=BoxShape3D.new()
            shape.size=key
            shapes[key]=shape
    child.shape=shapes[key]

func bake():
    stage.name="Graybox"
    var office=load("res://Office.glb").instantiate()
    root.add_child(office)
    box("Carpet",Vector3(7.275,-.10,3.39),Vector3(24.99,.2,34.8))
    box("StepOne",Vector3(7.61,.11,3.395),Vector3(9,.22,20.97))
    box("StepTwo",Vector3(15.065,.22,3.395),Vector3(5.91,.44,20.97))
    box("EastWall",Vector3(19.77,2,.78),Vector3(.09,4,29.58))
    for z in [-7.09,13.88]:
        box("ReturnNorth" if z<0 else "ReturnSouth",Vector3(18.895,2,z),Vector3(1.75,4,.07))
    for item in office.get_children():
        if not item is MeshInstance3D:continue
        var id:=str(item.name)
        var bounds:AABB=item.transform*item.get_aabb()
        var c:=bounds.get_center()
        var size:=bounds.size
        if id.begins_with("Task_chair"):
            box(id,item.position+Vector3.UP*.53,Vector3(.58,1.06,.58),0.,true)
        elif id.begins_with("desk"):
            box(id,item.position+Vector3.UP*.3305,Vector3(2.044,.661,1.176),item.rotation.y)
        elif id.begins_with("office_flowers"):
            box(id,c,Vector3(.52,size.y,1.31),item.rotation.y)
        elif id.begins_with("office_"):
            if id.to_int() in [0,2,3,6,13,16,23,25,27,28,29,31]:
                box(id,c,size.max(Vector3(.06,.06,.06)))
        elif id in ["Glass_door","Fixed_glass_sidelight"]:
            if id=="Glass_door":item.rotation.y+=PI/2
            box(id,item.transform*item.get_aabb().get_center(),item.get_aabb().size,item.rotation.y)
        elif id=="couch":
            box("SofaLong",Vector3(17.345,.84,9.64),Vector3(1.27,.8,4.12))
            box("SofaEnd",Vector3(16.075,.84,8.215),Vector3(1.27,.8,1.27))
        elif id.begins_with("meeting_room_chairs") or id.begins_with("low_seat") or id.begins_with("bar_stools"):
            var d:=.52 if id.begins_with("meeting") else (.92 if id.begins_with("low") else .47)
            box(id,c,Vector3(d,size.y,d),0.,true)
        elif id.begins_with("Window") or id.begins_with("White_vertical") or id.begins_with("Meeting_room_frame"):continue
        elif bounds.position.y<1.9:
            box(id,c,size)
    var scene:=PackedScene.new()
    var packed:=scene.pack(stage)
    assert(packed==OK)
    var saved:=ResourceSaver.save(scene,"res://graybox.tscn")
    assert(saved==OK)
    print(stage.get_child_count()," blockers from ",shapes.size()," shared shapes")
    stage.free()
    quit()
