extends RefCounted
const ACTOR := preload("res://visits.gd")
const VO := preload("res://dialogue.gd")
# Colleagues in the same row share an unobstructed aisle, including the
# sideways bank in the north wing. One walker per shared aisle at a time.
const ROWS := [[0,1],[3],[7],[10,11],[12,14],
    [21],[24],[26],[27,28],[29,31],[32,34],[35,37],
    [39],[42],[44],[46],[48],[50]]
const LANES := [0,1,1,2,2,4,5,5,6,7,8,8,9,10,11,12,10,11]
var actors := {}
var occupied := {}

# Desk IDs keep the cast stable across restarts. Only the five repeatable
# designs have additional outfits. A visitor can talk to a seated host.
const CAST := {
    "Finn": preload("res://coworker.glb"),
    "Mara": preload("res://cast/Mara.glb"),
    "Elle": preload("res://cast/Elle.glb"),
    "Leon": preload("res://cast/Leon.glb"),
    "Kit": preload("res://cast/Kit.glb"),
    "Ravi": preload("res://cast/Ravi.glb"),
    "Otto": preload("res://cast/Otto.glb"),
    "Nina": preload("res://cast/Nina.glb"),
    "Milo": preload("res://cast/Milo.glb"),
    "Boss": preload("res://cast/Boss.glb"),
    "June": preload("res://cast/June.glb"),
}
const ROSTER := {
    0:"Finn", 1:"Nina", 3:"Milo", 11:"Kit", 28:"Boss",
    10:"Mara", 12:"Leon", 34:"June", 32:"Otto", 7:"Ravi",
    21:"Elle", 24:"Finn", 26:"Leon", 27:"Nina", 29:"Milo",
    31:"Finn", 14:"Leon", 35:"Mara", 37:"Milo", 39:"Nina",
    42:"Milo", 44:"Mara", 46:"Nina", 48:"Finn", 50:"Leon"
}
const DESK_ONLY := [1,3,10,24,26,31,35,39,42,50]
const OUTFITS := {
    24:"db8471", 26:"763582", 27:"19717b", 29:"86445e",
    31:"85c697", 14:"238366", 35:"da96ae", 37:"325482", 39:"965329",
    42:"206c62", 44:"93a2df", 46:"394e93", 48:"c4a060", 50:"a73741"
}

var bodies := {}

func dress(person,model: Node3D) -> void:
    var original: bool = person.design=="Finn"
    var body := model.find_child("Worker_body_low*" if original else "Uniform",true,false) as MeshInstance3D
    var material := body.mesh.surface_get_material(0) as StandardMaterial3D
    if not bodies.has(person.design):
        var arrays := body.mesh.surface_get_arrays(0)
        var mask := PackedColorArray()
        var face := PackedVector2Array()
        var mouth: float = preload("res://expressions.gd").LANDMARKS[person.design][0]
        for i in arrays[Mesh.ARRAY_VERTEX].size():
            var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
            var tint: float = float(v.y>.87 and v.y<1.375) if original else arrays[Mesh.ARRAY_COLOR][i].r
            mask.append(Color(tint,1. if v.z>.038 and v.y>1.24 else 0.,0.))
            # UV2 follows the head through all skeletal animation, including turns.
            face.append(Vector2(v.x*1000.,mouth-v.y*1000.))
        arrays[Mesh.ARRAY_COLOR]=mask
        arrays[Mesh.ARRAY_TEX_UV2]=face
        var mesh := ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_material(0,material)
        bodies[person.design]=mesh
    body.mesh=bodies[person.design]
    var shirt := ShaderMaterial.new()
    shirt.shader = preload("res://shirt.gdshader")
    shirt.set_shader_parameter("uniform_map",material.albedo_texture)
    shirt.set_shader_parameter("detail",material.normal_texture)
    shirt.set_shader_parameter("dye",Color(OUTFITS.get(person.home,"ffffff")))
    shirt.set_shader_parameter("style",["","Leon","Nina","Milo"].find(person.design) if OUTFITS.has(person.home) else 0)
    body.material_override = shirt
    person.expression.setup(person,shirt)

func populate(quest,office: Node3D,loader=null) -> void:
    setup_grid()
    for row in ROWS.size():
        for id in ROWS[row]:
            var worker := ACTOR.new()
            worker.home = id
            worker.design = ROSTER[id]
            worker.mobile = id not in DESK_ONLY
            worker.row = row
            worker.lane = LANES[row]
            worker.staff = self
            worker.name = {21:"Elle",11:"Lucy",32:"Adrian",34:"Carina",28:"Axel",7:"Ravi"}.get(id,"Colleague%02d" % id)
            var desk := office.get_node("desk" if id==0 else "desk_%03d"%id) as Node3D
            worker.chair = office.get_node("Task_chair_"+str(desk.name))
            worker.base = desk.transform.rotated_local(Vector3.UP,PI)
            quest.add_child(worker)
            actors[id] = worker
            if loader and actors.size()%3==1:
                await loader.step(90.+6.*actors.size()/25.,"Team ready  %d / 25"%actors.size())
    # Push unused chairs under the cutouts, keeping the shared aisles clear.
    for id in 51:
        if id==6 or actors.has(id): continue
        var desk := office.get_node("desk" if id==0 else "desk_%03d"%id) as Node3D
        var chair := office.get_node("Task_chair_"+str(desk.name)) as Node3D
        chair.position = desk.transform*Vector3(0,0,-.648)
        chair.scale.y = .87
    quest.people.assign([actors[34],actors[28]])
    for id in actors:
        if id not in [34,28]:
            quest.people.append(actors[id])

const GRID := preload("res://aisles.gd").MAP
const ORIGIN := Vector2i(-29,-70)
var nav := AStarGrid2D.new()
var reservations := {}

