extends RefCounted
const ACTOR := preload("res://visits.gd")
# Colleagues in the same row share an unobstructed aisle, including the
# sideways bank in the north wing. One walker per shared aisle at a time.
const ROWS := [[0,1],[3],[6],[9,10],[12,14],[15],[19],
    [21],[24],[26],[27],[29,31],[34],[35,37],
    [39],[42],[44],[46],[48],[50]]
const LANES := [0,1,1,2,2,3,3,4,5,5,6,7,8,8,9,10,11,12,10,11]
var actors := {}
var occupied := {}
var cloth: ArrayMesh
var fabric: StandardMaterial3D

func dress(person,model: Node3D) -> void:
    var body := model.find_child("Worker_body_low*",true,false) as MeshInstance3D
    if not cloth:
        var arrays := body.mesh.surface_get_arrays(0)
        var mask := PackedColorArray()
        for v in arrays[Mesh.ARRAY_VERTEX]:
            mask.append(Color(1 if v.y>.87 and v.y<1.375 else 0,0,0))
        arrays[Mesh.ARRAY_COLOR] = mask
        cloth = ArrayMesh.new()
        cloth.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        fabric = body.mesh.surface_get_material(0)
    body.mesh = cloth
    var shirt := ShaderMaterial.new()
    shirt.shader = preload("res://shirt.gdshader")
    shirt.set_shader_parameter("uniform_map",fabric.albedo_texture)
    shirt.set_shader_parameter("detail",fabric.normal_texture)
    var id: int = person.home
    var tint := Color.from_hsv(fmod(id*.618034,.999),.35+.10*(id%5),.78+.07*(id%4))
    if id==14: tint=Color("31caba")
    if id==9: tint=Color("e27045")
    shirt.set_shader_parameter("dye",tint)
    body.material_override = shirt

func populate(quest,office: Node3D) -> void:
    setup_grid()
    for row in ROWS.size():
        for id in ROWS[row]:
            var worker := ACTOR.new()
            worker.home = id
            worker.row = row
            worker.lane = LANES[row]
            worker.staff = self
            worker.name = "Colleague%02d" % id
            var desk := office.get_node("desk" if id==0 else "desk_%03d"%id) as Node3D
            worker.chair = office.get_node("Task_chair_"+str(desk.name))
            worker.base = desk.transform.rotated_local(Vector3.UP,PI)
            quest.add_child(worker)
            actors[id] = worker
    # Push unused chairs under the cutouts, keeping the shared aisles clear.
    for id in 51:
        if id==20 or actors.has(id): continue
        var desk := office.get_node("desk" if id==0 else "desk_%03d"%id) as Node3D
        var chair := office.get_node("Task_chair_"+str(desk.name)) as Node3D
        chair.position = desk.transform*Vector3(0,0,-.648)
        chair.scale.y = .87
    quest.people.assign([actors[14],actors[9]])
    for id in actors:
        if id not in [14,9]:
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

func book(worker) -> bool:
    if occupied.has(worker.lane) or worker.guest:
        return false
    var choices: Array = ROWS[worker.row].duplicate()
    if choices.size()==1 or randf()<.46:
        var nearby: bool = randf()<.7 or worker.home in [9,14]
        choices = actors.keys().filter(func(id):return actors[id].position.distance_to(worker.position)<(8. if nearby else 35.))
    choices.erase(worker.home)
    choices.shuffle()
    for id in choices:
        var other = actors[id]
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
