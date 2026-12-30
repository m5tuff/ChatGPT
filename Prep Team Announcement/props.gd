extends RefCounted

const GOLD := Color("ffcb73")
const CREAM := Color("fff3db")
const MINT := Color("77ebcb")
const INK := Color("1e2334")
const TYPES := {0:"Speaker",1:"Paperclip",2:"Mug",3:"Clock",4:"Stapler",5:"Radio",6:"Calculator",7:"Fan",8:"Tissues",9:"Printer",19:"Cube",20:"Bell",21:"Phone",22:"Duck",23:"Apple",24:"Tower",25:"Pen",26:"Marker",27:"Coin",28:"Tray",29:"Lamp"}

func block(root: Node3D, pos: Vector3, size: Vector3, color: Color, round_part := false) -> MeshInstance3D:
    var obj := MeshInstance3D.new()
    if round_part:
        var ball := SphereMesh.new()
        ball.radial_segments = 12
        ball.rings = 6
        obj.mesh = ball
    else:
        obj.mesh = BoxMesh.new()
    obj.position = pos
    obj.scale = size
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    obj.material_override = mat
    root.add_child(obj)
    return obj

func make(i:int) -> ArrayMesh:
    var obj:=Node3D.new()
    var red := Color("bd4332")
    var metal := Color("c4d2da")
    match i:
        0,5:
            block(obj,Vector3(0,.117,0),Vector3(.32,.23,.17),INK if i==0 else red)
            for side in [-1,1]:
                block(obj,Vector3(0,.12,.087*side),Vector3(.17,.17,.019),Color("354957"),true)
                block(obj,Vector3(0,.12,.1*side),Vector3(.09,.09,.014),INK,true)
            if i==5:
                block(obj,Vector3(.11,.34,0),Vector3(.009,.23,.009),metal).rotation.z = -.24
        1:
            for k in 3:
                block(obj,Vector3(-.004+k*.008,.004,.005*k),Vector3(.003,.004,.038-.007*k),GOLD)
            for side in [-1,1]:
                for j in 9:
                    var a: float = j*PI/8
                    var r: float = .008 if side<0 else .004
                    block(obj,Vector3(.004+r*cos(a),.004,side*(.014+r*sin(a))),Vector3(.004,.004,.004),GOLD,true)
        2:
            for j in 20:
                var a: float = j*TAU/20
                block(obj,Vector3(.05*cos(a),.065,.05*sin(a)),Vector3(.014,.13,.021),GOLD).rotation.y = -a
            block(obj,Vector3(0,.115,0),Vector3(.098,.006,.098),Color("38221b"),true)
            for j in 11:
                var a: float = j*PI/10
                block(obj,Vector3(.05+.044*sin(a),.065+.04*cos(a),0),Vector3(.02,.02,.02),GOLD,true)
        3:
            block(obj,Vector3(0,.087,0),Vector3(.26,.17,.12),red)
            for side in [-1,1]:
                block(obj,Vector3(0,.09,.062*side),Vector3(.225,.11,.008),INK)
                for j in 4:
                    block(obj,Vector3(-.075+j*.05,.09,.07*side),Vector3(.013,.06,.008),GOLD)
        4:
            block(obj,Vector3(0,.012,0),Vector3(.17,.024,.056),INK)
            block(obj,Vector3(.065,.039,0),Vector3(.034,.065,.05),metal)
            block(obj,Vector3(0,.067,0),Vector3(.18,.038,.06),red).rotation.z = -.12
        6:
            block(obj,Vector3(0,.014,0),Vector3(.123,.028,.184),INK)
            block(obj,Vector3(0,.03,.063),Vector3(.104,.006,.035),MINT)
            for k in 16:
                block(obj,Vector3(-.042+(k%4)*.028,.034,-.068+floori(k/4.0)*.029),Vector3(.021,.012,.021),GOLD if k==3 else CREAM)
        7:
            block(obj,Vector3(0,.013,0),Vector3(.18,.026,.13),INK)
            block(obj,Vector3(0,.114,0),Vector3(.03,.213,.03),metal)
            for k in 30:
                var a: float = k*TAU/30
                block(obj,Vector3(.114*cos(a),.21+.114*sin(a),0),Vector3(.029,.013,.046),INK).rotation.z = a+PI/2
            for k in 3:
                var a: float = k*TAU/3
                block(obj,Vector3(.051*cos(a),.21+.051*sin(a),-.02),Vector3(.107,.052,.022),MINT,true).rotation.z = a
        8:
            block(obj,Vector3(0,.06,0),Vector3(.22,.12,.14),Color("497f89"))
            block(obj,Vector3(.01,.152,0),Vector3(.093,.108,.015),CREAM).rotation.z = .29
        9:
            block(obj,Vector3(0,.091,0),Vector3(.34,.18,.24),INK)
            block(obj,Vector3(0,.196,0),Vector3(.31,.03,.21),CREAM)
            block(obj,Vector3(0,.11,.14),Vector3(.23,.012,.116),CREAM)
        19: # Puzzle cube
            var colors := [GOLD,red,CREAM,MINT,Color("487add"),Color("fc892b")]
            block(obj,Vector3(0,.067,0),Vector3.ONE*.126,INK)
            for side in 6:
                var face := Basis(Vector3.UP,side*PI/2) if side<4 else Basis(Vector3.RIGHT,PI/2 if side==4 else -PI/2)
                for k in 9:
                    var tile := face*Vector3((k%3-1)*.042,(floori(k/3.)-1)*.042,.064)
                    block(obj,Vector3.UP*.067+tile,Vector3(.037,.037,.003),colors.pick_random()).basis = face.scaled_local(Vector3(.037,.037,.003))
        20: # Desk bell
            block(obj,Vector3.UP*.018,Vector3(.153,.036,.153),INK,true)
            block(obj,Vector3.UP*.055,Vector3(.136,.09,.136),metal,true)
            block(obj,Vector3.UP*.106,Vector3(.012,.025,.012),INK)
            block(obj,Vector3.UP*.121,Vector3(.04,.014,.04),GOLD,true)
        21: # Smartphone
            block(obj,Vector3.UP*.008,Vector3(.083,.016,.16),INK)
            block(obj,Vector3.UP*.017,Vector3(.076,.003,.149),Color("3966aa"))
            for k in 4:
                block(obj,Vector3(0,.02,-.042+.025*k),Vector3(.062,.002,.017),MINT if k==2 else CREAM)
        22: # Rubber duck
            block(obj,Vector3.UP*.051,Vector3(.128,.103,.15),GOLD,true)
            block(obj,Vector3(0,.109,.032),Vector3.ONE*.094,GOLD,true)
            block(obj,Vector3(0,.096,.082),Vector3(.071,.023,.044),Color("ff7824"),true)
            for sign_x in [-1,1]:
                block(obj,Vector3(.025*sign_x,.119,.068),Vector3.ONE*.013,INK,true)
                block(obj,Vector3(.059*sign_x,.055,-.015),Vector3(.028,.057,.086),Color("ffb633"),true)
        23: # Apple
            for sign_x in [-1,1]:
                block(obj,Vector3(.018*sign_x,.053,0),Vector3(.085,.103,.098),red,true)
            block(obj,Vector3.UP*.111,Vector3(.006,.036,.006),Color("6d4321")).rotation.z=.22
            block(obj,Vector3(.023,.12,0),Vector3(.048,.011,.024),Color("75ae43"),true).rotation.z=.3
        24: # The last source is an absurdly small office building.
            block(obj,Vector3.UP*.103,Vector3(.17,.206,.126),Color("435472"))
            for floor_id in 5:
                block(obj,Vector3.UP*(.041+floor_id*.041),Vector3(.18,.007,.14),metal)
                for col in 4:
                    for side in [-1,1]:
                        block(obj,Vector3((col-1.5)*.039,.021+floor_id*.041,.064*side),Vector3(.028,.02,.003),GOLD if (col+floor_id)%3 else MINT)
        25:
            block(obj,Vector3(0,.006,0),Vector3(.012,.012,.124),INK)
            block(obj,Vector3(0,.006,.062),Vector3(.013,.013,.009),GOLD)
            block(obj,Vector3(0,.013,-.041),Vector3(.005,.003,.042),metal)
        26:
            block(obj,Vector3(0,.009,0),Vector3(.022,.018,.091),Color("e8ff48"))
            block(obj,Vector3(0,.009,.057),Vector3(.024,.018,.026),INK)
            block(obj,Vector3(0,.019,.042),Vector3(.009,.003,.048),INK)
        28:
            var leather:=Color("663c2d")
            block(obj,Vector3.UP*.005,Vector3(.191,.01,.128),leather)
            for sign_x in [-1,1]:
                block(obj,Vector3(.094*sign_x,.013,0),Vector3(.005,.026,.13),leather)
                block(obj,Vector3(0,.013,.063*sign_x),Vector3(.19,.026,.004),leather)
            block(obj,Vector3(-.003,.009,0),Vector3(.003,.018,.12),GOLD)
        29:
            block(obj,Vector3.UP*.013,Vector3(.24,.026,.21),INK,true)
            for x in [-.015,.015]:
                block(obj,Vector3(x,.154,-.035),Vector3(.012,.295,.012),INK).rotation.x=-.26
                block(obj,Vector3(x,.39,.005),Vector3(.012,.23,.012),INK).rotation.x=.78
            for point in [Vector3(0,.298,-.075),Vector3(0,.47,.087)]:
                block(obj,point,Vector3(.055,.042,.042),GOLD,true)
            var shade:=block(obj,Vector3(0,.425,.106),Vector3.ONE,INK)
            var cone:=CylinderMesh.new()
            cone.top_radius=.042
            cone.bottom_radius=.101
            cone.height=.112
            cone.radial_segments=24
            shade.mesh=cone
            shade.rotation.x=-.32
            block(obj,Vector3(0,.37,.124),Vector3(.185,.021,.185),Color(2.,1.6,.81),true).rotation.x=-.32
        27:
            var coin:=block(obj,Vector3.UP*.002,Vector3(.026,.004,.026),GOLD)
            var disk:=CylinderMesh.new()
            disk.radial_segments=12
            disk.height=1.
            coin.mesh=disk
    # Flatten each design once, then instance it alongside the imported desk kit.
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for child in obj.get_children():
        var a:Array=child.mesh.get_mesh_arrays()
        var color:Color=child.material_override.albedo_color
        var normal:Basis=child.basis.inverse().transposed()
        for index in a[Mesh.ARRAY_INDEX]:
            surface.set_color(color)
            surface.set_normal((normal*a[Mesh.ARRAY_NORMAL][index]).normalized())
            surface.add_vertex(child.transform*a[Mesh.ARRAY_VERTEX][index])
    obj.free()
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    surface.set_material(mat)
    surface.index()
    return surface.commit()