func setup_grid() -> void:
    nav.region = Rect2i(ORIGIN,Vector2i(GRID[0].length(),GRID.size()))
    nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    nav.update()
    for z in GRID.size():
        for x in GRID[z].length():
            if GRID[z][x]=="#":
                nav.set_point_solid(ORIGIN+Vector2i(x,z))

    # Narrow gaps beside chairs can form isolated islands. Snap pursuit
    # targets to the connected aisle network used by the managers.
    var queue:=[nearest_cell(Vector3(2.2,0,0))]
    var connected:={queue[0]:true}
    var index:=0
    while index<queue.size():
        var node:Vector2i=queue[index]
        index+=1
        for offset in [Vector2i.UP,Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT]:
            var candidate:Vector2i=node+offset
            if connected.has(candidate) or not nav.region.has_point(candidate) or nav.is_point_solid(candidate):continue
            connected[candidate]=true
            queue.append(candidate)
    for y in nav.region.size.y:
        for x in nav.region.size.x:
            var id:=ORIGIN+Vector2i(x,y)
            if not connected.has(id):nav.set_point_solid(id)

func cell(point:Vector3) -> Vector2i:
    return Vector2i((Vector2(point.x,point.z)*5.).round())

func anchor(person,side:float) -> Vector2i:
    return cell(person.base*Vector3(.04+.81*side,0,1.36))

func route(worker,other) -> Array[Vector3]:
    var dx:float = (worker.base.affine_inverse()*other.position).x
    var back:float = (other.base.affine_inverse()*worker.position).x
    var start := 1. if dx>=0 else -1.
    var end := 1. if back>=0 else -1.
    for pair in [[start,end],[start,-end],[-start,end],[-start,-end]]:
        var a := anchor(worker,pair[0])
        var b := anchor(other,pair[1])
        if nav.is_point_solid(a) or nav.is_point_solid(b): continue
        var ids := nav.get_id_path(a,b)
        if ids.is_empty(): continue
        var path: Array[Vector3] = [worker.base*Vector3(.04+.64*pair[0],0,1.015)]
        for id in ids:
            var i := id-ORIGIN
            path.append(Vector3(id.x*.2,float(GRID[i.y][i.x])*.22,id.y*.2))
        path.append(other.base*Vector3(.04+.76*pair[1],0,1.06))
        return path
    return []

func reserved_for_axel(worker) -> bool:
    return worker.quest.started and (worker.quest.cleared<2 or worker.quest.opening.boss_due or (not worker.quest.opening.revisited and not worker.quest.opening.reminded)) and worker.lane==actors[28].lane

func book(worker) -> bool:
    if reserved_for_axel(worker):return false
    if worker.quest.started and worker.quest.opening.first and worker.lane==actors[34].lane: return false
    if not worker.mobile or occupied.has(worker.lane) or worker.guest:
        return false
    var choices: Array = ROWS[worker.row].duplicate()
    if choices.size()==1 or randf()<.46:
        var nearby: bool = randf()<.7 or worker.home in [28,34]
        choices = actors.keys().filter(func(id):return actors[id].position.distance_to(worker.position)<(8. if nearby else 35.))
    choices.erase(worker.home)
    choices = choices.filter(func(id):return VO.voice_for(actors[id].design) != VO.voice_for(worker.design))
    choices.shuffle()
    for id in choices:
        var other = actors[id]
        if reserved_for_axel(other):continue
        if worker.quest.started and worker.quest.opening.first and other.lane==actors[34].lane: continue
        if worker.quest.opening.reserve(id) or (id==34 and worker.quest.warning_pending): continue
        if occupied.has(other.lane) or other.guest or other.state!=ACTOR.State.WORK: continue
        if id==worker.last_host and choices.size()>1: continue
        var path := route(worker,other)
        if path.is_empty() or path.any(func(p):return reservations.has(cell(p))): continue
        occupied[worker.lane] = worker.home
        occupied[other.lane] = worker.home
        for p in path:
            for x in range(-4,5):
                for z in range(-4,5):
                    var key := cell(p)+Vector2i(x,z)
                    reservations[key]=reservations.get(key,0)+1
        other.guest = worker
        worker.begin_visit(other,path)
        return true
    return false

func release(worker) -> void:
    occupied.erase(worker.lane)
    occupied.erase(worker.partner.lane)
    for p in worker.path:
        for x in range(-4,5):
            for z in range(-4,5):
                var key := cell(p)+Vector2i(x,z)
                reservations[key]-=1
                if reservations[key]==0: reservations.erase(key)

# Snap an aisle endpoint to the nearest traversable cell. Player positions
# can be outside the navigation grid at chairs, steps and doorways.
func nearest_cell(point: Vector3) -> Vector2i:
    var center := cell(point)
    var best := center
    var distance := INF
    for radius in 12:
        for x in range(-radius,radius+1):
            for z in range(-radius,radius+1):
                if maxi(absi(x),absi(z))!=radius: continue
                var key := center+Vector2i(x,z)
                if not nav.region.has_point(key) or nav.is_point_solid(key): continue
                var d := Vector2(x,z).length_squared()
                if d<distance:
                    distance=d
                    best=key
        if distance<=(radius+1)*(radius+1): break
    return best

func follow_path(start: Vector3, destination: Vector3) -> Array[Vector3]:
    var result: Array[Vector3] = []
    var a := nearest_cell(start)
    var b := nearest_cell(destination)
    if not nav.region.has_point(a) or not nav.region.has_point(b): return result
    for id in nav.get_id_path(a,b):
        var i := id-ORIGIN
        var p := Vector3(id.x*.2,float(GRID[i.y][i.x])*.22,id.y*.2)
        if p.distance_to(start)>.12: result.append(p)
    return result
